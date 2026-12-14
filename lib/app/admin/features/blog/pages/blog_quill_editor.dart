// lib/app/pages/blog/widgets/blog_quill_editor.dart
//
// ✍️ Editor مشترک ماژول Blog — بر پایه flutter_quill (کاملاً Native، بدون WebView)
//
// HTML Contract (دقیقاً مثل نسخه قبل، اما با موتور جدید):
//   Flutter Quill (Delta) ⇄ HTML ⇄ Django REST API ⇄ HTML ⇄ flutter_html
//
//   - HTML → Delta : پکیج flutter_quill_delta_from_html (HtmlToDelta)
//   - Delta → HTML : پکیج vsc_quill_delta_to_html (QuillDeltaToHtmlConverter)
//   - تگ‌های خروجی مطابق whitelist بک‌اند:
//     p, h1..h6, strong/b, em/i, u, s, a, ul, ol, li, blockquote,
//     table, thead, tbody, tr, th, td, figure, figcaption, img, br, span
//   - استایل‌ها به‌صورت inline style emitted می‌شوند (text-align/color/font-size)
//     تا با sanitize بک‌اند (style whitelist) سازگار بمانند.
//   - Base64 ممنوع: تصویر از ImagePicker → آپلود به API → URL در <img src>
//   - درج جدول و ویدیو (فقط آپارات) به‌صورت custom embed blocks
//
// 🎨 فارسی‌سازی:
//   - تمام tooltipها و دیالوگها فارسی
//   - Directionality RTL + فونت Vazirmatn
//   - رنگ‌ها از Design Token‌های پروژه

import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_quill_delta_from_html/flutter_quill_delta_from_html.dart';
import 'package:flutter_quill_extensions/flutter_quill_extensions.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
// TableRow/TableCell از این پکیج با ویجت‌های هم‌نام Flutter تداخل دارند؛
// فقط ویجت‌های Flutter مورد استفاده‌اند.
import 'package:vsc_quill_delta_to_html/vsc_quill_delta_to_html.dart'
    hide TableRow, TableCell;
import 'package:html/dom.dart' as dom;

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/blog/services/blog_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

// ============================================================
// 🎨 Design Tokens — هماهنگ با تم پروژه
// ============================================================

const Color _kPrimary = Color(0xFF1769D8);
const Color _kInk = Color(0xFF102A56);
const Color _kBorder = Color(0xFFD8E0EA);
const Color _kStar = Color(0xFFEF4444);

const String _kFont = 'Vazirmatn';

/// پالت رنگ متن دیالوگ «رنگ متن» — مقادیر ARGB خام
const List<int> _kTextColorChoices = [
  0xFFE11D48,
  0xFFF97316,
  0xFFFACC15,
  0xFF22C55E,
  0xFF14B8A6,
  0xFF0EA5E9,
  0xFF1769D8,
  0xFF6366F1,
  0xFFA855F7,
  0xFFEC4899,
  0xFF78716C,
  0xFF122365,
];

// ── اندازه‌های ثابت نوار ابزار (ضد جابه‌جایی آیکن هنگام انتخاب) ──
const double _kToolbarIcon = 20;
const double _kToolbarSlot = 36;
const Color _kToolbarInk = Color(0xFF263D87);

// کلید نوع embedهای سفارشی
const String _kTableEmbedKey = 'blogTable';
const String _kVideoEmbedKey = 'blogVideo';

/// attributeی که نشان می‌دهد embed باید به‌صورت Block رندر شود
/// (برای سازگاری با QuillDeltaToHtmlConverter — isCustomEmbedBlock)
class _RenderAsBlockAttribute extends Attribute<bool?> {
  const _RenderAsBlockAttribute()
    : super('renderAsBlock', AttributeScope.block, true);
}

const Attribute<bool?> _renderAsBlock = _RenderAsBlockAttribute();

// ============================================================
// 🧭 نوع چیدمان نوار ابزار
// ============================================================

enum ToolbarType {
  /// تمام دکمه‌ها در یک نوار افقی قابل اسکرول (دسکتاپ)
  full,

  /// چیدمان شبکه‌ای و لمس‌پسند، چند ردیفه (موبایل)
  grid,
}

// ============================================================
// 🔄 توابع تبدیل HTML ⇄ Delta (قرارداد مشترک)
// ============================================================

/// تبدیل HTML به Delta با پشتیبانی از جدول و ویدیوهای جاسازی‌شده.
///
/// عمداً `customBlocks` به HtmlToDelta پاس نمی‌شود: با هر customBlock، پکیج
/// شاخهٔ پیش‌فرض `span`/رنگ/`img` را در `processNode` قطع می‌کند و رنگ متن
/// و فاصلهٔ پاراگراف‌ها از بین می‌رود. جدول/ویدیو را قبل از تبدیل با
/// placeholder جدا می‌کنیم و بعد از Delta به embed برمی‌گردانیم.
Delta blogHtmlToDelta(String html) {
  if (html.trim().isEmpty) {
    return Delta()..insert('\n');
  }
  try {
    final tables = <List<List<String>>>[];
    final videos = <({String url, String title})>[];
    var work = _extractTablesAndVideos(html, tables, videos);
    // HtmlToDelta بین <p>های بدون style، newline را دور می‌ریزد.
    work = _ensureBlockAlignForDelta(work);
    final ops = HtmlToDelta().convert(work).toList();
    if (ops.isEmpty) {
      return Delta()..insert('\n');
    }
    final result = _materializeEmbedPlaceholders(
      ops,
      tables: tables,
      videos: videos,
    );
    if (result.isEmpty) {
      return Delta()..insert('\n');
    }
    if (result.last.data != '\n') {
      result.insert('\n');
    }
    return result;
  } catch (e) {
    return Delta()..insert('\n');
  }
}

/// جدول و figure/div ویدیو را با توکن یکتا عوض می‌کند تا HtmlToDelta بدون
/// customBlocks رنگ/تصویر را حفظ کند.
String _extractTablesAndVideos(
  String html,
  List<List<List<String>>> tables,
  List<({String url, String title})> videos,
) {
  var work = html;
  work = work.replaceAllMapped(
    RegExp(r'<table\b[^>]*>[\s\S]*?</table>', caseSensitive: false),
    (m) {
      final rows = _parseTableRowsHtml(m.group(0)!);
      if (rows.isEmpty) return '';
      final idx = tables.length;
      tables.add(rows);
      return '<p>__BLOG_TABLE_${idx}__</p>';
    },
  );
  work = work.replaceAllMapped(
    RegExp(
      r'<(figure|div)\b[^>]*>[\s\S]*?</\1>',
      caseSensitive: false,
    ),
    (m) {
      final fragment = m.group(0)!;
      final href = RegExp(
            r'''href\s*=\s*["']([^"']+)["']''',
            caseSensitive: false,
          ).firstMatch(fragment)?.group(1) ??
          '';
      if (href.isEmpty) return fragment;
      if (!_isValidVideoUrl(href) && !href.toLowerCase().contains('youtu')) {
        return fragment;
      }
      final caption =
          RegExp(
                r'<figcaption\b[^>]*>([\s\S]*?)</figcaption>',
                caseSensitive: false,
              )
              .firstMatch(fragment)
              ?.group(1)
              ?.replaceAll(RegExp(r'<[^>]+>'), '')
              .trim() ??
          '';
      final alt =
          RegExp(
            r'''alt\s*=\s*["']([^"']*)["']''',
            caseSensitive: false,
          ).firstMatch(fragment)?.group(1) ??
          '';
      final idx = videos.length;
      videos.add((
        url: href,
        title: caption.isNotEmpty ? caption : alt,
      ));
      return '<p>__BLOG_VIDEO_${idx}__</p>';
    },
  );
  return work;
}

List<List<String>> _parseTableRowsHtml(String tableHtml) {
  final fragment = dom.DocumentFragment.html(tableHtml);
  final table = fragment.querySelector('table');
  if (table == null) return const [];
  final rows = <List<String>>[];
  for (final tr in table.querySelectorAll('tr')) {
    final cells = <String>[];
    for (final cell in tr.children) {
      final tag = cell.localName;
      if (tag == 'td' || tag == 'th') {
        cells.add(cell.text.trim());
      }
    }
    if (cells.isNotEmpty) rows.add(cells);
  }
  return rows;
}

Delta _materializeEmbedPlaceholders(
  List<Operation> ops, {
  required List<List<List<String>>> tables,
  required List<({String url, String title})> videos,
}) {
  final result = Delta();
  final token = RegExp(r'__BLOG_(TABLE|VIDEO)_(\d+)__');
  for (final op in ops) {
    final data = op.data;
    if (data is! String) {
      result.insert(data, op.attributes);
      continue;
    }
    var remaining = data;
    while (true) {
      final match = token.firstMatch(remaining);
      if (match == null) {
        if (remaining.isNotEmpty) {
          result.insert(remaining, op.attributes);
        }
        break;
      }
      final before = remaining.substring(0, match.start);
      if (before.isNotEmpty) {
        result.insert(before, op.attributes);
      }
      final kind = match.group(1)!;
      final idx = int.parse(match.group(2)!);
      if (kind == 'TABLE' && idx < tables.length) {
        result.insert(
          {
            _kTableEmbedKey: {'rows': tables[idx]},
          },
          {'renderAsBlock': true},
        );
      } else if (kind == 'VIDEO' && idx < videos.length) {
        final v = videos[idx];
        result.insert(
          {
            _kVideoEmbedKey: {'url': v.url, 'title': v.title},
          },
          {'renderAsBlock': true},
        );
      } else {
        result.insert(match.group(0)!, op.attributes);
      }
      remaining = remaining.substring(match.end);
    }
  }
  return result;
}

