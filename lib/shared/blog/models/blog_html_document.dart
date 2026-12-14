// lib/app/models/blog/blog_html_document.dart
//
// 📄 HTML Contract — لایه مشترک Editor و Renderer
//
// اصل معماری: «یک محتوا، یک فرمت، دو مصرف‌کننده»
//
//   Flutter Editor (flutter_quill → Delta → HTML) → HTML → Django REST API →
//   HTML → Flutter Renderer (flutter_html)
//
// HTML استاندارد تنها فرمت canonical است (Delta/JSON اختصاصی ممنوع).
// این کلاس تنها نقطه پردازش HTML در اپ است:
//   - normalizeForStorage : قبل از ارسال به API (قرارداد تگ‌های مجاز)
//   - normalizeForRenderer: قبل از نمایش (resolve مسیر نسبی تصاویر/لینک‌ها)
//   - Base64 ممنوع (حذف data: URIs)
//   - تشخیص محتوای معتبر (hasContent)
//
// تگ‌های پشتیبانی‌شده (HTML Contract):
//   p, h1, h2, h3, strong, em, u, s, a, ul, ol, li, blockquote,
//   table, thead, tbody, tr, th, td, figure, figcaption, img, br

class BlogHtmlDocument {
  BlogHtmlDocument._();

  /// الگوی base64/data URI — در محتوای Blog ممنوع است
  static final RegExp _dataUriPattern = RegExp(
    r'''data:[a-zA-Z0-9.+-]+/[a-zA-Z0-9.+-]+;base64,[A-Za-z0-9+/=]+''',
    caseSensitive: false,
  );

  /// الگوی رخدادهای inline (XSS) — مرورگر Editor حذف می‌کند؛ اینجا هم دفاع مجدد
  static final RegExp _eventHandlerPattern = RegExp(
    r'''\son[a-zA-Z]+\s*=\s*("[^"]*"|''[^'']*''|[^\s>]+)''',
    caseSensitive: false,
  );

  /// font-size inline (px/pt) — برای سقف‌زدن اندازه در نمایش
  static final RegExp _inlineFontSizePattern = RegExp(
    r'(font-size\s*:\s*)(\d+(?:\.\d+)?)(px|pt)',
    caseSensitive: false,
  );

  /// سقف اندازه قلم در نمایش (پیکسل) — جلوی متن چند‌کلمه‌ایِ یک‌صفحه‌ای
  static const double _maxDisplayFontSizePx = 24;

  // ============================================================
  // 📤 قبل از ارسال به API (Editor → HTML → Django)
  // ============================================================

  /// نرمال‌سازی HTML خروجی Editor برای ذخیره‌سازی:
  ///   - حذف data:URI ها (Base64 ممنوع — تصویر باید آپلود و URL شود)
  ///   - حذف event handlerها
  ///   - حذف کامنت‌های HTML
  ///   - trim محتوا
  /// پاک‌سازی نهایی whitelist روی بک‌اند انجام می‌شود (sanitize_post_html).
  static String normalizeForStorage(String html) {
    if (html.isEmpty) return '';
    var out = html;

    // حذف data URIs (Base64 ممنوع)
    out = out.replaceAllMapped(_dataUriPattern, (_) => '');

    // حذف event handlerها
    out = out.replaceAllMapped(_eventHandlerPattern, (_) => '');

    // حذف کامنت‌های HTML
    out = out.replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');

    // فاصله‌های ابتدا/انتها
    out = out.trim();

    // خروجی خالیِ فرم‌های رایج Editor
    if (out == '<p><br></p>' || out == '<p><br/></p>' || out == '<br>') {
      return '';
    }
    return out;
  }

  // ============================================================
  // 📥 قبل از نمایش (HTML → Renderer)
  // ============================================================

