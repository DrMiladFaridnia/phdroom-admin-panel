// lib/app/core/theme/_typography.dart
//
// «قانونِ واحدِ تایپوگرافی» — مقیاسِ بسته و ثابت.
// هیچ صفحه‌ای نباید اندازه/وزن/ارتفاعِ خطِ مستقلِ خودش را بسازد؛
// همه از نقش‌هایِ این فایل (`context.ts.*`) استفاده می‌کنند.
//
// مقیاس سرتیتر/زیرتیتر از دیالوگ مرجعِ ادمین استخراج شده:
//   • simple_story_settings_dialog.dart  (سرتیتر ۱۷/w800، زیرتیتر ۱۳/w500)
// => نردبانِ نهایی: {11, 12, 13, 14, 15, 17, 18, 20, 24, 25, 28}
//
// اصولِ حاکم:
//   • فونت: Vazirmatn
//   • letterSpacing: صفر (رفعِ باگِ پیش‌فرضِ Latinِ Material رویِ فارسی)
//   • ارتفاعِ خطِ ثابت برای هر نقش
//   • رنگ‌ها از سیستمِ متمرکزِ `context.*` می‌آیند (این فایل رنگِ تازه نمی‌سازد)

// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/design_system/app_tokens.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/_color_palette.dart';

/// اتم‌هایِ خامِ مقیاس (سایز/وزن/ارتفاع). مصرف‌کنندهٔ مستقیم نقش‌هاست، نه این‌ها.
///
/// ⚠️ منبعِ واحدِ «اندازه» کلاسِ `AppTypography` در سیستمِ طراحی
/// (`core/design_system/app_tokens.dart`) است؛ اینجا فقط نامِ نقش‌محور و
/// ارتفاع/فونت را اضافه می‌کند تا همیشه یک جدولِ سایز داشته باشیم.
abstract final class AppTypeScale {
  static const String family = 'Vazirmatn';

  // ---------- Sizes (از سیستمِ طراحی، منبعِ واحد) ----------
  static const double micro = AppTypography.caption; // ۱۱
  static const double caption = AppTypography.bodySmall; // ۱۲
  static const double body = AppTypography.subtitle; // ۱۳
  static const double cardTitle = AppTypography.body; // ۱۴
  static const double price = AppTypography.price; // ۱۵
  static const double sectionHeader = AppTypography.titleCard; // ۱۶
  static const double stat = AppTypography.titleSmall; // ۱۸
  static const double pageTitle = AppTypography.title; // ۲۰
  static const double hero = AppTypography.titleLarge; // ۲۴
  static const double display = AppTypography.display; // ۲۸

  // ---------- Line heights ----------
  static const double leadingTight = 1.3;
  static const double leadingSnug = 1.35;
  static const double leadingNormal = 1.5;
}

/// یک «حالتِ متنِ» کامل: سبک + تراز + برش. همهٔ رنگ‌ها از `context` حل می‌شوند،
/// پس حالت‌ها (`.selected/.muted/.disabled`) می‌توانند رنگِ درست بدهند.
@immutable
class TextSpec {
  const TextSpec._(
    this._c,
    this._style,
    this._maxLines,
    this._overflow,
    this._align,
  );

  final BuildContext _c;
  final TextStyle _style;
  final int? _maxLines;
  final TextOverflow? _overflow;
  final TextAlign? _align;

  /// سبکِ نهایی (برای ویجت‌هایی که فقط `TextStyle` می‌خواهند: ListTile، RichText و…)
  TextStyle get style => _style;
  Color get color => _style.color ?? _c.onSurface;
  double get size => _style.fontSize ?? AppTypeScale.body;

  TextSpec _with({
    TextStyle? style,
    int? maxLines,
    TextOverflow? overflow,
    TextAlign? align,
  }) => TextSpec._(
    _c,
    style ?? _style,
    maxLines ?? _maxLines,
    overflow ?? _overflow,
    align ?? _align,
  );

  // ---------- State modifiers (محورِ رنگ/حالت) ----------
  TextSpec get muted => _with(
    style: _style.copyWith(color: _c.onSurfaceVariant),
  );

