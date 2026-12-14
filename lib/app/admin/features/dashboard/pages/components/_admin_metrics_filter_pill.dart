// lib/app/pages/dashboard/pages/_admin_metrics_dashboard/components/_admin_metrics_filter_pill.dart

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_admin_metrics_constants.dart';

/// فیلتر/دراپ‌داون کوچک بالای کارت‌ها (مثل «۶ ماه اخیر» و «۳۰ روز اخیر»)
class AdminMetricsFilterPill extends StatelessWidget {
  const AdminMetricsFilterPill({
    super.key,
    required this.label,
    this.options = const [],
  });

  final String label;
  final List<String> options;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      color: AdminMetricsColors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AdminMetricsColors.border),
      ),
      position: PopupMenuPosition.under,
      onSelected: (_) {},
      itemBuilder: (context) => [
        for (final option in options)
          PopupMenuItem<String>(
            height: 34,
            value: option,
            child: Text(option, style: AdminMetricsTextStyles.body(12.5)),
          ),
      ],
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 10,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: AdminMetricsColors.inputFill,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontFamily: AdminMetricsTextStyles.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AdminMetricsColors.textPrimary,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              IconsaxPlusLinear.arrow_down,
              size: 13,
              color: AdminMetricsColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
