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

// ---------------------------------------------------------------------------
// ثابت‌های هندسی
// ---------------------------------------------------------------------------

const double _kBarHeight = 64;
const double _kBottomRadius = 24;
const double _kTopRadius = 18;

const double _kCircleRadius = 32;
const double _kCircleCenterAboveBarTop = -8; // دایره پایین، بخشی داخل باکس

const double _kWaveWidth = 180;
const double _kWaveDepthRest = 48;
const double _kWaveDepthMoving = 56;
const double _kDiveDistance = 12;

const int _kItemCount = 5;
const int _kCenterIndex = 2;

const double _kIconCenterFromBarTop = 34;

// اندازه آیکون‌ها
const double _kInactiveIconSize = 32;
const double _kCenterInactiveIconSize = 36;
const double _kActiveIconSize = 40;

// رنگ‌ها (مطابق تم صفحه هوم)
const Color _kColorActive = Color(0xFF168A5B); // سبز اصلی هوم
const Color _kColorInactive = Color(0xFF111111); // مشکی
const Color _kColorBar = Color(0xFFFFFFFF);
const Color _kColorCenterInactive = Color(0xFF111111);

// هویت آیتم مرکزی (سبز گرادیان مثل دکمه دستیار هوشمند)
const Color _kColorCenterIconActive = Color(0xFFFFFFFF);
const LinearGradient _kCenterGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF3BB273), Color(0xFF168A5B)],
);
const Color _kColorCenterRing = Color(0x663BB273);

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
    // مدت زمان به فاصله بستگی دارد؛ روی هر tap دوباره تنظیم می‌شود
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

  // ایندکسِ آخرین صفحه‌ی بازشده — برای انیمیشن هنگام جابه‌جایی بین صفحات
  // (چون فوتر در هر صفحه از نو ساخته می‌شود، این مقدار در حافظه‌ی سراسری نگه داشته می‌شود)
  static int _globalLastIndex = 0;
  bool _mountAnimPending = false;

  // زمانِ آخرین تپ روی فوتر (به میلی‌ثانیه) برای سینکِ انیمیشن با لود صفحه:
  // وقتی صفحه‌ی جدید می‌آید، موج دقیقاً از همان نقطه‌ای ادامه می‌یابد
  // که بر اساس زمان گذشته‌ی از تپ باید باشد (نه از صفر).
  static int _globalNavStartMs = 0;
  static bool _navFromTap = false;

  @override
  void initState() {
    super.initState();
    _prevIndex = widget.index;
    _travel.addListener(_onTravelTick);
  }

  // موقعیت آیتم‌ها از عرض صفحه (فوتر تمام‌عرض است) — بدون نیاز به LayoutBuilder
  void _syncItemXs(double width) {
    final sidePadding = 64.0;
    final step = (width - sidePadding * 2) / (_kItemCount - 1);
    _itemXs = List.generate(_kItemCount, (i) => sidePadding + step * i);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // اگر ایندکس این صفحه با صفحه‌ی قبلی فرق دارد، انیمیشن حرکت مایع را آماده کن.
    // موقعیت‌ها همین‌جا (قبل از build) از عرض صفحه محاسبه می‌شود تا شروعِ انیمیشن
    // دقیقاً همزمان با اولین فریمِ صفحه باشد (سینک با لود صفحه).
    if (_globalLastIndex != widget.index && !_mountAnimPending) {
      _syncItemXs(MediaQuery.sizeOf(context).width);
      _mountAnimPending = true;

      // مدت زمان کل حرکت بر اساس تعداد گام‌ها
      final steps = (widget.index - _globalLastIndex).abs();
      final travelMs = 260 + steps * 165;

      // اگر از تپِ فوتر آمده باشیم، موج از وسطِ راه ادامه می‌یابد؛
      // اگر از جای دیگر (لینک مستقیم/دکمه بازگشت) آمده باشیم، از صفر انیمیت می‌شود.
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
          // حرکت کامل شده؛ فقط موقعیت نهایی را نگه دار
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
    // مدت زمانِ اصلی و نرم (همان تایم‌لاین اصلی)
    final steps = (widget.index - _prevIndex).abs();
    final travelMs = 260 + steps * 165; // 1step≈425ms، 4step≈920ms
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
    // وقتی صفحه/Mنوی بیرونی ایندکس را عوض می‌کند (بدون از بین رفتن ویجت)
    if (oldWidget.index != widget.index) {
      setState(() {
        // از جای آیتم قبلی به سمت آیتم جدید حرکت کن (نه از خودِ آیتم جدید)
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
    // زمانِ تپ را ثبت کن تا صفحه‌ی بعدی موج را از وسطِ راه ادامه دهد
    _globalNavStartMs = DateTime.now().millisecondsSinceEpoch;
    _navFromTap = true;
    setState(() {
      _fromX = _currentWaveX();
      _toX = _itemXs[i];
    });
    widget.onChanged(i);
    // مسیریابی بلافاصله انجام می‌شود و این ویجت از بین می‌رود؛
    // انیمیشنِ حرکت مایع روی صفحه‌ی جدید از جای قبلی اجرا می‌شود.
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
    final local =
        ((t - _kTravelEndRatio) / (_kRiseEndRatio - _kTravelEndRatio))
            .clamp(0.0, 1.0);
    return _kDiveDistance * (1 - Curves.easeOutCubic.transform(local));
  }

  double _phaseCircleScale(double t) {
    const minScale = 0.95;
    if (t < _kDiveEndRatio) {
      return 1.0 -
          (1.0 - minScale) *
              Curves.easeInCubic.transform((t / _kDiveEndRatio).clamp(0.0, 1.0));
    }
    if (t < _kTravelEndRatio) return minScale;
    if (t < _kRiseEndRatio) {
      final local =
          ((t - _kTravelEndRatio) / (_kRiseEndRatio - _kTravelEndRatio))
              .clamp(0.0, 1.0);
      return minScale + (1.0 - minScale) * Curves.easeOutCubic.transform(local);
    }
    final local =
        ((t - _kRiseEndRatio) / (1 - _kRiseEndRatio)).clamp(0.0, 1.0);
    return 1.0 + 0.025 * math.sin(math.pi * local);
  }

  double _phaseWaveDepth(double t) {
    if (t < _kDiveEndRatio) {
      return _kWaveDepthRest +
          (_kWaveDepthMoving - _kWaveDepthRest) *
              Curves.easeInCubic.transform((t / _kDiveEndRatio).clamp(0.0, 1.0));
    }
    if (t < _kTravelEndRatio) return _kWaveDepthMoving;
    if (t >= _kRiseEndRatio) return _kWaveDepthRest;
    final local =
        ((t - _kTravelEndRatio) / (_kRiseEndRatio - _kTravelEndRatio))
            .clamp(0.0, 1.0);
    return _kWaveDepthMoving -
        (_kWaveDepthMoving - _kWaveDepthRest) * Curves.easeOutCubic.transform(local);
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
            // در حالت سکون، موج/دایره دقیقاً روی آیتم فعال است.
            // اگر انیمیشنِ «ورود به صفحه» در انتظار است، موج از موقعیتی که
            // بر اساس زمانِ تپ باید باشد (وسطِ راه) کشیده می‌شود تا همزمان
            // با لودِ صفحه در حال حرکت باشد (نه بعد از لود، نه از صفر).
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
              final size =
                  iconTab ? _kCenterInactiveIconSize : _kInactiveIconSize;
              final color =
                  iconTab ? _kColorCenterInactive : _kColorInactive;

              final react = reactions[i];
              if (react > 0.35) continue; // غرق کامل زیر موج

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

            // ── آیکون فعال داخل دایره — با افکت «جوهر از دو طرف» ──
            final activeIsCenter = widget.index == _kCenterIndex;
            final activeColor =
                activeIsCenter ? _kColorCenterIconActive : _kColorActive;
            final activeOpacity = (drawP / 0.15).clamp(0.0, 1.0);

            // ── ناحیه‌های لمسی (آیتم مرکزی پهن‌تر) ──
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
                        width: width,
                        waveX: circleX,
                        waveDepth: depth,
                        waveVerticalOffset: waveVerticalOffset,
                        circleYOffset: circleYOffset,
                        circleScale: circleScale,
                        activeIndex: widget.index,
                        moving: moving,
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
// آیکون فعال با افکت «جوهر از دو طرف»: دو قلم‌موی نرم از لبه‌های چپ و راست به
// سمت مرکز می‌آیند و آیکون را آشکار می‌کنند. شکل آیکون دقیقاً همان گلیف واقعی
// است (ماسک می‌شود، نه اینکه دوباره رسم شود) پس هرگز تغییر شکل نمی‌دهد.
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

    // حرکت نرم‌تر نوک‌ها (شتاب و ترمز ملایم)
    final eased = Curves.easeInOutCubic.transform(p);

    // لبه‌های نرم قلم‌مو (کسر عرض)
    const band = 0.07;
    final leftTip = 0.5 * eased; // از ۰ تا ۰٫۵
    final rightTip = 1 - 0.5 * eased; // از ۱ تا ۰٫۵

    // وقتی نوک‌ها به هم رسیدند، کل آیکون کامل است
    if (leftTip + band >= rightTip - band) return icon;

    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) {
        final a = leftTip;
        final b = rightTip;
        final opaque = Colors.white;
        final clear = Colors.transparent;
        // کمی مایل تا مثل ضربه‌ی قلم‌مو/مداد به نظر برسد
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
    required this.width,
    required this.waveX,
    required this.waveDepth,
    required this.waveVerticalOffset,
    required this.circleYOffset,
    required this.circleScale,
    required this.activeIndex,
    required this.moving,
  });

  final double barTopY;
  final double width;
  final double waveX;
  final double waveDepth;
  final double waveVerticalOffset;
  final double circleYOffset;
  final double circleScale;
  final int activeIndex;
  final bool moving;

  bool get _isCenterActive => activeIndex == _kCenterIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final barBotY = barTopY + _kBarHeight;

    final surface = _buildSurfacePath(size, barBotY);

    // ── بدنه نوار — سفید مات ──
    canvas.drawPath(surface, Paint()..color = _kColorBar);

    // ── ۲-ب. خط سایه‌ی موج تا گودی کاملا دیده شود ──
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

    // ── ۵. سایه/هاله دایره ──
    if (_isCenterActive) {
      // هاله سبز ملایم دو لایه
      canvas.drawCircle(
        circleCenter,
        radius,
        Paint()
          ..color = const Color(0x3D3BB273)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20),
      );
      canvas.drawCircle(
        circleCenter,
        radius,
        Paint()
          ..color = const Color(0x24168A5B)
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
      final circleShadow = Paint()
        ..color = const Color(0x1F000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
      canvas.drawCircle(
        Offset(circleCenter.dx, circleCenter.dy + 6),
        radius,
        circleShadow,
      );
    }

    // ── ۶. بدنه دایره ──
    if (_isCenterActive) {
      final circleRect = Rect.fromCircle(center: circleCenter, radius: radius);
      final gradientPaint = Paint()..shader = _kCenterGradient.createShader(circleRect);
      canvas.drawCircle(circleCenter, radius, gradientPaint);
      // حلقه باریک سبز
      canvas.drawCircle(
        circleCenter,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = _kColorCenterRing,
      );
      // سایه داخلی شیشه‌ای (پایین)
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
      canvas.drawCircle(
        circleCenter,
        radius,
        Paint()..color = _kColorBar,
      );
    }

    // ── لب مایع دور دایره (فقط حین حرکت) ──
    if (moving) {
      final rim = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3
        ..color = _kColorBar.withValues(alpha: 0.85);
      canvas.drawCircle(circleCenter, radius + 1.5, rim);
    }
  }

  // -------------------------------------------------------------------------
  // مسیر بدنه: سطح مایع + لبه بالایی پیوسته + گوشه‌ها
  // -------------------------------------------------------------------------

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

  /// فقط خط لبه‌ی بالایی موج (برای برجسته‌کردن گودی در بدنه)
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