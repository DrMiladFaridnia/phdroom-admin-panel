// lib/app/pages/customer/mobile_seasonal_kit.dart
//
// کیت مشترک صفحات فصلی موبایل (کمپین‌ها / رسید خرید / گردونه شانس / تخفیف‌ها)
// ------------------------------------------------------------------
// همه‌ی این صفحات از یک Design System واحد پیروی می‌کنند؛ هر جزء مشترک
// (پالت، تایپوگرافی، بج، ردیف فیچر، دکمه، عنوان بخش، کارت، جداکننده‌ی نقطه‌چین
//  و نقاشان تزئینی) فقط همین‌جا تعریف می‌شود و صفحات فقط از آن مصرف می‌کنند.
//
// نکات:
//  • RTL کامل — فونت Vazirmatn — بوم مرجع 430px با پدینگ افقی 16 (MobilePageScaffold
//    هدر تم + فاصله ۱۶px چپ/راست + فوتر را خودش supplying می‌کند).
//  • رنگ‌های ساختاری از توکن‌های تم (`context.*`) گرفته می‌شوند تا صفحه با تم
//    پویای پروژه سازگار بماند؛ رنگ‌های تزئینی اسپک (کرم پاییزی/بنفش/پستلی)
//    ثابت‌اند چون هویت بصری خودِ اسپات‌های فصلی‌اند.

// 🎨 Flutter imports:
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

// ============================================================
// 🎨 پالت مشترک صفحات فصلی
// ============================================================

abstract final class SeasonalPalette {
  // ---------- خنثی (fallback — در صفحات از context.* خوانده می‌شود) ----------
  static const Color canvas = Color(0xFFFCFDFC);
  static const Color navy = Color(0xFF12182C);
  static const Color inkBody = Color(0xFF28384A);
  static const Color secondary = Color(0xFF687289);
  static const Color secondaryWarm = Color(0xFF596170);
  static const Color secondaryCool = Color(0xFF58616B);
  static const Color muted = Color(0xFF929AAA);
  static const Color border = Color(0xFFE7EBEE);
  static const Color borderRow = Color(0xFFE6E9ED);
  static const Color track = Color(0xFFE8EBEF);

  // ---------- پاییزی / کرم ----------
  static const Color creamTop = Color(0xFFFFF7EB);
  static const Color creamBottom = Color(0xFFFFF1DA);
  static const Color creamBorder = Color(0xFFF4DFC3);
  static const Color autumnBadgeBg = Color(0xFFFFF1DF);
  static const Color autumnBadgeInk = Color(0xFF9B4D14);
  static const Color autumnScript = Color(0xFF9E4B1C);
  static const Color leafOrange = Color(0xFFE8722A);
  static const Color leafYellow = Color(0xFFF2B227);
  static const Color leafRed = Color(0xFFD9503F);
  static const Color goldRing = Color(0xFFE9B84C);
  static const Color gold = Color(0xFFF0B429);
  static const Color goldDeep = Color(0xFFC98A12);
  static const Color goldInk = Color(0xFF8A5A14);

  // ---------- بنفش (اشتراک) ----------
  static const Color purpleBg = Color(0xFFFBFAFF);
  static const Color purpleBorder = Color(0xFFE9E1FD);
  static const Color purpleInk = Color(0xFF7A4DE0);
  static const Color purpleTicketBg = Color(0xFFF2EBFF);
  static const Color purpleSoft = Color(0xFFEFE5FF);
  static const Color purpleDeep = Color(0xFF7C3AED);

  // ---------- قرمز/صورتی ----------
  static const Color pinkBg = Color(0xFFFFF8F8);
  static const Color pinkBorder = Color(0xFFF9DEDE);
  static const Color pinkInk = Color(0xFFE5484D);
  static const Color pinkHeart = Color(0xFFF472A6);
  static const Color roseCardBg = Color(0xFFFFF0F4);

  // ---------- سگمنت‌های گردونه ----------
  static const Color wheelGreenBg = Color(0xFFDDF7EB);
  static const Color wheelBlueBg = Color(0xFFEAF4FF);
  static const Color wheelBlue = Color(0xFF2E7CF6);
  static const Color wheelPeachBg = Color(0xFFFFE9DF);
  static const Color wheelGrayBg = Color(0xFFEEF0F2);
  static const Color wheelGrayInk = Color(0xFF8A93A3);
  static const Color wheelGoldBg = Color(0xFFFFF4D7);

