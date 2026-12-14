// lib/app/widgets/morphing_bottom_nav/morphing_bottom_nav.dart
//
// منوی پایین مایع (Liquid Morphing Bottom Nav) — کامپوننت قابل استفاده مجدد
//  - سطح مایع سفید + دایره شناور که عمیق درون مایع غوطه‌ور است
//  - موجی که دقیقا زیر دایره حرکت می‌کند (یک AnimationController مشترک)
//  - انیمیشن Dive → Travel → Rise → Micro-bounce (روان و سریع)
//  - شفافیت شیشه‌ای دور دایره (حلالی دور آن)
//  - ۵ آیتم با آیتم مرکزی خاص
//  - آیکون‌ها از طریق `iconFor` توسط صفحه‌ی استفاده‌کننده تأمین می‌شود

import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

// ---------------------------------------------------------------------------
// ثابت‌های هندسی — نسخه کوچک‌شده
// ---------------------------------------------------------------------------

const double _kBarHeight = 56; // قبلاً 64
const double _kBottomRadius = 20; // قبلاً 24
const double _kTopRadius = 16; // قبلاً 18

const double _kCircleRadius = 26; // قبلاً 32
const double _kCircleCenterAboveBarTop = -8;

const double _kWaveWidth = 150; // قبلاً 180
const double _kWaveDepthRest = 38; // قبلاً 48
const double _kWaveDepthMoving = 44; // قبلاً 56
const double _kDiveDistance = 10; // قبلاً 12

const int _kItemCount = 5;
const int _kCenterIndex = 2;

const double _kIconCenterFromBarTop = 30; // قبلاً 34

// اندازه آیکون‌ها — کوچک‌تر
const double _kInactiveIconSize = 24; // قبلاً 32
const double _kCenterInactiveIconSize = 28; // قبلاً 36
const double _kActiveIconSize = 30; // قبلاً 40

// رنگ‌ها (از تم پروژه — Theme-driven؛ حالت فعال = Primary)
Color _colorActive(BuildContext context) => context.primary;
Color _colorInactive(BuildContext context) => context.onSurfaceVariant;
Color _colorBar(BuildContext context) => Colors.white; // سفید کامل
Color _colorCenterInactive(BuildContext context) => context.onSurfaceVariant;

Color _colorCenterIconActive(BuildContext context) => context.onPrimary;
Color _centerRing(BuildContext context) =>
    context.primary.withValues(alpha: 0.40);
LinearGradient _centerGradient(BuildContext context) => LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [context.primaryHover, context.primary],
);

// ---------------------------------------------------------------------------
// تایم‌لاین حرکت (بر حسب میلی‌ثانیه / کل ۵۲۰ — سریع و روان)
// ---------------------------------------------------------------------------

const double _kMoveTotal = 520;
const double _kDiveEndRatio = 90 / _kMoveTotal; // 0 → 90ms
const double _kTravelEndRatio = 380 / _kMoveTotal; // 90 → 380ms
const double _kOvershootEndRatio = 430 / _kMoveTotal; // 380 → 430ms
const double _kRiseEndRatio = 470 / _kMoveTotal; // 380 → 470ms
const double _kDrawStartRatio = 400 / _kMoveTotal; // 400ms

/// منحنی سفر افقی (شروع سریع، میانه نرم، رسیدن آهسته)
const Cubic _kTravelCurve = Cubic(0.18, 0.72, 0.12, 1.0);

// ===========================================================================
// ویجت
// ===========================================================================

class MorphingBottomNav extends StatefulWidget {
  const MorphingBottomNav({
    super.key,
    required this.index,
    required this.onChanged,
    required this.iconFor,
  });

  final int index;
  final ValueChanged<int> onChanged;

  /// تابع تأمین آیکون هر آیتم (`active = true` برای حالت فعال)
  final IconData Function(int index, bool active) iconFor;

  @override
  State<MorphingBottomNav> createState() => _MorphingBottomNavState();
}

