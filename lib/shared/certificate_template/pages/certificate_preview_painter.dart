// lib/app/pages/customer/certificate_template/certificate_preview_painter.dart
//
// نقاشی پیش‌نمایش «قالب گواهینامه» برای حالت دمو (Placeholder)
// نسبت A4 — Landscape: 1122×794 | Portrait: 794×1123
// حاشیه سرمه‌ای/طلایی، نوارهای گوشه، اسلیمی، Mandala محو، عنوان و امضاءها

import 'dart:math' as math;

import 'package:flutter/material.dart';

const Color _kNavy = Color(0xFF1E3A5F);
const Color _kGold = Color(0xFFC9A24B);
const Color _kCream = Color(0xFFFBF7EC);

class CertificatePreviewPainter extends CustomPainter {
  const CertificatePreviewPainter({this.width = 1122, this.height = 794});

  final double width;
  final double height;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double s = h / 794.0;

    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = _kCream);

    // ── قاب دوخطه سرمه‌ای + طلایی ────────────────────────────────
    final double inset1 = 18 * s;
    final double inset2 = inset1 + 14 * s;
    final rrect1 = RRect.fromRectAndRadius(
      Rect.fromLTWH(inset1, inset1, w - inset1 * 2, h - inset1 * 2),
      Radius.circular(6 * s),
    );
    canvas.drawRRect(
      rrect1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9 * s
        ..color = _kNavy,
    );
    final rrect2 = RRect.fromRectAndRadius(
      Rect.fromLTWH(inset2, inset2, w - inset2 * 2, h - inset2 * 2),
      Radius.circular(4 * s),
    );
    canvas.drawRRect(
      rrect2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2 * s
        ..color = _kGold,
    );

    // ── نوار منحنی گوشه بالا چپ و پایین راست ─────────────────────
    _drawCornerRibbon(canvas, Offset(0, 0), w, h, s, false);
    _drawCornerRibbon(canvas, Offset(w, h), w, h, s, true);

    // ── نقش اسلیمی گوشه بالا راست و پایین چپ ─────────────────────
    _drawArabesque(canvas, Offset(w - 108 * s, 108 * s), s, flip: false);
    _drawArabesque(canvas, Offset(108 * s, h - 108 * s), s, flip: true);

    // ── Mandala خیلی محو در مرکز ─────────────────────────────────
    _drawMandala(canvas, Offset(w / 2, h / 2), s);

    // ── Ornament طلایی وسط بالا ─────────────────────────────────
    _drawTopOrnament(canvas, Offset(w / 2, 128 * s), s);

    // ── عنوان «گواهینامه» ────────────────────────────────────────
    _drawText(
      canvas,
      'گواهینامه',
      Offset(w / 2, h * 0.40),
      fontSize: 86 * s,
      fontWeight: FontWeight.w800,
      color: _kNavy,
    );

    // خط طلایی ظریف زیر عنوان
    final lineY = h * 0.40 + 66 * s;
    final linePaint = Paint()
      ..color = _kGold.withValues(alpha: 0.85)
      ..strokeWidth = 1.8 * s;
    canvas.drawLine(
      Offset(w / 2 - 130 * s, lineY),
      Offset(w / 2 + 130 * s, lineY),
      linePaint,
    );
    canvas.drawCircle(
      Offset(w / 2, lineY),
      4.5 * s,
      Paint()..color = _kGold,
    );

    // ── تاریخ صدور (پایین راست) ─────────────────────────────────
    const dateText = 'تاریخ صدور';
    final dateTp = _makeTextPainter(
      dateText,
      24 * s,
      FontWeight.w600,
      _kNavy,
    );
    final dateW = dateTp.width;
    dateTp.paint(canvas, Offset(w - 150 * s - dateW, h - 120 * s));
    final dotPaint = Paint()
      ..color = _kNavy.withValues(alpha: 0.55)
      ..strokeWidth = 1.4 * s;
    canvas.drawLine(
      Offset(w - 150 * s - dateW - 26 * s, h - 96 * s),
      Offset(w - 150 * s - dateW - 126 * s, h - 96 * s),
      dotPaint,
    );

    // ── امضاء (پایین چپ) ────────────────────────────────────────
    const signText = 'امضاء';
    final signTp = _makeTextPainter(
      signText,
      24 * s,
      FontWeight.w600,
      _kNavy,
    );
    signTp.paint(canvas, Offset(150 * s, h - 120 * s));
    final sigPaint = Paint()
      ..color = _kNavy.withValues(alpha: 0.45)
      ..strokeWidth = 1.4 * s;
    canvas.drawLine(
      Offset(150 * s + signTp.width + 26 * s, h - 96 * s),
      Offset(150 * s + signTp.width + 140 * s, h - 96 * s),
      sigPaint,
    );
  }

  void _drawCornerRibbon(
    Canvas canvas,
    Offset corner,
    double w,
    double h,
    double s,
    bool flipped,
  ) {
    final double r = 210 * s;
    canvas.save();
    canvas.translate(corner.dx, corner.dy);
    if (flipped) {
      canvas.rotate(math.pi);
    }
    final bandPaint = Paint()..style = PaintingStyle.fill;

    final band1 = Path()
      ..moveTo(0, r)
      ..arcToPoint(Offset(r, 0), radius: Radius.circular(r), clockwise: false)
      ..lineTo(0, 0)
      ..close();
    canvas.drawPath(band1, bandPaint..color = _kNavy);

    final band2 = Path()
      ..moveTo(0, r * 0.78)
      ..arcToPoint(
        Offset(r * 0.78, 0),
        radius: Radius.circular(r * 0.78),
        clockwise: false,
      )
      ..lineTo(0, 0)
      ..close();
    canvas.drawPath(band2, bandPaint..color = _kGold.withValues(alpha: 0.95));

    final band3 = Path()
      ..moveTo(0, r * 0.5)
      ..arcToPoint(
        Offset(r * 0.5, 0),
        radius: Radius.circular(r * 0.5),
        clockwise: false,
      )
      ..lineTo(0, 0)
      ..close();
    canvas.drawPath(band3, bandPaint..color = _kCream);

    final band4 = Path()
      ..moveTo(0, r * 0.26)
      ..arcToPoint(
        Offset(r * 0.26, 0),
        radius: Radius.circular(r * 0.26),
        clockwise: false,
      )
      ..lineTo(0, 0)
      ..close();
    canvas.drawPath(band4, bandPaint..color = _kGold);

    canvas.restore();
  }

  void _drawArabesque(Canvas canvas, Offset center, double s,
      {required bool flip}) {
    final strokeGold = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4 * s
      ..color = _kGold.withValues(alpha: 0.75);
    final strokeNavy = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0 * s
      ..color = _kNavy.withValues(alpha: 0.7);
    final fillGold = Paint()..color = _kGold.withValues(alpha: 0.85);
    final fillNavy = Paint()..color = _kNavy.withValues(alpha: 0.85);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (flip) {
      canvas.rotate(math.pi);
    }

    // حلقه‌های هم‌مرکز
    canvas.drawCircle(Offset.zero, 52 * s, strokeGold);
    canvas.drawCircle(Offset.zero, 38 * s, strokeNavy);

    // گلبرگ‌های چرخان
    for (int i = 0; i < 8; i++) {
      canvas.save();
      canvas.rotate(i * math.pi / 4);
      final petal = RRect.fromRectAndRadius(
        Rect.fromLTWH(-9 * s, -72 * s, 18 * s, 30 * s),
        Radius.circular(9 * s),
      );
      canvas.drawRRect(petal, strokeGold);
      canvas.restore();
    }

    canvas.drawCircle(Offset.zero, 13 * s, fillNavy);
    canvas.drawCircle(Offset.zero, 6 * s, fillGold);
    canvas.restore();
  }

  void _drawMandala(Canvas canvas, Offset center, double s) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4 * s
      ..color = _kNavy.withValues(alpha: 0.055);
    final fillPaint = Paint()
      ..color = _kNavy.withValues(alpha: 0.03);

    canvas.save();
    canvas.translate(center.dx, center.dy);

    canvas.drawCircle(Offset.zero, 120 * s, paint);
    canvas.drawCircle(Offset.zero, 92 * s, paint);
    canvas.drawCircle(Offset.zero, 58 * s, paint);
    canvas.drawCircle(Offset.zero, 120 * s, fillPaint);

    for (int i = 0; i < 16; i++) {
      canvas.save();
      canvas.rotate(i * math.pi / 8);
      final petal = RRect.fromRectAndRadius(
        Rect.fromLTWH(-10 * s, -160 * s, 20 * s, 62 * s),
        Radius.circular(10 * s),
      );
      canvas.drawRRect(petal, paint);
      canvas.restore();
    }
    canvas.restore();
  }

  void _drawTopOrnament(Canvas canvas, Offset center, double s) {
    final gold = Paint()..color = _kGold;
    final strokeGold = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6 * s
      ..color = _kGold;

    canvas.save();
    canvas.translate(center.dx, center.dy);

    // لوزی مرکزی
    final diamond = Path()
      ..moveTo(0, -20 * s)
      ..lineTo(14 * s, 0)
      ..lineTo(0, 20 * s)
      ..lineTo(-14 * s, 0)
      ..close();
    canvas.drawPath(diamond, gold);

    // پیچک‌های دو طرف
    for (final dir in <double>[-1, 1]) {
      final path = Path()
        ..moveTo(dir * 20 * s, 0)
        ..quadraticBezierTo(dir * 52 * s, -18 * s, dir * 84 * s, 0)
        ..quadraticBezierTo(dir * 104 * s, 12 * s, dir * 118 * s, -2 * s);
      canvas.drawPath(path, strokeGold);
      canvas.drawCircle(Offset(dir * 126 * s, -4 * s), 4 * s, gold);
    }
    canvas.drawCircle(Offset.zero, 26 * s, strokeGold..strokeWidth = 1.4 * s);
    canvas.restore();
  }

  TextPainter _makeTextPainter(
    String text,
    double size,
    FontWeight weight,
    Color color,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: size,
          fontWeight: weight,
          color: color,
        ),
      ),
      textDirection: TextDirection.rtl,
    );
    tp.layout();
    return tp;
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset center, {
    required double fontSize,
    required FontWeight fontWeight,
    required Color color,
  }) {
    final tp = _makeTextPainter(text, fontSize, fontWeight, color);
    tp.paint(
      canvas,
      Offset(center.dx - tp.width / 2, center.dy - tp.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant CertificatePreviewPainter oldDelegate) =>
      oldDelegate.width != width || oldDelegate.height != height;
}