  // ---------- متن‌های تزئینی روی ایلوستریشن ----------
  static const Color scriptGreen = Color(0xFF26755B);
  static const Color infoInk = Color(0xFF4E635D);
  static const Color infoInk2 = Color(0xFF596762);
}

// ============================================================
// 🎨 رنگ‌های برندی که از تم داینامیک پروژه خوانده می‌شوند
// (سبزهای اسپک → context.primary* تا با تغییر تم، صفحه هم عوض شود)
// ============================================================

abstract final class SeasonalBrand {
  /// رنگ اصلی تم — دکمه‌ها، آیکون‌ها، لینک‌ها.
  static Color primary(BuildContext c) => c.primary;

  /// سبز برند تیره — عنوان/متن‌های رنگی روی زمینه روشن.
  static Color deep(BuildContext c) => c.primary700;

  /// تیره‌تر (برای متن روی تینت‌ها).
  static Color deepest(BuildContext c) => c.primary800;

  /// تینت بسیار روشن برند — پس‌زمینه کارت/بج‌ها (مثل #EAF9F3 در تم سبز).
  static Color tint(BuildContext c, [double alpha = 0.10]) => Color.alphaBlend(
    c.primary.withValues(alpha: alpha),
    c.cardBackground,
  );

  /// کادر/جداساز برند (مثل #D9F0E6).
  static Color line(BuildContext c, [double alpha = 0.24]) => Color.alphaBlend(
    c.primary.withValues(alpha: alpha),
    c.cardBackground,
  );

  /// سایه‌ی هاله‌دار برند.
  static Color glow(BuildContext c, [double alpha = 0.16]) =>
      c.primary.withValues(alpha: alpha);
}

// ============================================================
// ✍️ تایپوگرافی مشترک (Vazirmatn)
// ============================================================

/// سبک متن پایه‌ی همه‌ی صفحات فصلی — fontFamily ثابت، ارتفاع خط ملایم.
TextStyle seasonalText(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = SeasonalPalette.navy,
  double height = 1.45,
  FontStyle? fontStyle,
}) => TextStyle(
  fontFamily: AppTypeScale.family,
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: height,
  letterSpacing: 0,
  fontStyle: fontStyle,
);

/// متن اعداد/کدهای لاتین (ORD-...، WELCOME20) — همیشه LTR و خوانا.
class LtrCode extends StatelessWidget {
  const LtrCode(this.data, {required this.style, super.key, this.dir = true});

  final String data;
  final TextStyle style;

  /// true → داخل Directionality صریح LTR (برای کدها و شناسه‌ها)
  final bool dir;

  @override
  Widget build(BuildContext context) {
    final text = Text(data, style: style, textDirection: TextDirection.ltr);
    if (!dir) return text;
    return Directionality(textDirection: TextDirection.ltr, child: text);
  }
}

// ============================================================
// 📦 بج (Badge/Chip)
// ============================================================

class SeasonalBadge extends StatelessWidget {
  const SeasonalBadge({
    required this.label,
    required this.background,
    required this.foreground,
    this.icon,
    this.iconColor,
    this.fontSize = 12,
    super.key,
  });

  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;
  final Color? iconColor;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: fontSize + 2, color: iconColor ?? foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: seasonalText(fontSize, weight: FontWeight.w700, color: foreground, height: 1.2),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ✔️ ردیف فیچر (آیکون + متن)
// ============================================================

class SeasonalFeatureRow extends StatelessWidget {
  const SeasonalFeatureRow({
    required this.icon,
    required this.text,
    this.iconColor,
    this.textColor = SeasonalPalette.secondary,
    this.fontSize = 12.5,
    this.iconSize = 16,
    super.key,
  });

  final IconData icon;
  final String text;
  final Color? iconColor;
  final Color textColor;
  final double fontSize;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: iconSize, color: iconColor ?? SeasonalBrand.primary(context)),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: seasonalText(fontSize, weight: FontWeight.w500, color: textColor, height: 1.3),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// 🔘 دکمه‌ها
// ============================================================

/// دکمه پرِ برند (سبز) با فلش چپ — CTA صفحات فصلی.
class SeasonalPrimaryButton extends StatelessWidget {
  const SeasonalPrimaryButton({
    required this.label,
    this.onTap,
    this.background,
    this.foreground,
    this.height = 48,
    this.width,
    this.icon,
    super.key,
  });

