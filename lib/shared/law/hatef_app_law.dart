// lib/app/shared/law/hatef_app_law.dart
//
// قانون یکپارچگی اپ مشتری — منبع حقیقت: صفحهٔ اصلی `hatef_home_view.dart`.
//
// قواعد:
//  • رنگ فقط از پالت تم (`context.*`) — هیچ Color(0x…) صفحه‌ای.
//  • فاصله/شعاع ثابت (_H / AppDimens): ۸ / ۱۲ / ۱۶ / ۲۴ — بدون scale سیّال.
//  • کارت = surfaceContainerLowest + outlineVariant — بدون سایه.
//  • لهجهٔ کاشی ابزار = mintTile؛ اکشن = primary / primaryContainer.
//  • کاتالوگ دوره: catalogSoftAction (CTA مشاهده) + catalogBadge (نشان روی جلد).
//  • روی جلد/رسانه: mediaScrim + onMedia (پالت تم) — نه زغال/سفید ثابت.
//  • موبایل: MobilePageScaffold + maxBodyWidth 640 + pad افقی ۱۶.
//  • دسکتاپ: همان زبان بصری؛ فقط ترکیب ستون‌ها عوض می‌شود (نه FittedBox).
//  • کاور خبر بدون تصویر = HatefNewsCover (گرادیان تم‌دار، نه رنگ پرت).
//  • قانون Cursor: `.cursor/rules/hatef-customer-mobile-ui.mdc`

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/design_system/app_tokens.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';

/// ابعاد مرجع — عین `_H` صفحهٔ اصلی.
abstract final class HatefLaw {
  static const double pad = AppDimens.pagePadding; // 16
  static const double gapXs = AppDimens.xs; // 4
  static const double gapSm = AppDimens.sm; // 8
  static const double gapMd = AppDimens.md; // 12
  static const double gapXl = AppDimens.xxl; // 24

  static const double featureTile = 52;
  static const double featureIconInset = 12;
  static const double featureDivider = 44;

  static const double tabHeight = 32;
  static const double tabGap = 6;
  static const double tabPadding = 18;
  static const double tabMaxWidth = 200;

  static const double buttonCompactH = 40;

  static const double radiusSm = AppDimens.radiusSm; // 8
  static const double radiusMd = AppDimens.radiusMd; // 12
  static const double radiusLg = AppDimens.radiusLg; // 16
  static const double radiusPill = AppDimens.radiusFull;

  static const double borderThin = 1;

  static const double readingMaxWidth = 640;
  /// فاصلهٔ تنفس آخر محتوا — رزرو ارتفاع فوتر را خودِ
  /// `MobilePageScaffold` با overlay + `bodyClearance` انجام می‌دهد.
  static const double mobileBottomPad = 16;

  /// ارتفاع رسانهٔ کارت خبر شاخص (خانه / اخبار).
  static const double newsMediaHeight = 154;
  static const double newsMediaRise = 16;
  static const double newsThumb = 72;
  static const double newsChevron = 30;

  /// ابزار جستجوی صحنه — هم‌قد دکمهٔ فشرده.
  static const double searchH = buttonCompactH;

  /// قاب پوستر نوار فیلم (نسبت نزدیک ۲:۳).
  static const double filmPosterW = 148;
  static const double filmPosterH = 222;

  /// تختهٔ قفسهٔ مسیر در موبایل.
  static const double pathBoardH = 256;

  /// کارت افقی کاتالوگ دوره‌ها — تصویر راست، نسبت نزدیک ماکت (~۱.۳۵:۱).
  static const double catalogThumbW = 152;
  static const double catalogThumbH = 112;
  static const double catalogCardGap = 12;
  static const double catalogSearchH = 44;
  static const double catalogMetaIcon = 15;
  static const double catalogViewH = 34;

  /// پیکسل دیکود تصویر برای حافظه — عرض/ارتفاع منطقی × DPR دستگاه.
  /// بدون این، کاور ۱۵۲×۱۱۲ اغلب با رزولوشن کامل فایل دیکود می‌شود و اسکرول می‌لرزد.
  static int? decodePx(BuildContext context, double logical) {
    if (!logical.isFinite || logical <= 0) return null;
    return (logical * MediaQuery.devicePixelRatioOf(context)).round();
  }

