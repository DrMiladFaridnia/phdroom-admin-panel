// lib/app/pages/onboarding/widgets/premium_illustration.dart

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// یک Illustration نرم سه‌بعدی (Soft 3D) برای صفحه Welcome
///
/// فضای مجازی: ۱۰۰ × ۱۲۰ واحد که با مقیاس به اندازه‌ی واقعی ترسیم می‌شود.
/// نماد «همراهی، ارتباط انسانی و زندگی مشترک» با دو چهره‌ی انتزاعی و
/// یک قلب نورانی در میان آن‌ها ساخته شده است.
class PremiumIllustration extends StatelessWidget {
  const PremiumIllustration({super.key, this.variant = 0});

  /// 0: قلب • 1: گفتگو/مشاوره • 2: خانواده/خانه
  final int variant;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PremiumIllustrationPainter(variant: variant),
    );
  }
}

class _PremiumIllustrationPainter extends CustomPainter {
  const _PremiumIllustrationPainter({required this.variant});

  final int variant;

  // پالت رنگ پریمیوم
  static const Color _navy = Color(0xFF0F172A);
  static const Color _navyLight = Color(0xFF334155);
  static const Color _navyMid = Color(0xFF1E293B);
  static const Color _green = Color(0xFF00B243);
  static const Color _greenLight = Color(0xFF34D399);
  static const Color _greenDeep = Color(0xFF047857);
  static const Color _rose = Color(0xFFF43F5E);
  static const Color _roseLight = Color(0xFFFDA4AF);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width / 100;
    final h = size.height / 120;
    canvas.scale(w, h);

    // ---------- هاله‌های نرم پس‌زمینه ----------
    _drawHalo(canvas, const Offset(50, 62), 46, _green, 0.10);
    _drawHalo(canvas, const Offset(78, 28), 26, _navy, 0.05);
    _drawHalo(canvas, const Offset(20, 30), 22, _rose, 0.05);