class _MorphingBottomNavState extends State<MorphingBottomNav>
    with TickerProviderStateMixin {
  late final AnimationController _travel = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: 1,
  );

  late final AnimationController _draw = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 1,
  );

  double _fromX = 0;
  double _toX = 0;
  bool _drawStarted = true;
  List<double> _itemXs = List<double>.filled(_kItemCount, 0);
  int _prevIndex = 0;

  static int _globalLastIndex = 0;
  bool _mountAnimPending = false;

  static int _globalNavStartMs = 0;
  static bool _navFromTap = false;

  @override
  void initState() {
    super.initState();
    _prevIndex = widget.index;
    _travel.addListener(_onTravelTick);
  }

  void _syncItemXs(double width) {
    final sidePadding = 64.0;
    final step = (width - sidePadding * 2) / (_kItemCount - 1);
    _itemXs = List.generate(_kItemCount, (i) => sidePadding + step * i);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_globalLastIndex != widget.index && !_mountAnimPending) {
      _syncItemXs(MediaQuery.sizeOf(context).width);
      _mountAnimPending = true;

      final steps = (widget.index - _globalLastIndex).abs();
      final travelMs = 260 + steps * 165;

      double startValue = 0.0;
      if (_navFromTap) {
        final elapsed =
            DateTime.now().millisecondsSinceEpoch - _globalNavStartMs;
        startValue = elapsed > 0 ? (elapsed / travelMs).clamp(0.0, 1.0) : 0.0;
      }

      _travel.value = startValue;
      _fromX = _itemXs[_globalLastIndex];
      _toX = _itemXs[widget.index];
      _prevIndex = _globalLastIndex;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (startValue >= 1.0) {
          _globalLastIndex = widget.index;
          _mountAnimPending = false;
          setState(() {});
          return;
        }
        _startMountAnimation(from: startValue);
      });
      _navFromTap = false;
    }
  }

  void _startMountAnimation({double from = 0}) {
    setState(() {
      _fromX = _itemXs[_globalLastIndex];
      _toX = _itemXs[widget.index];
      _prevIndex = _globalLastIndex;
    });
    final steps = (widget.index - _prevIndex).abs();
    final travelMs = 260 + steps * 165;
    _travel.duration = Duration(milliseconds: travelMs);
    _drawStarted = false;
    _draw.stop();
    _draw.value = 0;
    _travel.forward(from: from);
    _globalLastIndex = widget.index;
    _mountAnimPending = false;
  }

  @override
  void didUpdateWidget(covariant MorphingBottomNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      setState(() {
        _fromX = _travel.isAnimating
            ? _phaseX(_travel.value)
            : _itemXs[oldWidget.index];
        _toX = _itemXs[widget.index];
        _prevIndex = oldWidget.index;
      });
      final steps = (widget.index - _prevIndex).abs();
      final travelMs = 260 + steps * 165;
      _travel.duration = Duration(milliseconds: travelMs);
      _drawStarted = false;
      _draw.stop();
      _draw.value = 0;
      _travel.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _travel.dispose();
    _draw.dispose();
    super.dispose();
  }

  void _onTravelTick() {
    if (!_drawStarted && _travel.value >= _kDrawStartRatio) {
      _drawStarted = true;
      _draw.forward(from: 0);
    }
  }

  void _onTap(int i) {
    if (i == widget.index) return;
    _globalNavStartMs = DateTime.now().millisecondsSinceEpoch;
    _navFromTap = true;
    setState(() {
      _fromX = _currentWaveX();
      _toX = _itemXs[i];
    });
    widget.onChanged(i);
  }

  // -------------------------------------------------------------------------
  // محاسبه‌ی حالت حرکت در هر فریم
  // -------------------------------------------------------------------------

  double _currentWaveX() {
    if (_travel.isAnimating) return _phaseX(_travel.value);
    return _itemXs[widget.index];
  }

  double _phaseX(double t) {
    const overshoot = 3.0;
    if (t <= _kDiveEndRatio) return _fromX;
    if (t < _kTravelEndRatio) {
      final local = (t - _kDiveEndRatio) / (_kTravelEndRatio - _kDiveEndRatio);
      return lerpDouble(
            _fromX,
            _toX + overshoot,
            _kTravelCurve.transform(local.clamp(0.0, 1.0)),
          ) ??
          _toX;
    }
    if (t < _kOvershootEndRatio) {
      final local =
          (t - _kTravelEndRatio) / (_kOvershootEndRatio - _kTravelEndRatio);
      return lerpDouble(
            _toX + overshoot,
            _toX,
            Curves.easeOutCubic.transform(local.clamp(0.0, 1.0)),
          ) ??
          _toX;
    }
    return _toX;
  }

  double _phaseCircleYOffset(double t) {
    if (t < _kDiveEndRatio) {
      return _kDiveDistance *
          Curves.easeOutCubic.transform((t / _kDiveEndRatio).clamp(0.0, 1.0));
    }
    if (t < _kTravelEndRatio) return _kDiveDistance;
    if (t >= _kRiseEndRatio) return 0;
    final local = ((t - _kTravelEndRatio) / (_kRiseEndRatio - _kTravelEndRatio))
        .clamp(0.0, 1.0);
    return _kDiveDistance * (1 - Curves.easeOutCubic.transform(local));
  }

  double _phaseCircleScale(double t) {
    const minScale = 0.95;
    if (t < _kDiveEndRatio) {
      return 1.0 -
          (1.0 - minScale) *
              Curves.easeInCubic.transform(
                (t / _kDiveEndRatio).clamp(0.0, 1.0),
              );
    }
    if (t < _kTravelEndRatio) return minScale;
    if (t < _kRiseEndRatio) {
      final local =
          ((t - _kTravelEndRatio) / (_kRiseEndRatio - _kTravelEndRatio)).clamp(
            0.0,
            1.0,
          );
      return minScale + (1.0 - minScale) * Curves.easeOutCubic.transform(local);
    }
    final local = ((t - _kRiseEndRatio) / (1 - _kRiseEndRatio)).clamp(0.0, 1.0);
    return 1.0 + 0.025 * math.sin(math.pi * local);
  }

  double _phaseWaveDepth(double t) {
    if (t < _kDiveEndRatio) {
      return _kWaveDepthRest +
          (_kWaveDepthMoving - _kWaveDepthRest) *
              Curves.easeInCubic.transform(
                (t / _kDiveEndRatio).clamp(0.0, 1.0),
              );
    }
    if (t < _kTravelEndRatio) return _kWaveDepthMoving;
    if (t >= _kRiseEndRatio) return _kWaveDepthRest;
    final local = ((t - _kTravelEndRatio) / (_kRiseEndRatio - _kTravelEndRatio))
        .clamp(0.0, 1.0);
    return _kWaveDepthMoving -
        (_kWaveDepthMoving - _kWaveDepthRest) *
            Curves.easeOutCubic.transform(local);
  }

  double _phaseWaveVerticalOffset(double t) {
    return _phaseCircleYOffset(t) * (13.0 / _kDiveDistance);
  }

  double _phaseWaveRipple(double t) {
    if (t < _kDiveEndRatio || t > _kTravelEndRatio) return 0;
    final local = (t - _kDiveEndRatio) / (_kTravelEndRatio - _kDiveEndRatio);
    if (local < 0.45) return -1.5 * (local / 0.45);
    if (local < 0.75) return -1.5 + 2.5 * ((local - 0.45) / 0.30);
    return 1 - ((local - 0.75) / 0.25);
  }

  /// واکنش آبشاری آیکون‌ها هنگام عبور موج
  List<double> _computeIconReactions(double t) {
    final reactions = List<double>.filled(_kItemCount, 0);
    if (!_travel.isAnimating) return reactions;

    final dist = (_toX - _fromX).abs();
    if (dist < 1) return reactions;

    final startX = math.min(_fromX, _toX);
    final stepW = dist / (_kItemCount - 1);
    const stepDelayMs = 16.0;
    const reactionHalfMs = 50.0;

    final arrivalBaseMs = _kDiveEndRatio * _kMoveTotal;
    final currentMs = t * _kMoveTotal;

    for (var i = 0; i < _kItemCount; i++) {
      if (i == widget.index) continue;
      final p = _itemXs[i];
      final fromStart = (p - startX).abs();
      if (fromStart <= 1 || fromStart >= dist - 1) continue;
      final delayMs = (fromStart / stepW) * stepDelayMs;
      final peakMs = arrivalBaseMs + delayMs;
      final dt = currentMs - peakMs;
      final m = 1 - (dt.abs() / reactionHalfMs);
      if (m > 0) reactions[i] = m.clamp(0.0, 1.0);
    }
    return reactions;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final barTopY = height - _kBarHeight;
        final barBottomY = height;

        final sidePadding = 64.0;
        final usableWidth = width - sidePadding * 2;
        final step = usableWidth / (_kItemCount - 1);
        _itemXs = List.generate(_kItemCount, (i) => sidePadding + step * i);
        assert(_itemXs.first > 24, 'first icon too close to edge');
        assert(width - _itemXs.last > 24, 'last icon too close to edge');

        return AnimatedBuilder(
          animation: Listenable.merge([_travel, _draw]),
          builder: (context, child) {
            final t = _travel.value;
            final colorActive = _colorActive(context);
            final colorInactive = _colorInactive(context);
            final colorBar = _colorBar(context);
            final colorCenterInactive = _colorCenterInactive(context);
            final colorCenterIconActive = _colorCenterIconActive(context);
            final centerGradient = _centerGradient(context);
            final centerRing = _centerRing(context);
            final haloOuter = context.primary.withValues(alpha: 0.24);
            final haloInner = context.primary.withValues(alpha: 0.14);

            final double circleX;
            if (_travel.isAnimating) {
              circleX = _phaseX(t);
            } else if (_mountAnimPending) {
              circleX = _phaseX(t);
            } else {
              circleX = _itemXs[widget.index];
            }
            final depth = _phaseWaveDepth(t);
            final circleYOffset = _phaseCircleYOffset(t);
            final circleScale = _phaseCircleScale(t);
            final drawP = _draw.value;
            final waveVerticalOffset =
                _phaseWaveVerticalOffset(t) + _phaseWaveRipple(t);
            final reactions = _computeIconReactions(t);
            final moving = _travel.isAnimating;
            final circleCenterY =
                barTopY - _kCircleCenterAboveBarTop + circleYOffset;

            // ── آیکون‌های غیرفعال ──
            final iconWidgets = <Widget>[];
            for (var i = 0; i < _kItemCount; i++) {
              if (i == widget.index) continue;
              final iconTab = i == _kCenterIndex;
              final size = iconTab
                  ? _kCenterInactiveIconSize
                  : _kInactiveIconSize;
              final color = iconTab ? colorCenterInactive : colorInactive;

              final react = reactions[i];
              if (react > 0.35) continue;

              final translateY = 8 * react;
              final opacity = 1 - 0.32 * react;
              final scale = 1 - 0.08 * react;

              iconWidgets.add(
                Positioned(
                  left: _itemXs[i] - size / 2,
                  top: barTopY + _kIconCenterFromBarTop - size / 2 + translateY,
                  child: Transform.scale(
                    scale: scale,
                    child: Opacity(
                      opacity: opacity,
                      child: Icon(
                        widget.iconFor(i, false),
                        size: size,
                        color: color,
                      ),
                    ),
                  ),
                ),
              );
            }

            final activeIsCenter = widget.index == _kCenterIndex;
            final activeColor = activeIsCenter
                ? colorCenterIconActive
                : colorActive;
            final activeOpacity = (drawP / 0.15).clamp(0.0, 1.0);

            final zones = <Widget>[
              for (var i = 0; i < _kItemCount; i++)
                if (i != _kCenterIndex)
                  Positioned(
                    left: _itemXs[i] - step / 2,
                    top: 0,
                    bottom: 0,
                    width: step,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _onTap(i),
                    ),
                  ),
            ];
            zones.add(
              Positioned(
                left: _itemXs[_kCenterIndex] - (step + 40) / 2,
                top: 0,
                bottom: 0,
                width: step + 40,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _onTap(_kCenterIndex),
                ),
              ),
            );

            return SizedBox(
              width: width,
              height: height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _LiquidNavPainter(
                        barTopY: barTopY,
                        barBottomY: barBottomY,
                        width: width,
                        waveX: circleX,
                        waveDepth: depth,
                        waveVerticalOffset: waveVerticalOffset,
                        circleYOffset: circleYOffset,
                        circleScale: circleScale,
                        activeIndex: widget.index,
                        moving: moving,
                        barColor: colorBar,
                        centerGradient: centerGradient,
                        centerRingColor: centerRing,
                        haloOuter: haloOuter,
                        haloInner: haloInner,
                      ),
                    ),
                  ),
                  ...iconWidgets,
                  Positioned(
                    left: circleX - _kActiveIconSize / 2,
                    top: circleCenterY - _kActiveIconSize / 2,
                    child: Opacity(
                      opacity: activeOpacity,
                      child: _DrawnIcon(
                        iconData: widget.iconFor(widget.index, true),
                        size: _kActiveIconSize,
                        color: activeColor,
                        progress: drawP,
                      ),
                    ),
                  ),
                  ...zones,
                ],
              ),
            );
          },
        );
      },
    );
  }
}

