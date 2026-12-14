// lib/app/pages/dashboard/pages/_admin_metrics_dashboard/components/_recent_activities_card.dart

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_admin_metrics_constants.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_admin_metrics_card.dart';

/// کارت «جدیدترین فعالیتها»
class AdminMetricsRecentActivitiesCard extends StatelessWidget {
  const AdminMetricsRecentActivitiesCard({super.key});

  static const List<IconData> _icons = [
    IconsaxPlusLinear.buildings,
    IconsaxPlusLinear.calendar_1,
    IconsaxPlusLinear.people,
    IconsaxPlusLinear.profile,
    IconsaxPlusLinear.chart_2,
  ];

  static const List<Color> _colors = [
    AdminMetricsColors.green,
    AdminMetricsColors.blue,
    AdminMetricsColors.green,
    AdminMetricsColors.purple,
    AdminMetricsColors.orange,
  ];

  @override
  Widget build(BuildContext context) {
    final items = AdminMetricsSampleData.activities;

    return AdminMetricsCard(
      title: 'جدیدترین فعالیتها',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.zero,
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (context, index) {
                return _ActivityRow(
                  icon: _icons[index],
                  color: _colors[index],
                  title: items[index]['title'] as String,
                  time: items[index]['time'] as String,
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: AdminMetricsSeeMoreLink(label: 'مشاهده همه فعالیتها'),
          ),
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.time,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String time;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AdminMetricsIconBadge(
          icon: icon,
          color: color,
          boxSize: 40,
          iconSize: 17,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AdminMetricsTextStyles.bodyStrong(12.5)),
              const SizedBox(height: 4),
              Text(time, style: AdminMetricsTextStyles.body(11.5)),
            ],
          ),
        ),
      ],
    );
  }
}
