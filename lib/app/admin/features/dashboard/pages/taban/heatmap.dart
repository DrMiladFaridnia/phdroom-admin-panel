import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_theme.dart';

class HeatRowData {
  const HeatRowData({
    required this.label,
    required this.values,
    this.today = false,
  });

  final String label;
  final List<int> values;
  final bool today;
}

class Heatmap extends StatelessWidget {
  const Heatmap({
    super.key,
    required this.hours,
    required this.rows,
    this.peakHour,
    this.peakDay,
  });

  final List<int> hours;
  final List<HeatRowData> rows;
  final int? peakHour;
  final String? peakDay;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty || hours.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        const labelW = 58.0;
        const cell = 26.0;
        final chartW = hours.length * cell;
        final width = labelW + chartW;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: width < constraints.maxWidth ? constraints.maxWidth : width,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const SizedBox(width: labelW),
                    for (final hour in hours)
                      SizedBox(
                        width: cell,
                        child: Text(
                          faNum(hour),
                          textAlign: TextAlign.center,
                          style: TabanTheme.ts(
                            9,
                            FontWeight.w600,
                            TabanTheme.muted,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                for (final row in rows) ...[
                  Row(
                    children: [
                      SizedBox(
                        width: labelW,
                        child: Text(
                          row.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TabanTheme.ts(
                            11,
                            FontWeight.w700,
                            row.today ? TabanTheme.deep : TabanTheme.text,
                          ),
                        ),
                      ),
                      for (var i = 0; i < hours.length; i++)
                        _Cell(
                          pct: i < row.values.length ? row.values[i] : 0,
                          hour: hours[i],
                          day: row.label,
                          peak: row.label == peakDay && hours[i] == peakHour,
                          today: row.today,
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      'کم',
                      style: TabanTheme.ts(
                        10,
                        FontWeight.w600,
                        TabanTheme.muted,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 88,
                      height: 8,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(99),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFE7F6EF), TabanTheme.deep],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'زیاد',
                      style: TabanTheme.ts(
                        10,
                        FontWeight.w600,
                        TabanTheme.muted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.pct,
    required this.hour,
    required this.day,
    required this.peak,
    required this.today,
  });

  final int pct;
  final int hour;
  final String day;
  final bool peak;
  final bool today;

  @override
  Widget build(BuildContext context) {
    final t = (pct.clamp(0, 100)) / 100;
    final color =
        Color.lerp(const Color(0xFFE7F6EF), TabanTheme.deep, t) ??
        TabanTheme.mint;
    return Tooltip(
      message: '$day ${faNum(hour)} · ${faNum(pct)}٪',
      child: Container(
        width: 22,
        height: 22,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: peak
                ? TabanTheme.orange
                : today
                ? TabanTheme.primary.withValues(alpha: 0.45)
                : Colors.transparent,
            width: peak ? 1.6 : 1,
          ),
        ),
      ),
    );
  }
}
