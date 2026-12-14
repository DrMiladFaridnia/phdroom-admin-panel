import 'dart:math' as math;
import 'dart:ui';

/// هندسهٔ مسیر مربعی هم‌خوان با موتور سرور: `cell_count = 4 * (cells_per_side - 1)`.
class DiceBoardLayout {
  const DiceBoardLayout({
    required this.cellsPerSide,
    required this.cellCount,
  });

  final int cellsPerSide;
  final int cellCount;

  factory DiceBoardLayout.fromBoard({
    required int cellsPerSide,
    required int cellCount,
  }) {
    final side = cellsPerSide > 1 ? cellsPerSide : 6;
    final count = cellCount > 0 ? cellCount : 4 * (side - 1);
    return DiceBoardLayout(cellsPerSide: side, cellCount: count);
  }

  int get stepsPerEdge => math.max(1, cellsPerSide - 1);

  /// موقعیت نرمال‌شدهٔ خانه روی مربع واحد `[0,1]²` (مبدأ بالا-چپ منطقی).
  Offset unitPos(int index) {
    final n = math.max(1, cellCount);
    final i = ((index % n) + n) % n;
    final edgeLen = stepsPerEdge;
    final edge = i ~/ edgeLen;
    final t = (i % edgeLen) / edgeLen;
    switch (edge % 4) {
      case 0: // پایین: چپ → راست
        return Offset(t, 1);
      case 1: // راست: پایین → بالا
        return Offset(1, 1 - t);
      case 2: // بالا: راست → چپ
        return Offset(1 - t, 0);
      default: // چپ: بالا → پایین
        return Offset(0, t);
    }
  }

  /// تصویر ایزومتریک سبک از بالا برای حس سه‌بعدی کارتونی.
  Offset project(Offset unit, Size boardSize, {double depth = 0.58}) {
    final cx = boardSize.width * 0.5;
    final cy = boardSize.height * 0.42;
    final spanX = boardSize.width * 0.34;
    final spanY = boardSize.height * 0.20;
    final x = (unit.dx - 0.5) * 2;
    final y = (unit.dy - 0.5) * 2;
    final sx = cx + (x - y) * spanX * 0.72;
    final sy = cy + (x + y) * spanY * depth;
    return Offset(sx, sy);
  }

  Size tileSize(Size boardSize) {
    final base = math.min(boardSize.width, boardSize.height);
    final w = base / (cellsPerSide + 1.6);
    return Size(w * 1.05, w * 0.72);
  }

  /// همان مسیر، روی کادر زمینِ تصویر مرجع (۵۷۶×۱۰۲۴).
  Offset projectPhoto(Offset unit, Size boardSize) {
    final cx = boardSize.width * 0.50;
    final cy = boardSize.height * 0.405;
    final spanX = boardSize.width * 0.30;
    final spanY = boardSize.height * 0.132;
    final x = (unit.dx - 0.5) * 2;
    final y = (unit.dy - 0.5) * 2;
    return Offset(
      cx + (x - y) * spanX,
      cy + (x + y) * spanY,
    );
  }

  /// کادر تخت دورتا‌دور، هم‌محور با ماکت. [inset] فاصلهٔ مرکز خانه از لبه است.
  Offset projectFlat(Offset unit, Size boardSize, double inset) {
    final w = math.max(1.0, boardSize.width - inset * 2);
    final h = math.max(1.0, boardSize.height - inset * 2);
    return Offset(inset + unit.dx * w, inset + unit.dy * h);
  }

  /// گوشهٔ تزئینی تاج (بالا / دورترین).
  Offset throneAnchor(Size boardSize) =>
      project(const Offset(0.5, 0), boardSize, depth: 0.52);

  Offset centerAnchor(Size boardSize) =>
      project(const Offset(0.5, 0.5), boardSize, depth: 0.55);
}