  final String label;
  final VoidCallback? onTap;
  final double height;
  final double? width;
  final Color? background;
  final Color? foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final bg = background ?? SeasonalBrand.primary(context);
    final fg = foreground ?? Theme.of(context).colorScheme.onPrimary;
    return SizedBox(
      height: height,
      width: width,
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: seasonalText(14.5, weight: FontWeight.w700, color: fg, height: 1.2),
              ),
            ),
            const SizedBox(width: 5),
            Icon(icon ?? IconsaxPlusLinear.arrow_left_1, size: 16, color: fg),
          ],
        ),
      ),
    );
  }
}

/// دکمه نرم (تینت برند + فلش) — «دریافت هدیه»، «خرید اشتراک»، …
/// پیش‌فرض از تم داینامیک خوانده می‌شود.
class SeasonalSoftButton extends StatelessWidget {
  const SeasonalSoftButton({
    required this.label,
    this.background,
    this.foreground,
    this.onTap,
    this.height = 38,
    this.icon,
    super.key,
  });

  final String label;
  final Color? background;
  final Color? foreground;
  final VoidCallback? onTap;
  final double height;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final bg = background ?? SeasonalBrand.tint(context, 0.10);
    final fg = foreground ?? SeasonalBrand.deep(context);
    return SizedBox(
      height: height,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          backgroundColor: bg,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: seasonalText(13, weight: FontWeight.w700, color: fg, height: 1.2),
              ),
            ),
            const SizedBox(width: 4),
            Icon(icon ?? IconsaxPlusLinear.arrow_left_1, size: 14, color: fg),
          ],
        ),
      ),
    );
  }
}

/// دکمه دورخط‌دار (Outline نرم) — اشتراک‌گذاری / بازگشت.
class SeasonalOutlineButton extends StatelessWidget {
  const SeasonalOutlineButton({
    required this.label,
    required this.foreground,
    this.background,
    this.borderColor,
    this.onTap,
    this.height = 48,
    this.icon,
    super.key,
  });

  final String label;
  final Color foreground;
  final Color? background;
  final Color? borderColor;
  final VoidCallback? onTap;
  final double height;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final bg = background ?? SeasonalBrand.tint(context, 0.06);
    final border = borderColor ?? SeasonalBrand.line(context, 0.28);
    return SizedBox(
      height: height,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: foreground,
          side: BorderSide(color: border),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: foreground),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: seasonalText(12.5, weight: FontWeight.w700, color: foreground, height: 1.2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 🧭 هدر بخش (آیکون + عنوان + لینک «مشاهده همه»)
// ============================================================

class SeasonalSectionRow extends StatelessWidget {
  const SeasonalSectionRow({
    required this.title,
    required this.icon,
    this.titleSize = 21,
    this.linkLabel,
    this.onLinkTap,
    this.iconColor,
    this.linkColor,
    super.key,
  });

  final String title;
  final IconData icon;
  final double titleSize;
  final String? linkLabel;
  final VoidCallback? onLinkTap;
  final Color? iconColor;
  final Color? linkColor;

  @override
  Widget build(BuildContext context) {
    final brand = SeasonalBrand.primary(context);
    final link = linkColor ?? brand;
    return Row(
      children: [
        Icon(icon, size: titleSize + 1, color: iconColor ?? brand),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: seasonalText(titleSize, weight: FontWeight.w800, color: SeasonalPalette.navy, height: 1.25),
          ),
        ),
        if (linkLabel != null)
          InkWell(
            onTap: onLinkTap,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    linkLabel!,
                    style: seasonalText(13.5, weight: FontWeight.w600, color: link, height: 1.2),
                  ),
                  const SizedBox(width: 2),
                  Icon(IconsaxPlusLinear.arrow_left_1, size: 13, color: link),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// ============================================================
// 🃏 کارت مشترک
// ============================================================

class SeasonalCard extends StatelessWidget {
  const SeasonalCard({
    required this.child,
    this.background,
    this.borderColor,
    this.radius = 16,
    this.padding,
    this.minHeight,
    this.onTap,
    this.shadow = true,
    super.key,
  });

  final Widget child;
  final Color? background;
  final Color? borderColor;
  final double radius;
  final EdgeInsets? padding;
  final double? minHeight;
  final VoidCallback? onTap;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: minHeight == null ? null : BoxConstraints(minHeight: minHeight!),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: background ?? context.cardBackground,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? context.outlineVariant),
        boxShadow: shadow ? context.lightShadow : null,
      ),
      child: onTap == null
          ? Padding(padding: padding ?? EdgeInsets.zero, child: child)
          : InkWell(
              onTap: onTap,
              child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
            ),
    );
  }
}