/// اگر بلوک `p/h1..h6/blockquote/div` بدون `text-align` باشد، برای RTL پیش‌فرض
/// `text-align: right` می‌گذارد تا HtmlToDelta پاراگراف‌ها را قاطی نکند.
String _ensureBlockAlignForDelta(String html) {
  return html.replaceAllMapped(
    RegExp(
      r'<(p|h[1-6]|blockquote|div)(\s[^>]*)?>',
      caseSensitive: false,
    ),
    (m) {
      final tag = m.group(1)!;
      final rawAttrs = m.group(2) ?? '';
      if (RegExp(
        r'text-align\s*:',
        caseSensitive: false,
      ).hasMatch(rawAttrs)) {
        return m.group(0)!;
      }
      final styleEq = RegExp(
        r'''style\s*=\s*(["'])(.*?)\1''',
        caseSensitive: false,
        dotAll: true,
      ).firstMatch(rawAttrs);
      if (styleEq != null) {
        final quote = styleEq.group(1)!;
        final style = styleEq.group(2)!.trim();
        final merged = style.isEmpty
            ? 'text-align: right'
            : 'text-align: right; $style';
        final attrs = rawAttrs.replaceFirst(
          styleEq.group(0)!,
          'style=$quote$merged$quote',
        );
        return '<$tag$attrs>';
      }
      return '<$tag$rawAttrs style="text-align: right">';
    },
  );
}

/// تبدیل Delta به HTML مطابق قرارداد پروژه.
/// خروجی شامل تگ‌های مجاز بک‌اند و styleهای inline است.
String blogDeltaToHtml(Delta delta) {
  try {
    // تبدیل‌کنندهٔ پکیج فقط کلیدهای شناخته‌شده را نگه می‌دارد و `style` را
    // دور می‌ریزد؛ پس استایل تصویر (عرض انتخاب‌شده در «تنظیمات تصویر») از
    // خود Delta خوانده و پایین‌تر به برچسب <img> می‌چسبد.
    final imageStyles = <String, String>{};
    for (final op in delta.toList()) {
      final data = op.data;
      if (data is Map && data['image'] is String) {
        final style = op.attributes?['style'];
        if (style is String && style.trim().isNotEmpty) {
          imageStyles[data['image'] as String] = style;
        }
      }
    }
    final converter = QuillDeltaToHtmlConverter(
      delta.toJson(),
      ConverterOptions(
        orderedListTag: 'ol',
        bulletListTag: 'ul',
        multiLineParagraph: false,
        converterOptions: OpConverterOptions(
          // استایل‌ها به‌جای class به‌صورت inline emit می‌شوند تا
          // با style whitelist بک‌اند (text-align/color/font-size/...) سازگارند
          inlineStylesFlag: true,
          // تصاویر responsive (max-width در whitelist بک‌اند است)
          customCssStyles: (op) {
            if (op.isImage()) {
              final raw = imageStyles[op.insert.value?.toString() ?? ''];
              final declarations = raw == null
                  ? <String>[]
                  : raw
                        .split(';')
                        .map((d) => d.trim())
                        .where((d) => d.isNotEmpty)
                        .toList();
              return [...declarations, 'max-width: 100%'];
            }
            return null;
          },
        ),
      ),
    );
    converter.renderCustomWith = (op, _) {
      final insert = op.insert;
      if (insert is InsertDataCustom) {
        if (insert.type == _kTableEmbedKey) {
          return _tableEmbedToHtml(insert.value);
        }
        if (insert.type == _kVideoEmbedKey) {
          return _videoEmbedToHtml(insert.value);
        }
      }
      return '';
    };
    return converter.convert();
  } catch (e) {
    return '';
  }
}

// ============================================================
// 🧩 Embedهای سفارشی — جدول و ویدیو
// ============================================================

/// داده جدول: {'rows': [[سلولها]...]} — سطر اول = سربرگ
class BlogTableEmbed extends Embeddable {
  BlogTableEmbed(List<List<String>> rows)
    : super(_kTableEmbedKey, {'rows': rows});

  List<List<String>> get rows {
    final raw = data is Map ? (data as Map)['rows'] : null;
    if (raw is! List) return const [];
    return raw
        .map(
          (row) => row is List
              ? row.map((c) => c?.toString() ?? '').toList()
              : <String>[],
        )
        .toList();
  }
}

/// داده ویدیو: {'url': ..., 'title': ...}
class BlogVideoEmbed extends Embeddable {
  BlogVideoEmbed(String url, String title)
    : super(_kVideoEmbedKey, {'url': url, 'title': title});

  String get url =>
      (data is Map ? (data as Map)['url'] : null)?.toString() ?? '';
  String get title =>
      (data is Map ? (data as Map)['title'] : null)?.toString() ?? '';
}

/// نمایش جدول داخل ادیتور (قابل ویرایش)
class BlogTableEmbedBuilder extends EmbedBuilder {
  const BlogTableEmbedBuilder();

  @override
  String get key => _kTableEmbedKey;

  @override
  bool get expanded => true;

  @override
  String toPlainText(Embed node) {
    final rows = _tableRowsFromEmbed(node.value);
    if (rows.isEmpty) return '';
    return rows.map((r) => r.join(' ')).join(' ');
  }

  @override
  Widget build(BuildContext context, EmbedContext embedContext) {
    final node = embedContext.node;
    // پس از round-trip از Delta/JSON، مقدار embed کلاس BlogTableEmbed نیست؛
    // فقط type+data می‌ماند — با چک type رندر می‌کنیم، وگرنه جدول «ناپدید» می‌شود.
    final rows = _tableRowsFromEmbed(node.value);
    if (rows.isEmpty) {
      return const SizedBox.shrink();
    }
    final tableEmbed = BlogTableEmbed(rows);
    return _BlogTableWidget(
      embed: tableEmbed,
      readOnly: embedContext.readOnly,
      offset: node.offset,
      onChanged: (nextRows) {
        final controller = embedContext.controller;
        final newEmbed = BlogTableEmbed(nextRows);
        controller.replaceText(node.offset, 1, newEmbed, null);
        controller.formatText(node.offset, 0, _renderAsBlock);
      },
    );
  }
}

List<List<String>> _tableRowsFromEmbed(Embeddable embed) {
  if (embed.type != _kTableEmbedKey) return const [];
  if (embed is BlogTableEmbed) return embed.rows;
  final raw = embed.data;
  final rowsRaw = raw is Map ? raw['rows'] : null;
  if (rowsRaw is! List) return const [];
  return rowsRaw
      .map(
        (row) => row is List
            ? row.map((c) => c?.toString() ?? '').toList()
            : <String>[],
      )
      .where((row) => row.isNotEmpty)
      .toList();
}

BlogVideoEmbed? _videoFromEmbed(Embeddable embed) {
  if (embed.type != _kVideoEmbedKey) return null;
  if (embed is BlogVideoEmbed) return embed;
  final raw = embed.data;
  if (raw is! Map) return null;
  final url = raw['url']?.toString() ?? '';
  if (url.isEmpty) return null;
  return BlogVideoEmbed(url, raw['title']?.toString() ?? '');
}

/// نمایش ویدیو (آپارات) داخل ادیتور — کارت محلی، بدون تصویر شبکه‌ای.
/// تامبنیل اینترنتی حذف شده چون آدرس جعلی باعث «نمایش داده نشدن» می‌شد.
class BlogVideoEmbedBuilder extends EmbedBuilder {
  const BlogVideoEmbedBuilder();

  @override
  String get key => _kVideoEmbedKey;

  @override
  bool get expanded => true;

  @override
  String toPlainText(Embed node) {
    final video = _videoFromEmbed(node.value);
    if (video == null) return '';
    return video.title.isEmpty ? video.url : video.title;
  }

