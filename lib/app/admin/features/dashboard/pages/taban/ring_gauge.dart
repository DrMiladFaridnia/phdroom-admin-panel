import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_theme.dart';

class RingGauge extends StatefulWidget {
  const RingGauge({
    super.key,
    required this.score,
    this.label = '',
    this.size = 132,
    this.color,
    this.pulse = false,
    this.trackColor,
    this.valueColor = Colors.white,
    this.labelColor,
  });

  final int score;
  final String label;
  final double size;
  final Color? color;
  final bool pulse;
  final Color? trackColor;
  final Color valueColor;
  final Color? labelColor;

  @override
  State<RingGauge> createState() => _RingGaugeState();
}

class _RingGaugeState extends State<RingGauge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void initState() {
    super.initState();
    if (widget.pulse) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant RingGauge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pulse && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!widget.pulse && _pulse.isAnimating) {
      _pulse.stop();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tone = widget.color ?? TabanTheme.mint;
    final progress = (widget.score.clamp(0, 100)) / 100;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, _) {
          final glow = widget.pulse ? 0.18 + (_pulse.value * 0.45) : 0.0;
          return CustomPaint(
            painter: _RingPainter(
              progress: progress,
              color: tone,
              track: widget.trackColor ?? Colors.white.withValues(alpha: 0.22),
              glow: glow,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    faNum(widget.score),
                    style: TabanTheme.ts(
                      widget.size * 0.24,
                      FontWeight.w800,
                      widget.valueColor,
                      height: 1,
                    ),
                  ),
                  if (widget.label.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      widget.label,
                      style: TabanTheme.ts(
                        12,
                        FontWeight.w700,
                        widget.labelColor ??
                            widget.valueColor.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.color,
    required this.track,
    required this.glow,
  });

  final double progress;
  final Color color;
  final Color track;
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.075;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - stroke;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, trackPaint);
    if (glow > 0) {
      final halo = Paint()
        ..color = color.withValues(alpha: glow)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke + 7
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * progress, false, halo);
    }
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * progress, false, arc);
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.glow != glow ||
        oldDelegate.track != track;
  }
}
