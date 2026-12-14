// lib/app/pages/customer/strictness_result/strictness_result_kit.dart
//
// 🎨 بازطراحی اساسی «میزان سخت‌گیری»
// ایدهٔ بصری: رصدخانهٔ تشخیصی — همان داده، شیوهٔ نمایش تازه

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/matchmaking/models/smart_match_model.dart';

// ═══════════════════════════════════════════════════════════════
// Helpers
// ═══════════════════════════════════════════════════════════════

String srFa(int n) {
  const digits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  if (n < 0) return '—';
  final buf = StringBuffer();
  for (final ch in n.toString().split('')) {
    final d = int.tryParse(ch);
    if (d == null) return '—';
    buf.write(digits[d]);
  }
  return buf.toString();
}

String srFaPct(double v) => '${srFa(v.round())}٪';

String srFaCode(String raw) {
  const digits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  final buf = StringBuffer();
  for (final ch in raw.split('')) {
    final d = int.tryParse(ch);
    buf.write(d != null ? digits[d] : ch);
  }
  return buf.toString();
}

String srAgeLabel(int? age) {
  if (age == null || age <= 0 || age > 120) return '—';
  return srFa(age);
}

String srImpLabel(String? raw) {
  switch (raw) {
    case 'خط قرمز':
    case 'خیلی بالا':
    case 'مهم':
    case 'متوسط':
    case 'کم':
      return raw!;
    case 'redline':
      return 'خط قرمز';
    case 'important':
      return 'خیلی بالا';
    case 'moderate':
      return 'متوسط';
    case 'low':
      return 'کم';
    case 'no_matter':
      return '—';
    default:
      return raw == null || raw.isEmpty ? '—' : raw;
  }
}

Color srImpColor(BuildContext context, String? raw) {
  switch (raw) {
    case 'خط قرمز':
    case 'redline':
    case 'خیلی بالا':
      return context.error;
    case 'مهم':
    case 'important':
      return context.warning;
    case 'متوسط':
    case 'moderate':
      return context.info;
    default:
      return context.onSurfaceVariant;
  }
}

int srImpLevel(String? raw) {
  switch (raw) {
    case 'خط قرمز':
    case 'redline':
    case 'خیلی بالا':
      return 4;
    case 'مهم':
    case 'important':
    case 'بالا':
      return 3;
    case 'متوسط':
    case 'moderate':
      return 2;
    case 'کم':
    case 'low':
      return 1;
    default:
      return 0;
  }
}

String srStrictnessTier(int value) {
  if (value >= 75) return 'سخت‌گیری بسیار بالا';
  if (value >= 55) return 'سخت‌گیری بالا';
  if (value >= 35) return 'سخت‌گیری متوسط';
  return 'سخت‌گیری ملایم';
}

bool srIsDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

/// لهجهٔ برند تم (آبی primary)
Color srAccent(BuildContext context) => context.primary500;

BoxDecoration srSurface(
  BuildContext context, {
  double radius = 16,
  Color? color,
  Color? border,
}) {
  return BoxDecoration(
    color: color ?? context.cardBackground,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: border ?? context.outlineVariant),
    boxShadow: [
      BoxShadow(
        color: context.cardShadow,
        blurRadius: 8,
        offset: const Offset(0, 2),
      ),
    ],
  );
}

/// بدون رنگ اضافه — فقط پاس‌دهندهٔ محتوا روی پس‌زمینهٔ تم
class SrAmbient extends StatelessWidget {
  const SrAmbient({super.key, required this.child, this.compact = false});
  final Widget child;
  final bool compact;

  @override
  Widget build(BuildContext context) => child;
}

// ═══════════════════════════════════════════════════════════════
// Ring / Dial painters
// ═══════════════════════════════════════════════════════════════

class SrDial extends StatelessWidget {
  const SrDial({
    super.key,
    required this.value,
    required this.size,
    required this.color,
    this.stroke = 12,
    this.child,
  });

