// کارت‌های مشترک داشبورد متقاضی — دسکتاپ و صفحهٔ اصلی موبایل یک شکل.
// مسیر مارپیچ، مرحلهٔ بعدی، این هفته من.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:persian_number_utility/persian_number_utility.dart';

import 'package:smart_admin_app/shared/matchmaking/pages/_applicant_dashboard/applicant_dashboard_models.dart';

abstract final class _Aj {
  static const card = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1B2437);
  static const muted = Color(0xFF6E7A8A);
  static const faint = Color(0xFF9AA6B5);
  static const teal = Color(0xFF099CA6);
  static const peachSoft = Color(0xFFFFF4EC);
  static const peach = Color(0xFFE8895C);
  static const orange = Color(0xFFE9783A);
  static const blue = Color(0xFF2F69FF);
  static const green = Color(0xFF1FBF86);
  static const shadow = BoxShadow(
    color: Color(0x0D102033),
    blurRadius: 12,
    offset: Offset(0, 6),
  );
}

String _fa(dynamic value) => value.toString().toPersianDigit();

double _unit(num value) {
  final d = value.toDouble();
  if (d > 1) return (d / 100).clamp(0, 1).toDouble();
  return d.clamp(0, 1).toDouble();
}

TextStyle _t(double size, FontWeight w, Color c, {double height = 1.35}) =>
    TextStyle(
      fontFamily: 'Vazirmatn',
      fontSize: size,
      fontWeight: w,
      color: c,
      height: height,
    );

void _go(BuildContext context, String? route) {
  final path = route?.trim() ?? '';
  if (path.isEmpty) return;
  context.go(path);
}

class _AjCard extends StatelessWidget {
  const _AjCard({
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color = _Aj.card,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [_Aj.shadow],
      ),
      padding: padding,
      child: child,
    );
  }
}

class _AjCta extends StatelessWidget {
  const _AjCta({
    required this.label,
    required this.onTap,
    this.bg = _Aj.blue,
    this.fg = Colors.white,
  });

  final String label;
  final VoidCallback onTap;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(13, FontWeight.w800, fg),
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.arrow_back_rounded, size: 16, color: fg),
            ],
          ),
        ),
      ),
    );
  }
}

/// مسیر آشنایی مارپیچ — عین داشبورد دسکتاپ.
class ApplicantRoadmapCard extends StatelessWidget {
  const ApplicantRoadmapCard({super.key, required this.workflow});

  final ApplicantWorkflow workflow;

  @override
  Widget build(BuildContext context) {
    return _AjCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('مسیر آشنایی من', style: _t(16, FontWeight.w900, _Aj.ink)),
          const SizedBox(height: 6),
          if (workflow.stages.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Text(
                'مسیر آشنایی هنوز برای تو ساخته نشده.',
                style: _t(13, FontWeight.w600, _Aj.muted),
              ),
            )
          else
            _Roadmap(stages: workflow.stages),
        ],
      ),
    );
  }
}

/// کارت نارنجی «مرحله بعدی تو» — عین داشبورد دسکتاپ.
class ApplicantNextStepCard extends StatelessWidget {
  const ApplicantNextStepCard({super.key, required this.data});

  final ApplicantNextStep data;

  @override
  Widget build(BuildContext context) {
    if (data.empty && data.title.isEmpty) return const SizedBox.shrink();
    return _AjCard(
      color: _Aj.peachSoft,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFE4D4),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.adjust_rounded,
                  size: 15,
                  color: _Aj.peach,
                ),
              ),
              const SizedBox(width: 6),
              Text(data.eyebrow, style: _t(12.5, FontWeight.w700, _Aj.peach)),
            ],
          ),
          const SizedBox(height: 12),
          Text(data.title, style: _t(18, FontWeight.w900, _Aj.ink, height: 1.4)),
          if (data.detail.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              data.detail,
              style: _t(12, FontWeight.w500, _Aj.muted, height: 1.45),
            ),
          ],
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: _unit(data.progress),
              minHeight: 7,
              backgroundColor: Colors.white,
              color: _Aj.orange,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (data.progressLabel.isNotEmpty)
                Flexible(
                  child: Text(
                    _fa(data.progressLabel),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(11.5, FontWeight.w800, _Aj.ink),
                  ),
                ),
              const Spacer(),
              if (data.durationLabel.isNotEmpty) ...[
                const Icon(Icons.schedule_rounded, size: 14, color: _Aj.faint),
                const SizedBox(width: 4),
                Text(
                  _fa(data.durationLabel),
                  style: _t(11.5, FontWeight.w600, _Aj.muted),
                ),
              ],
            ],
          ),
          if (data.cta.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            _AjCta(
              label: data.cta,
              bg: _Aj.orange,
              onTap: () => _go(context, data.route),
            ),
          ],
        ],
      ),
    );
  }
}