  TextSpec get selected => _with(style: _style.copyWith(color: _c.onPrimary));

  TextSpec get disabled => _with(
    style: _style.copyWith(
      color: (_style.color ?? _c.onSurface).withValues(alpha: 0.38),
    ),
  );

  TextSpec get strike => _with(
    style: _style.copyWith(decoration: TextDecoration.lineThrough),
  );

  // ---------- Layout modifiers (محورِ تراز/برش) ----------
  TextSpec get center => _with(align: TextAlign.center);
  TextSpec get start => _with(align: TextAlign.start);
  TextSpec get end => _with(align: TextAlign.end);

  TextSpec clamp(int lines) =>
      _with(maxLines: lines, overflow: TextOverflow.ellipsis);

  // ---------- Rendering ----------
  /// ساختِ مستقیمِ `Text` از رویِ spec (تصمیمِ تراز/برش داخلِ قانون است).
  Widget call(
    String data, {
    TextStyle? merge,
    TextDirection? textDirection,
    Key? key,
  }) => Text(
    data,
    key: key,
    style: merge == null ? _style : _style.merge(merge),
    maxLines: _maxLines,
    overflow: _overflow,
    textAlign: _align,
    textDirection: textDirection,
  );

  /// RichTextِ استاندارد: ترکیبِ متن + آیکون/سپن در یک خط، ترازِ baseline.
  Widget rich(List<InlineSpan> spans, {Key? key}) => Text.rich(
    TextSpan(children: spans, style: _style),
    key: key,
    maxLines: _maxLines,
    overflow: _overflow,
    textAlign: _align,
  );

  InlineSpan textSpan(String data) => TextSpan(text: data, style: _style);

  /// آیکونِ هم‌قدِ ارتفاعِ حرفِ بزرگ (cap-height) و هم‌رنگِ متن.
  InlineSpan iconSpan(IconData icon, {Color? color, double? gap}) =>
      WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.ideographic,
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            end: 0,
            start: gap ?? (size * 0.28),
          ),
          child: Icon(
            icon,
            size: size * 1.05,
            color: color ?? _style.color ?? _c.onSurface,
          ),
        ),
      );
}

/// نقش‌هایِ بسته. دسترس از `context.ts`.
class TypeTokens {
  const TypeTokens(this._c);

  final BuildContext _c;

  TextStyle _t(
    double size,
    FontWeight weight,
    double height,
    Color color, {
    TextDecoration decoration = TextDecoration.none,
  }) => TextStyle(
    fontFamily: AppTypeScale.family,
    fontSize: size,
    fontWeight: weight,
    height: height,
    letterSpacing: 0,
    color: color,
    decoration: decoration,
  );

  // ---------- Headings ----------
  TextSpec get pageTitle => TextSpec._(
    _c,
    _t(AppTypeScale.pageTitle, FontWeight.w800, AppTypeScale.leadingSnug,
        _c.onSurface),
    null,
    null,
    null,
  );

  TextSpec get sectionHeader => TextSpec._(
    _c,
    _t(AppTypeScale.sectionHeader, FontWeight.w800, AppTypeScale.leadingSnug,
        _c.onSurface),
    null,
    null,
    null,
  );

  TextSpec get stat => TextSpec._(
    _c,
    _t(AppTypeScale.stat, FontWeight.w700, AppTypeScale.leadingTight,
        _c.onSurface),
    null,
    null,
    null,
  );

  // ---------- Titles / body ----------
  TextSpec get cardTitle => TextSpec._(
    _c,
    _t(AppTypeScale.cardTitle, FontWeight.w600, AppTypeScale.leadingSnug,
        _c.onSurface),
    null,
    null,
    null,
  );

  TextSpec get body => TextSpec._(
    _c,
    _t(AppTypeScale.body, FontWeight.w400, AppTypeScale.leadingNormal,
        _c.onSurface),
    null,
    null,
    null,
  );

