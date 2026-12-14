// lib/app/pages/dashboard/pages/_admin_metrics_dashboard/components/_alerts_card.dart

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_admin_metrics_constants.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_admin_metrics_card.dart';

/// کارت «اطلاعیهها و هشدارها»
class AdminMetricsAlertsCard extends StatelessWidget {
  const AdminMetricsAlertsCard({super.key});

  static const List<Color> _colors = [
    AdminMetricsColors.red,
    AdminMetricsColors.orange,
    AdminMetricsColors.blue,
    AdminMetricsColors.green,
  ];

  static const List<IconData> _icons = [
    IconsaxPlusLinear.danger,
    IconsaxPlusLinear.warning_2,
    IconsaxPlusLinear.info_circle,
    IconsaxPlusLinear.check,
  ];

  @override
  Widget build(BuildContext context) {
    final items = AdminMetricsSampleData.alerts;

    return AdminMetricsCard(
      title: 'اطلاعیهها و هشدارها',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.zero,
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                return _AlertTile(
                  color: _colors[index],
                  icon: _icons[index],
                  text: items[index]['text'] as String,
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: AdminMetricsSeeMoreLink(label: 'مشاهده همه اطلاعیهها'),
          ),
        ],
      ),
    );
  }
}

class _AlertTile extends StatelessWidget {
  const _AlertTile({
    required this.color,
    required this.icon,
    required this.text,
  });

  final Color color;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 12,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: AdminMetricsColors.soft(color),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AdminMetricsColors.soft(color, alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: AdminMetricsTextStyles.bodyStrong(11.5)),
          ),
        ],
      ),
    );
  }
}
