import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_theme.dart';

class Sparkline extends StatelessWidget {
  const Sparkline({
    super.key,
    required this.values,
    this.color,
    this.height = 36,
  });

  final List<num> values;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final tone = color ?? TabanTheme.primary;
    if (values.isEmpty) {
      return SizedBox(height: height);
    }
    final spots = <FlSpot>[
      for (var i = 0; i < values.length; i++)
        FlSpot(i.toDouble(), values[i].toDouble()),
    ];
    if (spots.length == 1) {
      spots.add(FlSpot(1, spots.first.y));
    }
    var minY = spots.first.y;
    var maxY = spots.first.y;
    for (final spot in spots) {
      if (spot.y < minY) minY = spot.y;
      if (spot.y > maxY) maxY = spot.y;
    }
    final pad = (maxY - minY).abs() < 0.001 ? 1.0 : (maxY - minY) * 0.25;

    return SizedBox(
      height: height,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: LineChart(
          LineChartData(
            minX: 0,
            maxX: (spots.length - 1).toDouble(),
            minY: minY - pad,
            maxY: maxY + pad,
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
            titlesData: const FlTitlesData(show: false),
            lineTouchData: const LineTouchData(enabled: false),
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: true,
                color: tone,
                barWidth: 2,
                dotData: const FlDotData(show: false),
                belowBarData: BarAreaData(
                  show: true,
                  color: tone.withValues(alpha: 0.16),
                ),
              ),
            ],
          ),
          duration: Duration.zero,
        ),
      ),
    );
  }
}