// ============================================================
// 📏 نوار پیشرفت مشترک
// ============================================================

class SeasonalProgressBar extends StatelessWidget {
  const SeasonalProgressBar({
    required this.value,
    this.height = 8,
    this.track,
    this.fillColors,
    super.key,
  });

  final double value;
  final double height;
  final Color? track;
  final List<Color>? fillColors;

  @override
  Widget build(BuildContext context) {
    final t = track ?? SeasonalBrand.line(context, 0.16);
    final fill = fillColors ??
        [SeasonalBrand.deepest(context), SeasonalBrand.primary(context)];
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        return SizedBox(
          height: height,
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: t,
                  borderRadius: BorderRadius.circular(height),
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                width: w * value.clamp(0.0, 1.0).toDouble(),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: fill),
                  borderRadius: BorderRadius.circular(height),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================
// ─┄─ جداکننده‌ی خط‌چین عمودی (برش بلیت/کوپن)
// ============================================================

class DashedVerticalDivider extends StatelessWidget {
  const DashedVerticalDivider({
    this.height = 92,
    this.color,
    super.key,
  });

  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 2,
      height: height,
      child: CustomPaint(painter: _DashedLinePainter(color ?? SeasonalBrand.line(context))),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    const dash = 5.0;
    const gap = 4.0;
    double y = 0;
    while (y < size.height) {
      canvas.drawLine(Offset(size.width / 2, y), Offset(size.width / 2, math.min(y + dash, size.height)), paint);
      y += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter old) => old.color != color;
}

/// ناحیه‌ی بلیت/تیکت کوپن — شکل واقعی بلیط از همه طرف:
/// چهارگوشه‌ی گرد + بریدگی‌های نیم‌دایره از بالا و پایین؛
/// با فاصله از لبه‌های کارت (margin در صفحه) شناور می‌ماند.
class TicketShape extends StatelessWidget {
  const TicketShape({
    required this.fill,
    required this.child,
    this.radius = 14,
    this.notchRadius = 8,
    super.key,
  });

  final Color fill;
  final Widget child;
  final double radius;
  final double notchRadius;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _TicketShapePainter(
        fill: fill,
        radius: radius,
        notchRadius: notchRadius,
      ),
      child: child,
    );
  }
}

class _TicketShapePainter extends CustomPainter {
  const _TicketShapePainter({
    required this.fill,
    required this.radius,
    required this.notchRadius,
  });

  final Color fill;
  final double radius;
  final double notchRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final base = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );

    // بریدگی‌های وسط لبه بالا و پایین — شکل بلیت
    final notches = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(size.width / 2, 0),
          radius: notchRadius,
        ),
      )
      ..addOval(
        Rect.fromCircle(
          center: Offset(size.width / 2, size.height),
          radius: notchRadius,
        ),
      );
    final ticket = Path.combine(PathOperation.difference, base, notches);

    canvas.drawPath(ticket, Paint()..color = fill);
  }

  @override
  bool shouldRepaint(covariant _TicketShapePainter old) =>
      old.fill != fill;
}

// ============================================================
// 🎨 نقاشان تزئینی مشترک
// ============================================================

/// برگ پاییزی — شکل بادی‌اف‌گونه با رگبرگ مرکزی.
class LeafPainter extends CustomPainter {
  const LeafPainter({required this.color, this.rotation = 0});

  final Color color;
  final double rotation;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(rotation);
    canvas.translate(-size.width / 2, -size.height / 2);

