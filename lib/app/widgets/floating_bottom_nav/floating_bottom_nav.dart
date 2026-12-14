// lib/app/widgets/floating_bottom_nav/floating_bottom_nav.dart
//
// منوی پایین شناور — بازسازی دقیق تصویر مرجع (Bottom Navigation Menu)
//
//  - کپسول سفید بزرگ با گوشه‌های بسیار گرد که روی محتوا شناور است
//  - ۴ آیتم کاملاً مساوی (راست به چپ): چت‌ها / مخاطبین / تنظیمات / پروفایل
//  - آیتم فعال داخل یک Pill آبی بسیار روشن (#EAF5FC) قرار می‌گیرد
//  - Pill فعال هنگام جابه‌جایی نرم و طبیعی حرکت می‌کند (Ease-In-Out ≈ 300ms)
//  - آیکون و لیبل آیتم فعال آبی (#229ED9) می‌شوند
//  - پروفایل یک دایره گرادیانی بنفش با حرف «A» دارد
//  - هنگام Hover روی هر آیتم، باکس Hover با همان ابعاد و گردی حالت فعال نمایش داده می‌شود
//  - کاملاً Responsive برای موبایل (عرض ۸۸ تا ۹۰٪ صفحه، حداکثر ۸۲۰px)

import 'dart:math' as math;

import 'package:flutter/material.dart';

// ────────────────────────────────────────────────────────────────────────────
// رنگ‌های مرجع
// ────────────────────────────────────────────────────────────────────────────
const Color _kMenuBg = Color(0xFFFFFFFF);
const Color _kActiveBlue = Color(0xFF229ED9); // آبی Telegram
const Color _kPillColor = Color(0xFFEAF5FC); // آبی بسیار روشن
const Color _kHoverColor = Color(0xFFF3F8FC); // رنگ باکس Hover
const Color _kInactive = Color(0xFF20262E); // مشکی/سرمه‌ای
const Color _kProfileTop = Color(0xFFA98AEF);
const Color _kProfileBottom = Color(0xFF7350D8);
const Color _kShadowColor = Color(0x24000000);
const Color _kBorderColor = Color(0xFFEDF1F5);

const int _kItemCount = 4;

const List<String> _kLabels = ['چت‌ها', 'مخاطبین', 'تنظیمات', 'پروفایل'];
const String _kFontFamily = 'Vazirmatn';

class FloatingBottomNav extends StatefulWidget {
  const FloatingBottomNav({
    super.key,
    this.index = 0,
    this.onChanged,
    this.widthFraction = 0.86,
    this.maxWidth = 720,
    this.height = 64,
  });

  /// ایندکس آیتم فعال (پیش‌فرض: چت‌ها)
  final int index;

  /// هنگام انتخاب آیتم صدا زده می‌شود
  final ValueChanged<int>? onChanged;

  /// نسبت عرض منو به عرض صفحه (پیش‌فرض ۰.۸۶)
  final double widthFraction;

  /// حداکثر عرض منو (پیش‌فرض ۷۲۰px)
  final double maxWidth;

  /// ارتفاع منو (پیش‌فرض ۶۴px)
  final double height;

  @override
  State<FloatingBottomNav> createState() => _FloatingBottomNavState();
}

