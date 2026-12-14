// lib/app/pages/dashboard/pages/_mobile_consultant_dashboard/components/_mobile_performance_card.dart

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_mobile_constants.dart';

class MobilePerformanceCard extends StatelessWidget {
  const MobilePerformanceCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 210,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            MobileConsultantColors.performanceStart,
            MobileConsultantColors.performanceEnd,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [MobileConsultantColors.softShadow],
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // کنترل ماه
            Align(
              alignment: AlignmentDirectional.topStart,
              child: Container(
                height: 38,
                padding: const EdgeInsets.symmetric(horizontal: 13),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(19),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Text(
                      'ماه جاری',
                      style: TextStyle(
                        fontFamily: MobileConsultantText.fontFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(width: 6),
                    Icon(
                      IconsaxPlusLinear.arrow_down,
                      size: 14,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // نمودار خطی کوچک (سمت راست)
                  Expanded(
                    flex: 1,
                    child: Center(
                      child: SizedBox(height: 78, child: _MiniTrendChart()),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // متن اصلی (وسط)
                  Expanded(
                    flex: 2,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'عملکرد این ماه',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: MobileConsultantText.fontFamily,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          '۶۲٪',
                          style: TextStyle(
                            fontFamily: MobileConsultantText.fontFamily,
                            fontSize: 34,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1.05,
                            letterSpacing: -1,
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Wrap(
                          spacing: 6,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'نسبت به ماه قبل',
                              style: TextStyle(
                                fontFamily: MobileConsultantText.fontFamily,
                                fontSize: 11,
                                fontWeight: FontWeight.w400,
                                color: Colors.white70,
                              ),
                            ),
                            Text(
                              '↑ ۸٪',
                              style: TextStyle(
                                fontFamily: MobileConsultantText.fontFamily,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: MobileConsultantColors.neonGreen,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  // دایره پیشرفت (سمت چپ)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 4),
                    child: MobileProgressRing(
                      size: 100,
                      progress: 0.62,
                      icon: IconsaxPlusLinear.chart,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// دایره پیشرفت ۶۲٪ با آیکون مرکزی
class MobileProgressRing extends StatelessWidget {
  const MobileProgressRing({
    super.key,
    required this.size,
    required this.progress,
    required this.icon,
  });

  final double size;
  final double progress;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(progress: progress),
        child: Center(
          child: Icon(icon, size: size * 0.30, color: Colors.white),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 11.0;
    final center = size.center(Offset.zero);
    final radius = (size.width - stroke) / 2;

    final track = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawCircle(center, radius, track);

    final progressPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final rect = Rect.fromCircle(center: center, radius: radius);
    const startAngle = -1.5707963267948966; // -90°
    final sweep = 2 * 3.141592653589793 * progress;
    canvas.drawArc(rect, startAngle, sweep, false, progressPaint);
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// نمودار خطی کوچک بدون محور (۶ نقطه، نقطه آخر بالاتر)
class _MiniTrendChart extends StatelessWidget {
  const _MiniTrendChart();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _TrendPainter(),
      size: const Size(double.infinity, 78),
    );
  }
}

class _TrendPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const points = [
      Offset(0.06, 0.68),
      Offset(0.24, 0.82),
      Offset(0.40, 0.56),
      Offset(0.56, 0.70),
      Offset(0.74, 0.86),
      Offset(0.94, 0.92),
    ];

    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final p = Offset(points[i].dx * size.width, points[i].dy * size.height);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }

    final linePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, linePaint);

    final dotPaint = Paint()..color = Colors.white;
    for (final pt in points) {
      canvas.drawCircle(
        Offset(pt.dx * size.width, pt.dy * size.height),
        2.6,
        dotPaint,
      );
    }
    // نقطه آخر برجسته‌تر
    canvas.drawCircle(
      Offset(points.last.dx * size.width, points.last.dy * size.height),
      4,
      dotPaint,
    );
  }

  @override
  bool shouldRepaint(_TrendPainter oldDelegate) => false;
}