  final int value;
  final double size;
  final Color color;
  final double stroke;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0, 100).toDouble()),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) {
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _DialPainter(value: v, color: color, stroke: stroke),
            child: Center(child: child),
          ),
        );
      },
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter({required this.value, required this.color, required this.stroke});
  final double value;
  final Color color;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = (size.width - stroke) / 2;
    final rect = Rect.fromCircle(center: c, radius: r);

    // outer soft halo
    canvas.drawCircle(
      c,
      r + 6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = color.withValues(alpha: 0.12),
    );

    // ticks
    final tick = Paint()
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 40; i++) {
      final a = -math.pi / 2 + (2 * math.pi * i / 40);
      final active = (i / 40) <= (value / 100);
      tick.color = color.withValues(alpha: active ? 0.55 : 0.12);
      final p1 = Offset(c.dx + math.cos(a) * (r - stroke * 0.9), c.dy + math.sin(a) * (r - stroke * 0.9));
      final p2 = Offset(c.dx + math.cos(a) * (r - stroke * 0.35), c.dy + math.sin(a) * (r - stroke * 0.35));
      canvas.drawLine(p1, p2, tick);
    }

    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = color.withValues(alpha: 0.10),
    );

    final sweep = 2 * math.pi * (value / 100);
    if (sweep <= 0) return;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(rect, -math.pi / 2, sweep, false, arc);

    // tip glow
    final tipA = -math.pi / 2 + sweep;
    final tip = Offset(c.dx + math.cos(tipA) * r, c.dy + math.sin(tipA) * r);
    canvas.drawCircle(tip, stroke * 0.55, Paint()..color = color);
    canvas.drawCircle(tip, stroke * 0.95, Paint()..color = color.withValues(alpha: 0.25));
  }

  @override
  bool shouldRepaint(covariant _DialPainter old) =>
      old.value != value || old.color != color || old.stroke != stroke;
}

// ═══════════════════════════════════════════════════════════════
// Radar (هفت معیار)
// ═══════════════════════════════════════════════════════════════

class _RadarPainter extends CustomPainter {
  _RadarPainter({
    required this.values,
    required this.colors,
    required this.fill,
    required this.grid,
    required this.strokeColor,
  });