    final w = size.width;
    final h = size.height;
    final body = Paint()..color = color;
    final path = Path()
      ..moveTo(w * 0.5, h * 0.05)
      ..cubicTo(w * 0.98, h * 0.30, w * 0.85, h * 0.78, w * 0.5, h * 0.95)
      ..cubicTo(w * 0.15, h * 0.78, w * 0.02, h * 0.30, w * 0.5, h * 0.05)
      ..close();
    canvas.drawPath(path, body);

    final vein = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..strokeWidth = math.max(1, w * 0.05)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.5, h * 0.16), Offset(w * 0.5, h * 0.86), vein);
  }

  @override
  bool shouldRepaint(covariant LeafPainter old) => old.color != color || old.rotation != rotation;
}

/// جعبه‌ی هدیه سه‌بعدی نرم — بدنه + در + روبان عمودی + پاپیون.
class GiftBoxPainter extends CustomPainter {
  const GiftBoxPainter({
    required this.boxColor,
    required this.ribbonColor,
    this.lidShade = 0.12,
  });

  final Color boxColor;
  final Color ribbonColor;
  final double lidShade;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final by = h * 0.92;

    // سایه
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, by), width: w * 0.72, height: h * 0.055),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    final boxW = w * 0.50;
    final boxH = h * 0.40;

    // بدنه
    final bodyRect = Rect.fromLTWH(cx - boxW / 2, by - boxH, boxW, boxH);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bodyRect, const Radius.circular(8)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [boxColor, Color.lerp(boxColor, Colors.black, 0.18)!],
        ).createShader(bodyRect),
    );

    // در
    final lidRect = Rect.fromLTWH(cx - boxW * 0.57, by - boxH - h * 0.10, boxW * 1.14, h * 0.10);
    canvas.drawRRect(
      RRect.fromRectAndRadius(lidRect, const Radius.circular(6)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(boxColor, Colors.white, 0.30)!, Color.lerp(boxColor, Colors.black, lidShade)!],
        ).createShader(lidRect),
    );

    // روبان عمودی
    final ribbonW = w * 0.10;
    canvas.drawRect(
      Rect.fromLTWH(cx - ribbonW / 2, lidRect.top, ribbonW, boxH + h * 0.10),
      Paint()..color = ribbonColor,
    );

    // پاپیون
    canvas.save();
    canvas.translate(cx, lidRect.top - h * 0.005);
    final bow = Paint()..color = ribbonColor;
    final loopL = Path()
      ..moveTo(0, 0)
      ..cubicTo(-w * 0.17, -h * 0.16, -w * 0.22, h * 0.02, 0, h * 0.03)
      ..close();
    final loopR = Path()
      ..moveTo(0, 0)
      ..cubicTo(w * 0.17, -h * 0.16, w * 0.22, h * 0.02, 0, h * 0.03)
      ..close();
    canvas.drawPath(loopL, bow);
    canvas.drawPath(loopR, bow);
    canvas.drawCircle(Offset.zero, w * 0.045, Paint()..color = Color.lerp(ribbonColor, Colors.black, 0.18)!);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant GiftBoxPainter old) =>
      old.boxColor != boxColor || old.ribbonColor != ribbonColor;
}

/// کانفتی — نقاط/مربع‌های رنگی پراکنده (سید ثابت).
class ConfettiPainter extends CustomPainter {
  const ConfettiPainter({this.count = 16, this.seed = 7, this.colors = const [SeasonalPalette.gold, SeasonalPalette.leafOrange, SeasonalPalette.pinkHeart]});

  final int count;
  final int seed;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(seed);
    for (var i = 0; i < count; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      final r = 1.6 + rnd.nextDouble() * 2.4;
      final c = colors[i % colors.length];
      final paint = Paint()..color = c.withValues(alpha: 0.55 + rnd.nextDouble() * 0.45);
      if (i.isEven) {
        canvas.drawCircle(Offset(x, y), r, paint);
      } else {
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(rnd.nextDouble() * math.pi);
        canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: r * 2.6, height: r * 1.4), paint);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant ConfettiPainter old) => old.seed != seed || old.count != count;
}

/// گردونه‌ی کوچک تزئینی (بنر hero کمپین) — حلقه طلایی + سگمنت سبز/کرم.
class MiniWheelPainter extends CustomPainter {
  const MiniWheelPainter({required this.segments, required this.fillA, required this.fillB, required this.rim});

