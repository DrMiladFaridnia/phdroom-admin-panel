// lib/app/pages/system/components/custom_pi_chart.dart

import 'dart:math' as math;
import 'package:flutter/material.dart';

class CustomPiChart extends StatelessWidget {
  const CustomPiChart({super.key, required this.chartData});

  final List<CustomPiChartData> chartData;

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        double _refSize = 0;
        if (constraints.maxHeight < constraints.maxWidth) {
          _refSize = constraints.maxHeight / 1.5;
        } else {
          _refSize = constraints.maxWidth / 2;
        }

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox.square(
              dimension: _refSize,
              child: AspectRatio(
                aspectRatio: 1,
                child: CustomPaint(painter: _CustomPieChartPainter(chartData)),
              ),
            ),
            const SizedBox(width: 24),
            Flexible(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: chartData.map((item) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '● ',
                            style: TextStyle(color: item.color),
                          ),
                          TextSpan(text: item.label),
                        ],
                      ),
                      style: _theme.textTheme.bodyMedium,
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CustomPieChartPainter extends CustomPainter {
  final List<CustomPiChartData> data;

  _CustomPieChartPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    final minDimension = math.min(size.width, size.height);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = minDimension * 0.18
      ..strokeCap = StrokeCap.round;

    final total = data.fold<double>(0, (sum, item) => sum + item.value);
    double startAngle = -math.pi / 2;

    for (var item in data) {
      final sweepAngle = (item.value / total) * 2 * math.pi;
      paint.color = item.color ?? Colors.amber;
      canvas.drawArc(
        Rect.fromCircle(
          center: Offset(minDimension / 2, minDimension / 2),
          radius: minDimension / 2.5,
        ),
        startAngle,
        sweepAngle,
        false,
        paint,
      );
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class CustomPiChartData {
  final Color? color;
  final String? label;
  final double value;

  const CustomPiChartData({this.color, this.label, required this.value});
}