  /// مقادیر نرمال‌شده ۰..۱ (نسبت به بیشینهٔ معیارها تا شکل خوانا بماند)
  final List<double> values;
  final List<Color> colors;
  final Color fill;
  final Color grid;
  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final n = values.length;
    if (n < 3) return;
    if (size.width < 8 || size.height < 8) return;

    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) * 0.46;

    Offset pt(int i, double t) {
      final a = -math.pi / 2 + (2 * math.pi * i / n);
      final clamped = t.clamp(0.0, 1.0);
      return Offset(
        c.dx + math.cos(a) * r * clamped,
        c.dy + math.sin(a) * r * clamped,
      );
    }

    final gridPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = grid;
    for (final ring in [0.25, 0.5, 0.75, 1.0]) {
      final path = Path()..moveTo(pt(0, ring).dx, pt(0, ring).dy);
      for (var i = 1; i < n; i++) {
        path.lineTo(pt(i, ring).dx, pt(i, ring).dy);
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }
    for (var i = 0; i < n; i++) {
      canvas.drawLine(c, pt(i, 1), gridPaint);
    }

    final data = Path()..moveTo(pt(0, values[0]).dx, pt(0, values[0]).dy);
    for (var i = 1; i < n; i++) {
      data.lineTo(pt(i, values[i]).dx, pt(i, values[i]).dy);
    }
    data.close();
    canvas.drawPath(data, Paint()..color = fill);
    canvas.drawPath(
      data,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeJoin = StrokeJoin.round
        ..color = strokeColor,
    );
    for (var i = 0; i < n; i++) {
      final p = pt(i, values[i]);
      final col = colors[i % colors.length];
      canvas.drawCircle(p, 8, Paint()..color = col.withValues(alpha: 0.22));
      canvas.drawCircle(p, 4.5, Paint()..color = col);
      canvas.drawCircle(
        p,
        4.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.white.withValues(alpha: 0.85),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter old) =>
      old.values != values ||
      old.fill != fill ||
      old.grid != grid ||
      old.strokeColor != strokeColor;
}

// ═══════════════════════════════════════════════════════════════
// Cascade funnel painter
// ═══════════════════════════════════════════════════════════════

class SrCascadeFunnel extends StatelessWidget {
  const SrCascadeFunnel({
    super.key,
    required this.total,
    required this.removed,
    required this.passed,
  });

  final int total;
  final int removed;
  final int passed;

  @override
  Widget build(BuildContext context) {
    final brand = srAccent(context);
    final danger = context.error;
    final ok = context.success;
    final stages = [
      ('کل گزینه‌ها', total, brand),
      ('حذف‌شده', removed, danger),
      ('تأیید نهایی', passed, ok),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        return Column(
          children: [
            SizedBox(
              height: 56,
              width: double.infinity,
              child: CustomPaint(
                painter: _CascadePainter(
                  ratios: [
                    1.0,
                    total <= 0 ? 0.5 : (removed / total).clamp(0.15, 0.85),
                    total <= 0 ? 0.25 : (passed / total).clamp(0.08, 0.55),
                  ],
                  colors: [brand, danger, ok],
                ),
              ),
            ),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < stages.length; i++) ...[
                    if (i > 0)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 11,
                          color: context.onSurfaceVariant.withValues(alpha: 0.5),
                        ),
                      ),
                    SizedBox(
                      width: 88,
                      child: Column(
                        children: [
                          Text(
                            srFa(stages[i].$2),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: stages[i].$3,
                              height: 1,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            stages[i].$1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: context.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CascadePainter extends CustomPainter {
  _CascadePainter({required this.ratios, required this.colors});
  final List<double> ratios;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final n = ratios.length;
    final gap = 8.0;
    final bandH = (size.height - gap * (n - 1)) / n;
    for (var i = 0; i < n; i++) {
      final w = size.width * ratios[i];
      final left = (size.width - w) / 2;
      final top = i * (bandH + gap);
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top, w, bandH),
        const Radius.circular(10),
      );
      canvas.drawRRect(
        r,
        Paint()..color = colors[i].withValues(alpha: 0.16),
      );
      canvas.drawRRect(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = colors[i].withValues(alpha: 0.55),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CascadePainter old) => true;
}

// ═══════════════════════════════════════════════════════════════
// Header
// ═══════════════════════════════════════════════════════════════

class SrPageHeader extends StatelessWidget {
  const SrPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onClose,
    this.compact = false,
  });

  final String title;
  final String subtitle;
  final VoidCallback onClose;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final accent = srAccent(context);
    return Container(
      padding: EdgeInsets.fromLTRB(compact ? 12 : 16, compact ? 12 : 14, compact ? 12 : 16, compact ? 12 : 14),
      decoration: srSurface(context),
      child: Row(
        children: [
          Container(
            width: compact ? 44 : 48,
            height: compact ? 44 : 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: accent.withValues(alpha: 0.10),
              border: Border.all(color: accent.withValues(alpha: 0.22)),
            ),
            child: Icon(Icons.radar_rounded, color: accent, size: compact ? 22 : 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: compact ? 16.5 : 19,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                    color: context.onSurface,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: context.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          InkWell(
            onTap: onClose,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: compact ? 36 : 40,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: context.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.error.withValues(alpha: 0.28)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.close_rounded, size: 16, color: context.error),
                  const SizedBox(width: 6),
                  Text(
                    'بستن',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: context.error,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// HERO — رصدخانه
// ═══════════════════════════════════════════════════════════════

class SrHeroBoard extends StatelessWidget {
  const SrHeroBoard({
    super.key,
    required this.strictness,
    required this.ownRemoved,
    required this.candidateRemoved,
    required this.passed,
    required this.totalCandidates,
    required this.compact,
  });

  final int strictness;
  final int ownRemoved;
  final int candidateRemoved;
  final int passed;
  final int totalCandidates;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final dialColor = context.purpleColor;
    final v = strictness.clamp(0, 100);
    final removed = ownRemoved + candidateRemoved;
    final total = totalCandidates <= 0 ? (removed + passed).clamp(1, 99999) : totalCandidates;

    if (compact) {
      return Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            decoration: srSurface(context),
            child: Column(
              children: [
                Row(
                  children: [
                    SrDial(
                      value: v,
                      size: 78,
                      stroke: 8,
                      color: dialColor,
                      child: Text(
                        srFa(v),
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: context.onSurface,
                          height: 1,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'شاخص سختگیری کلی',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: context.onSurface,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _tierChip(context, dialColor, v),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SrCascadeFunnel(total: total, removed: removed, passed: passed),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _PulseMetric(
                  title: 'حذف‌شده با اولویت‌های متقاضی',
                  value: ownRemoved,
                  color: context.error,
                  icon: Icons.filter_alt_off_rounded,
                  compact: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _PulseMetric(
                  title: 'حذف‌شده با خط‌قرمزهای گزینه‌ها',
                  value: candidateRemoved,
                  color: context.error,
                  icon: Icons.person_off_outlined,
                  compact: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _PulseMetric(
                  title: 'گزینه‌های تأیید نهایی',
                  value: passed,
                  color: context.success,
                  icon: Icons.verified_rounded,
                  compact: true,
                ),
              ),
            ],
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: srSurface(context),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 210,
            child: Column(
              children: [
                SrDial(
                  value: v,
                  size: 168,
                  stroke: 14,
                  color: dialColor,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        srFa(v),
                        style: TextStyle(
                          fontSize: 42,
                          fontWeight: FontWeight.w900,
                          color: context.onSurface,
                          height: 1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'از ۱۰۰',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: context.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'شاخص سختگیری کلی',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: context.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                _tierChip(context, dialColor, v),
              ],
            ),
          ),
          const SizedBox(width: 22),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'مسیر غربال‌گری گزینه‌ها',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: context.onSurface,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'از کل گزینه‌ها تا تأیید نهایی — تصویر قیفی از شدت فیلتر',
                  style: TextStyle(
                    fontSize: 13,
                    color: context.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 16),
                SrCascadeFunnel(total: total, removed: removed, passed: passed),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _PulseMetric(
                        title: 'حذف‌شده با اولویت‌های متقاضی',
                        value: ownRemoved,
                        color: context.error,
                        icon: Icons.filter_alt_off_rounded,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _PulseMetric(
                        title: 'حذف‌شده با خط‌قرمزهای گزینه‌ها',
                        value: candidateRemoved,
                        color: context.error,
                        icon: Icons.person_off_outlined,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _PulseMetric(
                        title: 'گزینه‌های تأیید نهایی',
                        value: passed,
                        color: context.success,
                        icon: Icons.verified_rounded,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tierChip(BuildContext context, Color accent, int v) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        color: accent.withValues(alpha: 0.10),
        border: Border.all(color: accent.withValues(alpha: 0.28)),
      ),
      child: Text(
        srStrictnessTier(v),
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
          color: accent,
        ),
      ),
    );
  }
}

class _PulseMetric extends StatelessWidget {
  const _PulseMetric({
    required this.title,
    required this.value,
    required this.color,
    required this.icon,
    this.compact = false,
  });

  final String title;
  final int value;
  final Color color;
  final IconData icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minHeight: compact ? 78 : 92),
      padding: EdgeInsets.all(compact ? 8 : 14),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: context.cardShadow,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, size: compact ? 14 : 20, color: color),
              const Spacer(),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: value.toDouble()),
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeOutCubic,
                builder: (context, t, _) => Text(
                  srFa(t.round()),
                  style: TextStyle(
                    fontSize: compact ? 18 : 26,
                    fontWeight: FontWeight.w900,
                    color: color,
                    height: 1,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 6 : 8),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compact ? 9.5 : 12,
              fontWeight: FontWeight.w600,
              color: context.onSurfaceVariant,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Criteria — رادار + نوارهای طیفی
// ═══════════════════════════════════════════════════════════════

class SrCriteriaBoard extends StatelessWidget {
  const SrCriteriaBoard({
    super.key,
    required this.categories,
    required this.compact,
  });

  final List<(String, int, Color)> categories;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final accent = srAccent(context);
    return Container(
      padding: EdgeInsets.all(compact ? 14 : 20),
      decoration: srSurface(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.hub_outlined, size: 20, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'سخت‌گیری به تفکیک هفت معیار',
                  style: TextStyle(
                    fontSize: compact ? 15 : 17,
                    fontWeight: FontWeight.w900,
                    color: context.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'نقشهٔ راداری شدت سخت‌گیری در هفت بُعد',
            style: TextStyle(
              fontSize: 12,
              color: context.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          if (compact)
            Column(
              children: [
                SizedBox(height: 200, child: _radar(context)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final cat in categories)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          color: cat.$3.withValues(alpha: 0.10),
                          border: Border.all(color: cat.$3.withValues(alpha: 0.22)),
                        ),
                        child: Text(
                          '${cat.$1} ${srFa(cat.$2.clamp(0, 100))}٪',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: cat.$3,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            )
          else
            LayoutBuilder(
              builder: (context, c) {
                final radarSide = (c.maxWidth * 0.42).clamp(240.0, 340.0);
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: radarSide,
                      height: radarSide,
                      child: _radar(context),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        children: _spectrumList(context),
                      ),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _radar(BuildContext context) {
    // نرمال‌سازی نسبت به بیشینه تا شکل رادار جمع نشود
    final raw = [for (final c in categories) c.$2.clamp(0, 100).toDouble()];
    final maxV = raw.fold<double>(0, (a, b) => a > b ? a : b);
    final denom = maxV <= 0 ? 1.0 : maxV;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1000),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) {
        return CustomPaint(
          painter: _RadarPainter(
            values: [for (final v in raw) (v / denom) * t],
            colors: [for (final c in categories) c.$3],
            fill: srAccent(context).withValues(alpha: 0.18),
            grid: context.outlineVariant.withValues(alpha: 0.75),
            strokeColor: srAccent(context),
          ),
          child: Center(
            child: Container(
              width: 54,
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.cardBackground.withValues(alpha: 0.95),
                border: Border.all(color: srAccent(context).withValues(alpha: 0.3)),
                boxShadow: [
                  BoxShadow(
                    color: srAccent(context).withValues(alpha: 0.12),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Text(
                '۷',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: srAccent(context),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _spectrumList(BuildContext context) {
    final sorted = [...categories]..sort((a, b) => b.$2.compareTo(a.$2));
    return [
      for (var i = 0; i < sorted.length; i++) ...[
        if (i > 0) const SizedBox(height: 8),
        _SpectrumRow(rank: i + 1, cat: sorted[i]),
      ],
    ];
  }
}

class _SpectrumRow extends StatelessWidget {
  const _SpectrumRow({required this.rank, required this.cat});
  final int rank;
  final (String, int, Color) cat;

  @override
  Widget build(BuildContext context) {
    final v = cat.$2.clamp(0, 100);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: cat.$3.withValues(alpha: 0.06),
        border: Border.all(color: cat.$3.withValues(alpha: 0.16)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            child: Text(
              srFa(rank),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: cat.$3,
              ),
            ),
          ),
          Expanded(
            child: Text(
              cat.$1,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: context.onSurface,
              ),
            ),
          ),
          SizedBox(
            width: 110,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: v / 100),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, t, _) => LinearProgressIndicator(
                  value: t,
                  minHeight: 7,
                  backgroundColor: cat.$3.withValues(alpha: 0.12),
                  color: cat.$3,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 42,
            child: Text(
              '${srFa(v)}٪',
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: cat.$3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Breakdown panels — جریان دوگانه / race tracks
// ═══════════════════════════════════════════════════════════════

class SrBreakdownPanel extends StatelessWidget {
  const SrBreakdownPanel({
    super.key,
    required this.title,
    required this.accent,
    required this.accentSoft,
    required this.icon,
    required this.child,
    this.subtitle,
  });

  final String title;
  final Color accent;
  final Color accentSoft;
  final IconData icon;
  final Widget child;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: srSurface(context),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            color: accentSoft,
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: context.cardBackground,
                    border: Border.all(color: accent.withValues(alpha: 0.25)),
                  ),
                  child: Icon(icon, size: 20, color: accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: accent,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: accent.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          ColoredBox(
            color: context.cardBackground,
            child: child,
          ),
        ],
      ),
    );
  }
}

class SrRaceRow extends StatelessWidget {
  const SrRaceRow({
    super.key,
    required this.index,
    required this.title,
    required this.importance,
    required this.count,
    required this.percent,
    required this.accent,
    required this.soft,
    this.reason,
    this.onEdit,
    this.onEditImportance,
    this.trailing,
    this.expandChild,
  });

  final int index;
  final String title;
  final String? importance;
  final int count;
  final double percent;
  final Color accent;
  final Color soft;
  final String? reason;
  final VoidCallback? onEdit;
  final VoidCallback? onEditImportance;
  final Widget? trailing;
  final Widget? expandChild;

  @override
  Widget build(BuildContext context) {
    final p = percent.clamp(0, 100).toDouble();
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: context.cardBackground,
        border: Border.all(color: context.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: context.cardShadow,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: soft,
                  border: Border.all(color: accent.withValues(alpha: 0.28)),
                ),
                child: Text(
                  srFa(index + 1),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: accent,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: context.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: _ImpDots(
                            level: srImpLevel(importance),
                            color: srImpColor(context, importance),
                            label: srImpLabel(importance),
                            onEdit: onEditImportance,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${srFa(count)} حذف',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: context.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (onEdit != null) ...[
                const SizedBox(width: 4),
                SrIconAction(icon: Icons.edit_outlined, onTap: onEdit!),
              ],
              if (trailing != null) ...[
                const SizedBox(width: 4),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: 12),
          // race track
          Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [
              Container(
                height: 12,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  color: soft,
                ),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: p / 100),
                duration: const Duration(milliseconds: 850),
                curve: Curves.easeOutCubic,
                builder: (context, t, _) {
                  return FractionallySizedBox(
                    widthFactor: t.clamp(0.04, 1.0),
                    child: Container(
                      height: 12,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(99),
                        color: accent,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              'سهم از کل ${srFaPct(p)}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
          ),
          if (reason != null && reason!.isNotEmpty && reason != '—') ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: soft.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: accent.withValues(alpha: 0.12)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.format_quote_rounded, size: 14, color: accent.withValues(alpha: 0.7)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      reason!,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: context.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (expandChild != null) ...[
            const SizedBox(height: 8),
            expandChild!,
          ],
        ],
      ),
    );
  }
}

class _ImpDots extends StatelessWidget {
  const _ImpDots({
    required this.level,
    required this.color,
    required this.label,
    this.onEdit,
  });
  final int level;
  final Color color;
  final String label;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 4; i++) ...[
            if (i > 0) const SizedBox(width: 3),
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < level ? color : color.withValues(alpha: 0.15),
              ),
            ),
          ],
          const SizedBox(width: 8),
          Text(
            label,
            maxLines: 1,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          if (onEdit != null) ...[
            const SizedBox(width: 4),
            InkWell(
              onTap: onEdit,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(Icons.edit_outlined, size: 13, color: context.primary500),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class SrExpandBar extends StatelessWidget {
  const SrExpandBar({
    super.key,
    required this.title,
    required this.count,
    required this.expanded,
    required this.accent,
    required this.soft,
    required this.onTap,
  });

  final String title;
  final int count;
  final bool expanded;
  final Color accent;
  final Color soft;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: soft.withValues(alpha: expanded ? 0.9 : 0.55),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: accent.withValues(alpha: 0.22)),
          ),
          child: Row(
            children: [
              Icon(
                expanded ? Icons.unfold_less_rounded : Icons.groups_2_outlined,
                size: 16,
                color: accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$title (${srFa(count)} نفر)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: accent,
                  ),
                ),
              ),
              AnimatedRotation(
                turns: expanded ? 0.5 : 0,
                duration: const Duration(milliseconds: 200),
                child: Icon(Icons.keyboard_arrow_down_rounded, color: accent),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SrMobilePageTabs extends StatelessWidget {
  const SrMobilePageTabs({
    super.key,
    required this.activeIndex,
    required this.onChanged,
  });

  final int activeIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final accent = srAccent(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: srSurface(context, radius: 12),
      child: Row(
        children: [
          _pageTab(context, 0, 'نمای کلی', Icons.insights_rounded, accent),
          const SizedBox(width: 4),
          _pageTab(context, 1, 'جزئیات حذف', Icons.filter_alt_outlined, accent),
        ],
      ),
    );
  }

  Widget _pageTab(
    BuildContext context,
    int index,
    String label,
    IconData icon,
    Color accent,
  ) {
    final selected = activeIndex == index;
    return Expanded(
      child: InkWell(
        onTap: () => onChanged(index),
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? accent.withValues(alpha: 0.35)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? accent : context.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w900 : FontWeight.w500,
                  color: selected ? accent : context.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SrTableTabs extends StatelessWidget {
  const SrTableTabs({
    super.key,
    required this.activeIndex,
    required this.onChanged,
  });

  final int activeIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: srSurface(context, radius: 12),
      child: Row(
        children: [
          _tab(context, 0, 'حذف با اولویت‌های متقاضی', context.greenColor, context.greenStatusContainer),
          const SizedBox(width: 4),
          _tab(context, 1, 'حذف با خط‌قرمز گزینه‌ها', context.redColor, context.redStatusContainer),
        ],
      ),
    );
  }

  Widget _tab(BuildContext context, int index, String label, Color color, Color soft) {
    final selected = activeIndex == index;
    return Expanded(
      child: InkWell(
        onTap: () => onChanged(index),
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? soft : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? color.withValues(alpha: 0.35) : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? color : context.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: selected ? FontWeight.w900 : FontWeight.w500,
                    color: selected ? color : context.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Users
// ═══════════════════════════════════════════════════════════════

class SrUserMobileTile extends StatelessWidget {
  const SrUserMobileTile({
    super.key,
    required this.user,
    required this.index,
    this.onView,
  });

  final RedlineRemovedUser user;
  final int index;
  final VoidCallback? onView;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: context.cardBackground,
        border: Border.all(color: context.outlineVariant),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: srAccent(context).withValues(alpha: 0.14),
            child: Text(
              srFa(index + 1),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: srAccent(context),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: user.isActive ? context.onSurface : context.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (user.code.isNotEmpty) srFaCode(user.code),
                    if (user.city.isNotEmpty) user.city,
                    if (user.age != null && user.age! > 0) '${srAgeLabel(user.age)}س',
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: context.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (onView != null) SrViewChip(onTap: onView!),
        ],
      ),
    );
  }
}

class SrUserDesktopRow extends StatelessWidget {
  const SrUserDesktopRow({
    super.key,
    required this.user,
    required this.index,
    required this.isLast,
    this.onView,
  });

  final RedlineRemovedUser user;
  final int index;
  final bool isLast;
  final VoidCallback? onView;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: isLast ? Colors.transparent : context.divider,
          ),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              srFa(index + 1),
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: context.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              user.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: user.isActive ? context.onSurface : context.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              srFaCode(user.code),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, color: context.onSurfaceVariant),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              user.city.isEmpty ? '—' : user.city,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: context.onSurfaceVariant),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              srAgeLabel(user.age),
              style: TextStyle(fontWeight: FontWeight.w800, color: context.onSurface),
            ),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: onView == null ? const SizedBox.shrink() : SrViewChip(onTap: onView!),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Shared actions / states
// ═══════════════════════════════════════════════════════════════

class SrIconAction extends StatelessWidget {
  const SrIconAction({super.key, required this.icon, required this.onTap, this.tooltip});
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final btn = InkWell(
      borderRadius: BorderRadius.circular(11),
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.primary500.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: context.primary500.withValues(alpha: 0.4)),
        ),
        child: Icon(icon, size: 15, color: context.primary500),
      ),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

class SrViewChip extends StatelessWidget {
  const SrViewChip({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(11),
      onTap: onTap,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: context.primary500.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: context.primary500.withValues(alpha: 0.4)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.visibility_outlined, size: 14, color: context.primary500),
              const SizedBox(width: 4),
              Text(
                'مشاهده',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: context.primary500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SrEmptyState extends StatelessWidget {
  const SrEmptyState({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Text(text, style: TextStyle(fontSize: 13, color: context.onSurfaceVariant)),
    );
  }
}

class SrLoadingCard extends StatelessWidget {
  const SrLoadingCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 320,
      alignment: Alignment.center,
      decoration: srSurface(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 36,
            height: 36,
            child: CircularProgressIndicator(color: srAccent(context)),
          ),
          const SizedBox(height: 14),
          Text(
            'در حال آماده‌سازی رصدخانه…',
            style: TextStyle(color: context.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class SrErrorCard extends StatelessWidget {
  const SrErrorCard({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: srSurface(context),
      child: Column(
        children: [
          Icon(Icons.cloud_off_rounded, size: 44, color: context.error),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('تلاش مجدد'),
          ),
        ],
      ),
    );
  }
}

/// سازگاری با کد قبلی
class SrImportancePill extends StatelessWidget {
  const SrImportancePill({
    super.key,
    required this.label,
    required this.color,
    this.onEdit,
  });
  final String label;
  final Color color;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    return _ImpDots(
      level: 3,
      color: color,
      label: label,
      onEdit: onEdit,
    );
  }
}

class SrShareBar extends StatelessWidget {
  const SrShareBar({
    super.key,
    required this.percent,
    required this.color,
    required this.soft,
  });
  final double percent;
  final Color color;
  final Color soft;

  @override
  Widget build(BuildContext context) {
    return Text(
      srFaPct(percent),
      style: TextStyle(fontWeight: FontWeight.w900, color: color),
    );
  }
}

class SrMobileCriterionCard extends StatelessWidget {
  const SrMobileCriterionCard({
    super.key,
    required this.index,
    required this.item,
    required this.accent,
    required this.soft,
    required this.showEdit,
    required this.showReason,
    this.onEdit,
    this.onEditImportance,
    this.expandChild,
  });

  final int index;
  final RedlineBreakdownItem item;
  final Color accent;
  final Color soft;
  final bool showEdit;
  final bool showReason;
  final VoidCallback? onEdit;
  final VoidCallback? onEditImportance;
  final Widget? expandChild;

  @override
  Widget build(BuildContext context) {
    final reason =
        item.topReasons.isNotEmpty ? item.topReasons.first.reason : null;
    return SrRaceRow(
      index: index,
      title: item.title,
      importance: item.importance,
      count: item.removedCount,
      percent: item.removedPercent,
      accent: accent,
      soft: soft,
      reason: showReason ? reason : null,
      onEdit: showEdit ? onEdit : null,
      onEditImportance: onEditImportance,
      expandChild: expandChild,
    );
  }
}
