// lib/app/pages/dashboard/pages/_admin_metrics_dashboard/components/_trends_chart_card.dart

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_admin_metrics_constants.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_admin_metrics_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_admin_metrics_filter_pill.dart';

/// کارت نمودار خطی «نمودار روند معرفی‌ها و موفقیت»
class AdminMetricsTrendsChartCard extends StatelessWidget {
  const AdminMetricsTrendsChartCard({super.key});

  @override
  Widget build(BuildContext context) {
    final months = AdminMetricsSampleData.months;
    final successes = AdminMetricsSampleData.successes;
    final referrals = AdminMetricsSampleData.referrals;

    return AdminMetricsCard(
      title: 'نمودار روند معرفی‌ها و موفقیت',
      trailing: AdminMetricsFilterPill(
        label: '۶ ماه اخیر',
        options: ['۶ ماه اخیر', '۳ ماه اخیر', 'سال اخیر'],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: LineChart(
              _buildChart(months, referrals, successes),
              duration: const Duration(milliseconds: 400),
            ),
          ),
          const SizedBox(height: 16),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _LegendItem(color: AdminMetricsColors.green, label: 'موفقیت‌ها'),
              SizedBox(width: 28),
              _LegendItem(color: AdminMetricsColors.blue, label: 'معرفی‌ها'),
            ],
          ),
        ],
      ),
    );
  }

  LineChartData _buildChart(
    List<String> months,
    List<double> referrals,
    List<double> successes,
  ) {
    return LineChartData(
      minX: 0,
      maxX: (months.length - 1).toDouble(),
      minY: 0,
      maxY: 150,
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: 30,
        getDrawingHorizontalLine: (value) => FlLine(
          color: AdminMetricsColors.border.withValues(alpha: 0.8),
          strokeWidth: 1,
          dashArray: [4, 4],
        ),
      ),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 32,
            interval: 1,
            getTitlesWidget: (value, meta) {
              if (value < 0 || value > months.length - 1) {
                return const SizedBox.shrink();
              }
              return SideTitleWidget(
                meta: meta,
                space: 10,
                child: Text(
                  AdminMetricsTextStyles.fa(months[value.toInt()]),
                  style: AdminMetricsTextStyles.body(11.5),
                ),
              );
            },
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 36,
            interval: 30,
            getTitlesWidget: (value, meta) {
              if (value < 0 || value > 150) return const SizedBox.shrink();
              return SideTitleWidget(
                meta: meta,
                space: 10,
                child: Text(
                  AdminMetricsTextStyles.fa(value.toInt()),
                  style: AdminMetricsTextStyles.body(11),
                ),
              );
            },
          ),
        ),
      ),
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          getTooltipColor: (_) => AdminMetricsColors.textPrimary,
          tooltipBorderRadius: BorderRadius.circular(8),
          tooltipPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
          getTooltipItems: (spots) => spots
              .map(
                (spot) => LineTooltipItem(
                  AdminMetricsTextStyles.fa(spot.y.toInt()),
                  const TextStyle(
                    fontFamily: AdminMetricsTextStyles.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              )
              .toList(),
        ),
      ),
      lineBarsData: [
        _lineBar(
          spots: [
            for (var i = 0; i < referrals.length; i++)
              FlSpot(i.toDouble(), referrals[i]),
          ],
          color: AdminMetricsColors.blue,
        ),
        _lineBar(
          spots: [
            for (var i = 0; i < successes.length; i++)
              FlSpot(i.toDouble(), successes[i]),
          ],
          color: AdminMetricsColors.green,
        ),
      ],
    );
  }

  LineChartBarData _lineBar({
    required List<FlSpot> spots,
    required Color color,
  }) {
    return LineChartBarData(
      spots: spots,
      isCurved: true,
      curveSmoothness: 0.3,
      preventCurveOverShooting: true,
      color: color,
      barWidth: 2,
      isStrokeCapRound: true,
      dotData: FlDotData(
        show: true,
        getDotPainter: (spot, percent, bar, index) {
          final isLast = index == spots.length - 1;
          return FlDotCirclePainter(
            radius: isLast ? 4.2 : 3,
            color: AdminMetricsColors.white,
            strokeWidth: isLast ? 2.4 : 1.5,
            strokeColor: color,
          );
        },
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 7),
        Text(label, style: AdminMetricsTextStyles.body(12.5)),
      ],
    );
  }
}