class _FloatingBottomNavState extends State<FloatingBottomNav>
    with TickerProviderStateMixin {
  late int _selected;
  int? _hovered;
  late final AnimationController _pillAnim;
  late final Animation<double> _pillTween;

  @override
  void initState() {
    super.initState();
    _selected = widget.index;
    _pillAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
      value: 1,
    );
    _pillTween = CurvedAnimation(
      parent: _pillAnim,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void didUpdateWidget(covariant FloatingBottomNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index && widget.index != _selected) {
      setState(() => _selected = widget.index);
      _pillAnim.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pillAnim.dispose();
    super.dispose();
  }

  void _onTap(int i) {
    if (i == _selected) {
      widget.onChanged?.call(i);
      return;
    }
    setState(() => _selected = i);
    _pillAnim.forward(from: 0);
    widget.onChanged?.call(i);
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;
    final width = math.min(screenW * widget.widthFraction, widget.maxWidth);

    // ── اندازه‌های Responsive ──────────────────────────────────────
    final isSmall = screenW < 400;
    final double iconSize = isSmall ? 20 : (screenW < 700 ? 24 : 28);
    final double labelSize = isSmall ? 11 : (screenW < 700 ? 12 : 13);
    final double gap = 4;
    final double pillInsetX = math.max(6, width * 0.011);
    final double pillInsetY = math.max(6, widget.height * 0.09);
    final double radius = (width * 0.055).clamp(38, 46);
    final double pillRadius =
        ((widget.height - pillInsetY * 2) / 2).clamp(30, 60).toDouble();

    final itemWidth = width / _kItemCount;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SizedBox(
        width: width,
        height: widget.height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final innerW = constraints.maxWidth;
            final innerH = constraints.maxHeight;

            return Stack(
              clipBehavior: Clip.none,
              children: [
                // ── بدنه‌ی کپسول سفید ──────────────────────────────
                Container(
                  width: innerW,
                  height: innerH,
                  decoration: BoxDecoration(
                    color: _kMenuBg,
                    borderRadius: BorderRadius.circular(radius),
                    border: Border.all(color: _kBorderColor, width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: _kShadowColor.withValues(alpha: 0.05),
                        blurRadius: 40,
                        spreadRadius: 1,
                        offset: const Offset(0, 16),
                      ),
                      BoxShadow(
                        color: _kShadowColor.withValues(alpha: 0.06),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                ),

                // ── Pill فعال (حرکت‌پذیر) ───────────────────────────
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeInOutCubic,
                  right: _selected * itemWidth + pillInsetX,
                  top: pillInsetY,
                  bottom: pillInsetY,
                  width: itemWidth - pillInsetX * 2,
                  child: AnimatedBuilder(
                    animation: _pillTween,
                    builder: (context, _) {
                      final t = _pillTween.value;
                      final scale =
                          0.94 + 0.06 * Curves.easeOutCubic.transform(t);
                      return Transform.scale(
                        scale: scale,
                        alignment: Alignment.center,
                        child: Container(
                          decoration: BoxDecoration(
                            color: _kPillColor,
                            borderRadius:
                                BorderRadius.circular(pillRadius),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // ── Pill Hover (هم‌اندازه با حالت فعال) ─────────────
                if (_hovered != null && _hovered != _selected)
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    right: _hovered! * itemWidth + pillInsetX,
                    top: pillInsetY,
                    bottom: pillInsetY,
                    width: itemWidth - pillInsetX * 2,
                    child: Container(
                      decoration: BoxDecoration(
                        color: _kHoverColor,
                        borderRadius: BorderRadius.circular(pillRadius),
                      ),
                    ),
                  ),

                // ── ۴ آیتم ──────────────────────────────────────────
                for (var i = 0; i < _kItemCount; i++)
                  Positioned(
                    right: i * itemWidth,
                    top: 0,
                    bottom: 0,
                    width: itemWidth,
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      onEnter: (_) =>
                          setState(() => _hovered = i),
                      onExit: (_) => setState(() => _hovered = null),
                      child: _NavItem(
                        index: i,
                        label: _kLabels[i],
                        iconSize: iconSize,
                        labelSize: labelSize,
                        gap: gap,
                        active: i == _selected,
                        onTap: () => _onTap(i),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ────────────────────────────────────────────────────────────────────────────
// هر آیتم منو
// ────────────────────────────────────────────────────────────────────────────
class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.index,
    required this.label,
    required this.iconSize,
    required this.labelSize,
    required this.gap,
    required this.active,
    required this.onTap,
  });

  final int index;
  final String label;
  final double iconSize;
  final double labelSize;
  final double gap;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedScale(
            scale: active ? 1.0 : 0.96,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: _ItemIcon(index: index, size: iconSize, active: active),
          ),
          SizedBox(height: gap),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeInOut,
            style: TextStyle(
              fontFamily: _kFontFamily,
              fontSize: labelSize,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? _kActiveBlue : _kInactive,
              letterSpacing: 0,
              height: 1.1,
            ),
            child: Text(label),
          ),
        ],
      ),
    );
  }
}

// ────────────────────────────────────────────────────────────────────────────
// آیکون هر آیتم
// ────────────────────────────────────────────────────────────────────────────
class _ItemIcon extends StatelessWidget {
  const _ItemIcon({
    required this.index,
    required this.size,
    required this.active,
  });

  final int index;
  final double size;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? _kActiveBlue : _kInactive;
    switch (index) {
      case 0:
        return Icon(
          active
              ? Icons.chat_bubble_rounded
              : Icons.chat_bubble_outline_rounded,
          size: size,
          color: color,
        );
      case 1:
        return Icon(
          active ? Icons.person_rounded : Icons.person_outline_rounded,
          size: size,
          color: color,
        );
      case 2:
        return Icon(
          active ? Icons.settings_rounded : Icons.settings_outlined,
          size: size,
          color: color,
        );
      case 3:
        return _ProfileAvatar(size: size * 1.15);
      default:
        return const SizedBox.shrink();
    }
  }
}

// ────────────────────────────────────────────────────────────────────────────
// آواتار پروفایل (دایره گرادیانی بنفش + حرف A)
// ────────────────────────────────────────────────────────────────────────────
class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_kProfileTop, _kProfileBottom],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        'A',
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.42,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
    );
  }
}