  /// کارت کاتالوگ — سطح روشن + بوردر + سایهٔ خیلی نرم (عین ماکت).
  /// blur کم نگه‌داشته می‌شود تا هر فریم اسکرول هزینهٔ سایهٔ سنگین نگیرد.
  static BoxDecoration catalogCard(BuildContext context) => BoxDecoration(
        color: context.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(radiusMd),
        border: Border.all(
          color: context.outlineVariant,
          width: borderThin,
        ),
        boxShadow: [
          BoxShadow(
            color: context.cardShadowColor.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      );

  /// دکور کارت استاندارد خانه / کیف‌پول / تخفیف.
  static BoxDecoration card(BuildContext context) => BoxDecoration(
        color: context.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(radiusMd),
        border: Border.all(
          color: context.outlineVariant,
          width: borderThin,
        ),
      );

  static BoxDecoration mintChip(BuildContext context) => BoxDecoration(
        color: context.mintTile,
        borderRadius: BorderRadius.circular(radiusMd),
      );

  /// پوشش روی جلد — از [BuildContext.mediaScrim]، نه جوهر ثابت.
  static LinearGradient mediaScrimGradient(
    BuildContext context, {
    AlignmentGeometry begin = Alignment.bottomCenter,
    AlignmentGeometry end = Alignment.topCenter,
    List<double> alphas = const [0.94, 0.55, 0.08],
    List<double>? stops,
  }) {
    final ink = context.mediaScrim;
    return LinearGradient(
      begin: begin,
      end: end,
      colors: [for (final alpha in alphas) ink.withValues(alpha: alpha)],
      stops: stops ?? (alphas.length == 3 ? const [0.0, 0.42, 1.0] : null),
    );
  }

  /// سطح شیشه‌ای جستجو / نوار اکشن روی رسانه — بدون سایه.
  static BoxDecoration mediaGlass(BuildContext context) => BoxDecoration(
        color: context.surfaceContainerLowest.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(radiusSm),
        border: Border.all(color: context.outlineVariant, width: borderThin),
      );

  /// جفت رنگ پوشش جایگزین خبر — فقط از پالت تم (mint / peach / soft).
  /// [variant] پایدار از id پست تا هر خبر بدون تصویر ظاهر ثابت خودش را داشته باشد.
  static (Color, Color) newsCoverPair(BuildContext context, int variant) {
    switch (variant.abs() % 4) {
      case 0:
        return (context.mintTile, context.mintTileStrong);
      case 1:
        return (context.peachGlowTop, context.peachGlowBottom);
      case 2:
        return (context.accentContainer, context.primaryContainer);
      default:
        return (context.studioSoft, context.studioUploadTint);
    }
  }
}

/// تایپ‌اسکیل STYLE_GUIDE Hatef — فقط رنگ از تم.
abstract final class HatefTy {
  static TextStyle titleLarge(BuildContext c) => TextStyle(
        fontFamily: AppTypeScale.family,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.5,
        color: c.onSurface,
      );

  static TextStyle titleMedium(BuildContext c) => TextStyle(
        fontFamily: AppTypeScale.family,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.6,
        color: c.onSurface,
      );

  static TextStyle titleSmall(BuildContext c) => TextStyle(
        fontFamily: AppTypeScale.family,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.6,
        color: c.onSurface,
      );

  static TextStyle bodyMedium(BuildContext c) => TextStyle(
        fontFamily: AppTypeScale.family,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.7,
        color: c.onSurfaceVariant,
      );

  static TextStyle bodySmall(BuildContext c) => TextStyle(
        fontFamily: AppTypeScale.family,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.6,
        color: c.onSurfaceVariant,
      );

  static TextStyle labelLarge(BuildContext c) => TextStyle(
        fontFamily: AppTypeScale.family,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.4,
        color: c.onSurface,
      );

  static TextStyle labelMedium(BuildContext c) => TextStyle(
        fontFamily: AppTypeScale.family,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.4,
        color: c.onSurface,
      );
}

/// فاصلهٔ افقی ۱۶ — بدون قاب دور سکشن.
class HatefPad extends StatelessWidget {
  const HatefPad({required this.child, this.flushEnd = false, super.key});

  final Widget child;
  final bool flushEnd;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: HatefLaw.pad,
        end: flushEnd ? 0 : HatefLaw.pad,
      ),
      child: child,
    );
  }
}

/// عنوان بخش — عین HomeSectionHeader.
class HatefSectionHeader extends StatelessWidget {
  const HatefSectionHeader({
    required this.title,
    this.actionLabel,
    this.onViewAll,
    this.flushAction = false,
    super.key,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onViewAll;
  final bool flushAction;

  @override
  Widget build(BuildContext context) {
    Widget? action;
    if (onViewAll != null) {
      action = GestureDetector(
        onTap: onViewAll,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              actionLabel ?? 'مشاهده همه',
              style: HatefTy.labelLarge(context).copyWith(color: context.primary),
            ),
            Icon(Icons.chevron_right_rounded, size: 18, color: context.primary),
          ],
        ),
      );
      if (flushAction) {
        action = Padding(
          padding: const EdgeInsetsDirectional.only(end: HatefLaw.pad),
          child: action,
        );
      }
    }
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: HatefTy.titleLarge(context),
          ),
        ),
        ?action,
      ],
    );
  }
}

/// دکمهٔ فشردهٔ Hatef — filled یا tonal.
class HatefButton extends StatelessWidget {
  const HatefButton({
    required this.label,
    required this.onPressed,
    this.expanded = false,
    this.filled = false,
    this.showChevron = true,
    super.key,
  });

