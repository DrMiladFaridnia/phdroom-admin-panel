import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_theme.dart';

class StackSegment {
  const StackSegment({
    required this.value,
    required this.color,
    required this.label,
  });

  final num value;
  final Color color;
  final String label;
}

class StackedBarGroup {
  const StackedBarGroup({required this.label, required this.segments});

  final String label;
  final List<StackSegment> segments;
}

class StackedBarChart extends StatelessWidget {
  const StackedBarChart({
    super.key,
    required this.groups,
    this.height = 210,
    this.capacity,
    this.capacityLabel = 'ظرفیت',
  });

  final List<StackedBarGroup> groups;
  final double height;
  final double? capacity;
  final String capacityLabel;

  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty) return SizedBox(height: height);
    var maxY = 0.0;
    final legend = <String, Color>{};
    for (final group in groups) {
      var sum = 0.0;
      for (final segment in group.segments) {
        sum += segment.value.toDouble();
        legend.putIfAbsent(segment.label, () => segment.color);
      }
      if (sum > maxY) maxY = sum;
    }
    if (capacity != null && capacity! > maxY) maxY = capacity!;
    if (maxY <= 0) maxY = 4;
    final top = maxY * 1.18;
    final interval = groups.length > 10
        ? (groups.length / 6).ceilToDouble()
        : 1.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: height,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: BarChart(
              BarChartData(
                maxY: top,
                minY: 0,
                alignment: BarChartAlignment.spaceAround,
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
                    if (capacity != null && capacity! > 0)
                      HorizontalLine(
                        y: capacity!,
                        color: TabanTheme.orange,
                        strokeWidth: 1.3,
                        dashArray: const [5, 4],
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
                      reservedSize: 28,
                      interval: top / 4,
                      getTitlesWidget: (value, meta) => Text(
                        faNum(value),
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
                      reservedSize: 26,
                      interval: interval,
                      getTitlesWidget: (value, meta) {
                        final i = value.round();
                        if (i < 0 || i >= groups.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            groups[i].label,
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
                      final item = groups[groupIndex];
                      final parts = [
                        for (final segment in item.segments)
                          if (segment.value > 0)
                            '${segment.label} ${faNum(segment.value)}',
                      ];
                      return BarTooltipItem(
                        parts.join('\n'),
                        TabanTheme.ts(11, FontWeight.w600, Colors.white),
                      );
                    },
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < groups.length; i++) _group(i, groups[i]),
                ],
              ),
              duration: const Duration(milliseconds: 350),
            ),
          ),
        ),
        const SizedBox(height: 8),
        TabanLegend(
          items: [
            for (final e in legend.entries) TabanLegendItem(e.value, e.key),
            if (capacity != null && capacity! > 0)
              TabanLegendItem(TabanTheme.orange, capacityLabel),
          ],
        ),
      ],
    );
  }

  BarChartGroupData _group(int index, StackedBarGroup group) {
    var cursor = 0.0;
    final stacks = <BarChartRodStackItem>[];
    for (final segment in group.segments) {
      final next = cursor + segment.value.toDouble();
      if (segment.value > 0) {
        stacks.add(BarChartRodStackItem(cursor, next, segment.color));
      }
      cursor = next;
    }
    if (stacks.isEmpty) {
      stacks.add(BarChartRodStackItem(0, 0.01, TabanTheme.border));
      cursor = 0.01;
    }
    return BarChartGroupData(
      x: index,
      barRods: [
        BarChartRodData(
          toY: cursor,
          width: groups.length > 16 ? 8 : 14,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          rodStackItems: stacks,
          color: stacks.last.color ?? TabanTheme.primary,
        ),
      ],
    );
  }
}