  final int segments;
  final Color fillA;
  final Color fillB;
  final Color rim;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;

    // بدنه‌ی سگمنتی
    final step = 2 * math.pi / segments;
    final start = -math.pi / 2 - math.pi / segments;
    for (var i = 0; i < segments; i++) {
      final paint = Paint()..color = i.isEven ? fillA : fillB;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: radius * 0.86),
        start + i * step,
        step,
        true,
        paint,
      );
    }

    // جداکننده‌ها
    final sep = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..strokeWidth = radius * 0.05;
    for (var i = 0; i < segments; i++) {
      final a = start + i * step;
      canvas.drawLine(
        c,
        c + Offset(math.cos(a), math.sin(a)) * radius * 0.86,
        sep,
      );
    }

    // حلقه طلایی
    canvas.drawCircle(
      c,
      radius * 0.94,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.12
        ..shader = SweepGradient(
          colors: [rim, Color.lerp(rim, Colors.white, 0.55)!, rim],
        ).createShader(Rect.fromCircle(center: c, radius: radius * 0.94)),
    );

    // هاب مرکزی + پینتر
    canvas.drawCircle(c, radius * 0.16, Paint()..color = Colors.white);
    canvas.drawCircle(c, radius * 0.09, Paint()..color = rim);
    final pointer = Path()
      ..moveTo(c.dx, c.dy - radius * 1.22)
      ..lineTo(c.dx - radius * 0.14, c.dy - radius * 0.94)
      ..lineTo(c.dx + radius * 0.14, c.dy - radius * 0.94)
      ..close();
    canvas.drawPath(pointer, Paint()..color = rim);
  }

  @override
  bool shouldRepaint(covariant MiniWheelPainter old) =>
      old.segments != segments || old.fillA != fillA || old.rim != rim;
}

/// کیف خرید سه‌بعدی (بنفش) — بدنه + دسته + بدنه‌ی براق.
class ShoppingBagPainter extends CustomPainter {
  const ShoppingBagPainter({required this.bagColor, required this.handleColor});

  final Color bagColor;
  final Color handleColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final top = h * 0.34;
    final bottom = h * 0.94;

    // سایه
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, bottom), width: w * 0.64, height: h * 0.05),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    // دسته
    final handle = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.055
      ..strokeCap = StrokeCap.round;
    final handlePath = Path()
      ..moveTo(cx - w * 0.16, top + h * 0.04)
      ..cubicTo(cx - w * 0.16, top - h * 0.20, cx + w * 0.16, top - h * 0.20, cx + w * 0.16, top + h * 0.04);
    canvas.drawPath(handlePath, handle..color = handleColor);

    // بدنه
    final body = Path()
      ..moveTo(cx - w * 0.27, top)
      ..lineTo(cx + w * 0.27, top)
      ..lineTo(cx + w * 0.22, bottom - h * 0.015)
      ..quadraticBezierTo(cx + w * 0.22, bottom, cx + w * 0.205, bottom)
      ..lineTo(cx - w * 0.205, bottom)
      ..quadraticBezierTo(cx - w * 0.22, bottom, cx - w * 0.22, bottom - h * 0.015)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(bagColor, Colors.white, 0.22)!, bagColor, Color.lerp(bagColor, Colors.black, 0.25)!],
        ).createShader(Rect.fromLTWH(0, top, w, bottom - top)),
    );

    // براق‌کننده‌ی چپ
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - w * 0.20, top + h * 0.05, w * 0.055, (bottom - top) * 0.55),
        const Radius.circular(6),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );
  }

  @override
  bool shouldRepaint(covariant ShoppingBagPainter old) => old.bagColor != bagColor;
}

/// دو نفر ساده (معرفی دوستان) — یک سبز، یک صورتی + قلب بین آن‌ها.
class TwoPeoplePainter extends CustomPainter {
  const TwoPeoplePainter({required this.leftColor, required this.rightColor, required this.heartColor});

  final Color leftColor;
  final Color rightColor;
  final Color heartColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    void person(double cx, Color color, double s) {
      canvas.drawCircle(Offset(cx, h * 0.30), w * 0.085 * s, Paint()..color = color);
      final bodyPath = Path()
        ..moveTo(cx - w * 0.135 * s, h * 0.86)
        ..cubicTo(cx - w * 0.135 * s, h * 0.48, cx + w * 0.135 * s, h * 0.48, cx + w * 0.135 * s, h * 0.86)
        ..close();
      canvas.drawPath(
        bodyPath,
        Paint()..color = Color.lerp(color, Colors.white, 0.18)!,
      );
    }

