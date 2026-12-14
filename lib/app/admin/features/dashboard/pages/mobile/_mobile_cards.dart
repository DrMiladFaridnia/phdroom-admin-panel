// lib/app/pages/dashboard/pages/_admin_metrics_dashboard/mobile/_mobile_cards.dart

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/mobile/_mobile_constants.dart';

/// کارت سفید مشترک موبایل
class MobileAdvisorCard extends StatelessWidget {
  const MobileAdvisorCard({
    super.key,
    this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = MobileAdvisorSpacing.cardRadius,
    this.color,
  });

  final Widget? child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? context.cardBackground,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: MobileAdvisorColors.border(context),
          width: MobileAdvisorSpacing.cardBorder,
        ),
        boxShadow: mobileAdvisorSoftShadow(context),
      ),
      child: child,
    );
  }
}

/// دایره آیکون بسیار روشن (پس‌زمینه رنگی کم‌رنگ)
class MobileAdvisorIconCircle extends StatelessWidget {
  const MobileAdvisorIconCircle({
    super.key,
    required this.icon,
    required this.color,
    this.size = 44,
    this.iconSize = 21,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: MobileAdvisorColors.soft(context, color),
      ),
      child: Icon(icon, size: iconSize, color: color),
    );
  }
}

/// ستون رشد سبز «↑ …»
class MobileAdvisorGrowth extends StatelessWidget {
  const MobileAdvisorGrowth({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      '↑ $text',
      style: TextStyle(
        fontFamily: MobileAdvisorTextStyles.fontFamily,
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        color: MobileAdvisorColors.green(context),
        height: 1.4,
      ),
    );
  }
}
