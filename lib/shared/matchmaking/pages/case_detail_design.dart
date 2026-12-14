// lib/app/pages/matchmaking/widgets/case_detail_design.dart
//
// سیستم طراحی مشترک صفحهٔ جزئیات پرونده — دسکتاپ و موبایل.
// زبان بصری: spring editorial — عمق نرم، گرادیان لایه‌ای،
// شیشه‌نمایی ملایم، سلسله‌مراتب واضح، بدون بنفش کلیشه‌ای.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

/// توکن‌های فاصله و شعاع برای صفحهٔ پرونده
abstract final class CaseDetailTokens {
  static const double rSm = 12;
  static const double rMd = 16;
  static const double rLg = 22;
  static const double rXl = 28;
  static const double rPill = 999;

  static const EdgeInsets pagePadDesktop = EdgeInsets.fromLTRB(20, 0, 20, 28);
  static const EdgeInsets pagePadMobile = EdgeInsets.fromLTRB(14, 12, 14, 20);

  static List<BoxShadow> softShadow(Color shadow) => [
        BoxShadow(
          color: shadow.withValues(alpha: 0.55),
          blurRadius: 28,
          offset: const Offset(0, 10),
          spreadRadius: -6,
        ),
        BoxShadow(
          color: shadow.withValues(alpha: 0.22),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ];

  static List<BoxShadow> glowShadow(Color accent) => [
        BoxShadow(
          color: accent.withValues(alpha: 0.22),
          blurRadius: 24,
          offset: const Offset(0, 10),
          spreadRadius: -4,
        ),
      ];
}

/// پس‌زمینهٔ لایه‌ای صفحه با مش گرادیان ملایم
class CaseDetailPageBackdrop extends StatelessWidget {
  const CaseDetailPageBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: p.scaffoldBackground,
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                Color.lerp(p.scaffoldBackground, p.primaryContainer, 0.22)!,
                p.scaffoldBackground,
                Color.lerp(p.scaffoldBackground, p.infoContainer, 0.18)!,
              ],
              stops: const [0.0, 0.45, 1.0],
            ),
          ),
        ),
        Positioned(
          top: -80,
          left: -60,
          child: _Blob(
            size: 260,
            color: p.primary500.withValues(alpha: 0.07),
          ),
        ),
        Positioned(
          top: 180,
          right: -90,
          child: _Blob(
            size: 320,
            color: p.appsColor.withValues(alpha: 0.06),
          ),
        ),
        Positioned(
          bottom: 40,
          left: 40,
          child: _Blob(
            size: 200,
            color: p.feat.withValues(alpha: 0.05),
          ),
        ),
        child,
      ],
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

/// پنل سطحی مدرن (کارت شیشه‌ای نرم)
class CaseDetailPanel extends StatelessWidget {
  const CaseDetailPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(22),
    this.accent,
    this.clip = true,
    this.glass = false,
    this.gradient,
    this.borderRadius,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? accent;
  final bool clip;
  final bool glass;
  final Gradient? gradient;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final radius = borderRadius ?? BorderRadius.circular(CaseDetailTokens.rXl);
    final borderColor = accent != null
        ? accent!.withValues(alpha: 0.22)
        : p.divider.withValues(alpha: 0.85);