  @override
  Widget build(BuildContext context, EmbedContext embedContext) {
    final video = _videoFromEmbed(embedContext.node.value);
    if (video == null) {
      return const SizedBox.shrink();
    }
    final embed = video;
    final title = embed.title.isEmpty ? 'ویدیو' : embed.title;
    final isAparat = aparatVideoId(embed.url) != null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Material(
        color: const Color(0xFF17365D),
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () async {
            final uri = Uri.tryParse(embed.url);
            if (uri != null && await canLaunchUrl(uri)) {
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            }
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 96),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: _kFont,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isAparat ? 'پخش در آپارات' : 'باز کردن لینک ویدیو',
                        style: const TextStyle(
                          fontFamily: _kFont,
                          fontSize: 11.5,
                          color: Color(0xFF9FB6D4),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.open_in_new_rounded,
                  size: 18,
                  color: Color(0xFF9FB6D4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 📥 CustomHtmlPart — تبدیل HTML ذخیره‌شده به Delta (round-trip)
// ============================================================

/// تصویر درون‌خطی. پکیج وقتی customBlocks پاس داده می‌شود رسیدگی پیش‌فرض به
/// `<img>` را در شاخهٔ else می‌اندازد، پس هر تصویر داخل `<p>` هنگام بارگذاری
/// خبر حذف می‌شد. استایل inline هم روی همان کلید `style` می‌نشیند که
/// `blogDeltaToHtml` می‌خواند.
class BlogImageHtmlPart extends CustomHtmlPart {
  @override
  bool matches(dom.Element element) => element.localName == 'img';

  @override
  List<Operation> convert(
    dom.Element element, {
    Map<String, dynamic>? currentAttributes,
  }) {
    final src = (element.attributes['src'] ?? '').trim();
    if (src.isEmpty) return const [];
    final style = (element.attributes['style'] ?? '').trim();
    return [
      Operation.insert({'image': src}, style.isEmpty ? null : {'style': style}),
    ];
  }
}

/// تشخیص <figure> که حاوی لینک به ویدیو است و تبدیل به BlogVideoEmbed
class BlogVideoHtmlPart extends CustomHtmlPart {
  BlogVideoHtmlPart();

  @override
  bool matches(dom.Element element) {
    // ✅ match <figure> OR <div> with video link inside
    final tag = element.localName;
    if (tag != 'figure' && tag != 'div') return false;
    final link = element.querySelector('a[href]');
    if (link == null) return false;
    final href = link.attributes['href'] ?? '';
    // درج فقط با آپارات مجاز است، ولی figureهای قدیمی یوتیوب هم باید به
    // کارت تبدیل شوند؛ اگر اینها match نشوند کل محتوای figure دور ریخته می‌شود.
    return _isValidVideoUrl(href) || href.toLowerCase().contains('youtu');
  }

  @override
  List<Operation> convert(
    dom.Element element, {
    Map<String, dynamic>? currentAttributes,
  }) {
    final link = element.querySelector('a[href]');
    final img = element.querySelector('img');
    final href = link?.attributes['href'] ?? '';
    final alt = img?.attributes['alt'] ?? '';
    // figcaption اگر باشد title می‌شود
    final caption = element.querySelector('figcaption')?.text.trim() ?? '';
    return [
      Operation.insert(
        {
          _kVideoEmbedKey: {
            'url': href,
            'title': caption.isNotEmpty ? caption : alt,
          },
        },
        {'renderAsBlock': true},
      ),
      Operation.insert('\n'),
    ];
  }
}

/// تشخیص <table> و تبدیل به BlogTableEmbed
class BlogTableHtmlPart extends CustomHtmlPart {
  BlogTableHtmlPart();

  @override
  bool matches(dom.Element element) => element.localName == 'table';

  @override
  List<Operation> convert(
    dom.Element element, {
    Map<String, dynamic>? currentAttributes,
  }) {
    final rows = <List<String>>[];
    for (final tr in element.querySelectorAll('tr')) {
      final cells = <String>[];
      for (final cell in tr.children) {
        final tag = cell.localName;
        if (tag == 'td' || tag == 'th') {
          cells.add(_htmlToPlainText(cell));
        }
      }
      if (cells.isNotEmpty) rows.add(cells);
    }
    if (rows.isEmpty) return const [];
    return [
      Operation.insert(
        {
          _kTableEmbedKey: {'rows': rows},
        },
        {'renderAsBlock': true},
      ),
      Operation.insert('\n'),
    ];
  }

  static String _htmlToPlainText(dom.Element element) {
    return element.text.trim();
  }
}

// ============================================================
// 🔧 ابزارهای کمکی
// ============================================================

/// استخراج شناسه ویدیو آپارات از انواع لینک‌ها
/// (`aparat.com/v/ID`, `www.aparat.com/v/ID`, `aparat.com/embed/ID`)
String? aparatVideoId(String url) {
  if (url.isEmpty) return null;
  try {
    final uri = Uri.tryParse(url);
    if (uri == null) return null;
    final host = uri.host.toLowerCase();
    if (!host.contains('aparat.com')) return null;
    final seg = uri.pathSegments;
    // /v/<id> or /embed/<id>
    final vIdx = seg.indexOf('v');
    if (vIdx >= 0 && vIdx + 1 < seg.length) return seg[vIdx + 1];
    final eIdx = seg.indexOf('embed');
    if (eIdx >= 0 && eIdx + 1 < seg.length) return seg[eIdx + 1];
  } catch (_) {}
  return null;
}

/// استخراج شناسهٔ یوتیوب از لینک‌های watch / youtu.be / embed
/// (برای بندانگشتی و تست؛ اعتبارسنجی درج فقط آپارات است).
String? youtubeVideoId(String url) {
  if (url.isEmpty) return null;
  try {
    final uri = Uri.tryParse(url);
    if (uri == null) return null;
    final host = uri.host.toLowerCase();
    if (host.contains('youtu.be')) {
      return uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
    }
    if (!host.contains('youtube.com')) return null;
    final v = uri.queryParameters['v'];
    if (v != null && v.isNotEmpty) return v;
    final seg = uri.pathSegments;
    final eIdx = seg.indexOf('embed');
    if (eIdx >= 0 && eIdx + 1 < seg.length) return seg[eIdx + 1];
  } catch (_) {}
  return null;
}

/// آیا لینک ویدیو پشتیبانی می‌شود؟ (فقط آپارات — یوتیوب حذف شده است)
bool _isValidVideoUrl(String url) => aparatVideoId(url) != null;

String _escapeHtml(String input) {
  return input
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&#39;');
}

/// تبدیل داده جدول به HTML استاندارد مطابق قرارداد
String _tableEmbedToHtml(dynamic value) {
  if (value is! Map) return '';
  final raw = value['rows'];
  if (raw is! List) return '';
  final rows = raw
      .map(
        (row) => row is List
            ? row.map((c) => c?.toString() ?? '').toList()
            : <String>[],
      )
      .toList();
  if (rows.isEmpty) return '';

  final buffer = StringBuffer();
  // سطر اول به‌عنوان سربرگ (<thead>)
  buffer.write('<table>');
  for (var i = 0; i < rows.length; i++) {
    if (i == 0) {
      buffer.write('<thead>');
    } else if (i == 1) {
      buffer.write('<tbody>');
    }
    buffer.write('<tr>');
    for (final cell in rows[i]) {
      final tag = i == 0 ? 'th' : 'td';
      buffer.write('<$tag>');
      buffer.write(_escapeHtml(cell));
      buffer.write('</$tag>');
    }
    buffer.write('</tr>');
    if (i == 0) {
      buffer.write('</thead>');
    }
  }
  if (rows.length > 1) buffer.write('</tbody>');
  buffer.write('</table>');
  return buffer.toString();
}

/// تبدیل داده ویدیو به HTML مطابق قرارداد (فقط تگ‌های whitelist بک‌اند):
/// <figure><a href>عنوان</a><figcaption>…</figcaption></figure>
/// تامبنیل <img> حذف شده — آدرس جعلی باعث نمایش‌ندادن ویدیو می‌شد.
String _videoEmbedToHtml(dynamic value) {
  if (value is! Map) return '';
  final url = value['url']?.toString() ?? '';
  final title = value['title']?.toString() ?? '';
  if (url.isEmpty) return '';

  final safeTitle = _escapeHtml(title);
  final linkText = safeTitle.isNotEmpty ? safeTitle : 'ویدیو آپارات';

  final buffer = StringBuffer();
  buffer.write('<figure style="text-align: center">');
  buffer.write('<a href="$url" target="_blank" rel="noopener noreferrer">');
  buffer.write(linkText);
  buffer.write('</a>');
  if (title.isNotEmpty) {
    final suffix = aparatVideoId(url) != null ? ' — ویدیو آپارات' : '';
    buffer.write('<figcaption>$safeTitle$suffix</figcaption>');
  }
  buffer.write('</figure>');
  return buffer.toString();
}

// ============================================================
// 🖊 ویجت اصلی ادیتور
// ============================================================

class BlogQuillEditor extends StatefulWidget {
  const BlogQuillEditor({
    super.key,
    this.controller,
    this.initialHtml,
    this.height = 400,
    this.errorText,
    this.onChanged,
    this.readOnly = false,
    this.showToolbar = true,
    this.toolbarType = ToolbarType.full,
    this.allowEmbeds = true,
    this.testHook,
  });

  /// کنترلر Quill (اگر null باشد، داخلی ساخته می‌شود)
  final QuillController? controller;

  /// HTML اولیه — فقط در صورت null بودن controller استفاده می‌شود
  final String? initialHtml;

  /// ارتفاع ناحیه ویرایش (بدون تولبار)
  final double height;

  /// خطای فیلدی سرور (زیر کادر نمایش داده می‌شود)
  final String? errorText;

  /// با هر تغییر محتوا صدا زده می‌شود (HTML استاندارد)
  final ValueChanged<String>? onChanged;

  /// حالت فقط‌خواندنی
  final bool readOnly;

  /// نمایش نوار ابزار
  final bool showToolbar;

  /// نوع چیدمان نوار ابزار (موبایل: grid، دسکتاپ: full)
  final ToolbarType toolbarType;

  /// اگر false باشد دکمه‌های تصویر/ویدیو/جدول مخفی می‌شوند (متن غنی بدون مدیا).
  final bool allowEmbeds;

  /// قلاب تست: به State ویجت دسترسی می‌دهد تا مسیرهای دیالوگ‌دار
  /// (که در تولبار RTL قابل لمس نیستند) مستقیم صدا زده شوند.
  final BlogQuillEditorTestHook? testHook;

  @override
  State<BlogQuillEditor> createState() => _BlogQuillEditorState();
}

/// قلاب تست: ادیتور در initState خودش را در [state] می‌گذارد
class BlogQuillEditorTestHook {
  State<BlogQuillEditor>? state;

  Future<void> insertVideo() => _editor.insertVideo();
  Future<void> pickAndInsertImage() => _editor.pickAndInsertImage();
  Future<void> insertTable() => _editor.insertTable();
  Future<void> applyTextColor() => _editor.applyTextColor();
  Future<void> applyLink() => _editor.applyLink();
  Future<void> applyHeaderStyle() => _editor.applyHeaderStyle();
  Future<void> tapImage(String source) => _editor.tapImage(source);

  _BlogQuillEditorTestApi get _editor => state! as _BlogQuillEditorTestApi;
}

/// API عمومیِ تست‌پذیرِ State ادیتور
abstract class _BlogQuillEditorTestApi {
  Future<void> insertVideo();
  Future<void> pickAndInsertImage();
  Future<void> insertTable();
  Future<void> applyTextColor();
  Future<void> applyLink();
  Future<void> applyHeaderStyle();
  Future<void> tapImage(String source);
}

class _BlogQuillEditorState extends State<BlogQuillEditor>
    implements _BlogQuillEditorTestApi {
  late final QuillController _controller;
  final FocusNode _focusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();

  bool _ownsController = false;
  bool _isLoadingDocument = false;
  String _lastEmittedHtml = '';
  // آخرین انتخاب معتبر — وقتی دیالوگ باز می‌شود فوکوس/انتخاب ادیتور
  // از بین می‌رود و درج embed باید به همان نقطه برگردد.
  TextSelection _lastSelection = const TextSelection.collapsed(offset: 0);

  @override
  Future<void> insertVideo() => _insertVideo();

  @override
  Future<void> pickAndInsertImage() async {
    final url = await _pickImageAndUpload(context);
    if (url == null || !mounted) return;
    await _insertImageEmbed(url, _controller);
    _focusNode.requestFocus();
  }

  @override
  Future<void> insertTable() => _insertTable();

  @override
  Future<void> applyTextColor() => _applyTextColor();

  @override
  Future<void> applyLink() => _applyLink();

  @override
  Future<void> applyHeaderStyle() => _applyHeaderStyle();

  @override
  Future<void> tapImage(String source) => _onImageTapped(source);

  // ── تنظیمات تصویر درون‌خطی (جایگزین فارسی ImageOptionsMenu عربی پکیج) ──

  /// با فشردن تصویر در ادیتور باز می‌شود. دیالوگ پیش‌فرض پکیج حذف شده چون
  /// روی ناورِ ریشه باز می‌شود و لوکال سراسری برنامه عربی است؛ این نسخه
  /// روی شل مشترک دیالوگ‌های ادمین و کاملاً فارسی است.
  Future<void> _onImageTapped(String imageSource) async {
    // offset همان تصویر فشرد‌ه‌شده از ریشهٔ سند پیدا می‌شود
    // (تصویر همیشه بلوک تنهای خط خودش است)
    var offset = -1;
    var scan = 0;
    for (final op in _controller.document.toDelta().toList()) {
      final data = op.data;
      if (data is Map && data.containsKey('image')) {
        final raw = data['image'].toString();
        // callback پکیج imageSource را standardize می‌دهد؛ تطبیق ملایم
        if (raw == imageSource || raw.endsWith(imageSource)) {
          offset = scan;
          break;
        }
      }
      scan += op.length ?? 0;
    }
    if (!mounted || offset < 0) return;
    BuildContext? dialogCtx;
    final result = await showAdminDialog<String>(
      context,
      title: 'تنظیمات تصویر',
      subtitle: 'اندازه، جایگزینی یا حذف تصویر',
      icon: Icons.image_outlined,
      width: 470,
      height: 560,
      body: Builder(
        builder: (ctx) {
          dialogCtx = ctx;
          void close(String value) =>
              Navigator.of(ctx, rootNavigator: true).pop(value);
          // چهار گزینه با زیرعنوان‌هایش روی گوشیِ باریک به‌راحتی از شیت
          // بیرون می‌زند؛ بدنهٔ دیالوگ اسکرولِ خودش را دارد.
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                _EditorOptionTile(
                  icon: Icons.photo_size_select_large_outlined,
                  label: 'عرض ۲۵٪',
                  subtitle: 'تصویر یک‌چهارم ستون محتوا را می‌گیرد',
                  onTap: () => close('w25'),
                ),
                const SizedBox(height: 8),
                _EditorOptionTile(
                  icon: Icons.photo_size_select_large_outlined,
                  label: 'عرض ۵۰٪',
                  subtitle: 'تصویر نصف ستون محتوا را می‌گیرد',
                  onTap: () => close('w50'),
                ),
                const SizedBox(height: 8),
                _EditorOptionTile(
                  icon: Icons.photo_size_select_large_outlined,
                  label: 'عرض ۱۰۰٪',
                  subtitle: 'بازگرداندن تصویر به اندازهٔ کامل',
                  onTap: () => close('w100'),
                ),
                const SizedBox(height: 8),
                _EditorOptionTile(
                  icon: Icons.autorenew_rounded,
                  label: 'جایگزینی تصویر',
                  subtitle: 'انتخاب تصویر جدید به‌جای این تصویر',
                  onTap: () => close('replace'),
                ),
              ],
            ),
          );
        },
      ),
      actions: [
        KitSecondaryButton(
          label: 'باز کردن در مرورگر',
          onPressed: () =>
              Navigator.of(dialogCtx!, rootNavigator: true).pop('zoom'),
        ),
        const SizedBox(width: 10),
        KitSecondaryButton(
          label: 'حذف تصویر',
          onPressed: () =>
              Navigator.of(dialogCtx!, rootNavigator: true).pop('delete'),
        ),
      ],
    );
    if (result == null || !mounted) return;
    switch (result) {
      case 'w25':
      case 'w50':
      case 'w100':
        final pct = int.parse(result.substring(1));
        _controller.formatText(offset, 1, StyleAttribute('width: $pct%'));
      case 'replace':
        final url = await _pickImageAndUpload(context);
        if (url == null || !mounted) return;
        _controller.replaceText(offset, 1, BlockEmbed.image(url), null);
      case 'zoom':
        final uri = Uri.tryParse(MediaUrl.resolve(imageSource) ?? imageSource);
        if (uri != null && await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      case 'delete':
        // حذف بلوک تصویر: خودِ embed (۱ کاراکتر) + newline بعد از آن
        _controller.replaceText(offset, 2, '', null);
    }
    _focusNode.requestFocus();
  }

  @override
  void initState() {
    super.initState();
    widget.testHook?.state = this;
    if (widget.controller != null) {
      _controller = widget.controller!;
    } else {
      _controller = _createController(widget.initialHtml);
      _ownsController = true;
    }
    _controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant BlogQuillEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    // HTML اولیه تغییر کرد → سند را بازنشانی کن (فقط حالت controller داخلی)
    if (_ownsController && widget.initialHtml != oldWidget.initialHtml) {
      _loadHtml(widget.initialHtml);
    }
  }

  QuillController _createController(String? html) {
    final delta = blogHtmlToDelta(html ?? '');
    return QuillController(
      document: Document.fromDelta(delta),
      selection: const TextSelection.collapsed(offset: 0),
      readOnly: widget.readOnly,
    );
  }

  void _loadHtml(String? html) {
    setState(() => _isLoadingDocument = true);
    final delta = blogHtmlToDelta(html ?? '');
    _controller.document = Document.fromDelta(delta);
    _controller.updateSelection(
      const TextSelection.collapsed(offset: 0),
      ChangeSource.local,
    );
    // emits تغییرات از طریق listener
    setState(() => _isLoadingDocument = false);
  }

  void _onControllerChanged() {
    if (_isLoadingDocument || !mounted) return;
    final sel = _controller.selection;
    if (sel.isValid && sel.baseOffset >= 0) _lastSelection = sel;
    final html = blogDeltaToHtml(_controller.document.toDelta());
    if (html != _lastEmittedHtml) {
      _lastEmittedHtml = html;
      widget.onChanged?.call(html);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _focusNode.dispose();
    _scrollController.dispose();
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  // ── درج تصویر: گالری → آپلود به سرور → URL ────────────────

  Future<String?> _pickImageAndUpload(BuildContext context) async {
    final source = await _showImageSourceSheet();
    if (source == null || !mounted) return null;

    if (source == _ImageSource.url) {
      return _showImageUrlDialog();
    }

    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );
      if (file == null) return null;

      final ext = file.name.contains('.')
          ? file.name.split('.').last.toLowerCase()
          : '';
      const allowed = {'.jpg', '.jpeg', '.png', '.webp'};
      if (ext.isNotEmpty && !allowed.contains('.$ext')) {
        ToastService().showErrorGlobal(
          'فرمت تصویر مجاز نیست. فرمت‌های مجاز: jpg، png، webp',
        );
        return null;
      }

      final result = await BlogService().uploadInlineImage(file);
      if (result['success'] != true) {
        ToastService().showErrorGlobal(
          result['error']?.toString() ?? 'خطا در آپلود تصویر',
        );
        return null;
      }
      final relativeUrl = result['data'] as String;
      return MediaUrl.resolve(relativeUrl) ?? relativeUrl;
    } catch (_) {
      ToastService().showErrorGlobal(
        'انتخاب تصویر در این پلتفرم پشتیبانی نمی‌شود',
      );
      return null;
    }
  }

  // ── نقطهٔ درج: آخرین انتخاب معتبر (دیالوگ‌ها فوکوس را می‌دزدند) ──

  static String _requiredMessage(String label) => '«$label» را وارد کنید.';

  ({int index, int length}) get _insertionRange {
    final max = _controller.document.length - 1;
    var sel = _controller.selection;
    if (!sel.isValid || sel.baseOffset < 0) sel = _lastSelection;
    if (!sel.isValid || sel.baseOffset < 0 || sel.baseOffset > max) {
      return (index: max, length: 0);
    }
    final start = sel.start.clamp(0, max);
    final end = sel.end.clamp(0, max);
    return (index: start, length: end - start);
  }

  Future<void> _insertImageEmbed(
    String image,
    QuillController controller,
  ) async {
    final range = _insertionRange;
    controller.replaceText(
      range.index,
      range.length,
      BlockEmbed.image(image),
      null,
    );
    // تصویر وسط‌چین (مطابق قرارداد — text-align: center در خروجی)
    controller.formatText(range.index, 0, Attribute.centerAlignment);
  }

  // ── درج ویدیو (یوتیوب / آپارات) ───────────────────────────

  Future<void> _insertVideo() async {
    final draft = await _showVideoDialog();
    if (draft == null || !mounted) return;
    final range = _insertionRange;
    _controller.replaceText(
      range.index,
      range.length,
      BlogVideoEmbed(draft.url, draft.title),
      null,
    );
    _controller.formatText(range.index, 0, _renderAsBlock);
    _focusNode.requestFocus();
  }

  // ── درج جدول ───────────────────────────────────────────────

  Future<void> _insertTable() async {
    final size = await _showTableSizeDialog();
    if (size == null || !mounted) return;
    final rows = List<List<String>>.generate(
      size.rows,
      (_) => List<String>.filled(size.cols, ''),
    );
    final range = _insertionRange;
    // جدول = بلوک مستقل (embed + newline)، مثل مسیر HTML→Delta
    _controller.replaceText(
      range.index,
      range.length,
      BlogTableEmbed(rows),
      null,
    );
    _controller.formatText(range.index, 1, _renderAsBlock);
    final after = range.index + 1;
    final plain = _controller.document.toPlainText();
    final hasBreak =
        after < plain.length && plain.codeUnitAt(after) == 0x0A;
    if (!hasBreak) {
      _controller.replaceText(after, 0, '\n', null);
    }
    _focusNode.requestFocus();
  }

  // ── رنگ متن (فقط روی انتخاب) ──────────────────────────────

  Future<void> _applyTextColor() async {
    final range = _insertionRange;
    if (range.length == 0) {
      ToastService().showErrorGlobal(
        'برای تغییر رنگ، اول بخشی از متن را انتخاب کنید.',
      );
      return;
    }
    final color = await _showColorDialog();
    if (color == null || !mounted) return;
    _controller.formatText(
      range.index,
      range.length,
      // پالت ARGB است؛ بدون حذف آلفا هگز ۸ رقمی («#ff22c55e») ساخته می‌شود
      // که در خروجی HTML دور ریخته می‌شد.
      ColorAttribute(
        '#${(color & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}',
      ),
    );
    _focusNode.requestFocus();
  }

  // ── درج لینک ───────────────────────────────────────────────

  Future<void> _applyLink() async {
    final range = _insertionRange;
    final draft = await _showLinkDialog(
      selectedText: range.length == 0 ? '' : _selectedPlainText(range),
    );
    if (draft == null || !mounted) return;
    var url = draft.url.trim();
    if (!url.contains('://')) url = 'https://$url';
    if (range.length > 0) {
      _controller.formatText(range.index, range.length, LinkAttribute(url));
    } else {
      final text = draft.text.trim().isEmpty ? url : draft.text.trim();
      _controller.replaceText(range.index, 0, text, null);
      _controller.formatText(range.index, text.length, LinkAttribute(url));
    }
    _focusNode.requestFocus();
  }

  String _selectedPlainText(({int index, int length}) range) {
    try {
      return _controller.document.toPlainText().substring(
        range.index,
        range.index + range.length,
      );
    } catch (_) {
      return '';
    }
  }

  // ── سبک عنوان H1..H6 ───────────────────────────────────────

  Future<void> _applyHeaderStyle() async {
    final level = await _showHeaderStyleDialog();
    if (level == null || !mounted) return;
    final range = _insertionRange;
    final attribute = level == 0
        ? Attribute.header
        : switch (level) {
            1 => Attribute.h1,
            2 => Attribute.h2,
            3 => Attribute.h3,
            4 => Attribute.h4,
            5 => Attribute.h5,
            _ => Attribute.h6,
          };
    _controller.formatText(range.index, range.length, attribute);
    _focusNode.requestFocus();
  }

  // ── دیالوگ‌ها ───────────────────────────────────────────────

  Future<_ImageSource?> _showImageSourceSheet() {
    BuildContext? dialogContext;
    void close([_ImageSource? source]) =>
        Navigator.of(dialogContext!, rootNavigator: true).pop(source);
    return showAdminDialog<_ImageSource>(
      context,
      title: 'درج تصویر',
      subtitle: 'نحوهٔ افزودن تصویر را انتخاب کنید',
      icon: Icons.image_outlined,
      width: 460,
      height: 360,
      onClose: () => close(),
      body: Builder(
        builder: (ctx) {
          dialogContext = ctx;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              _EditorOptionTile(
                icon: Icons.photo_library_outlined,
                label: 'انتخاب از گالری',
                subtitle: 'آپلود تصویر از دستگاه',
                onTap: () => close(_ImageSource.gallery),
              ),
              const SizedBox(height: 10),
              _EditorOptionTile(
                icon: Icons.link_outlined,
                label: 'آدرس اینترنتی تصویر',
                subtitle: 'درج لینک مستقیم تصویر',
                onTap: () => close(_ImageSource.url),
              ),
            ],
          );
        },
      ),
      actions: [KitSecondaryButton(label: 'انصراف', onPressed: close)],
    );
  }

  Future<String?> _showImageUrlDialog() async {
    final ctrl = TextEditingController();
    final error = ValueNotifier<String?>(null);
    final busy = ValueNotifier(false);
    // context بدنهٔ دیالوگ برای pop با نتیجه
    BuildContext? dialogContext;
    final confirmed = await showAdminDialog<bool>(
      context,
      title: 'درج تصویر از آدرس اینترنتی',
      icon: Icons.link_outlined,
      width: 500,
      height: 340,
      onClose: () => Navigator.of(dialogContext!, rootNavigator: true).pop(),
      body: _DialogControllerScope(
        owned: [ctrl, error, busy],
        builder: (ctx) {
          dialogContext = ctx;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              KitTextField(
                key: const Key('imageUrl'),
                controller: ctrl,
                label: 'آدرس تصویر',
                icon: Icons.image_outlined,
                hint: 'https://example.com/image.png',
                required: true,
                ltr: true,
                keyboardType: TextInputType.url,
              ),
              ValueListenableBuilder<String?>(
                valueListenable: error,
                builder: (context, value, _) => value == null
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          value,
                          style: const TextStyle(
                            fontFamily: _kFont,
                            fontSize: 12,
                            color: DialogKit.required,
                          ),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () =>
              Navigator.of(dialogContext!, rootNavigator: true).pop(),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'ثبت',
          icon: Icons.add_photo_alternate_outlined,
          onPressed: () {
            if (ctrl.text.trim().isEmpty) {
              error.value = _requiredMessage('آدرس تصویر');
              return;
            }
            Navigator.of(dialogContext!, rootNavigator: true).pop(true);
          },
        ),
      ],
    );
    final value = confirmed == true ? ctrl.text.trim() : null;
    if (value == null || value.isEmpty) return null;
    // نرمال‌سازی: دامنه بدون پروتکل → https؛ مسیر نسبی مدیا → URL کامل سرور.
    // بدون این، تصویر از «آدرس اینترنتی» بارگذاری نمی‌شد.
    if (value.startsWith('/')) return MediaUrl.resolve(value) ?? value;
    if (!value.contains('://')) return 'https://$value';
    return value;
  }

  Future<({String url, String title})?> _showVideoDialog() async {
    final urlCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final error = ValueNotifier<String?>(null);
    final busy = ValueNotifier(false);
    BuildContext? dialogContext;
    final confirmed = await showAdminDialog<bool>(
      context,
      title: 'درج ویدیو',
      subtitle: 'فقط لینک آپارات مجاز است',
      icon: Icons.play_circle_outline_rounded,
      width: 540,
      height: 420,
      onClose: () => Navigator.of(dialogContext!, rootNavigator: true).pop(),
      body: _DialogControllerScope(
        owned: [urlCtrl, titleCtrl, error, busy],
        builder: (ctx) {
          dialogContext = ctx;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              KitTextField(
                key: const Key('videoUrl'),
                controller: urlCtrl,
                label: 'لینک ویدیو',
                icon: Icons.link_outlined,
                hint: 'https://www.aparat.com/v/...',
                required: true,
                ltr: true,
                keyboardType: TextInputType.url,
                onChanged: (_) {
                  if (error.value != null) error.value = null;
                },
              ),
              const SizedBox(height: 12),
              KitTextField(
                key: const Key('videoTitle'),
                controller: titleCtrl,
                label: 'عنوان ویدیو',
                icon: Icons.title_outlined,
                hint: 'عنوانی کوتاه برای ویدیو',
              ),
              ValueListenableBuilder<String?>(
                valueListenable: error,
                builder: (context, value, _) => value == null
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          value,
                          style: const TextStyle(
                            fontFamily: _kFont,
                            fontSize: 12,
                            color: DialogKit.required,
                          ),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () =>
              Navigator.of(dialogContext!, rootNavigator: true).pop(),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'ثبت',
          icon: Icons.add_circle_outline_rounded,
          onPressed: () {
            final url = urlCtrl.text.trim();
            if (url.isEmpty) {
              error.value = _requiredMessage('لینک ویدیو');
              return;
            }
            if (!_isValidVideoUrl(url)) {
              error.value =
                  'لینک وارد‌شده معتبر نیست؛ فقط لینک آپارات مجاز است.';
              return;
            }
            Navigator.of(dialogContext!, rootNavigator: true).pop(true);
          },
        ),
      ],
    );
    final draft = confirmed == true
        ? (url: urlCtrl.text.trim(), title: titleCtrl.text.trim())
        : null;
    return draft;
  }

  Future<({int rows, int cols})?> _showTableSizeDialog() async {
    var rows = 3;
    var cols = 3;
    final busy = ValueNotifier(false);
    BuildContext? dialogContext;
    final confirmed = await showAdminDialog<bool>(
      context,
      title: 'درج جدول',
      subtitle: 'اندازهٔ جدول را مشخص کنید',
      icon: Icons.table_chart_outlined,
      width: 480,
      height: 420,
      onClose: () => Navigator.of(dialogContext!, rootNavigator: true).pop(),
      body: _DialogControllerScope(
        owned: [busy],
        builder: (ctx) {
          dialogContext = ctx;
          return StatefulBuilder(
            builder: (stfContext, setStfState) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _NumberStepperRow(
                  label: 'تعداد سطرها',
                  value: rows,
                  min: 1,
                  max: 10,
                  onChanged: (v) => setStfState(() => rows = v),
                ),
                const SizedBox(height: 14),
                _NumberStepperRow(
                  label: 'تعداد ستون‌ها',
                  value: cols,
                  min: 1,
                  max: 6,
                  onChanged: (v) => setStfState(() => cols = v),
                ),
              ],
            ),
          );
        },
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () =>
              Navigator.of(dialogContext!, rootNavigator: true).pop(),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'ثبت',
          icon: Icons.table_chart_outlined,
          onPressed: () =>
              Navigator.of(dialogContext!, rootNavigator: true).pop(true),
        ),
      ],
    );
    return confirmed == true ? (rows: rows, cols: cols) : null;
  }

