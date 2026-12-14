import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_theme.dart';

class AreaSpot {
  const AreaSpot(this.x, this.y, {this.label});

  final double x;
  final double y;
  final String? label;
}

class AreaLineSeries {
  const AreaLineSeries({
    required this.name,
    required this.color,
    required this.spots,
    this.dashed = false,
    this.fill = true,
  });

  final String name;
  final Color color;
  final List<AreaSpot> spots;
  final bool dashed;
  final bool fill;
}

class AreaLineChart extends StatelessWidget {
  const AreaLineChart({
    super.key,
    required this.series,
    this.height = 210,
    this.formatY,
    this.formatX,
    this.targetY,
  });

  final List<AreaLineSeries> series;
  final double height;
  final String Function(double value)? formatY;
  final String Function(double value)? formatX;
  final double? targetY;

  @override
  Widget build(BuildContext context) {
    final drawn = series.where((s) => s.spots.isNotEmpty).toList();
    if (drawn.isEmpty) return SizedBox(height: height);
    var minX = drawn.first.spots.first.x;
    var maxX = minX;
    var maxY = 0.0;
    final labels = <double, String>{};
    for (final item in drawn) {
      for (final spot in item.spots) {
        if (spot.x < minX) minX = spot.x;
        if (spot.x > maxX) maxX = spot.x;
        if (spot.y > maxY) maxY = spot.y;
        if (spot.label != null) labels[spot.x] = spot.label!;
      }
    }
    if (targetY != null && targetY! > maxY) maxY = targetY!;
    if (maxX <= minX) maxX = minX + 1;
    if (maxY <= 0) maxY = 1;
    final top = maxY * 1.12;
    final span = maxX - minX;
    final xInterval = span > 16 ? (span / 6).ceilToDouble() : 1.0;

    String yText(double value) => formatY?.call(value) ?? faNum(value);
    String xText(double value) {
      final custom = formatX?.call(value);
      if (custom != null) return custom;
      return labels[value] ?? faNum(value);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: height,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: LineChart(
              LineChartData(
                minX: minX,
                maxX: maxX,
                minY: 0,
                maxY: top,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: top / 4,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: TabanTheme.border,
                    strokeWidth: 1,
                    dashArray: const [4, 4],
                  ),
                ),
                borderData: FlBorderData(show: false),
                extraLinesData: ExtraLinesData(
                  horizontalLines: [
                    if (targetY != null)
                      HorizontalLine(
                        y: targetY!,
                        color: TabanTheme.orange,
                        strokeWidth: 1.4,
                        dashArray: const [5, 4],
                        label: HorizontalLineLabel(
                          show: true,
                          alignment: Alignment.topLeft,
                          style: TabanTheme.ts(
                            10,
                            FontWeight.w700,
                            TabanTheme.orange,
                          ),
                          labelResolver: (_) => 'هدف',
                        ),
                      ),
                  ],
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 42,
                      interval: top / 4,
                      getTitlesWidget: (value, meta) => Text(
                        yText(value),
                        style: TabanTheme.ts(
                          10,
                          FontWeight.w600,
                          TabanTheme.muted,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      interval: xInterval,
                      getTitlesWidget: (value, meta) => Text(
                        xText(value),
                        style: TabanTheme.ts(
                          10,
                          FontWeight.w600,
                          TabanTheme.muted,
                        ),
                      ),
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => TabanTheme.text,
                    getTooltipItems: (spots) => spots.map((spot) {
                      final name = drawn[spot.barIndex].name;
                      return LineTooltipItem(
                        '$name: ${yText(spot.y)}',
                        TabanTheme.ts(11, FontWeight.w600, Colors.white),
                      );
                    }).toList(),
                  ),
                ),
                lineBarsData: [
                  for (final item in drawn)
                    LineChartBarData(
                      spots: [
                        for (final spot in item.spots) FlSpot(spot.x, spot.y),
                      ],
                      isCurved: true,
                      color: item.color,
                      barWidth: 2.4,
                      dashArray: item.dashed ? const [6, 4] : null,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: item.fill,
                        color: item.color.withValues(alpha: 0.14),
                      ),
                    ),
                ],
              ),
              duration: const Duration(milliseconds: 350),
            ),
          ),
        ),
        const SizedBox(height: 8),
        TabanLegend(
          items: [
            for (final item in drawn) TabanLegendItem(item.color, item.name),
            if (targetY != null)
              const TabanLegendItem(TabanTheme.orange, 'هدف'),
          ],
        ),
      ],
    );
  }
}
