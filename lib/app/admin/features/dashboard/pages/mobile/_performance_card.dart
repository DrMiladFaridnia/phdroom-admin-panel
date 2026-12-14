// lib/app/pages/dashboard/pages/_admin_metrics_dashboard/mobile/_performance_card.dart

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/mobile/_mobile_constants.dart';

/// کارت بزرگ «عملکرد مرکز» — دایره آماری + متن + نمودار + انتخاب ماه
class MobilePerformanceCard extends StatelessWidget {
  const MobilePerformanceCard({super.key});

  static const List<double> _progression = [34, 48, 44, 62, 76, 87];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MobileAdvisorSpacing.perfCardHeight,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: [
            MobileAdvisorColors.perfFrom(context),
            MobileAdvisorColors.perfTo(context),
          ],
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ماه جاری (سمت راست — بالای کارت)
            const Align(
              alignment: AlignmentDirectional.topStart,
              child: _MonthCapsule(),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Row(
                children: [
                  // نمودار (سمت راست)
                  Expanded(
                    flex: 4,
                    child: CustomPaint(
                      painter: _PerfSparkPainter(values: _progression),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // متن عملکرد (وسط)
                  const Expanded(flex: 5, child: _PerfText()),
                  const SizedBox(width: 12),
                  // دایره آماری (سمت چپ)
                  const _StatusRing(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// کپسول «ماه جاری ▾»
class _MonthCapsule extends StatelessWidget {
  const _MonthCapsule();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: context.onPrimary.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'ماه جاری',
            style: TextStyle(
              fontFamily: MobileAdvisorTextStyles.fontFamily,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: context.onPrimary,
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            IconsaxPlusLinear.arrow_down,
            size: 14,
            color: context.onPrimary,
          ),
        ],
      ),
    );
  }
}

/// دایره آمار با حلقه پیشرفت ۸۷٪ و آیکون نمودار + فلش
class _StatusRing extends StatelessWidget {
  const _StatusRing();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 92,
      height: 92,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(92, 92),
            painter: _RingPainter(progress: 0.87, color: context.onPrimary),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                IconsaxPlusLinear.chart_2,
                size: 26,
                color: context.onPrimary,
              ),
              const SizedBox(height: 4),
              Icon(
                IconsaxPlusLinear.arrow_up,
                size: 15,
                color: context.onPrimary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// بخش میانی: عملکرد مرکز / ۸۷٪ / ↑ ۱۳٪
class _PerfText extends StatelessWidget {
  const _PerfText();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'عملکرد مرکز',
          style: TextStyle(
            fontFamily: MobileAdvisorTextStyles.fontFamily,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: context.onPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '۸۷٪',
          style: TextStyle(
            fontFamily: MobileAdvisorTextStyles.fontFamily,
            fontSize: 30,
            fontWeight: FontWeight.w700,
            color: context.onPrimary,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 6,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: context.primary.withValues(alpha: 0.28),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '↑ ۱۳٪',
                style: TextStyle(
                  fontFamily: MobileAdvisorTextStyles.fontFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color.lerp(context.primary, Colors.white, 0.45)!,
                ),
              ),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                'نسبت به ماه قبل',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: MobileAdvisorTextStyles.fontFamily,
                  fontSize: 11.5,
                  color: context.onPrimary.withValues(alpha: 0.7),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// نقاش حلقه پیشرفت (قطر ۱۱۰ طبق اسپک — داخل کارت ۹۲ متناسب)
class _RingPainter extends CustomPainter {
  const _RingPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final stroke = 10.5;
    final radius = (size.shortestSide - stroke) / 2;

    // بخش باقی‌مانده (سفید کم‌رنگ)
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = color.withValues(alpha: 0.22),
    );

    // بخش پیشرفت (از بالا، در جهت RTL مانند ساعت؟ جهت استاندارد)
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress || old.color != color;
}

/// اسپارکلاین کوچک عملکرد (۶ نقطه، خط سفید، Area کم‌رنگ)
class _PerfSparkPainter extends CustomPainter {
  const _PerfSparkPainter({required this.values});

  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final minV = values.reduce(math.min);
    final maxV = values.reduce(math.max);
    final range = (maxV - minV).clamp(1.0, double.infinity);

    Offset toPoint(int i) {
      final dx = size.width * (i / (values.length - 1));
      final dy = size.height * (1 - (values[i] - minV) / range);
      return Offset(dx, dy);
    }

    final points = [for (var i = 0; i < values.length; i++) toPoint(i)];

    // Area محو (پر شدن زیر منحنی)
    final area = Path()..moveTo(points.first.dx, size.height);
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final next = i < points.length - 1 ? points[i + 1] : p;
      final mx = (p.dx + next.dx) / 2;
      if (i == 0) {
        area.lineTo(p.dx, p.dy);
      } else {
        area.quadraticBezierTo(p.dx, p.dy, mx, (p.dy + next.dy) / 2);
      }
    }
    area.lineTo(points.last.dx, size.height);
    area.close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0x59FFFFFF), Color(0x05FFFFFF)],
        ).createShader(Offset.zero & size),
    );

    // خط منحنی سفید
    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final p = points[i];
      final next = points[i + 1];
      final mx = (p.dx + next.dx) / 2;
      final my = (p.dy + next.dy) / 2;
      linePath.quadraticBezierTo(p.dx, p.dy, mx, my);
    }
    linePath.lineTo(points.last.dx, points.last.dy);
    canvas.drawPath(
      linePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _PerfSparkPainter old) => old.values != values;
}
