import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_theme.dart';

class HalfGauge extends StatelessWidget {
  const HalfGauge({
    super.key,
    required this.value,
    required this.label,
    this.target,
    this.color,
  });

  final num value;
  final String label;
  final num? target;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final pct = value.toDouble().clamp(0, 100).toDouble();
    final goal = target?.toDouble();
    final tone =
        color ??
        (goal != null && pct + 0.01 < goal
            ? TabanTheme.orange
            : TabanTheme.primary);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AspectRatio(
          aspectRatio: 1.85,
          child: CustomPaint(
            painter: _HalfPainter(value: pct, target: goal, color: tone),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  '${faNum(pct)}٪',
                  style: TabanTheme.ts(16, FontWeight.w800, TabanTheme.text),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TabanTheme.ts(12, FontWeight.w700, TabanTheme.text),
        ),
        if (goal != null)
          Text(
            'هدف ${faNum(goal)}٪',
            style: TabanTheme.ts(11, FontWeight.w500, TabanTheme.muted),
          ),
      ],
    );
  }
}

class _HalfPainter extends CustomPainter {
  const _HalfPainter({
    required this.value,
    required this.target,
    required this.color,
  });

  final double value;
  final double? target;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 9.0;
    final radius = math.min(size.width / 2 - stroke, size.height - stroke - 6);
    final center = Offset(size.width / 2, radius + stroke);
    final rect = Rect.fromCircle(center: center, radius: radius);
    final track = Paint()
      ..color = TabanTheme.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, math.pi, math.pi, false, track);
    canvas.drawArc(
      rect,
      math.pi,
      math.pi * (value.clamp(0, 100) / 100),
      false,
      arc,
    );
    final goal = target;
    if (goal == null) return;
    final ang = math.pi + math.pi * (goal.clamp(0, 100) / 100);
    final dir = Offset(math.cos(ang), math.sin(ang));
    final tick = Paint()
      ..color = TabanTheme.orange
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      center + dir * (radius - 7),
      center + dir * (radius + 5),
      tick,
    );
  }

  @override
  bool shouldRepaint(covariant _HalfPainter oldDelegate) {
    return oldDelegate.value != value ||
        oldDelegate.target != target ||
        oldDelegate.color != color;
  }
}