  /// نرمال‌سازی HTML دریافتی از API برای Renderer:
  ///   - resolve مسیرهای نسبی تصاویر و لینک‌ها به base URL سرور
  ///   - تبدیل کلاس‌های Summernote (alignment تصویر) به style استاندارد
  ///     تا flutter_html همان alignment را نمایش دهد
  ///   - محافظت مجدد در برابر event handler و data URI
  static String normalizeForRenderer(String html, {String? baseUrl}) {
    if (html.isEmpty) return '';
    var out = html;

    // دفاع مجدد: Base64 و event handler ممنوع
    out = out.replaceAllMapped(_dataUriPattern, (_) => '');
    out = out.replaceAllMapped(_eventHandlerPattern, (_) => '');

    // سقف اندازه قلم inline در نمایش — ادیتور می‌تواند font-size چند‌صفحه‌ای
    // بسازد؛ اینجا فقط برای رندر به سقف محدود می‌شود (ذخیره دست‌نخورده).
    out = out.replaceAllMapped(_inlineFontSizePattern, (m) {
      final raw = double.tryParse(m.group(2) ?? '');
      if (raw == null) return m.group(0)!;
      final px = (m.group(3)?.toLowerCase() == 'pt') ? raw * 1.333 : raw;
      if (px <= _maxDisplayFontSizePx) return m.group(0)!;
      return '${m.group(1)}${_maxDisplayFontSizePx.toInt()}px';
    });

    // کلاس‌های alignment تصویرِ Summernote → style استاندارد قرارداد
    out = out.replaceAllMapped(
      RegExp(r'''class="[^"]*note-float-left[^"]*"''', caseSensitive: false),
      (_) => 'style="float: left"',
    );
    out = out.replaceAllMapped(
      RegExp(r'''class="[^"]*note-float-right[^"]*"''', caseSensitive: false),
      (_) => 'style="float: right"',
    );

    // resolve مسیر نسبی رسانه: src="/media/..." یا src="media/..."
    if (baseUrl != null && baseUrl.isNotEmpty) {
      final base = baseUrl.endsWith('/') ? baseUrl : '$baseUrl/';
      out = out.replaceAllMapped(
        RegExp(r'''(src|href)="(/(?!/)[^"]*)"'''),
        (m) => '${m.group(1)}="$base${m.group(2)!.substring(1)}"',
      );
      out = out.replaceAllMapped(
        RegExp(r'''(src|href)="(?!https?://|/|#|mailto:|tel:)([^"]*)"'''),
        (m) => '${m.group(1)}="$base${m.group(2)}"',
      );
    }

    return out;
  }

  /// حذف فونت/رنگ/استایل اینلاین ادیتور تا تم اپ حاکم باشد.
  /// ساختار تگ‌ها (p/strong/ul/…) حفظ می‌شود؛ فقط presentation بی‌اثر می‌شود.
  static String neutralizePresentation(String html) {
    if (html.isEmpty) return '';
    var out = html;
    out = out.replaceAll(
      RegExp(r'''\sstyle\s*=\s*("[^"]*"|'[^']*')''', caseSensitive: false),
      '',
    );
    out = out.replaceAll(
      RegExp(
        r'''\s(color|face|size|bgcolor|font)\s*=\s*("[^"]*"|'[^']*')''',
        caseSensitive: false,
      ),
      '',
    );
    out = out.replaceAll(RegExp(r'</?font\b[^>]*>', caseSensitive: false), '');
    return out;
  }

  // ============================================================
  // 🔍 بررسی محتوا
  // ============================================================

  /// آیا HTML محتوای قابل نمایش دارد؟
  /// (پاراگراف خالی، br و whitespace محتوا محسوب نمی‌شوند)
  static bool hasContent(String html) {
    final cleaned = normalizeForStorage(html);
    if (cleaned.isEmpty) return false;
    final textOnly = cleaned
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll(RegExp(r'&nbsp;|&#160;'), ' ')
        .trim();
    if (textOnly.isNotEmpty) return true;
    // متن ندارد ولی تصویر/جدول دارد → معتبر
    return RegExp(r'<(img|table)[\s>]', caseSensitive: false).hasMatch(cleaned);
  }

  /// استخراج src همه تصاویر داخل HTML (برای resolve و لاگ)
  static List<String> imageUrls(String html) {
    return RegExp(r'''<img[^>]*src="([^"]*)"''', caseSensitive: false)
        .allMatches(html)
        .map((m) => m.group(1) ?? '')
        .where((u) => u.isNotEmpty)
        .toList();
  }

  // ============================================================
  // 📝 متن ساده — برای فیلدهایی که نباید HTML نشان دهند
  // ============================================================

  /// تبدیل HTML به متن ساده (حذف تگ‌ها + decode entityها + فشرده‌سازی).
  /// برای نمایش summary/title در لیست‌ها و کارت‌ها — تگ‌های خام مثل
  /// `<p>` هرگز نباید به کاربر نمایش داده شوند.
  static String plainText(String? html) {
    if (html == null || html.isEmpty) return '';
    var out = html;
    // شکست خطاها → فاصله
    out = out.replaceAll(
        RegExp(r'<br\s*/?>|</(p|div|h[1-6]|li|tr|blockquote|figcaption)>',
            caseSensitive: false),
        ' ');
    // حذف همه تگ‌ها
    out = out.replaceAll(RegExp(r'<[^>]*>'), '');
    // decode رایج‌ترین entityها
    const entities = {
      '&nbsp;': ' ',
      '&amp;': '&',
      '&lt;': '<',
      '&gt;': '>',
      '&quot;': '"',
      '&#39;': "'",
      '&apos;': "'",
      '&#160;': ' ',
    };
    entities.forEach((k, v) => out = out.replaceAll(k, v));
    // هر entity ناشناخته باقی‌مانده → حذف
    out = out.replaceAll(RegExp(r'&[a-zA-Z#0-9]+;'), ' ');
    // فشرده‌سازی فاصله‌ها
    out = out.replaceAll(RegExp(r'\s+'), ' ').trim();
    return out;
  }
}