  // ── دیالوگ رنگ متن ─────────────────────────────────────────

  Future<int?> _showColorDialog() async {
    BuildContext? dialogContext;
    final picked = await showAdminDialog<int>(
      context,
      title: 'رنگ متن',
      subtitle: 'یک رنگ را برای متن انتخاب کنید',
      icon: Icons.format_color_text_outlined,
      width: 460,
      height: 400,
      onClose: () => Navigator.of(dialogContext!, rootNavigator: true).pop(),
      body: Builder(
        builder: (ctx) {
          dialogContext = ctx;
          return GridView.count(
            // شبکهٔ رنگ اسکرول می‌شود؛ با shrinkWrapِ بدون اسکرول، ردیف‌های
            // اضافه روی گوشیِ کوتاه پیکسل اورفلو می‌گرفتند.
            crossAxisCount: 6,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            children: [
              for (final color in _kTextColorChoices)
                GestureDetector(
                  key: Key('textColor${color.toRadixString(16)}'),
                  onTap: () =>
                      Navigator.of(ctx, rootNavigator: true).pop(color),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Color(color),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white24),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
      actions: [
        KitSecondaryButton(
          label: 'بدون رنگ',
          onPressed: () =>
              Navigator.of(dialogContext!, rootNavigator: true).pop(),
        ),
      ],
    );
    return picked;
  }

  // ── دیالوگ درج لینک ────────────────────────────────────────

  Future<({String text, String url})?> _showLinkDialog({
    required String selectedText,
  }) async {
    final textCtrl = TextEditingController(text: selectedText);
    final urlCtrl = TextEditingController();
    final error = ValueNotifier<String?>(null);
    final busy = ValueNotifier(false);
    BuildContext? dialogContext;
    final confirmed = await showAdminDialog<bool>(
      context,
      title: 'درج لینک',
      icon: Icons.link_outlined,
      width: 540,
      height: 420,
      onClose: () => Navigator.of(dialogContext!, rootNavigator: true).pop(),
      body: _DialogControllerScope(
        owned: [textCtrl, urlCtrl, error, busy],
        builder: (ctx) {
          dialogContext = ctx;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              KitTextField(
                key: const Key('linkText'),
                controller: textCtrl,
                label: 'متن لینک',
                icon: Icons.text_fields_rounded,
                hint: 'متنی که خواننده می‌بیند',
              ),
              const SizedBox(height: 12),
              KitTextField(
                key: const Key('linkUrl'),
                controller: urlCtrl,
                label: 'آدرس لینک',
                icon: Icons.link_outlined,
                hint: 'https://example.com',
                required: true,
                ltr: true,
                keyboardType: TextInputType.url,
                onChanged: (_) {
                  if (error.value != null) error.value = null;
                },
              ),
              ValueListenableBuilder<String?>(
                valueListenable: error,
                builder: (context, value, _) => value == null
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          value,
                          style: const TextStyle(
                            fontFamily: _kFont,
                            fontSize: 12,
                            color: DialogKit.required,
                          ),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () =>
              Navigator.of(dialogContext!, rootNavigator: true).pop(),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'ثبت',
          icon: Icons.check_rounded,
          onPressed: () {
            if (urlCtrl.text.trim().isEmpty) {
              error.value = _requiredMessage('آدرس لینک');
              return;
            }
            Navigator.of(dialogContext!, rootNavigator: true).pop(true);
          },
        ),
      ],
    );
    final draft = confirmed == true
        ? (text: textCtrl.text, url: urlCtrl.text.trim())
        : null;
    return draft;
  }

  // ── دیالوگ سبک عنوان ───────────────────────────────────────

  Future<int?> _showHeaderStyleDialog() async {
    BuildContext? dialogContext;
    final selected = await showAdminDialog<int>(
      context,
      title: 'سبک عنوان',
      subtitle: 'سطر جاری با این سبک قالب‌بندی می‌شود',
      icon: Icons.text_format_outlined,
      width: 460,
      height: 560,
      onClose: () => Navigator.of(dialogContext!, rootNavigator: true).pop(),
      body: Builder(
        builder: (ctx) {
          dialogContext = ctx;
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (value, label) in const [
                  (0, 'متن عادی'),
                  (1, 'تیتر ۱'),
                  (2, 'تیتر ۲'),
                  (3, 'تیتر ۳'),
                  (4, 'تیتر ۴'),
                  (5, 'تیتر ۵'),
                  (6, 'تیتر ۶'),
                ]) ...[
                  _EditorOptionTile(
                    icon: Icons.title_outlined,
                    label: label,
                    onTap: () =>
                        Navigator.of(ctx, rootNavigator: true).pop(value),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          );
        },
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () =>
              Navigator.of(dialogContext!, rootNavigator: true).pop(),
        ),
      ],
    );
    return selected;
  }

  // ── استایل‌های متن — فونت Vazirmatn و رنگ‌های پروژه ──────────

  DefaultStyles _buildCustomStyles() {
    const base = TextStyle(
      fontFamily: _kFont,
      fontSize: 15,
      height: 2,
      color: _kInk,
    );
    final headingStyle = TextStyle(
      fontFamily: _kFont,
      fontWeight: FontWeight.w800,
      color: _kInk,
      height: 1.5,
    );
    return DefaultStyles(
      paragraph: DefaultTextBlockStyle(
        base,
        const HorizontalSpacing(0, 0),
        const VerticalSpacing(6, 6),
        const VerticalSpacing(0, 0),
        null,
      ),
      h1: DefaultTextBlockStyle(
        headingStyle.copyWith(fontSize: 23),
        const HorizontalSpacing(0, 0),
        const VerticalSpacing(10, 10),
        const VerticalSpacing(0, 0),
        null,
      ),
      h2: DefaultTextBlockStyle(
        headingStyle.copyWith(fontSize: 20),
        const HorizontalSpacing(0, 0),
        const VerticalSpacing(8, 8),
        const VerticalSpacing(0, 0),
        null,
      ),
      h3: DefaultTextBlockStyle(
        headingStyle.copyWith(fontSize: 17.5),
        const HorizontalSpacing(0, 0),
        const VerticalSpacing(7, 7),
        const VerticalSpacing(0, 0),
        null,
      ),
      h4: DefaultTextBlockStyle(
        headingStyle.copyWith(fontSize: 16),
        const HorizontalSpacing(0, 0),
        const VerticalSpacing(6, 6),
        const VerticalSpacing(0, 0),
        null,
      ),
      h5: DefaultTextBlockStyle(
        headingStyle.copyWith(fontSize: 15),
        const HorizontalSpacing(0, 0),
        const VerticalSpacing(6, 6),
        const VerticalSpacing(0, 0),
        null,
      ),
      h6: DefaultTextBlockStyle(
        headingStyle.copyWith(fontSize: 14),
        const HorizontalSpacing(0, 0),
        const VerticalSpacing(6, 6),
        const VerticalSpacing(0, 0),
        null,
      ),
      bold: const TextStyle(fontFamily: _kFont, fontWeight: FontWeight.w700),
      italic: const TextStyle(fontFamily: _kFont, fontStyle: FontStyle.italic),
      underline: const TextStyle(
        fontFamily: _kFont,
        decoration: TextDecoration.underline,
      ),
      strikeThrough: const TextStyle(
        fontFamily: _kFont,
        decoration: TextDecoration.lineThrough,
      ),
      link: TextStyle(
        fontFamily: _kFont,
        color: _kPrimary,
        decoration: TextDecoration.underline,
      ),
      placeHolder: DefaultTextBlockStyle(
        TextStyle(
          fontFamily: _kFont,
          fontSize: 15,
          color: context.onSurfaceVariant,
        ),
        const HorizontalSpacing(0, 0),
        const VerticalSpacing(0, 0),
        const VerticalSpacing(0, 0),
        null,
      ),
      quote: DefaultTextBlockStyle(
        base.copyWith(
          color: context.onSurfaceVariant,
          fontStyle: FontStyle.italic,
        ),
        const HorizontalSpacing(0, 0),
        const VerticalSpacing(8, 8),
        const VerticalSpacing(0, 0),
        BoxDecoration(
          border: Border(right: BorderSide(width: 3, color: _kPrimary)),
          color: context.surfaceContainerLow,
        ),
      ),
    );
  }

  /// تم یکسان آیکون‌های نوار ابزار:
  /// • اندازه/فاصلهٔ ثابت تا موقع انتخاب (selected) آیکن جابه‌جا نشود
  /// • حالت عادی: آیکن سرمه‌ای روی زمینهٔ شفاف
  /// • حالت انتخاب: آیکن سفید روی قرص آبی، بدون تغییر اندازه
  QuillIconTheme get _toolbarIconTheme {
    const constraints = BoxConstraints(
      minWidth: _kToolbarSlot,
      minHeight: _kToolbarSlot,
    );
    const padding = EdgeInsets.all(6);
    return QuillIconTheme(
      iconButtonUnselectedData: const IconButtonData(
        iconSize: _kToolbarIcon,
        color: _kToolbarInk,
        padding: padding,
        constraints: constraints,
        style: ButtonStyle(
          backgroundColor: WidgetStatePropertyAll(Colors.transparent),
        ),
      ),
      iconButtonSelectedData: const IconButtonData(
        iconSize: _kToolbarIcon,
        color: Colors.white,
        padding: padding,
        constraints: constraints,
        style: ButtonStyle(
          backgroundColor: WidgetStatePropertyAll(_kPrimary),
          foregroundColor: WidgetStatePropertyAll(Colors.white),
        ),
      ),
    );
  }

  QuillSimpleToolbarConfig _toolbarConfig() {
    final baseButtonOptions = QuillToolbarBaseButtonOptions(
      iconTheme: _toolbarIconTheme,
      // بازگرداندن فوکوس به ادیتور پس از فشردن دکمه
      afterButtonPressed: () => _focusNode.requestFocus(),
    );
    return QuillSimpleToolbarConfig(
      // ── نمایش دکمه‌ها (مطابق درخواست) ──
      showDividers: true,
      showFontFamily: false, // font-family در whitelist بک‌اند نیست
      showFontSize: true, // ← font-size inline style (مجاز)
      showBoldButton: true,
      showItalicButton: true,
      showUnderLineButton: true,
      showStrikeThrough: true,
      showInlineCode: false, // <pre> در whitelist نیست
      // رنگ/لینک/عنوان: دیالوگ‌های داخلی پکیج عربی‌اند → دکمهٔ سفارشی فارسی
      showColorButton: false,
      showBackgroundColorButton: false, // background-color در whitelist نیست
      showClearFormat: true,
      showAlignmentButtons: true, // ← text-align inline style (مجاز)
      showLeftAlignment: true,
      showCenterAlignment: true,
      showRightAlignment: true,
      showJustifyAlignment: true,
      showHeaderStyle: false, // با دکمهٔ سفارشی «سبک عنوان» جایگزین شد
      showListNumbers: true,
      showListBullets: true,
      showListCheck: false,
      showCodeBlock: false,
      showQuote: true,
      showIndent: false, // padding در whitelist style نیست
      showLink: false, // با دکمهٔ سفارشی «درج لینک» جایگزین شد
      showUndo: true,
      showRedo: true,
      showDirection: true, // RTL/LTR
      showSearchButton: false,
      showSubscript: false, // <sub> در whitelist نیست
      showSuperscript: false, // <sup> در whitelist نیست
      // همیشه یک ردیف افقی با اسکرول چپ/راست — نه چند ردیف عمودی.
      multiRowsDisplay: false,
      axis: Axis.horizontal,
      toolbarSectionSpacing: 4,
      // ── دکمه‌های embed (تصویر) — در حالت متن‌فقط خاموش ──
      embedButtons: widget.allowEmbeds
          ? FlutterQuillEmbeds.toolbarButtons(
              imageButtonOptions: QuillToolbarImageButtonOptions(
                tooltip: 'درج تصویر',
                imageButtonConfig: QuillToolbarImageConfig(
                  onRequestPickImage: _pickImageAndUpload,
                  onImageInsertCallback: _insertImageEmbed,
                ),
              ),
              // ویدیو با دکمه سفارشی زیر اضافه می‌شود (یوتیوب)
              videoButtonOptions: null,
            )
          : const [],
      // ── دکمه‌های سفارشی: رنگ + لینک + عنوان (+ جدول/ویدیو اگر embed مجاز) ──
      customButtons: [
        QuillToolbarCustomButtonOptions(
          icon: const Icon(
            Icons.format_color_text_outlined,
            size: _kToolbarIcon,
            color: _kToolbarInk,
          ),
          tooltip: 'رنگ متن',
          onPressed: widget.readOnly ? null : _applyTextColor,
        ),
        QuillToolbarCustomButtonOptions(
          icon: const Icon(
            Icons.link_outlined,
            size: _kToolbarIcon,
            color: _kToolbarInk,
          ),
          tooltip: 'درج لینک',
          onPressed: widget.readOnly ? null : _applyLink,
        ),
        QuillToolbarCustomButtonOptions(
          icon: const Icon(
            Icons.text_format_outlined,
            size: _kToolbarIcon,
            color: _kToolbarInk,
          ),
          tooltip: 'سبک عنوان',
          onPressed: widget.readOnly ? null : _applyHeaderStyle,
        ),
        if (widget.allowEmbeds)
          QuillToolbarCustomButtonOptions(
            icon: const Icon(
              Icons.table_chart_outlined,
              size: _kToolbarIcon,
              color: _kToolbarInk,
            ),
            tooltip: 'درج جدول',
            onPressed: widget.readOnly ? null : _insertTable,
          ),
        if (widget.allowEmbeds)
          QuillToolbarCustomButtonOptions(
            icon: const Icon(
              Icons.video_library_outlined,
              size: _kToolbarIcon,
              color: _kToolbarInk,
            ),
            tooltip: 'درج ویدیو',
            onPressed: widget.readOnly ? null : _insertVideo,
          ),
      ],
      buttonOptions: QuillSimpleToolbarButtonOptions(
        base: baseButtonOptions,
        undoHistory: QuillToolbarHistoryButtonOptions(tooltip: 'واگرد'),
        redoHistory: QuillToolbarHistoryButtonOptions(tooltip: 'ازنو'),
        bold: QuillToolbarToggleStyleButtonOptions(tooltip: 'بولد'),
        italic: QuillToolbarToggleStyleButtonOptions(tooltip: 'ایتالیک'),
        underLine: QuillToolbarToggleStyleButtonOptions(tooltip: 'زیرخط'),
        strikeThrough: QuillToolbarToggleStyleButtonOptions(
          tooltip: 'خط‌خورده',
        ),
        clearFormat: QuillToolbarClearFormatButtonOptions(
          tooltip: 'حذف قالب‌بندی',
        ),
        selectAlignmentButtons: QuillToolbarSelectAlignmentButtonOptions(
          tooltips: QuillSelectAlignmentValues(
            leftAlignment: 'چپ‌چین',
            centerAlignment: 'وسط‌چین',
            rightAlignment: 'راست‌چین',
            justifyAlignment: 'هم‌تراز',
          ),
        ),
        listNumbers: QuillToolbarToggleStyleButtonOptions(
          tooltip: 'لیست شماره‌دار',
        ),
        listBullets: QuillToolbarToggleStyleButtonOptions(
          tooltip: 'لیست نقطه‌ای',
        ),
        quote: QuillToolbarToggleStyleButtonOptions(tooltip: 'نقل قول'),
        direction: QuillToolbarToggleStyleButtonOptions(tooltip: 'راست به چپ'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = widget.errorText != null ? _kStar : _kBorder;

    // نوار ابزار
    final toolbar = widget.showToolbar
        ? Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: context.surfaceContainerLow,
              border: Border(
                top: BorderSide(color: borderColor),
                left: BorderSide(color: borderColor),
                right: BorderSide(color: borderColor),
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(8),
              ),
            ),
            // اسکرول افقی داخل خودِ QuillSimpleToolbar است؛
            // SingleChildScrollView بیرونی روی وب کلیک دکمه‌ها را می‌خورد.
            child: SizedBox(
              height: _kToolbarSlot + 8,
              width: double.infinity,
              child: QuillSimpleToolbar(
                controller: _controller,
                config: _toolbarConfig(),
              ),
            ),
          )
        : const SizedBox.shrink();

    // ناحیه ویرایش
    final editor = Container(
      height: widget.height,
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: borderColor),
          right: BorderSide(color: borderColor),
          bottom: BorderSide(color: borderColor),
          top: widget.showToolbar
              ? BorderSide.none
              : BorderSide(color: borderColor),
        ),
        borderRadius: widget.showToolbar
            ? const BorderRadius.vertical(bottom: Radius.circular(8))
            : BorderRadius.circular(8),
        color: context.cardBackground,
      ),
      child: ClipRRect(
        borderRadius: widget.showToolbar
            ? const BorderRadius.vertical(bottom: Radius.circular(8))
            : BorderRadius.circular(8),
        child: QuillEditor.basic(
          controller: _controller,
          focusNode: _focusNode,
          scrollController: _scrollController,
          config: QuillEditorConfig(
            placeholder: 'متن کامل خبر را اینجا وارد کنید...',
            padding: const EdgeInsets.all(16),
            scrollable: true,
            autoFocus: false,
            showCursor: !widget.readOnly,
            enableInteractiveSelection: true,
            customStyles: _buildCustomStyles(),
            embedBuilders: [
              // تصویر: بیلدر افزونه با onImageClicked فارسی — منوی پیش‌فرض
              // پکیج عربی است (روی ناور ریشه و خارج از شل باز می‌شود).
              QuillEditorImageEmbedBuilder(
                config: QuillEditorImageEmbedConfig(
                  onImageClicked: _onImageTapped,
                ),
              ),
              const BlogTableEmbedBuilder(),
              const BlogVideoEmbedBuilder(),
            ],
          ),
        ),
      ),
    );

    // لوکال fa فقط روی زیردرخت ادیتور: نوار ابزار انتخاب (برش/کپی/...)
    // و آیکن‌های فارسی می‌شوند؛ لوکال سراسری برنامه دست‌نخورده می‌ماند.
    return Localizations(
      locale: const Locale('fa'),
      delegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        FlutterQuillLocalizations.delegate,
      ],
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            toolbar,
            editor,
            if (widget.errorText != null) ...[
              const SizedBox(height: 6),
              Text(
                widget.errorText!,
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 11.5,
                  color: _kStar,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 🧱 قطعات مشترک دیالوگ‌های ادیتور (روی کیت دیالوگ پنل)
// ============================================================

/// مالک کنترلرهای بدنهٔ دیالوگ. آزادسازی در `dispose` انجام می‌شود چون بدنه
/// تا پایان انیمیشن خروجِ route هم rebuild می‌شود و کنترلرِ dispose‌شده
/// آن را می‌شکند.
class _DialogControllerScope extends StatefulWidget {
  const _DialogControllerScope({required this.owned, required this.builder});

  final List<ChangeNotifier> owned;
  final WidgetBuilder builder;

  @override
  State<_DialogControllerScope> createState() => _DialogControllerScopeState();
}

class _DialogControllerScopeState extends State<_DialogControllerScope> {
  @override
  void dispose() {
    for (final notifier in widget.owned) {
      notifier.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Builder(builder: widget.builder);
}

/// ردیف قابل‌کلیک برای انتخاب گزینه در دیالوگ‌های ادیتور
class _EditorOptionTile extends StatelessWidget {
  const _EditorOptionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DialogKit.cardRadius),
        side: BorderSide(color: palette.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(DialogKit.cardRadius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              KitLeadingIcon(icon: icon, size: 40, iconSize: 20, filled: false),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontFamily: _kFont,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: DialogKit.labelDark,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          fontFamily: _kFont,
                          fontSize: 12,
                          color: DialogKit.subtitle,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (subtitle == null)
                const Icon(
                  Icons.chevron_left_rounded,
                  size: 20,
                  color: DialogKit.muted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ردیف شمارنده (− تعداد +) برای اندازهٔ جدول — ارقام فارسی
class _NumberStepperRow extends StatelessWidget {
  const _NumberStepperRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: palette.onSurface,
          ),
        ),
        Row(
          children: [
            _StepperButton(
              icon: Icons.remove_rounded,
              enabled: value > min,
              onTap: () => onChanged(value - 1),
            ),
            SizedBox(
              width: 44,
              child: Text(
                DialogKit.fa(value),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: _kFont,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: DialogKit.labelDark,
                ),
              ),
            ),
            _StepperButton(
              icon: Icons.add_rounded,
              enabled: value < max,
              onTap: () => onChanged(value + 1),
            ),
          ],
        ),
      ],
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: enabled ? onTap : null,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: enabled ? DialogKit.cancelBg : paletteDisabled(context),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: DialogKit.cardBorder),
        ),
        child: Icon(
          icon,
          size: 18,
          color: enabled ? DialogKit.cancelText : DialogKit.muted,
        ),
      ),
    );
  }

  Color paletteDisabled(BuildContext context) =>
      context.palette.outlineVariant.withValues(alpha: 0.4);
}

// ============================================================
// 🧩 ویرایشگر جدول داخل ادیتور
// ============================================================

class _BlogTableWidget extends StatefulWidget {
  const _BlogTableWidget({
    required this.embed,
    required this.readOnly,
    required this.offset,
    required this.onChanged,
  });

  final BlogTableEmbed embed;
  final bool readOnly;
  final int offset;
  final ValueChanged<List<List<String>>> onChanged;

  @override
  State<_BlogTableWidget> createState() => _BlogTableWidgetState();
}

class _BlogTableWidgetState extends State<_BlogTableWidget> {
  late List<List<String>> _rows;
  late List<List<TextEditingController>> _controllers;

  @override
  void initState() {
    super.initState();
    _rows = List<List<String>>.from(
      widget.embed.rows.map((r) => List<String>.from(r)),
    );
    _controllers = _rows
        .map(
          (row) =>
              row.map((cell) => TextEditingController(text: cell)).toList(),
        )
        .toList();
  }

  @override
  void dispose() {
    for (final row in _controllers) {
      for (final c in row) {
        c.dispose();
      }
    }
    super.dispose();
  }

  void _commit() {
    widget.onChanged(
      _controllers.map((row) => row.map((c) => c.text).toList()).toList(),
    );
  }

  void _addRow() {
    setState(() {
      final newRow = List<TextEditingController>.generate(
        _controllers.first.length,
        (_) => TextEditingController(),
      );
      _controllers.add(newRow);
    });
    _commit();
  }

  void _addColumn() {
    setState(() {
      for (final row in _controllers) {
        row.add(TextEditingController());
      }
    });
    _commit();
  }

  void _removeTable() {
    _commit();
    // حذف کامل embed توسط کنترلر از طریق جایگزینی با متن خالی
    widget.onChanged(const [
      [''],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: context.cardBackground,
          border: Border.all(color: _kBorder),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── هدر جدول با دکمه‌های مدیریت ──
            Row(
              children: [
                Icon(Icons.table_chart_outlined, size: 16, color: _kPrimary),
                const SizedBox(width: 6),
                Text(
                  'جدول ${_controllers.length}×${_controllers.first.length}',
                  style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: context.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                if (!widget.readOnly) ...[
                  _TableIconButton(
                    icon: Icons.add_box_outlined,
                    tooltip: 'افزودن سطر',
                    onTap: _addRow,
                  ),
                  const SizedBox(width: 4),
                  _TableIconButton(
                    icon: Icons.view_column_outlined,
                    tooltip: 'افزودن ستون',
                    onTap: _addColumn,
                  ),
                  const SizedBox(width: 4),
                  _TableIconButton(
                    icon: Icons.delete_outline_rounded,
                    tooltip: 'حذف جدول',
                    onTap: _removeTable,
                    destructive: true,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            // ── سلول‌ها ──
            Table(
              border: TableBorder.all(
                color: _kBorder,
                width: 1,
                borderRadius: BorderRadius.circular(6),
              ),
              defaultColumnWidth: const IntrinsicColumnWidth(),
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                for (int r = 0; r < _controllers.length; r++)
                  TableRow(
                    decoration: r == 0
                        ? BoxDecoration(color: context.surfaceContainerLow)
                        : null,
                    children: [
                      for (int c = 0; c < _controllers[r].length; c++)
                        TableCell(
                          child: widget.readOnly
                              ? Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  child: Text(
                                    _controllers[r][c].text,
                                    textDirection: TextDirection.rtl,
                                    style: TextStyle(
                                      fontFamily: _kFont,
                                      fontSize: 13,
                                      fontWeight: r == 0
                                          ? FontWeight.w700
                                          : null,
                                      color: _kInk,
                                    ),
                                  ),
                                )
                              : Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 2,
                                  ),
                                  child: TextField(
                                    controller: _controllers[r][c],
                                    textDirection: TextDirection.rtl,
                                    style: TextStyle(
                                      fontFamily: _kFont,
                                      fontSize: 13,
                                      color: _kInk,
                                    ),
                                    decoration: const InputDecoration(
                                      isDense: true,
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 8,
                                      ),
                                      border: InputBorder.none,
                                    ),
                                    onChanged: (_) => _commit(),
                                  ),
                                ),
                        ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TableIconButton extends StatelessWidget {
  const _TableIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(icon, size: 16, color: destructive ? _kStar : _kPrimary),
        ),
      ),
    );
  }
}

// ============================================================
// 🔧 انواع کمکی
// ============================================================

enum _ImageSource { gallery, url }
