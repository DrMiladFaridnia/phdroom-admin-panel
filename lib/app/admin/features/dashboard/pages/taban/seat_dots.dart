import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_theme.dart';

class SeatDots extends StatelessWidget {
  const SeatDots({super.key, required this.filled, required this.capacity});

  final int filled;
  final int capacity;

  @override
  Widget build(BuildContext context) {
    final seats = capacity < 0 ? 0 : capacity;
    final taken = filled.clamp(0, seats == 0 ? filled : seats);
    final visual = seats == 0 ? 0 : math.min(seats, 16);
    final filledVisual = seats == 0
        ? 0
        : ((taken / seats) * visual).round().clamp(0, visual);
    return Row(
      children: [
        if (visual > 0)
          CustomPaint(
            size: Size(visual * 12, 12),
            painter: _SeatPainter(filled: filledVisual, total: visual),
          ),
        if (visual > 0) const SizedBox(width: 8),
        Flexible(
          child: Text(
            seats == 0 ? 'بدون ظرفیت' : '${faNum(taken)} از ${faNum(seats)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TabanTheme.ts(11, FontWeight.w600, TabanTheme.muted),
          ),
        ),
      ],
    );
  }
}

class _SeatPainter extends CustomPainter {
  const _SeatPainter({required this.filled, required this.total});

  final int filled;
  final int total;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < total; i++) {
      paint.color = i < filled ? TabanTheme.primary : TabanTheme.border;
      canvas.drawCircle(Offset(6 + i * 12, 6), 4, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SeatPainter oldDelegate) {
    return oldDelegate.filled != filled || oldDelegate.total != total;
  }
}