/// کارت «این هفته من» — عین داشبورد دسکتاپ + مشاهده برنامه.
class ApplicantWeekCard extends StatelessWidget {
  const ApplicantWeekCard({
    super.key,
    required this.data,
    required this.calendarLabel,
    required this.calendarRoute,
  });

  final ApplicantWeek data;
  final String calendarLabel;
  final String calendarRoute;

  @override
  Widget build(BuildContext context) {
    final scheduleLabel =
        calendarLabel.trim().isEmpty ? 'مشاهده برنامه' : calendarLabel.trim();
    return _AjCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(data.title, style: _t(16, FontWeight.w900, _Aj.ink)),
              ),
              if (data.monthLabel.isNotEmpty)
                Text(
                  _fa(data.monthLabel),
                  style: _t(12, FontWeight.w700, _Aj.muted),
                ),
            ],
          ),
          if (data.days.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                for (final day in data.days)
                  Expanded(child: _DayCell(day: day)),
              ],
            ),
          ],
          if (data.events.isNotEmpty) ...[
            const SizedBox(height: 14),
            for (var i = 0; i < data.events.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _WeekEventTile(event: data.events[i], index: i),
            ],
          ],
          if (calendarRoute.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.center,
              child: InkWell(
                onTap: () => _go(context, calendarRoute),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.calendar_month_outlined,
                        size: 16,
                        color: _Aj.teal,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        scheduleLabel,
                        style: _t(12.5, FontWeight.w700, _Aj.teal),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.arrow_back_rounded,
                        size: 15,
                        color: _Aj.teal,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── مسیر مارپیچ ─────────────────────────────────────────────

class _Spot {
  const _Spot(this.center, {required this.labelAbove, required this.row});
  final Offset center;
  final bool labelAbove;
  final int row;
}

class _RoadLayout {
  const _RoadLayout({
    required this.spots,
    required this.height,
    required this.rowYs,
    required this.railLeft,
    required this.railRight,
    required this.perRow,
  });

  final List<_Spot> spots;
  final double height;
  final List<double> rowYs;
  final double railLeft;
  final double railRight;
  final int perRow;
}

const int _kRoadPerRow = 3;

/// عرض برچسب طوری که روی موبایل با همسایه‌ها همپوشانی نکند.
double _roadLabelWidth(_RoadLayout layout) {
  var minGap = (layout.railRight - layout.railLeft) /
      math.max(1, layout.perRow - 1);
  for (var i = 0; i < layout.spots.length - 1; i++) {
    if (layout.spots[i].row != layout.spots[i + 1].row) continue;
    final d =
        (layout.spots[i].center.dx - layout.spots[i + 1].center.dx).abs();
    if (d > 0 && d < minGap) minGap = d;
  }
  // کمی فاصلهٔ افقی بین برچسب‌های مجاور
  return (minGap * 0.82).clamp(66.0, 116.0);
}

_RoadLayout _buildRoad(int n, double width) {
  if (n <= 0) {
    return const _RoadLayout(
      spots: [],
      height: 72,
      rowYs: [],
      railLeft: 40,
      railRight: 200,
      perRow: _kRoadPerRow,
    );
  }

  const per = _kRoadPerRow;
  final rows = (n + per - 1) ~/ per;
  final narrow = width < 380;
  final topY = narrow ? 52.0 : 44.0;
  final gap = narrow ? 108.0 : 92.0;
  final rowYs = [for (var r = 0; r < rows; r++) topY + r * gap];
  final height = rowYs.last + (narrow ? 64.0 : 52.0);

  final turnR = gap / 2;
  final padL = narrow ? 8.0 : 14.0;
  final padR = narrow ? 20.0 : 32.0;
  final railLeft = padL + turnR;
  final railRight = math.max(railLeft + 100, width - padR - turnR);

  final spots = <_Spot>[];
  for (var i = 0; i < n; i++) {
    final row = i ~/ per;
    final col = i % per;
    final count = math.min(per, n - row * per);
    final rtl = row.isEven;
    double frac;
    if (count == 1) {
      frac = rtl ? 0.82 : 0.18;
    } else if (count == 2) {
      frac = rtl
          ? (col == 0 ? 0.82 : 0.45)
          : (col == 0 ? 0.18 : 0.55);
    } else {
      // روی عرض کم گره‌ها را کمی بازتر می‌چینیم تا برچسب جا بگیرد.
      frac = rtl
          ? (narrow
              ? const [0.92, 0.50, 0.08]
              : const [0.86, 0.50, 0.14])[col]
          : (narrow
              ? const [0.08, 0.50, 0.92]
              : const [0.14, 0.50, 0.86])[col];
    }
    spots.add(
      _Spot(
        Offset(
          railLeft + (railRight - railLeft) * frac,
          rowYs[row],
        ),
        labelAbove: row != 1,
        row: row,
      ),
    );
  }

  return _RoadLayout(
    spots: spots,
    height: height,
    rowYs: rowYs,
    railLeft: railLeft,
    railRight: railRight,
    perRow: per,
  );
}

Path _roadTrackPath(_RoadLayout layout) {
  final path = Path();
  final spots = layout.spots;
  if (spots.isEmpty) return path;

  path.moveTo(spots.first.center.dx, spots.first.center.dy);
  for (var i = 0; i < spots.length - 1; i++) {
    final a = spots[i];
    final b = spots[i + 1];
    if (a.row == b.row) {
      path.lineTo(b.center.dx, b.center.dy);
      continue;
    }
    final bulgeLeft = a.row.isEven;
    final midY = (a.center.dy + b.center.dy) / 2;
    final radius = (b.center.dy - a.center.dy).abs() / 2;
    final rect = Rect.fromCircle(
      center: Offset(a.center.dx, midY),
      radius: radius,
    );
    path.arcTo(
      rect,
      -math.pi / 2,
      bulgeLeft ? -math.pi : math.pi,
      false,
    );
  }
  return path;
}

class _Roadmap extends StatelessWidget {
  const _Roadmap({required this.stages});

  final List<ApplicantStage> stages;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final layout = _buildRoad(stages.length, c.maxWidth);
      final spots = layout.spots;
      final labelW = _roadLabelWidth(layout);
      final fontSize = labelW < 78
          ? 9.0
          : labelW < 92
              ? 9.5
              : labelW < 104
                  ? 10.5
                  : 11.0;
      return SizedBox(
        height: layout.height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            CustomPaint(
              size: Size(c.maxWidth, layout.height),
              painter: _RoadPainter(layout: layout, stages: stages),
            ),
            for (var i = 0; i < stages.length && i < spots.length; i++) ...[
              Positioned(
                left: (spots[i].center.dx - labelW / 2).clamp(
                  2.0,
                  math.max(2.0, c.maxWidth - labelW - 2),
                ),
                width: labelW,
                top: spots[i].labelAbove
                    ? spots[i].center.dy - 54
                    : spots[i].center.dy + 24,
                height: 38,
                child: Align(
                  alignment: spots[i].labelAbove
                      ? Alignment.bottomCenter
                      : Alignment.topCenter,
                  child: InkWell(
                    // فقط مرحلهٔ جاری؛ انجام‌شده و مانده قابل کلیک نیستند.
                    onTap: stages[i].isCurrent &&
                            stages[i].route.trim().isNotEmpty
                        ? () => _go(context, stages[i].route)
                        : null,
                    borderRadius: BorderRadius.circular(8),
                    child: Text(
                      stages[i].title,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: _t(
                        fontSize,
                        stages[i].isCurrent ? FontWeight.w800 : FontWeight.w600,
                        stages[i].isCurrent
                            ? const Color(0xFF2F69FF)
                            : stages[i].isDone
                                ? _Aj.ink
                                : const Color(0xFFA0AAB8),
                        height: 1.15,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: spots[i].center.dx - (stages[i].isCurrent ? 20 : 15),
                top: spots[i].center.dy - (stages[i].isCurrent ? 20 : 15),
                child: _RoadNode(stage: stages[i], index: i),
              ),
            ],
          ],
        ),
      );
    });
  }
}

class _RoadPainter extends CustomPainter {
  _RoadPainter({required this.layout, required this.stages});

  final _RoadLayout layout;
  final List<ApplicantStage> stages;

  static const _track = Color(0xFFE4EBF5);
  static const _dash = Color(0xFFB8C4D4);
  static const _progress = Color(0xFF2F69FF);

  @override
  void paint(Canvas canvas, Size size) {
    if (layout.spots.length < 2) return;
    final full = _roadTrackPath(layout);

    canvas.drawPath(
      full,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 14
        ..color = _track,
    );

    // خط نقطه‌چین با computeMetrics روی هر فریم اسکرول خیلی گران است —
    // یک استروک نازک ثابت همان حس مسیر را با هزینهٔ خیلی کمتر می‌دهد.
    canvas.drawPath(
      full,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 2.2
        ..color = _dash,
    );

    final doneUntil = stages.lastIndexWhere((s) => s.isDone);
    if (doneUntil < 0) return;

    final endIdx = math.min(doneUntil + 1, layout.spots.length - 1);
    final prog = _progressPath(endIdx);
    if (prog == null) return;
    canvas.drawPath(
      prog,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 5
        ..color = _progress,
    );
  }

  Path? _progressPath(int endIdx) {
    if (endIdx <= 0) return null;
    final spots = layout.spots;
    final path = Path()..moveTo(spots.first.center.dx, spots.first.center.dy);
    for (var i = 0; i < endIdx; i++) {
      final a = spots[i];
      final b = spots[i + 1];
      if (a.row == b.row) {
        path.lineTo(b.center.dx, b.center.dy);
        continue;
      }
      final bulgeLeft = a.row.isEven;
      final midY = (a.center.dy + b.center.dy) / 2;
      final radius = (b.center.dy - a.center.dy).abs() / 2;
      path.arcTo(
        Rect.fromCircle(center: Offset(a.center.dx, midY), radius: radius),
        -math.pi / 2,
        bulgeLeft ? -math.pi : math.pi,
        false,
      );
    }
    return path;
  }

  @override
  bool shouldRepaint(covariant _RoadPainter oldDelegate) {
    if (oldDelegate.layout.spots.length != layout.spots.length) return true;
    for (var i = 0; i < layout.spots.length; i++) {
      if (oldDelegate.layout.spots[i].center != layout.spots[i].center) {
        return true;
      }
      if (oldDelegate.stages[i].state != stages[i].state) return true;
    }
    return false;
  }
}

class _RoadNode extends StatelessWidget {
  const _RoadNode({required this.stage, required this.index});

  final ApplicantStage stage;
  final int index;

  @override
  Widget build(BuildContext context) {
    final done = stage.isDone;
    final current = stage.isCurrent;
    final size = current ? 40.0 : 30.0;
    final fill = done
        ? const Color(0xFF1FBF86)
        : current
            ? const Color(0xFF2F69FF)
            : Colors.white;
    final fg = done || current ? Colors.white : const Color(0xFFB0BAC8);
    // فقط مرحلهٔ جاری؛ ردشده و مانده قابل کلیک نیستند.
    final canTap = current && stage.route.trim().isNotEmpty;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: canTap ? () => _go(context, stage.route) : null,
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            shape: BoxShape.circle,
            border: Border.all(
              color: current
                  ? Colors.white
                  : done
                      ? fill
                      : const Color(0xFFD5DEE8),
              width: current ? 3 : 1.8,
            ),
            boxShadow: current
                ? [
                    BoxShadow(
                      color: const Color(0xFF2F69FF).withValues(alpha: 0.22),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: done
              ? const Icon(Icons.check_rounded, size: 17, color: Colors.white)
              : Text(
                  _fa(index + 1),
                  style: _t(current ? 15 : 12.5, FontWeight.w800, fg),
                ),
        ),
      ),
    );
  }
}

