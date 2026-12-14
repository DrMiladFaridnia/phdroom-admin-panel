// lib/app/pages/dashboard/pages/_matchmaking_dashboard/components/_filter_pill.dart

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/matchmaking/pages/components/_dashboard_constants.dart';

/// فیلتر کوچک بالای کارت‌ها
class DashboardFilterPill extends StatelessWidget {
  const DashboardFilterPill({
    super.key,
    required this.label,
    this.options = const [],
  });

  final String label;
  final List<String> options;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      color: MatchmakingDashboardColors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: MatchmakingDashboardColors.border),
      ),
      position: PopupMenuPosition.under,
      onSelected: (_) {},
      itemBuilder: (context) => [
        for (final option in options)
          PopupMenuItem<String>(
            height: 34,
            value: option,
            child: Text(
              option,
              style: MatchmakingDashboardTextStyles.body(12.5),
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 10,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: MatchmakingDashboardColors.inputFill,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontFamily: MatchmakingDashboardTextStyles.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: MatchmakingDashboardColors.textPrimary,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              IconsaxPlusLinear.arrow_down_1,
              size: 13,
              color: MatchmakingDashboardColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
