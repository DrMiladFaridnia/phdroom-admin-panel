// lib/app/widgets/customer_footer_nav/hatef_my_library_swap.dart
//
// تب مشترک «دوره من / آزمون من» در فوتر دوره و فوتر آزمون.
// یک ریل عمودی: صورت فعال پایین می‌رود، صورت بعدی از پایین بالا می‌آید
// تا معلوم باشد هر دو در همین خانه هستند.

import 'dart:async';

import 'package:flutter/material.dart';

/// دو صورتِ کتابخانهٔ من — ترتیب انیمیشن: دوره ↓ بعد آزمون ↑.
enum HatefMyLibraryFace { courses, exams }

extension on HatefMyLibraryFace {
  HatefMyLibraryFace get other => this == HatefMyLibraryFace.courses
      ? HatefMyLibraryFace.exams
      : HatefMyLibraryFace.courses;

  String get label =>
      this == HatefMyLibraryFace.courses ? 'دوره من' : 'آزمون من';

  IconData get icon => this == HatefMyLibraryFace.courses
      ? Icons.menu_book_rounded
      : Icons.assignment_turned_in_rounded;

  String get semantics =>
      this == HatefMyLibraryFace.courses ? 'دوره‌های من' : 'آزمون‌های من';
}

/// آیکن یا برچسب با تعویض روان عمودی (همان زمان‌بندی در فوتر دوره و آزمون).
class HatefMyLibrarySwap extends StatefulWidget {
  const HatefMyLibrarySwap.icon({
    super.key,
    required this.size,
    required this.idleColor,
    required this.bubbleColor,
  })  : fontSize = null,
        activeColor = null,
        inactiveColor = null,
        isActive = false,
        _kind = _Kind.icon;

  const HatefMyLibrarySwap.label({
    super.key,
    required this.fontSize,
    required this.activeColor,
    required this.inactiveColor,
    required this.isActive,
  })  : size = 0,
        idleColor = null,
        bubbleColor = null,
        _kind = _Kind.label;

  final _Kind _kind;
  final double size;
  final Color? idleColor;
  final Color? bubbleColor;
  final double? fontSize;
  final Color? activeColor;
  final Color? inactiveColor;
  final bool isActive;

  static const Duration hold = Duration(milliseconds: 2200);
  static const Duration travel = Duration(milliseconds: 720);

  @override
  State<HatefMyLibrarySwap> createState() => _HatefMyLibrarySwapState();
}

enum _Kind { icon, label }

class _HatefMyLibrarySwapState extends State<HatefMyLibrarySwap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _t;
  HatefMyLibraryFace _front = HatefMyLibraryFace.courses;
  HatefMyLibraryFace _back = HatefMyLibraryFace.exams;
  Timer? _hold;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: HatefMyLibrarySwap.travel,
    );
    _t = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOutCubic);
    _ctrl.addStatusListener(_onStatus);
    _scheduleHold();
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    final next = _back;
    setState(() {
      _front = next;
      _back = next.other;
    });
    _ctrl.value = 0;
    _scheduleHold();
  }

  void _scheduleHold() {
    _hold?.cancel();
    _hold = Timer(HatefMyLibrarySwap.hold, () {
      if (!mounted) return;
      _ctrl.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _hold?.cancel();
    _ctrl.removeStatusListener(_onStatus);
    _ctrl.dispose();
    super.dispose();
  }

  Color _iconColor(BuildContext context) {
    final material = context.findAncestorWidgetOfExactType<Material>();
    final onBubble = material?.type == MaterialType.circle;
    return onBubble ? widget.bubbleColor! : widget.idleColor!;
  }

  @override
  Widget build(BuildContext context) {
    final travel = widget._kind == _Kind.icon ? 22.0 : 13.0;
    return AnimatedBuilder(
      animation: _t,
      builder: (context, _) {
        final p = _t.value;
        // صورت جلو: پایین می‌رود و محو می‌شود
        final frontY = travel * p;
        final frontOp = (1.0 - p * 1.15).clamp(0.0, 1.0);
        final frontScale = 1.0 - 0.08 * p;
        // صورت بعد: از پایین بالا می‌آید
        final backY = travel * (1.0 - p);
        final backOp = (p * 1.15).clamp(0.0, 1.0);
        final backScale = 0.92 + 0.08 * p;

        final isIcon = widget._kind == _Kind.icon;
        return ClipRect(
          child: SizedBox(
            height: isIcon ? widget.size + 4 : 16,
            width: isIcon ? widget.size + 4 : double.infinity,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.hardEdge,
              children: [
                Opacity(
                  opacity: backOp,
                  child: Transform.translate(
                    offset: Offset(0, backY),
                    child: Transform.scale(
                      scale: backScale,
                      child: _face(_back, context),
                    ),
                  ),
                ),
                Opacity(
                  opacity: frontOp,
                  child: Transform.translate(
                    offset: Offset(0, frontY),
                    child: Transform.scale(
                      scale: frontScale,
                      child: _face(_front, context),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _face(HatefMyLibraryFace face, BuildContext context) {
    if (widget._kind == _Kind.icon) {
      final color = _iconColor(context);
      return Icon(
        face.icon,
        size: widget.size,
        color: color,
        semanticLabel: face.semantics,
      );
    }
    final color = widget.isActive ? widget.activeColor! : widget.inactiveColor!;
    return Text(
      face.label,
      textAlign: TextAlign.center,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: widget.fontSize,
        height: 1.3,
        letterSpacing: 0.1,
        fontWeight: widget.isActive ? FontWeight.w700 : FontWeight.w500,
        color: color,
      ),
    );
  }
}
