// Visual chart building blocks for the Taban center desk dashboard.
// Uses fl_chart + Admin UI Kit pastel tokens — no data tables.

import 'package:center_desk/center_desk.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/taban_dashboard_ui.dart';

class DeskChartPanel extends StatelessWidget {
  const DeskChartPanel({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.height = 280,
    this.dark = false,
  });

  final String title;
  final Widget child;
  final Widget? trailing;
  final double height;
  /// Hatef-style dark analytics card for the trend chart.
  final bool dark;

  @override
  Widget build(BuildContext context) {
    if (!dark) {
      return TabanPanel(
        height: height,
        accent: TabanDash.teal,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: AdminText.ts(14.5, FontWeight.w800, TabanDash.ink),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 12),
            Expanded(child: child),
          ],
        ),
      );
    }

    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(TabanDash.radiusLg),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color(0xFF0E2A2A),
            Color(0xFF0B1F2A),
            Color(0xFF12353A),
          ],
        ),
        boxShadow: TabanDash.floatLift(TabanDash.forestDeep),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(TabanDash.radiusLg),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: AdminText.ts(14.5, FontWeight.w800, Colors.white),
                    ),
                  ),
                  ?trailing,
                ],
              ),
              const SizedBox(height: 12),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

class DeskTrendToggle extends StatelessWidget {
  const DeskTrendToggle({
    super.key,
    required this.days,
    required this.onChanged,
  });

  final int days;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget chip(int value, String label) {
      final selected = days == value;
      return InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => onChanged(value),
        child: AnimatedContainer(
          duration: AdminTokens.animFast,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? TabanDash.wash(TabanDash.forest, 0.18)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? TabanDash.forest : TabanDash.line,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: AdminTokens.font,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? TabanDash.forest : TabanDash.muted,
            ),
          ),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        chip(7, DeskStrings.days7),
        const SizedBox(width: 6),
        chip(30, DeskStrings.days30),
      ],
    );
  }
}

class DeskTrendChart extends StatelessWidget {
  const DeskTrendChart({
    super.key,
    required this.points,
    this.dark = false,
  });

  final List<DeskTrendPoint> points;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final muted = dark ? Colors.white60 : AdminTokens.muted;
    final apptColor = dark ? const Color(0xFF5EEAD4) : TabanDash.teal;
    final revColor = dark ? const Color(0xFF86EFAC) : TabanDash.forest;

    if (points.isEmpty) {
      return Center(
        child: Text(
          'داده‌ای برای روند نیست',
          style: TextStyle(
            fontFamily: AdminTokens.font,
            color: muted,
          ),
        ),
      );
    }

    final apptMax = points
        .map((e) => e.appointments)
        .fold<int>(0, (a, b) => a > b ? a : b)
        .toDouble();
    final revMax = points
        .map((e) => e.revenue)
        .fold<int>(0, (a, b) => a > b ? a : b)
        .toDouble();
    // Normalize revenue onto appointment scale for dual-series readability.
    final scale = (revMax <= 0 || apptMax <= 0) ? 1.0 : (apptMax / revMax);
    final maxY = (apptMax <= 0 ? 4.0 : apptMax * 1.25).clamp(4.0, 100000.0);

    return Column(
      children: [
        Expanded(
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: (points.length - 1).toDouble().clamp(1, 100),
              minY: 0,
              maxY: maxY,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: maxY / 4,
                getDrawingHorizontalLine: (value) => FlLine(
                  color: (dark ? Colors.white : AdminTokens.border)
                      .withValues(alpha: dark ? 0.12 : 0.85),
                  strokeWidth: 1,
                  dashArray: const [4, 4],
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
                    reservedSize: 28,
                    getTitlesWidget: (value, meta) => Text(
                      CommerceFormat.qty(value.toInt()),
                      style: TextStyle(
                        fontFamily: AdminTokens.font,
                        fontSize: 10,
                        color: muted,
                      ),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 22,
                    interval: points.length > 14 ? 4 : 1,
                    getTitlesWidget: (value, meta) {
                      final i = value.round();
                      if (i < 0 || i >= points.length) {
                        return const SizedBox.shrink();
                      }
                      final raw = points[i].date;
                      final label = raw.length >= 10 ? raw.substring(5) : raw;
                      return Text(
                        label,
                        style: TextStyle(
                          fontFamily: AdminTokens.font,
                          fontSize: 10,
                          color: muted,
                        ),
                      );
                    },
                  ),
                ),
              ),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) =>
                      dark ? const Color(0xFF12353A) : AdminTokens.ink,
                  getTooltipItems: (spots) => spots.map((spot) {
                    final i = spot.x.round().clamp(0, points.length - 1);
                    final p = points[i];
                    final isAppt = spot.barIndex == 0;
                    final text = isAppt
                        ? 'نوبت: ${CommerceFormat.qty(p.appointments)}'
                        : 'درآمد: ${CommerceFormat.money(p.revenue)}';
                    return LineTooltipItem(
                      text,
                      const TextStyle(
                        fontFamily: AdminTokens.font,
                        fontSize: 11,
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    );
                  }).toList(),
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: [
                    for (var i = 0; i < points.length; i++)
                      FlSpot(i.toDouble(), points[i].appointments.toDouble()),
                  ],
                  isCurved: true,
                  color: apptColor,
                  barWidth: 2.6,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    color: apptColor.withValues(alpha: dark ? 0.22 : 0.14),
                  ),
                ),
                LineChartBarData(
                  spots: [
                    for (var i = 0; i < points.length; i++)
                      FlSpot(
                        i.toDouble(),
                        (points[i].revenue * scale).toDouble(),
                      ),
                  ],
                  isCurved: true,
                  color: revColor,
                  barWidth: 2.4,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    color: revColor.withValues(alpha: dark ? 0.18 : 0.12),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _LegendDot(color: apptColor, label: 'نوبت', light: dark),
            const SizedBox(width: 18),
            _LegendDot(color: revColor, label: 'درآمد', light: dark),
          ],
        ),
      ],
    );
  }
}

