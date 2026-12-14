// lib/app/pages/system/components/multiple_line_chart.dart

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

class MultipleLineChart extends StatelessWidget {
  const MultipleLineChart({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(8),
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: 11,
          minY: 0,
          maxY: 40,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) {
              return FlLine(
                color: theme.colorScheme.outline.withOpacity(0.3),
                strokeWidth: 1,
                dashArray: [3, 3],
              );
            },
          ),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 10,
                reservedSize: 30,
                getTitlesWidget: (value, _) {
                  return Text(
                    '${value.toInt()}k',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 10,
                      color: theme.colorScheme.onTertiary,
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                reservedSize: 22,
                getTitlesWidget: (value, _) {
                  const months = [
                    'فر',
                    'ار',
                    'خ',
                    'ت',
                    'مر',
                    'ش',
                    'مه',
                    'آب',
                    'آذ',
                    'دی',
                    'به',
                    'اس',
                  ];
                  return Text(
                    months[value.toInt()],
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 10,
                      color: theme.colorScheme.onTertiary,
                    ),
                  );
                },
              ),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: const [
                FlSpot(0, 5),
                FlSpot(1, 10),
                FlSpot(2, 8),
                FlSpot(3, 15),
                FlSpot(4, 10),
                FlSpot(5, 20),
                FlSpot(6, 18),
                FlSpot(7, 25),
                FlSpot(8, 22),
                FlSpot(9, 30),
                FlSpot(10, 28),
                FlSpot(11, 35),
              ],
              isCurved: true,
              color: theme.colorScheme.primary,
              barWidth: 3,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: theme.colorScheme.primary.withOpacity(0.1),
              ),
            ),
            LineChartBarData(
              spots: const [
                FlSpot(0, 3),
                FlSpot(1, 8),
                FlSpot(2, 5),
                FlSpot(3, 12),
                FlSpot(4, 7),
                FlSpot(5, 15),
                FlSpot(6, 13),
                FlSpot(7, 20),
                FlSpot(8, 17),
                FlSpot(9, 25),
                FlSpot(10, 22),
                FlSpot(11, 30),
              ],
              isCurved: true,
              color: Colors.orange,
              barWidth: 3,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: Colors.orange.withOpacity(0.1),
              ),
            ),
          ],
          borderData: FlBorderData(show: false),
        ),
      ),
    );
  }
}
