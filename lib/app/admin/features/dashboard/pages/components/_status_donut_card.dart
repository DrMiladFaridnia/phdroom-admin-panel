// lib/app/pages/dashboard/pages/_admin_metrics_dashboard/components/_status_donut_card.dart

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_admin_metrics_constants.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_admin_metrics_card.dart';

/// کارت دونات «وضعیت معرفی‌ها»
class AdminMetricsStatusDonutCard extends StatelessWidget {
  const AdminMetricsStatusDonutCard({super.key});

  static const List<Color> _colors = [
    AdminMetricsColors.green,
    AdminMetricsColors.blue,
    AdminMetricsColors.orange,
    AdminMetricsColors.red,
  ];

  @override
  Widget build(BuildContext context) {
    final items = AdminMetricsSampleData.donut;

    return AdminMetricsCard(
      title: 'وضعیت معرفی‌ها',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // دونات + عدد وسط
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    centerSpaceRadius: 60,
                    sectionsSpace: 3,
                    startDegreeOffset: 180,
                    sections: [
                      for (var i = 0; i < items.length; i++)
                        PieChartSectionData(
                          value: (items[i]['count'] as num).toDouble(),
                          color: _colors[i],
                          radius: 20,
                          showTitle: false,
                        ),
                    ],
                  ),
                  duration: const Duration(milliseconds: 400),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('۱٬۲۳۴', style: AdminMetricsTextStyles.kpiValue(26)),
                    const SizedBox(height: 4),
                    Text('کل معرفی‌ها', style: AdminMetricsTextStyles.body(12)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // لِجند زیر دونات
          Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                _DonutLegendRow(
                  color: _colors[i],
                  label: items[i]['label'] as String,
                  count: items[i]['count'] as int,
                  per: items[i]['per'] as String,
                ),
                if (i != items.length - 1) const SizedBox(height: 12),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutLegendRow extends StatelessWidget {
  const _DonutLegendRow({
    required this.color,
    required this.label,
    required this.count,
    required this.per,
  });

  final Color color;
  final String label;
  final int count;
  final String per;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: AdminMetricsTextStyles.body(12.5),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '${AdminMetricsTextStyles.fa(count)} · $per',
          style: AdminMetricsTextStyles.tag().copyWith(
            color: AdminMetricsColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
