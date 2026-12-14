// lib/app/pages/system/components/general_earn_widget.dart

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

class GeneralEarnWidget extends StatelessWidget {
  const GeneralEarnWidget({
    super.key,
    required this.title,
    required this.subtitle,
    required this.count,
    this.color,
    this.icon,
    this.imagePath,
  });

  final String title;
  final String subtitle;
  final String count;
  final Color? color;
  final IconData? icon;
  final String? imagePath;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final _color = color ?? theme.colorScheme.primary;

    return Container(
      width: double.infinity,
      height: 170,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outline.withOpacity(0.15)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Top Section
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // آیکون یا تصویر
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: icon != null
                      ? Icon(icon, color: _color, size: 24)
                      : Text(
                          title.substring(0, 1),
                          style: TextStyle(
                            color: _color,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      style: textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onTertiary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '+۱۲٪',
                  style: const TextStyle(
                    color: Colors.green,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          // Bottom Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      count,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'فعالیت',
                      style: textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onTertiary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 3,
                child: SizedBox(
                  height: 45,
                  child: LineChart(_getChartData(theme, _color)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  LineChartData _getChartData(ThemeData theme, Color color) {
    return LineChartData(
      gridData: const FlGridData(show: false),
      titlesData: const FlTitlesData(show: false),
      borderData: FlBorderData(show: false),
      minX: 0,
      maxX: 100,
      minY: 0,
      maxY: 1000,
      lineBarsData: [
        LineChartBarData(
          spots: const [
            FlSpot(0, 350),
            FlSpot(10, 270),
            FlSpot(20, 330),
            FlSpot(35, 295),
            FlSpot(45, 620),
            FlSpot(57, 300),
            FlSpot(75, 650),
            FlSpot(100, 950),
          ],
          isCurved: true,
          color: color,
          barWidth: 2,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(show: true, color: color.withOpacity(0.15)),
        ),
      ],
    );
  }
}