// ===========================================================================
// آیکون فعال با افکت «جوهر از دو طرف»
// ===========================================================================

class _DrawnIcon extends StatelessWidget {
  const _DrawnIcon({
    required this.iconData,
    required this.size,
    required this.color,
    required this.progress,
  });

  final IconData iconData;
  final double size;
  final Color color;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final p = progress.clamp(0.0, 1.0);
    if (p <= 0) return SizedBox(width: size, height: size);

    final icon = Icon(iconData, size: size, color: color);

    final eased = Curves.easeInOutCubic.transform(p);

    const band = 0.07;
    final leftTip = 0.5 * eased;
    final rightTip = 1 - 0.5 * eased;

    if (leftTip + band >= rightTip - band) return icon;

    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) {
        final a = leftTip;
        final b = rightTip;
        final opaque = Colors.white;
        final clear = Colors.transparent;
        return LinearGradient(
          begin: const Alignment(-1, -0.18),
          end: const Alignment(1, 0.18),
          colors: [opaque, opaque, clear, clear, opaque, opaque],
          stops: [
            0,
            a,
            math.min(0.999, a + band),
            math.max(0.001, b - band),
            b,
            1,
          ],
        ).createShader(bounds);
      },
      child: icon,
    );
  }
}

// ===========================================================================
// نقاش: سطح مایع + دایره + هاله‌ها
// ===========================================================================

