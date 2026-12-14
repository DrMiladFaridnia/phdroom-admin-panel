import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_theme.dart';

class DonutSlice {
  const DonutSlice({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final num value;
  final Color color;
}

class DonutChart extends StatelessWidget {
  const DonutChart({
    super.key,
    required this.slices,
    required this.centerValue,
    this.centerLabel = '',
    this.height = 180,
  });

  final List<DonutSlice> slices;
  final String centerValue;
  final String centerLabel;
  final double height;

  @override
  Widget build(BuildContext context) {
    final visible = slices.where((s) => s.value > 0).toList();
    final total = slices.fold<num>(0, (sum, s) => sum + s.value);
    return SizedBox(
      height: height,
      child: Row(
        children: [
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    centerSpaceRadius: 42,
                    sectionsSpace: 2,
                    startDegreeOffset: -90,
                    sections: [
                      if (visible.isEmpty)
                        PieChartSectionData(
                          value: 1,
                          color: TabanTheme.border,
                          radius: 16,
                          showTitle: false,
                        )
                      else
                        for (final slice in visible)
                          PieChartSectionData(
                            value: slice.value.toDouble(),
                            color: slice.color,
                            radius: 16,
                            showTitle: false,
                          ),
                    ],
                  ),
                  duration: const Duration(milliseconds: 350),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      centerValue,
                      style: TabanTheme.ts(
                        20,
                        FontWeight.w800,
                        TabanTheme.text,
                      ),
                    ),
                    if (centerLabel.isNotEmpty)
                      Text(
                        centerLabel,
                        style: TabanTheme.ts(
                          11,
                          FontWeight.w500,
                          TabanTheme.muted,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < slices.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  _LegendLine(
                    color: slices[i].color,
                    label: slices[i].label,
                    value: slices[i].value,
                    total: total,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendLine extends StatelessWidget {
  const _LegendLine({
    required this.color,
    required this.label,
    required this.value,
    required this.total,
  });

  final Color color;
  final String label;
  final num value;
  final num total;

  @override
  Widget build(BuildContext context) {
    final pct = total <= 0 ? 0 : (value / total) * 100;
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TabanTheme.ts(12, FontWeight.w600, TabanTheme.text),
          ),
        ),
        Text(
          faNum(value),
          style: TabanTheme.ts(12, FontWeight.w700, TabanTheme.text),
        ),
        const SizedBox(width: 4),
        Text(
          '${faNum(pct)}٪',
          style: TabanTheme.ts(11, FontWeight.w500, TabanTheme.muted),
        ),
      ],
    );
  }
}
