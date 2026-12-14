// lib/app/pages/dashboard/pages/_matchmaking_dashboard/components/_status_badge.dart

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/matchmaking/pages/components/_dashboard_constants.dart';

/// وضعیت‌های ممکن برای Badge نرم
enum SoftBadgeType {
  success(MatchmakingDashboardColors.green, 'success'),
  warning(MatchmakingDashboardColors.orange, 'warning'),
  danger(MatchmakingDashboardColors.red, 'danger'),
  purple(MatchmakingDashboardColors.purple, 'purple'),
  blue(MatchmakingDashboardColors.blue, 'blue'),
  neutral(MatchmakingDashboardColors.textSecondary, 'neutral');

  final Color color;
  final String name;
  const SoftBadgeType(this.color, this.name);
}

/// Badge نرم: پس‌زمینه بسیار روشن + متن رنگی
class DashboardStatusBadge extends StatelessWidget {
  const DashboardStatusBadge({
    super.key,
    required this.label,
    this.type = SoftBadgeType.neutral,
  });

  final String label;
  final SoftBadgeType type;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: MatchmakingDashboardColors.soft(type.color),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: MatchmakingDashboardTextStyles.tag().copyWith(color: type.color),
      ),
    );
  }
}

/// نگاشت وضعیت وظایف به Badge نرم
SoftBadgeType taskBadgeType(String kind) {
  switch (kind) {
    case 'high':
      return SoftBadgeType.danger;
    case 'progress':
      return SoftBadgeType.blue;
    case 'waiting':
      return SoftBadgeType.warning;
    default:
      return SoftBadgeType.neutral;
  }
}