    person(w * 0.32, leftColor, 1.0);
    person(w * 0.70, rightColor, 0.92);

    // قلب
    final hx = w * 0.515;
    final hy = h * 0.34;
    final hs = w * 0.095;
    final heart = Path()
      ..moveTo(hx, hy + hs * 0.9)
      ..cubicTo(hx - hs * 1.4, hy - hs * 0.2, hx - hs * 0.45, hy - hs * 1.35, hx, hy - hs * 0.45)
      ..cubicTo(hx + hs * 0.45, hy - hs * 1.35, hx + hs * 1.4, hy - hs * 0.2, hx, hy + hs * 0.9)
      ..close();
    canvas.drawPath(heart, Paint()..color = heartColor);
  }

  @override
  bool shouldRepaint(covariant TwoPeoplePainter old) =>
      old.leftColor != leftColor || old.rightColor != rightColor;
}

/// کلیپ‌بورد (تخفیف آزمون شخصیت) — تخته + کلیپ سبز + ردیف‌های تیک.
class ClipboardPainter extends CustomPainter {
  const ClipboardPainter({required this.boardColor, required this.clipColor, required this.checkColor});

  final Color boardColor;
  final Color clipColor;
  final Color checkColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;

    // منحنی تزئینی پشت
    final curve = Path()
      ..moveTo(cx - w * 0.30, h * 0.86)
      ..cubicTo(cx - w * 0.10, h * 0.66, cx + w * 0.18, h * 1.00, cx + w * 0.36, h * 0.62);
    canvas.drawPath(
      curve,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.035
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFE8746C).withValues(alpha: 0.65),
    );

    // تخته
    final board = Rect.fromLTWH(cx - w * 0.24, h * 0.16, w * 0.48, h * 0.72);
    canvas.drawRRect(
      RRect.fromRectAndRadius(board, Radius.circular(w * 0.05)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [boardColor, Color.lerp(boardColor, const Color(0xFFE8DFCB), 0.6)!],
        ).createShader(board),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(board, Radius.circular(w * 0.05)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.black.withValues(alpha: 0.06),
    );

    // کلیپ سبز
    final clip = Rect.fromLTWH(cx - w * 0.09, h * 0.10, w * 0.18, h * 0.10);
    canvas.drawRRect(
      RRect.fromRectAndRadius(clip, const Radius.circular(5)),
      Paint()..color = clipColor,
    );

    // ردیف‌های تیک
    for (var i = 0; i < 3; i++) {
      final y = h * (0.36 + i * 0.16);
      canvas.drawCircle(Offset(cx - w * 0.14, y), w * 0.045, Paint()..color = checkColor);
      final tick = Path()
        ..moveTo(cx - w * 0.14 - w * 0.022, y)
        ..lineTo(cx - w * 0.14 - w * 0.004, y + w * 0.018)
        ..lineTo(cx - w * 0.14 + w * 0.026, y - w * 0.02);
      canvas.drawPath(
        tick,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = w * 0.016
          ..strokeCap = StrokeCap.round
          ..color = Colors.white,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - w * 0.06, y - w * 0.024, w * 0.24, w * 0.048),
          Radius.circular(w * 0.024),
        ),
        Paint()..color = Colors.black.withValues(alpha: 0.08),
      );
    }
  }

  @override
  bool shouldRepaint(covariant ClipboardPainter old) =>
      old.boardColor != boardColor || old.checkColor != checkColor;
}

// ============================================================
// ℹ️ بنر اطلاع‌رسانی پایین صفحات
// ============================================================

class SeasonalInfoAlert extends StatelessWidget {
  const SeasonalInfoAlert({required this.text, this.icon, super.key});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: SeasonalBrand.tint(context, 0.07),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          Icon(icon ?? IconsaxPlusLinear.info_circle, size: 18, color: SeasonalBrand.primary(context)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: seasonalText(12.5, weight: FontWeight.w500, color: context.onSurfaceVariant, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}