// ─── هفته ────────────────────────────────────────────────────

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day});

  final ApplicantWeekDay day;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(day.label, style: _t(11, FontWeight.w600, _Aj.faint)),
        const SizedBox(height: 6),
        Container(
          height: 40,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: day.active ? _Aj.blue : const Color(0xFFF3F6FA),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            _fa(day.day),
            style: _t(13, FontWeight.w800, day.active ? Colors.white : _Aj.ink),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(
            color: day.hasEvent ? _Aj.green : Colors.transparent,
            shape: BoxShape.circle,
          ),
        ),
      ],
    );
  }
}

class _WeekEventTile extends StatelessWidget {
  const _WeekEventTile({required this.event, required this.index});

  final ApplicantWeekEvent event;
  final int index;

  @override
  Widget build(BuildContext context) {
    final blueish = index.isEven;
    final bg = blueish ? const Color(0xFFEEF3FF) : const Color(0xFFE7F8F1);
    final fg = blueish ? _Aj.blue : _Aj.green;
    final icon = blueish ? Icons.videocam_outlined : Icons.menu_book_outlined;
    return InkWell(
      onTap: () => _go(context, event.route),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(_fa(event.time), style: _t(12, FontWeight.w800, fg)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(12.5, FontWeight.w800, _Aj.ink),
                  ),
                  if (event.meta.isNotEmpty)
                    Text(
                      _fa(event.meta),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(11, FontWeight.w500, _Aj.muted),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(icon, size: 18, color: fg),
          ],
        ),
      ),
    );
  }
}