    Widget body = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: glass ? p.cardBackground.withValues(alpha: 0.78) : p.cardBackground,
        gradient: gradient,
        borderRadius: radius,
        border: Border.all(color: borderColor, width: 1),
        boxShadow: CaseDetailTokens.softShadow(p.cardShadow),
      ),
      child: child,
    );

    if (glass) {
      body = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: body,
        ),
      );
    } else if (clip) {
      body = ClipRRect(borderRadius: radius, child: body);
    }

    if (accent != null) {
      return Stack(
        children: [
          body,
          Positioned(
            top: 0,
            right: 18,
            left: 18,
            child: Container(
              height: 3,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(CaseDetailTokens.rPill),
                gradient: LinearGradient(
                  colors: [
                    accent!.withValues(alpha: 0.05),
                    accent!,
                    accent!.withValues(alpha: 0.05),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }
    return body;
  }
}

/// عنوان بخش با آیکن مربعی گرادیانی
class CaseDetailSectionHeader extends StatelessWidget {
  const CaseDetailSectionHeader({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.color,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Color? color;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = color ?? p.primary500;
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                c,
                Color.lerp(c, Colors.black, 0.18)!,
              ],
            ),
            boxShadow: CaseDetailTokens.glowShadow(c),
          ),
          child: Icon(icon, size: 20, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: p.onSurface,
                  height: 1.25,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: p.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// چیپ اطلاعات هیرو
class CaseDetailInfoChip extends StatelessWidget {
  const CaseDetailInfoChip({
    super.key,
    required this.icon,
    required this.label,
    this.color,
  });

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = color ?? p.primary500;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(CaseDetailTokens.rPill),
        border: Border.all(color: c.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: c.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 13, color: c),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: p.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

/// دکمه اکشن هیرو با گرادیان و سایه رنگی
class CaseDetailActionButton extends StatelessWidget {
  const CaseDetailActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.textColor,
    this.width,
    this.onTap,
    this.compact = false,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color textColor;
  final double? width;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final height = compact ? 42.0 : 46.0;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: width,
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                color,
                Color.lerp(color, Colors.black, 0.12)!,
              ],
            ),
            boxShadow: CaseDetailTokens.glowShadow(color),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: width == null ? MainAxisSize.min : MainAxisSize.max,
            children: [
              Icon(icon, size: 17, color: textColor),
              const SizedBox(width: 7),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: compact ? 12.5 : 13.5,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// بج وضعیت پرونده
class CaseDetailStatusBadge extends StatelessWidget {
  const CaseDetailStatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.wide = false,
  });

  final String label;
  final Color color;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: wide ? 176 : null,
      height: wide ? 48 : null,
      padding: wide
          ? null
          : const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.14),
            color.withValues(alpha: 0.06),
          ],
        ),
        border: Border.all(color: color.withValues(alpha: 0.42)),
        borderRadius: BorderRadius.circular(CaseDetailTokens.rPill),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.55),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// کارت اولویت/مشخصات مدرن
class CaseDetailMetricCard extends StatelessWidget {
  const CaseDetailMetricCard({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    this.compact = false,
  });

  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(CaseDetailTokens.rLg),
        border: Border.all(color: p.divider.withValues(alpha: 0.9)),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            p.cardBackground,
            Color.lerp(p.cardBackground, color, 0.06)!,
          ],
        ),
        boxShadow: CaseDetailTokens.softShadow(p.cardShadow),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -18,
            left: -18,
            child: Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            bottom: -24,
            right: -10,
            child: Transform.rotate(
              angle: -math.pi / 8,
              child: Icon(
                icon,
                size: 72,
                color: color.withValues(alpha: 0.06),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(compact ? 14 : 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: compact ? 44 : 52,
                      height: compact ? 44 : 52,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            color,
                            Color.lerp(color, Colors.black, 0.16)!,
                          ],
                        ),
                        boxShadow: CaseDetailTokens.glowShadow(color),
                      ),
                      child: Icon(icon, size: compact ? 22 : 26, color: Colors.white),
                    ),
                    const Spacer(),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: compact ? 12 : 16),
                Text(
                  title,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: compact ? 14 : 15,
                    fontWeight: FontWeight.w800,
                    color: p.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  textAlign: TextAlign.right,
                  maxLines: compact ? 3 : 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: compact ? 12 : 12.5,
                    height: 1.65,
                    color: p.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// باکس بینش هوشمند — تمیز و خوانا: پس‌زمینه سفید + ریل رنگی ظریف
class CaseDetailInsightBox extends StatelessWidget {
  const CaseDetailInsightBox({
    super.key,
    required this.accent,
    required this.child,
    this.title,
    this.icon,
    this.fill,
  });

  final Color accent;
  final Widget child;
  final String? title;
  final IconData? icon;
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    // پس‌زمینه سفید/کارت — نه ته‌رنگ خاکستری گل‌آلود از accent
    final bg = fill ??
        Color.alphaBlend(
          accent.withValues(alpha: 0.05),
          p.cardBackground,
        );
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(CaseDetailTokens.rMd),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
        boxShadow: [
          BoxShadow(
            color: p.cardShadow.withValues(alpha: 0.28),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(CaseDetailTokens.rMd),
        border: BorderDirectional(
          start: BorderSide(color: accent, width: 4),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (title != null) ...[
              Row(
                children: [
                  Icon(
                    icon ?? IconsaxPlusLinear.magic_star,
                    size: 18,
                    color: accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title!,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// تب مدرن به صورت pill
class CaseDetailTabPill extends StatelessWidget {
  const CaseDetailTabPill({
    super.key,
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
    this.color,
  });

  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = color ?? p.primary500;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(CaseDetailTokens.rPill),
            color: active ? c.withValues(alpha: 0.12) : Colors.transparent,
            border: Border.all(
              color: active ? c.withValues(alpha: 0.35) : Colors.transparent,
            ),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: c.withValues(alpha: 0.12),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: active ? c : p.onSurfaceVariant.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                  color: active ? c : p.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// نوار تب‌ها داخل پنل
class CaseDetailTabStrip extends StatelessWidget {
  const CaseDetailTabStrip({
    super.key,
    required this.child,
    this.height = 60,
  });

  final Widget child;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: p.surfaceContainerLow.withValues(alpha: 0.65),
        border: Border(
          bottom: BorderSide(color: p.divider.withValues(alpha: 0.9)),
        ),
      ),
      child: child,
    );
  }
}

/// آواتار هیرو با حلقه گرادیان
class CaseDetailHeroAvatar extends StatelessWidget {
  const CaseDetailHeroAvatar({
    super.key,
    required this.initial,
    this.size = 150,
    this.image,
  });

  final String initial;
  final double size;
  final Widget? image;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: SweepGradient(
          colors: [
            p.primary500,
            p.appsColor,
            p.feat,
            p.info,
            p.primary500,
          ],
        ),
        boxShadow: CaseDetailTokens.glowShadow(p.primary500),
      ),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: p.cardBackground,
        ),
        child: ClipOval(
          child: image ??
              Container(
                color: Color.lerp(p.primaryContainer, p.cardBackground, 0.35),
                alignment: Alignment.center,
                child: Text(
                  initial,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: size * 0.36,
                    fontWeight: FontWeight.w800,
                    color: p.primary500,
                  ),
                ),
              ),
        ),
      ),
    );
  }
}

/// ردیف تایم‌لاین مدرن
class CaseDetailTimelineTile extends StatelessWidget {
  const CaseDetailTimelineTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.isLast,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 44,
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        color.withValues(alpha: 0.2),
                        color.withValues(alpha: 0.08),
                      ],
                    ),
                    border: Border.all(color: color.withValues(alpha: 0.35)),
                  ),
                  child: Icon(icon, size: 18, color: color),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            color.withValues(alpha: 0.45),
                            p.divider,
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              margin: EdgeInsets.only(bottom: isLast ? 0 : 14),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.surfaceContainerLow.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.divider.withValues(alpha: 0.7)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: p.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: p.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// اسکلتون/لودینگ خلاصه هوشمند
class CaseDetailSummaryLoading extends StatelessWidget {
  const CaseDetailSummaryLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
      decoration: BoxDecoration(
        color: p.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.outlineVariant.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: p.primary500,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'در حال آماده‌سازی جمع‌بندی هوشمند…',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: p.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ریل بینش مشترک (باز/بسته) — ساختار ثابت صفحات پرونده
// ============================================================

/// چیپ جمع‌وجور «بستن» — مثل هدر تشخیص سخت‌گیری، نه دکمهٔ تمام‌عرض
class CaseDetailCloseChip extends StatelessWidget {
  const CaseDetailCloseChip({
    super.key,
    required this.onTap,
    this.label = 'بستن',
    this.compact = false,
  });

  final VoidCallback onTap;
  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: compact ? 34 : 38,
          padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 12),
          decoration: BoxDecoration(
            color: p.error.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.error.withValues(alpha: 0.28)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.close_rounded, size: 15, color: p.error),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: compact ? 12 : 12.5,
                  fontWeight: FontWeight.w800,
                  color: p.error,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// دکمهٔ باز کردن ریل بینش وقتی بسته است
class CaseDetailInsightOpenButton extends StatelessWidget {
  const CaseDetailInsightOpenButton({
    super.key,
    required this.onTap,
    this.label = 'نمایش بینش',
    this.icon = IconsaxPlusLinear.magic_star,
  });

  final VoidCallback onTap;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: p.primary500.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.primary500.withValues(alpha: 0.28)),
            boxShadow: CaseDetailTokens.glowShadow(p.primary500),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: p.primary500),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: p.primary500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// پنل ریل بینش با هدر ثابت؛ دکمه بستن اختیاری است
/// (در صفحات گزارش معرفی / پیشنهاد گزینه بستن فقط از SrPageHeader است)
class CaseDetailInsightRail extends StatelessWidget {
  const CaseDetailInsightRail({
    super.key,
    required this.title,
    required this.child,
    this.onClose,
    this.showClose = true,
    this.subtitle,
    this.icon = IconsaxPlusLinear.magic_star,
    this.width = 360,
    this.color,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final Widget child;
  final VoidCallback? onClose;
  final bool showClose;
  final double width;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = color ?? p.primary500;
    final canClose = showClose && onClose != null;
    final panel = CaseDetailPanel(
      padding: const EdgeInsets.all(18),
      accent: c,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CaseDetailSectionHeader(
            icon: icon,
            title: title,
            subtitle: subtitle,
            color: c,
            trailing: canClose
                ? CaseDetailCloseChip(onTap: onClose!, compact: true)
                : null,
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
    if (width.isInfinite) return panel;
    return SizedBox(width: width, child: panel);
  }
}

/// چیدمان دو ستونهٔ صفحات پرونده: محتوای اصلی + ریل بینش باز/بسته
class CaseDetailSplitBody extends StatelessWidget {
  const CaseDetailSplitBody({
    super.key,
    required this.main,
    required this.insight,
    required this.insightOpen,
    required this.onOpenInsight,
    required this.onCloseInsight,
    this.showInsight = true,
    this.insightClosable = true,
    this.insightTitle = 'بینش پرونده',
    this.insightSubtitle,
    this.insightIcon = IconsaxPlusLinear.magic_star,
    this.insightWidth = 360,
    this.wideBreakpoint = 1024,
    this.openButtonLabel = 'نمایش بینش',
  });

  final Widget main;
  final Widget insight;
  final bool insightOpen;
  final bool showInsight;
  /// اگر false باشد ریل همیشه باز است و دکمه بستن/بازکردن ندارد
  /// (بستن صفحه باید از SrPageHeader باشد)
  final bool insightClosable;
  final VoidCallback onOpenInsight;
  final VoidCallback onCloseInsight;
  final String insightTitle;
  final String? insightSubtitle;
  final IconData insightIcon;
  final double insightWidth;
  final double wideBreakpoint;
  final String openButtonLabel;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= wideBreakpoint;
        final railOpen = insightClosable ? insightOpen : true;
        final canShowRail = showInsight && isWide && railOpen;

        final openChip = (!showInsight || railOpen || !insightClosable)
            ? null
            : Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: CaseDetailInsightOpenButton(
                    onTap: onOpenInsight,
                    label: openButtonLabel,
                    icon: insightIcon,
                  ),
                ),
              );

        if (!isWide || !showInsight) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ?openChip,
              main,
              if (showInsight && railOpen) ...[
                const SizedBox(height: 24),
                CaseDetailInsightRail(
                  title: insightTitle,
                  subtitle: insightSubtitle,
                  icon: insightIcon,
                  onClose: insightClosable ? onCloseInsight : null,
                  showClose: insightClosable,
                  width: double.infinity,
                  child: insight,
                ),
              ],
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            ?openChip,
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [main],
                  ),
                ),
                if (canShowRail) ...[
                  const SizedBox(width: 24),
                  CaseDetailInsightRail(
                    title: insightTitle,
                    subtitle: insightSubtitle,
                    icon: insightIcon,
                    onClose: insightClosable ? onCloseInsight : null,
                    showClose: insightClosable,
                    width: insightWidth,
                    child: insight,
                  ),
                ],
              ],
            ),
          ],
        );
      },
    );
  }
}
