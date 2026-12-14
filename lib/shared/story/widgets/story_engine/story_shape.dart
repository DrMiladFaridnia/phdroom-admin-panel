// lib/app/widgets/story_engine/story_shape.dart
//
// شکل‌های هندسیِ سند (`rect|circle|round_rect|line|triangle`) و ماسکِ لایهٔ
// تصویر — همان مقادیری که اعتبارسنج بک‌اند در SHAPE_VALUES می‌شناسد.

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'package:smart_admin_app/shared/story/widgets/story_engine/story_geometry.dart';

/// مسیر یک شکل با ابعاد داده‌شده. `radius` واحد پیکسل نمایش است.
Path storyShapePath(String shape, Rect rect, {double radius = 0}) {
  final path = Path();
  switch (shape) {
    case 'circle':
      path.addOval(rect);
    case 'round_rect':
      path.addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    case 'triangle':
      path
        ..moveTo(rect.center.dx, rect.top)
        ..lineTo(rect.right, rect.bottom)
        ..lineTo(rect.left, rect.bottom)
        ..close();
    case 'line':
      path
        ..moveTo(rect.left, rect.center.dy)
        ..lineTo(rect.right, rect.center.dy);
    default:
      path.addRect(rect);
  }
  return path;
}

/// کلیپِ لایهٔ تصویر بر پایهٔ `mask_shape` و `border_radius`.
Widget storyClipped(String? maskShape, double radius, Widget child) {
  switch (maskShape) {
    case 'circle':
      return ClipOval(child: child);
    case 'round_rect':
      return ClipRRect(
        borderRadius: BorderRadius.circular(math.max(radius, 1)),
        child: child,
      );
    case 'triangle':
    case 'line':
      return ClipPath(clipper: _ShapeClipper(maskShape!, radius), child: child);
    default:
      if (radius <= 0) return child;
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: child,
      );
  }
}

class _ShapeClipper extends CustomClipper<Path> {
  const _ShapeClipper(this.shape, this.radius);

  final String shape;
  final double radius;

  @override
  Path getClip(Size size) =>
      storyShapePath(shape, Offset.zero & size, radius: radius);

  @override
  bool shouldReclip(covariant _ShapeClipper oldClipper) =>
      oldClipper.shape != shape || oldClipper.radius != radius;
}

/// پر/خطِ یک لایهٔ SHAPE.
class StoryShapePainter extends CustomPainter {
  StoryShapePainter({
    required this.shape,
    required this.fill,
    required this.stroke,
    required this.strokeWidth,
    required this.radius,
  });

  final String shape;
  final Color? fill;
  final Color? stroke;
  final double strokeWidth;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final path = storyShapePath(shape, Offset.zero & size, radius: radius);
    final paint = Paint()..isAntiAlias = true;
    final fillColor = fill;
    if (fillColor != null) {
      canvas.drawPath(
        path,
        paint
          ..style = PaintingStyle.fill
          ..color = fillColor,
      );
    }
    final strokeColor = stroke;
    if (strokeColor != null && strokeWidth > 0) {
      canvas.drawPath(
        path,
        paint
          ..style = PaintingStyle.stroke
          ..color = strokeColor
          ..strokeWidth = math.max(strokeWidth, 0.5)
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant StoryShapePainter oldDelegate) =>
      oldDelegate.shape != shape ||
      oldDelegate.fill != fill ||
      oldDelegate.stroke != stroke ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.radius != radius;
}

/// یک شکلِ تمام‌کادر؛ `borderRadius` بر حسب واحدِ بوم است و اینجا به
/// پیکسل نمایش تبدیل می‌شود تا در هر اندازه‌ای همان نسبت بماند.
class StoryShapeView extends StatelessWidget {
  const StoryShapeView({
    super.key,
    required this.shape,
    required this.fill,
    required this.stroke,
    required this.strokeWidth,
    required this.borderRadius,
    required this.geo,
  });

  final String shape;
  final Color? fill;
  final Color? stroke;
  final double strokeWidth;
  final double borderRadius;
  final StoryGeometry geo;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.infinite,
      painter: StoryShapePainter(
        shape: shape,
        fill: fill,
        stroke: stroke,
        strokeWidth: geo.px(strokeWidth),
        radius: geo.px(borderRadius),
      ),
      child: const SizedBox.expand(),
    );
  }
}