class _LiquidNavPainter extends CustomPainter {
  _LiquidNavPainter({
    required this.barTopY,
    required this.barBottomY,
    required this.width,
    required this.waveX,
    required this.waveDepth,
    required this.waveVerticalOffset,
    required this.circleYOffset,
    required this.circleScale,
    required this.activeIndex,
    required this.moving,
    required this.barColor,
    required this.centerGradient,
    required this.centerRingColor,
    required this.haloOuter,
    required this.haloInner,
  });

  final double barTopY;
  final double barBottomY;
  final double width;
  final double waveX;
  final double waveDepth;
  final double waveVerticalOffset;
  final double circleYOffset;
  final double circleScale;
  final int activeIndex;
  final bool moving;
  final Color barColor;
  final LinearGradient centerGradient;
  final Color centerRingColor;
  final Color haloOuter;
  final Color haloInner;

  bool get _isCenterActive => activeIndex == _kCenterIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final barBotY = barBottomY;

    final surface = _buildSurfacePath(size, barBotY);

    // بدنه نوار — سفید کامل (بدون شفافیت)
    canvas.drawPath(surface, Paint()..color = barColor);

    // خط سایه‌ی موج
    final dipEdge = _buildDipEdgePath(size);
    final dipShadow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = const Color(0x14000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawPath(dipEdge, dipShadow);
    final dipBright = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0x33FFFFFF);
    canvas.drawPath(dipEdge, dipBright);

