// lib/app/pages/dashboard/pages/_admin_metrics_dashboard/components/_admin_metrics_card.dart

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_admin_metrics_constants.dart';

/// آیکون دایره‌ای نرم (Container) برای هدر/آیتم‌ها
class AdminMetricsIconBadge extends StatelessWidget {
  const AdminMetricsIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.iconSize = 18,
    this.boxSize = AdminMetricsSpacing.iconCircle,
    this.bgColor,
  });

  final IconData icon;
  final Color color;
  final double iconSize;
  final double boxSize;
  final Color? bgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: boxSize,
      height: boxSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bgColor ?? AdminMetricsColors.soft(color),
      ),
      child: Icon(icon, size: iconSize, color: color),
    );
  }
}

/// لینک «مشاهده همه» پایین کارت‌ها
class AdminMetricsSeeMoreLink extends StatelessWidget {
  const AdminMetricsSeeMoreLink({
    super.key,
    required this.label,
    this.color = AdminMetricsColors.green,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () {},
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 8,
          vertical: 6,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: AdminMetricsTextStyles.link().copyWith(color: color),
            ),
            const SizedBox(width: 8),
            Icon(IconsaxPlusLinear.arrow_left, size: 15, color: color),
          ],
        ),
      ),
    );
  }
}

/// کارت مشترک داشبورد تحلیل همسان‌گزینی
///
/// background: white / border: #E7EAF0 / radius: 14px / shadow بسیار کم.
class AdminMetricsCard extends StatelessWidget {
  const AdminMetricsCard({
    super.key,
    this.title,
    this.trailing,
    this.child,
    this.footer,
    this.padding = const EdgeInsets.all(AdminMetricsSpacing.cardPadding),
  });

  final String? title;
  final Widget? trailing;
  final Widget? child;
  final Widget? footer;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AdminMetricsColors.white,
        borderRadius: BorderRadius.circular(AdminMetricsSpacing.cardRadius),
        border: Border.all(color: AdminMetricsColors.border, width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF14213D).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 2),
            spreadRadius: 0,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null || trailing != null)
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                AdminMetricsSpacing.cardPadding,
                18,
                AdminMetricsSpacing.cardPadding,
                0,
              ),
              child: _CardHeader(title: title, trailing: trailing),
            ),
          if (child != null) ...[
            const SizedBox(height: 14),
            Expanded(
              child: Padding(padding: padding, child: child!),
            ),
          ],
        ],
      ),
    );
  }
}

class _CardHeader extends StatelessWidget {
  const _CardHeader({this.title, this.trailing});

  final String? title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final hasTrailing = trailing != null;
    return Row(
      children: [
        if (title != null) ...[
          Expanded(
            child: Text(title!, style: AdminMetricsTextStyles.cardTitle()),
          ),
          if (hasTrailing) const SizedBox(width: 12),
        ],
        if (hasTrailing) trailing!,
      ],
    );
  }
}