class DeskStatusDonut extends StatelessWidget {
  const DeskStatusDonut({super.key, required this.status});

  final DeskSessionStatusBreakdown status;

  static const _colors = [
    TabanDash.teal,
    TabanDash.forest,
    TabanDash.amber,
    TabanDash.coral,
  ];

  @override
  Widget build(BuildContext context) {
    final items = [
      ('تأییدشده', status.confirmed),
      ('انجام‌شده', status.completed),
      ('لغو', status.canceled),
      ('عدم حضور', status.noShow),
    ];
    final total = status.total;

    return Row(
      children: [
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  centerSpaceRadius: 48,
                  sectionsSpace: 2,
                  startDegreeOffset: -90,
                  sections: [
                    for (var i = 0; i < items.length; i++)
                      PieChartSectionData(
                        value: items[i].$2 <= 0 && total == 0
                            ? 1
                            : items[i].$2.toDouble().clamp(0, 1e9),
                        color: total == 0
                            ? AdminTokens.border
                            : _colors[i],
                        radius: 18,
                        showTitle: false,
                      ),
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    CommerceFormat.qty(total),
                    style: const TextStyle(
                      fontFamily: AdminTokens.font,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AdminTokens.ink,
                    ),
                  ),
                  const Text(
                    'کل جلسات',
                    style: TextStyle(
                      fontFamily: AdminTokens.font,
                      fontSize: 11,
                      color: AdminTokens.muted,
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
              for (var i = 0; i < items.length; i++) ...[
                _DonutLegend(
                  color: _colors[i],
                  label: items[i].$1,
                  count: items[i].$2,
                ),
                if (i != items.length - 1) const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class DeskOccupancyBars extends StatelessWidget {
  const DeskOccupancyBars({
    super.key,
    required this.title,
    required this.bars,
    this.accent = AdminTokens.teal,
  });

  final String title;
  final List<DeskOccupancyBar> bars;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return DeskChartPanel(
      title: title,
      height: bars.isEmpty ? 160 : (120.0 + bars.length * 36).clamp(160, 320),
      child: bars.isEmpty
          ? const Center(
              child: Text(
                'امروز اشغالی ثبت نشده',
                style: TextStyle(
                  fontFamily: AdminTokens.font,
                  color: AdminTokens.muted,
                ),
              ),
            )
          : ListView.separated(
              physics: const NeverScrollableScrollPhysics(),
              itemCount: bars.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final bar = bars[i];
                final pct = (bar.pct / 100).clamp(0.0, 1.0);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            bar.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AdminTokens.font,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AdminTokens.ink,
                            ),
                          ),
                        ),
                        Text(
                          '${CommerceFormat.qty(bar.pct.round())}٪',
                          style: TextStyle(
                            fontFamily: AdminTokens.font,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: pct,
                        minHeight: 9,
                        backgroundColor: accent.withValues(alpha: 0.12),
                        color: accent,
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}

class DeskAlertsCard extends StatelessWidget {
  const DeskAlertsCard({super.key, required this.alerts});

  final DeskAlerts alerts;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        DeskStrings.unpaidSessions,
        alerts.unpaidSessions,
        Icons.payments_outlined,
        KpiTone.orange,
      ),
      (
        DeskStrings.unsignedConsents,
        alerts.unsignedConsents,
        Icons.fact_check_outlined,
        KpiTone.purple,
      ),
      (
        DeskStrings.openClinicalNotes,
        alerts.openClinicalNotes,
        Icons.note_alt_outlined,
        KpiTone.teal,
      ),
    ];

    return DeskChartPanel(
      title: DeskStrings.alertsTitle,
      height: 168,
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AdminTokens.card,
                  borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
                  border: Border.all(color: AdminTokens.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(items[i].$3, size: 18, color: AdminTokens.rowIcon),
                    const Spacer(),
                    Text(
                      CommerceFormat.qty(items[i].$2),
                      style: const TextStyle(
                        fontFamily: AdminTokens.font,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AdminTokens.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      items[i].$1,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AdminTokens.font,
                        fontSize: 11.5,
                        color: AdminTokens.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
    this.light = false,
  });

  final Color color;
  final String label;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontFamily: AdminTokens.font,
            fontSize: 12,
            color: light ? Colors.white70 : AdminTokens.muted,
          ),
        ),
      ],
    );
  }
}

class _DonutLegend extends StatelessWidget {
  const _DonutLegend({
    required this.color,
    required this.label,
    required this.count,
  });

  final Color color;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: AdminTokens.font,
              fontSize: 12,
              color: AdminTokens.ink,
            ),
          ),
        ),
        Text(
          CommerceFormat.qty(count),
          style: const TextStyle(
            fontFamily: AdminTokens.font,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AdminTokens.ink,
          ),
        ),
      ],
    );
  }
}