    final circleCenterY = barTopY - _kCircleCenterAboveBarTop + circleYOffset;
    final circleCenter = Offset(waveX, circleCenterY);
    final radius = _kCircleRadius * circleScale;

    // سایه/هاله دایره
    if (_isCenterActive) {
      canvas.drawCircle(
        circleCenter,
        radius,
        Paint()
          ..color = haloOuter
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20),
      );
      canvas.drawCircle(
        circleCenter,
        radius,
        Paint()
          ..color = haloInner
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 34),
      );
      canvas.drawCircle(
        Offset(circleCenter.dx, circleCenter.dy + 6),
        radius,
        Paint()
          ..color = const Color(0x1F000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );
    } else {
      canvas.drawCircle(
        Offset(circleCenter.dx, circleCenter.dy + 6),
        radius,
        Paint()
          ..color = const Color(0x1F000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );
    }

    // بدنه دایره
    if (_isCenterActive) {
      final circleRect = Rect.fromCircle(center: circleCenter, radius: radius);
      final gradientPaint = Paint()
        ..shader = centerGradient.createShader(circleRect);
      canvas.drawCircle(circleCenter, radius, gradientPaint);
      canvas.drawCircle(
        circleCenter,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = centerRingColor,
      );
      canvas.save();
      canvas.clipPath(Path()..addOval(circleRect));
      final inner = Paint()
        ..color = const Color(0x14800000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawCircle(
        Offset(circleCenter.dx, circleCenter.dy + radius * 0.62),
        radius * 0.55,
        inner,
      );
      canvas.restore();
    } else {
      canvas.drawCircle(circleCenter, radius, Paint()..color = barColor);
    }

    // لب مایع دور دایره (فقط حین حرکت)
    if (moving) {
      final rim = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3
        ..color = barColor.withValues(alpha: 0.85);
      canvas.drawCircle(circleCenter, radius + 1.5, rim);
    }
  }

  Path _buildSurfacePath(Size size, double barBotY) {
    final path = Path();

    final halfMax = _kWaveWidth / 2;
    final half = math.max(
      46.0,
      math.min(halfMax, math.min(waveX - 4, width - waveX - 4)),
    );
    final x0 = waveX - half;
    final x1 = waveX + half;
    final topY = barTopY;

    final dipBase = topY + waveVerticalOffset + waveDepth;
    final shoulderLift = waveVerticalOffset * 0.85;

    path.moveTo(0, topY + _kTopRadius);
    path.quadraticBezierTo(0, topY, _kTopRadius, topY);

    if (x0 > _kTopRadius) {
      path.lineTo(x0, topY);
    }

    path.cubicTo(
      x0 + half * 0.62,
      topY + shoulderLift,
      waveX - 38,
      dipBase - 6,
      waveX,
      dipBase,
    );
    path.cubicTo(
      waveX + 38,
      dipBase - 6,
      x1 - half * 0.62,
      topY + shoulderLift,
      x1,
      topY,
    );

    if (x1 < width - _kTopRadius) {
      path.lineTo(width - _kTopRadius, topY);
    }

    path.quadraticBezierTo(width, topY, width, topY + _kTopRadius);
    path.lineTo(width, barBotY - _kBottomRadius);
    path.quadraticBezierTo(width, barBotY, width - _kBottomRadius, barBotY);
    path.lineTo(_kBottomRadius, barBotY);
    path.quadraticBezierTo(0, barBotY, 0, barBotY - _kBottomRadius);
    path.lineTo(0, topY + _kTopRadius);

    path.close();
    return path;
  }

  Path _buildDipEdgePath(Size size) {
    final path = Path();

    final halfMax = _kWaveWidth / 2;
    final half = math.max(
      46.0,
      math.min(halfMax, math.min(waveX - 4, width - waveX - 4)),
    );
    final x0 = waveX - half;
    final x1 = waveX + half;
    final topY = barTopY;

    final dipBase = topY + waveVerticalOffset + waveDepth;
    final shoulderLift = waveVerticalOffset * 0.85;

    path.moveTo(0, topY + _kTopRadius);
    path.quadraticBezierTo(0, topY, _kTopRadius, topY);

    if (x0 > _kTopRadius) {
      path.lineTo(x0, topY);
    }

    path.cubicTo(
      x0 + half * 0.62,
      topY + shoulderLift,
      waveX - 38,
      dipBase - 6,
      waveX,
      dipBase,
    );
    path.cubicTo(
      waveX + 38,
      dipBase - 6,
      x1 - half * 0.62,
      topY + shoulderLift,
      x1,
      topY,
    );

    if (x1 < width - _kTopRadius) {
      path.lineTo(width - _kTopRadius, topY);
    }
    path.quadraticBezierTo(width, topY, width, topY + _kTopRadius);

    return path;
  }

  @override
  bool shouldRepaint(covariant _LiquidNavPainter old) {
    return old.waveX != waveX ||
        old.waveDepth != waveDepth ||
        old.waveVerticalOffset != waveVerticalOffset ||
        old.circleYOffset != circleYOffset ||
        old.circleScale != circleScale ||
        old.activeIndex != activeIndex ||
        old.moving != moving;
  }
}