    // ---------- قوس‌های محو پشت چهره‌ها ----------
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = _navy.withValues(alpha: 0.06);
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(50, 66), radius: 44),
      math.pi * 0.95,
      math.pi * 1.0,
      false,
      arcPaint,
    );

    // ---------- سایه‌ی زمین ----------
    _drawGroundShadow(canvas, const Offset(38, 102), 24);
    _drawGroundShadow(canvas, const Offset(63, 106), 26);

    // ---------- چهره‌ی سمت راست (سبز) ----------
    _drawFigure(
      canvas,
      center: const Offset(62, 84),
      bodySize: const Offset(30, 48),
      headRadius: 12,
      tilt: -0.10,
      bodyColors: const [_greenLight, _greenDeep],
      headColors: const [_greenLight, _green],
      highlight: 0.16,
    );

    // ---------- چهره‌ی سمت چپ (سرمه‌ای) ----------
    _drawFigure(
      canvas,
      center: const Offset(36, 78),
      bodySize: const Offset(27, 43),
      headRadius: 11,
      tilt: 0.10,
      bodyColors: const [_navyLight, _navy],
      headColors: const [_navyMid, _navy],
      highlight: 0.12,
    );

    // ---------- نماد میان دو همراه (بر اساس variant) ----------
    switch (variant) {
      case 1:
        _drawSpeechBubble(
          canvas,
          center: const Offset(50, 37),
          width: 22,
          height: 15,
        );
        break;
      case 2:
        _drawFamilySymbol(canvas, center: const Offset(50, 38), size: 13);
        break;
      default:
        _drawHeart(canvas, center: const Offset(50, 36), size: 15);
    }

    // ---------- ذرات معلق نرم ----------
    _drawOrb(canvas, const Offset(20, 26), 3.2, _navy, 0.10);
    _drawOrb(canvas, const Offset(83, 20), 2.6, _green, 0.12);
    _drawOrb(canvas, const Offset(82, 90), 3.0, _rose, 0.10);
    _drawOrb(canvas, const Offset(12, 84), 2.2, _green, 0.10);

    // ---------- جرقه‌های کوچک ----------
    _drawSparkle(canvas, const Offset(56, 22), 3.2, _rose);
    _drawSparkle(canvas, const Offset(28, 30), 2.4, _green);
    _drawSparkle(canvas, const Offset(72, 56), 2.2, _navy);
  }

  void _drawHalo(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
    double alpha,
  ) {
    final paint = Paint()
      ..shader = RadialGradient(
        stops: const [0.0, 0.55, 1.0],
        colors: [
          color.withValues(alpha: alpha),
          color.withValues(alpha: alpha * 0.45),
          color.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  void _drawGroundShadow(Canvas canvas, Offset center, double rx) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          _navy.withValues(alpha: 0.07),
          _navy.withValues(alpha: 0.0),
        ],
      ).createShader(
        Rect.fromCenter(center: center, width: rx * 2.4, height: rx),
      );
    canvas.drawOval(
      Rect.fromCenter(center: center, width: rx * 2.4, height: rx),
      paint,
    );
  }

  void _drawFigure(
    Canvas canvas, {
    required Offset center,
    required Offset bodySize,
    required double headRadius,
    required double tilt,
    required List<Color> bodyColors,
    required List<Color> headColors,
    required double highlight,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(tilt);

    final bodyRect = Rect.fromCenter(
      center: Offset.zero,
      width: bodySize.dx,
      height: bodySize.dy,
    );

    // بدنه‌ی گرد (Rounded Blob)
    final bodyRRect = RRect.fromRectAndRadius(
      bodyRect,
      Radius.circular(bodySize.dy * 0.28),
    );
    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: bodyColors,
      ).createShader(bodyRect);
    canvas.drawRRect(bodyRRect, bodyPaint);

    // هایلایت نرم روی بدنه
    final bodyHighlightRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(-bodySize.dx * 0.18, -bodySize.dy * 0.22),
        width: bodySize.dx * 0.7,
        height: bodySize.dy * 0.55,
      ),
      Radius.circular(bodySize.dy * 0.24),
    );
    canvas.drawRRect(
      bodyHighlightRect,
      Paint()..color = Colors.white.withValues(alpha: highlight),
    );

    // سر
    final headCenter = Offset(0, -bodySize.dy * 0.5 - headRadius * 0.55);
    final headRect = Rect.fromCircle(center: headCenter, radius: headRadius);
    final headPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.4),
        radius: 1.1,
        colors: headColors,
      ).createShader(headRect.inflate(2));
    canvas.drawCircle(headCenter, headRadius, headPaint);

    // هایلایت سر
    canvas.drawOval(
      Rect.fromCenter(
        center: headCenter + Offset(-headRadius * 0.35, -headRadius * 0.4),
        width: headRadius * 0.9,
        height: headRadius * 0.55,
      ),
      Paint()..color = Colors.white.withValues(alpha: highlight),
    );

    canvas.restore();
  }

  void _drawHeart(Canvas canvas, {required Offset center, required double size}) {
    // هاله‌ی دور قلب
    final glowPaint = Paint()
      ..color = _rose.withValues(alpha: 0.30)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawPath(_heartPath(center, size * 1.35), glowPaint);

    // بدنه‌ی قلب با گرادیان
    final heartPath = _heartPath(center, size);
    final heartPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [_roseLight, _rose],
      ).createShader(
        Rect.fromCenter(center: center, width: size * 2.4, height: size * 2),
      );
    canvas.drawPath(heartPath, heartPaint);

    // هایلایت قلب
    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(-size * 0.35, -size * 0.3),
        width: size * 0.8,
        height: size * 0.45,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.4),
    );
  }

  Path _heartPath(Offset center, double size) {
    final cx = center.dx;
    final cy = center.dy;
    final s = size;
    final path = Path();
    path.moveTo(cx, cy + s * 0.35);
    path.cubicTo(
      cx - s * 0.7,
      cy + s * 0.05,
      cx - s * 0.62,
      cy - s * 0.42,
      cx,
      cy - s * 0.2,
    );
    path.cubicTo(
      cx + s * 0.62,
      cy - s * 0.42,
      cx + s * 0.7,
      cy + s * 0.05,
      cx,
      cy + s * 0.35,
    );
    path.close();
    return path;
  }

  void _drawSpeechBubble(
    Canvas canvas, {
    required Offset center,
    required double width,
    required double height,
  }) {
    final bodyRect = Rect.fromCenter(
      center: center,
      width: width,
      height: height,
    );
    final rrect = RRect.fromRectAndRadius(
      bodyRect,
      Radius.circular(height * 0.45),
    );

    // سایه‌ی نرم پشت حباب
    canvas.drawRRect(
      rrect.shift(const Offset(0, 1.5)),
      Paint()
        ..color = _navy.withValues(alpha: 0.08)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // بدنه
    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [Colors.white, Color(0xFFF1F5F9)],
      ).createShader(bodyRect);
    canvas.drawRRect(rrect, bodyPaint);

    // دم حباب به سمت مرکز
    final tail = Path()
      ..moveTo(center.dx - 3.2, center.dy + height * 0.5)
      ..lineTo(center.dx + 3.2, center.dy + height * 0.5)
      ..lineTo(center.dx, center.dy + height * 0.5 + 4.5)
      ..close();
    canvas.drawPath(tail, Paint()..color = Colors.white);

    // مرز بسیار ظریف
    canvas.drawRRect(
      rrect.deflate(0.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = _navy.withValues(alpha: 0.10),
    );

    // سه نقطه‌ی گفتگو
    const dotColors = [_green, _navy, _rose];
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(center.dx - 4.2 + i * 4.2, center.dy + 0.5),
        1.5,
        Paint()..color = dotColors[i].withValues(alpha: 0.6),
      );
    }
  }

  void _drawFamilySymbol(
    Canvas canvas, {
    required Offset center,
    required double size,
  }) {
    // گنبد / سقف خانه
    final dome = Rect.fromCenter(
      center: Offset(center.dx, center.dy - size * 0.4),
      width: size * 2.1,
      height: size * 1.3,
    );
    final roof = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..color = _greenDeep.withValues(alpha: 0.5);
    canvas.drawArc(dome, math.pi, math.pi, false, roof);

    // قلب در خانه
    _drawHeart(
      canvas,
      center: Offset(center.dx, center.dy + size * 0.15),
      size: size * 0.9,
    );

    // جرقه‌های کناری
    _drawSparkle(
      canvas,
      Offset(center.dx - size * 1.15, center.dy - size * 0.55),
      2.4,
      _green,
    );
    _drawSparkle(
      canvas,
      Offset(center.dx + size * 1.15, center.dy - size * 0.55),
      2.4,
      _rose,
    );
  }

  void _drawOrb(Canvas canvas, Offset center, double radius, Color color, double alpha) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.3),
        radius: 1.0,
        colors: [
          Colors.white.withValues(alpha: 0.9),
          color.withValues(alpha: alpha),
        ],
      ).createShader(rect.inflate(1));
    canvas.drawCircle(center, radius, paint);
  }

  void _drawSparkle(Canvas canvas, Offset center, double size, Color color) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.55)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    for (final angle in [0.0, math.pi / 2]) {
      final dx = math.cos(angle) * size;
      final dy = math.sin(angle) * size;
      canvas.drawLine(center - Offset(dx, dy), center + Offset(dx, dy), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PremiumIllustrationPainter oldDelegate) =>
      oldDelegate.variant != variant;
}