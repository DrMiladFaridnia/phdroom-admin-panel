// lib/app/pages/dashboard/pages/_matchmaking_dashboard/components/_performance_chart_card.dart

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/matchmaking/pages/components/_dashboard_constants.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/components/_dashboard_card.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/components/_filter_pill.dart';

const List<String> _months = [
  'آذر',
  'دی',
  'بهمن',
  'اسفند',
  'فروردین',
  'اردیبهشت',
];
const List<double> _successful = [4, 6, 5, 9, 11, 14];
const List<double> _done = [8, 12, 10, 16, 22, 32];

class PerformanceChartCard extends StatelessWidget {
  const PerformanceChartCard({super.key});

  @override
  Widget build(BuildContext context) {
    final showLegend = true;
    return DashboardCard(
      title: 'نمودار عملکرد من',
      icon: IconsaxPlusLinear.chart_2,
      iconColor: MatchmakingDashboardColors.purple,
      trailing: const DashboardFilterPill(
        label: '۶ ماه اخیر',
        options: ['۶ ماه اخیر', 'سال اخیر', '۳ ماه اخیر', 'ماه جاری'],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(top: 14),
              child: LineChart(_buildChartData()),
            ),
          ),
          if (showLegend) ...[const SizedBox(height: 14), const _ChartLegend()],
        ],
      ),
    );
  }

  LineChartData _buildChartData() {
    return LineChartData(
      minX: 0,
      maxX: 5,
      minY: 0,
      maxY: 36,
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: 9,
        getDrawingHorizontalLine: (value) => FlLine(
          color: MatchmakingDashboardColors.border,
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
            reservedSize: 30,
            interval: 1,
            getTitlesWidget: (value, meta) {
              if (value < 0 || value > 5 || value % 1 != 0) {
                return const SizedBox.shrink();
              }
              return SideTitleWidget(
                meta: meta,
                space: 10,
                child: Text(
                  MatchmakingDashboardTextStyles.fa(_months[value.toInt()]),
                  style: MatchmakingDashboardTextStyles.body(11.5),
                ),
              );
            },
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 34,
            interval: 9,
            getTitlesWidget: (value, meta) {
              if (value < 0 || value > 36) return const SizedBox.shrink();
              return SideTitleWidget(
                meta: meta,
                space: 8,
                child: Text(
                  MatchmakingDashboardTextStyles.fa(value.toInt()),
                  style: MatchmakingDashboardTextStyles.body(11),
                ),
              );
            },
          ),
        ),
      ),
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          getTooltipColor: (_) => MatchmakingDashboardColors.textPrimary,
          tooltipBorderRadius: BorderRadius.circular(8),
          tooltipPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 6,
          ),
          getTooltipItems: (touchedSpots) => touchedSpots
              .map(
                (spot) => LineTooltipItem(
                  MatchmakingDashboardTextStyles.fa(spot.y.toInt()),
                  const TextStyle(
                    fontFamily: MatchmakingDashboardTextStyles.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              )
              .toList(),
        ),
      ),
      lineBarsData: [
        LineChartBarData(
          spots: [
            for (var i = 0; i < _done.length; i++)
              FlSpot(i.toDouble(), _done[i]),
          ],
          isCurved: true,
          curveSmoothness: 0.35,
          color: MatchmakingDashboardColors.purple,
          barWidth: 2.5,
          isStrokeCapRound: true,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, bar, index) {
              final isLast = index == _done.length - 1;
              return FlDotCirclePainter(
                radius: isLast ? 4.5 : 3,
                color: MatchmakingDashboardColors.white,
                strokeWidth: isLast ? 2.5 : 1.5,
                strokeColor: MatchmakingDashboardColors.purple,
              );
            },
          ),
        ),
        LineChartBarData(
          spots: [
            for (var i = 0; i < _successful.length; i++)
              FlSpot(i.toDouble(), _successful[i]),
          ],
          isCurved: true,
          curveSmoothness: 0.35,
          color: MatchmakingDashboardColors.green,
          barWidth: 2.5,
          isStrokeCapRound: true,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, bar, index) {
              final isLast = index == _successful.length - 1;
              return FlDotCirclePainter(
                radius: isLast ? 4.5 : 3,
                color: MatchmakingDashboardColors.white,
                strokeWidth: isLast ? 2.5 : 1.5,
                strokeColor: MatchmakingDashboardColors.green,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ChartLegend extends StatelessWidget {
  const _ChartLegend();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: const [
        _LegendItem(
          color: MatchmakingDashboardColors.green,
          label: 'معرفی‌های موفق',
        ),
        SizedBox(width: 24),
        _LegendItem(
          color: MatchmakingDashboardColors.purple,
          label: 'معرفی‌های انجام شده',
        ),
      ],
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
          width: 8,
          height: 8,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 6),
        Text(label, style: MatchmakingDashboardTextStyles.body(12)),
      ],
    );
  }
}