  final String label;
  final VoidCallback onPressed;
  final bool expanded;
  final bool filled;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final bg = filled ? context.primary : context.primaryContainer;
    final fg = filled ? context.onPrimary : context.onPrimaryContainer;
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        height: HatefLaw.buttonCompactH,
        width: expanded ? double.infinity : null,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(HatefLaw.radiusSm),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: HatefTy.labelLarge(context).copyWith(color: fg)),
              if (showChevron) ...[
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, size: 18, color: fg),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// تب‌های دسته‌بندی لغزان — عین CategoryTabs خانه / کیف‌پول.
class HatefCategoryTabs extends StatelessWidget {
  const HatefCategoryTabs({
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    super.key,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: HatefLaw.tabHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: labels.length,
        separatorBuilder: (_, _) => const SizedBox(width: HatefLaw.tabGap),
        itemBuilder: (context, i) {
          final selected = i == selectedIndex;
          return GestureDetector(
            onTap: () => onChanged(i),
            child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  horizontal: HatefLaw.tabPadding,
                ),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? context.primary
                      : context.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(HatefLaw.radiusPill),
                  border: Border.all(
                    color: selected ? context.primary : context.outlineVariant,
                    width: HatefLaw.borderThin,
                  ),
                ),
                child: Text(
                  labels[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: HatefTy.labelMedium(context).copyWith(
                    color: selected ? context.onPrimary : context.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          );
        },
      ),
    );
  }
}

/// برچسب دستهٔ خبر — عین خانه.
class HatefBadge extends StatelessWidget {
  const HatefBadge({
    required this.label,
    required this.background,
    required this.foreground,
    super.key,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(HatefLaw.radiusSm),
      ),
      child: Text(
        label,
        style: HatefTy.labelMedium(context).copyWith(color: foreground),
      ),
    );
  }
}

/// دیسک باز کردن مطلب — mintTile + primary.
class HatefChevronDisc extends StatelessWidget {
  const HatefChevronDisc({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: HatefLaw.newsChevron,
      height: HatefLaw.newsChevron,
      decoration: BoxDecoration(
        color: context.mintTile,
        shape: BoxShape.circle,
      ),
      child: Icon(
        Icons.chevron_right_rounded,
        size: 20,
        color: context.primary,
      ),
    );
  }
}

/// کاور خبر: تصویر واقعی یا هنر تم‌دار وقتی cover خالی/خراب است.
class HatefNewsCover extends StatelessWidget {
  const HatefNewsCover({
    this.imagePath,
    this.variant = 0,
    this.icon = Icons.auto_stories_rounded,
    this.iconSize = 32,
    this.cacheWidth,
    this.cacheHeight,
    super.key,
  });

  /// مسیر خام یا resolve‌شده؛ null/خالی → هنر تم.
  final String? imagePath;
  final int variant;
  final IconData icon;
  final double iconSize;

  /// محدودیت دیکود (پیکسل دستگاه). اگر ندهی از اندازهٔ Layout گرفته می‌شود.
  final int? cacheWidth;
  final int? cacheHeight;

  @override
  Widget build(BuildContext context) {
    final url = MediaUrl.resolve(imagePath);
    if (url != null && url.isNotEmpty) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final dpr = MediaQuery.devicePixelRatioOf(context);
          final w = cacheWidth ??
              (constraints.maxWidth.isFinite && constraints.maxWidth > 0
                  ? (constraints.maxWidth * dpr).round()
                  : null);
          final h = cacheHeight ??
              (constraints.maxHeight.isFinite && constraints.maxHeight > 0
                  ? (constraints.maxHeight * dpr).round()
                  : null);
          return Image.network(
            url,
            fit: BoxFit.cover,
            cacheWidth: w,
            cacheHeight: h,
            filterQuality: FilterQuality.low,
            errorBuilder: (_, _, _) => _Art(
              variant: variant,
              icon: icon,
              iconSize: iconSize,
            ),
          );
        },
      );
    }
    return _Art(variant: variant, icon: icon, iconSize: iconSize);
  }
}

class _Art extends StatelessWidget {
  const _Art({
    required this.variant,
    required this.icon,
    required this.iconSize,
  });

  final int variant;
  final IconData icon;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final pair = HatefLaw.newsCoverPair(context, variant);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [pair.$1, pair.$2],
        ),
      ),
      child: Center(
        child: Icon(icon, size: iconSize, color: context.primary),
      ),
    );
  }
}

/// منحنی برند روی پایین رسانهٔ کارت شاخص.
class HatefMediaCurve extends CustomPainter {
  const HatefMediaCurve({
    required this.color,
    required this.rise,
    required this.readingStartAtEnd,
  });

  final Color color;
  final double rise;
  final bool readingStartAtEnd;

  @override
  void paint(Canvas canvas, Size size) {
    if (readingStartAtEnd) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final base = size.height;
    final path = Path()
      ..moveTo(0, base - rise)
      ..cubicTo(
        size.width * .52,
        base - rise,
        size.width * .48,
        base,
        size.width,
        base,
      )
      ..lineTo(size.width, base)
      ..lineTo(0, base)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant HatefMediaCurve old) =>
      old.color != color ||
      old.rise != rise ||
      old.readingStartAtEnd != readingStartAtEnd;
}

