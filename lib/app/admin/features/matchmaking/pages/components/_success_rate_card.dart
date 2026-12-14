// lib/app/pages/dashboard/pages/_matchmaking_dashboard/components/_success_rate_card.dart

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/matchmaking/pages/components/_dashboard_constants.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/components/_dashboard_card.dart';

const List<Color> _donutColors = [
  MatchmakingDashboardColors.green,
  MatchmakingDashboardColors.orange,
  MatchmakingDashboardColors.red,
];

const double _donutSize = 176;
const double _ringThickness = 32;

class SuccessRateCard extends StatelessWidget {
  const SuccessRateCard({super.key});

  @override
  Widget build(BuildContext context) {
    final items = MatchmakingDashboardSampleData.successRate;
    return DashboardCard(
      title: 'نرخ موفقیت من',
      icon: IconsaxPlusLinear.chart_1,
      iconColor: MatchmakingDashboardColors.orange,
      footer: const DashboardSeeMoreLink(label: 'مشاهده گزارش کامل'),
      child: Center(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // آمار (سمت راست، دقیقاً کنار دونات)
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < items.length; i++)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(bottom: 16),
                      child: _DonutLegendRow(
                        color: _donutColors[i],
                        label:
                            (items[i] as Map<String, dynamic>)['label']
                                as String,
                        count:
                            (items[i] as Map<String, dynamic>)['count'] as int,
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 22),
              // دونات (سمت چپ)
              SizedBox.square(
                dimension: _donutSize,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        sectionsSpace: 3,
                        centerSpaceRadius: _donutSize / 2 - _ringThickness,
                        startDegreeOffset: -90,
                        borderData: FlBorderData(show: false),
                        sections: [
                          for (var i = 0; i < items.length; i++)
                            PieChartSectionData(
                              value: (items[i] as Map<String, dynamic>)['count']
                                  .toDouble(),
                              color: _donutColors[i],
                              radius: _ringThickness,
                              showTitle: false,
                            ),
                        ],
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '۴۳.۷٪',
                          style: MatchmakingDashboardTextStyles.kpiValue(25),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'نرخ موفقیت',
                          style: MatchmakingDashboardTextStyles.body(12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DonutLegendRow extends StatelessWidget {
  const _DonutLegendRow({
    required this.color,
    required this.label,
    required this.count,
  });

  final Color color;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 8),
        Text(label, style: MatchmakingDashboardTextStyles.body(12.5)),
        const SizedBox(width: 10),
        Text(
          MatchmakingDashboardTextStyles.fa(count),
          style: const TextStyle(
            fontFamily: MatchmakingDashboardTextStyles.fontFamily,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: MatchmakingDashboardColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