  TextSpec get bodyMuted => TextSpec._(
    _c,
    _t(AppTypeScale.body, FontWeight.w500, AppTypeScale.leadingNormal,
        _c.onSurfaceVariant),
    null,
    null,
    null,
  );

  TextSpec get caption => TextSpec._(
    _c,
    _t(AppTypeScale.caption, FontWeight.w500, 1.4, _c.onSurfaceVariant),
    null,
    null,
    null,
  );

  // ---------- Labels / chips / badges ----------
  TextSpec get label => TextSpec._(
    _c,
    _t(AppTypeScale.caption, FontWeight.w600, AppTypeScale.leadingSnug,
        _c.onSurface),
    null,
    null,
    null,
  );

  TextSpec get micro => TextSpec._(
    _c,
    _t(AppTypeScale.micro, FontWeight.w500, AppTypeScale.leadingSnug,
        _c.onSurfaceVariant),
    null,
    null,
    null,
  );

  // ---------- Money / action ----------
  TextSpec get price => TextSpec._(
    _c,
    _t(AppTypeScale.price, FontWeight.w700, AppTypeScale.leadingSnug,
        _c.primary),
    null,
    null,
    null,
  );

  TextSpec get priceOld => TextSpec._(
    _c,
    _t(
      AppTypeScale.caption,
      FontWeight.w400,
      AppTypeScale.leadingSnug,
      _c.onSurfaceVariant,
      decoration: TextDecoration.lineThrough,
    ),
    null,
    null,
    null,
  );

  TextSpec get link => TextSpec._(
    _c,
    _t(AppTypeScale.caption, FontWeight.w600, AppTypeScale.leadingSnug,
        _c.primary),
    null,
    null,
    null,
  );

  TextSpec get button => TextSpec._(
    _c,
    _t(AppTypeScale.cardTitle, FontWeight.w600, AppTypeScale.leadingSnug,
        _c.onPrimary),
    null,
    null,
    null,
  );
}

/// ویجتِ آمادهٔ الگویِ «آیکون + متن» در یک خط (مثلِ ⭐rating، 📅تاریخ، قیمت).
class InlineIconText extends StatelessWidget {
  const InlineIconText({
    required this.spec,
    this.icon,
    this.leadingText,
    this.trailingText,
    this.iconColor,
    this.gap,
    super.key,
  });

  final TextSpec spec;
  final IconData? icon;
  final String? leadingText;
  final String? trailingText;
  final Color? iconColor;
  final double? gap;

  @override
  Widget build(BuildContext context) {
    final spans = <InlineSpan>[
      if (leadingText != null) spec.textSpan(leadingText!),
      if (icon != null)
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.ideographic,
          child: Padding(
            padding: EdgeInsetsDirectional.only(
              start: (leadingText != null ? (gap ?? spec.size * 0.28) : 0),
              end: (trailingText != null ? (gap ?? spec.size * 0.28) : 0),
            ),
            child: Icon(
              icon,
              size: spec.size * 1.05,
              color: iconColor ?? spec.color,
            ),
          ),
        ),
      if (trailingText != null) spec.textSpan(trailingText!),
    ];
    return spec.rich(spans);
  }
}

/// توکن‌هایِ سایهٔ مشترک (به‌جایِ کپی‌هایِ خصوصیِ هر home).
extension AppShadows on BuildContext {
  List<BoxShadow> get softShadow => [
    BoxShadow(
      color: cardShadowColor,
      blurRadius: 22,
      offset: const Offset(0, 8),
    ),
  ];

  List<BoxShadow> get lightShadow => [
    BoxShadow(
      color: cardShadowColor,
      blurRadius: 14,
      offset: const Offset(0, 5),
    ),
  ];

  List<BoxShadow> get brandShadow => [
    BoxShadow(
      color: primary.withValues(alpha: 0.25),
      blurRadius: 14,
      offset: const Offset(0, 6),
    ),
  ];
}

/// نقطهٔ ورودِ اصلی: `context.ts.<role>`.
extension AppText on BuildContext {
  TypeTokens get ts => TypeTokens(this);
}
