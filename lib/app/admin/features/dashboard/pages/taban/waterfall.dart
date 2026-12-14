import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_theme.dart';

class WaterfallBar {
  const WaterfallBar({
    required this.label,
    required this.value,
    required this.kind,
  });

  final String label;
  final num value;
  final String kind;
}

class WaterfallChart extends StatelessWidget {
  const WaterfallChart({super.key, required this.bars, this.height = 220});

  final List<WaterfallBar> bars;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (bars.isEmpty) return SizedBox(height: height);
    final rods = <_Rod>[];
    var cursor = 0.0;
    for (final bar in bars) {
      final value = bar.value.toDouble() / 1000000;
      if (bar.kind == 'total') {
        rods.add(_Rod(bar.label, 0, value, TabanTheme.deep));
        cursor = value;
        continue;
      }
      final next = cursor + value;
      final from = math.min(cursor, next);
      final to = math.max(cursor, next);
      final color = value < 0 || bar.kind == 'negative'
          ? TabanTheme.red
          : TabanTheme.primary;
      rods.add(_Rod(bar.label, from, to == from ? to + 0.01 : to, color));
      cursor = next;
    }
    var minY = 0.0;
    var maxY = 1.0;
    for (final rod in rods) {
      if (rod.from < minY) minY = rod.from;
      if (rod.to > maxY) maxY = rod.to;
    }
    final pad = (maxY - minY) * 0.12;
    minY -= pad;
    maxY += pad;
    if (minY > 0) minY = 0;

    return SizedBox(
      height: height,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: BarChart(
          BarChartData(
            minY: minY,
            maxY: maxY,
            alignment: BarChartAlignment.spaceAround,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              getDrawingHorizontalLine: (_) => const FlLine(
                color: TabanTheme.border,
                strokeWidth: 1,
                dashArray: [4, 4],
              ),
            ),
            borderData: FlBorderData(show: false),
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
                  reservedSize: 36,
                  getTitlesWidget: (value, meta) => Text(
                    faMillionsCore(value * 1000000),
                    style: TabanTheme.ts(10, FontWeight.w600, TabanTheme.muted),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 36,
                  getTitlesWidget: (value, meta) {
                    final i = value.round();
                    if (i < 0 || i >= rods.length) {
                      return const SizedBox.shrink();
                    }
                    return SizedBox(
                      width: 52,
                      child: Text(
                        rods[i].label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TabanTheme.ts(
                          10,
                          FontWeight.w600,
                          TabanTheme.muted,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipColor: (_) => TabanTheme.text,
                getTooltipItem: (group, groupIndex, rod, rodIndex) {
                  final item = bars[groupIndex];
                  return BarTooltipItem(
                    '${item.label}\n${faMoney(item.value)}',
                    TabanTheme.ts(11, FontWeight.w600, Colors.white),
                  );
                },
              ),
            ),
            barGroups: [
              for (var i = 0; i < rods.length; i++)
                BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      fromY: rods[i].from,
                      toY: rods[i].to,
                      width: 18,
                      color: rods[i].color,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(4),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          duration: const Duration(milliseconds: 350),
        ),
      ),
    );
  }
}

class _Rod {
  const _Rod(this.label, this.from, this.to, this.color);

  final String label;
  final double from;
  final double to;
  final Color color;
}
