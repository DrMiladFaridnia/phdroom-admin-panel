// Admin-mobile OTP roller — `.odo` from login-admin-app.html
// Also used as invisible keyboard capture for Hatef loom beads.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:persian_number_utility/persian_number_utility.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/persian_digit_input_formatter.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_style.dart';

/// Six tall digit slots with bottom border + roll animation.
/// Tap any slot to select/replace that digit.
class LoginOdoField extends StatefulWidget {
  const LoginOdoField({
    super.key,
    required this.controllers,
    required this.focusNodes,
    this.onCompleted,
    this.autofocus = false,
    this.hideSlots = false,
  });

  final List<TextEditingController> controllers;
  final List<FocusNode> focusNodes;
  final VoidCallback? onCompleted;

  /// فوکوس خودکار (مثلاً بعد از ارسال کد).
  final bool autofocus;

  /// فقط ورودی کیبورد — بدون اسلات دیداری (گره‌ها روی loom).
  final bool hideSlots;

  @override
  State<LoginOdoField> createState() => LoginOdoFieldState();
}

class LoginOdoFieldState extends State<LoginOdoField> {
  late final TextEditingController _master;
  late final FocusNode _masterFocus;
  int _activeIndex = 0;
  bool _syncing = false;

  String get _value {
    final b = StringBuffer();
    for (final c in widget.controllers) {
      final d = c.text.toEnglishDigit().replaceAll(RegExp(r'[^0-9]'), '');
      if (d.isEmpty) break;
      b.write(d[0]);
    }
    return b.toString();
  }

  @override
  void initState() {
    super.initState();
    _master = TextEditingController(text: _value);
    _masterFocus = FocusNode();
    for (final c in widget.controllers) {
      c.addListener(_syncFromBoxes);
    }
    for (final f in widget.focusNodes) {
      f.addListener(_onBoxFocus);
    }
    _master.addListener(_onMasterInput);
    _masterFocus.addListener(() {
      if (mounted) setState(() {});
    });
    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) focusSlot(0);
      });
    }
  }

  void _onBoxFocus() {
    for (var i = 0; i < widget.focusNodes.length; i++) {
      if (widget.focusNodes[i].hasFocus) {
        focusSlot(i);
        break;
      }
    }
  }

  /// فوکوس اسلات — از بیرون (گره loom) هم صدا زده می‌شود.
  void focusSlot(int index) {
    final v = _value;
    final i = index.clamp(0, 5);
    final target = i > v.length ? v.length : i;
    _activeIndex = target;
    _masterFocus.requestFocus();
    _syncing = true;
    if (target < v.length) {
      _master.value = TextEditingValue(
        text: v,
        selection: TextSelection(baseOffset: target, extentOffset: target + 1),
      );
    } else {
      _master.value = TextEditingValue(
        text: v,
        selection: TextSelection.collapsed(offset: v.length),
      );
    }
    _syncing = false;
    if (mounted) setState(() {});
  }

  void _syncFromBoxes() {
    if (_syncing) return;
    final v = _value;
    if (_master.text != v) {
      _syncing = true;
      _master.value = TextEditingValue(
        text: v,
        selection: TextSelection.collapsed(offset: v.length),
      );
      _syncing = false;
    }
    if (_activeIndex > v.length) _activeIndex = v.length;
    setState(() {});
  }

  void _onMasterInput() {
    if (_syncing) return;
    final raw = _master.text.toEnglishDigit().replaceAll(RegExp(r'[^0-9]'), '');
    final v = raw.length > 6 ? raw.substring(0, 6) : raw;
    _syncing = true;
    for (var i = 0; i < 6; i++) {
      final next = i < v.length ? v[i] : '';
      if (widget.controllers[i].text != next) {
        widget.controllers[i].value = TextEditingValue(
          text: next,
          selection: TextSelection.collapsed(offset: next.length),
        );
      }
    }
    _syncing = false;
    final sel = _master.selection;
    if (sel.isValid && !sel.isCollapsed) {
      _activeIndex = sel.baseOffset.clamp(0, 5);
    } else if (sel.isValid) {
      _activeIndex = sel.extentOffset.clamp(0, 5);
    } else {
      _activeIndex = v.length.clamp(0, 5);
    }
    setState(() {});
    if (v.length == 6) widget.onCompleted?.call();
  }

  @override
  void dispose() {
    for (final c in widget.controllers) {
      c.removeListener(_syncFromBoxes);
    }
    for (final f in widget.focusNodes) {
      f.removeListener(_onBoxFocus);
    }
    _master.removeListener(_onMasterInput);
    _master.dispose();
    _masterFocus.dispose();
    super.dispose();
  }

  Widget _buildMasterField() {
    return TextField(
      controller: _master,
      focusNode: _masterFocus,
      autofocus: widget.autofocus,
      keyboardType: TextInputType.number,
      showCursor: false,
      enableInteractiveSelection: false,
      style: const TextStyle(color: Colors.transparent, fontSize: 16, height: 1),
      decoration: const InputDecoration(
        border: InputBorder.none,
        filled: false,
        isDense: true,
        contentPadding: EdgeInsets.zero,
        counterText: '',
      ),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹]')),
        PersianDigitInputFormatter(),
        LengthLimitingTextInputFormatter(6),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = LoginTheme.of(context);
    final v = _value;
    final focused = _masterFocus.hasFocus;

    if (widget.hideSlots) {
      // Hatef: فقط کپچر کیبورد — تمام عرض، قابل فوکوس
      return SizedBox(
        width: double.infinity,
        height: 32,
        child: Opacity(
          opacity: 0.02,
          child: _buildMasterField(),
        ),
      );
    }

    return Stack(
      children: [
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 6; i++) ...[
                if (i == 3) const SizedBox(width: 10),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => focusSlot(i),
                  child: _Slot(
                    digit: i < v.length ? v[i] : null,
                    filled: i < v.length,
                    current: focused && i == _activeIndex,
                    theme: theme,
                  ),
                ),
              ],
            ],
          ),
        ),
        // کیبورد روی کل ناحیه — IgnorePointer تا تپ به اسلات برسد
        Positioned.fill(
          child: IgnorePointer(
            child: Opacity(
              opacity: 0.01,
              child: _buildMasterField(),
            ),
          ),
        ),
      ],
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({
    required this.digit,
    required this.filled,
    required this.current,
    required this.theme,
  });

  final String? digit;
  final bool filled;
  final bool current;
  final LoginTheme theme;

  @override
  Widget build(BuildContext context) {
    Color border = const Color(0xFFE3E9EC);
    if (filled) border = LoginBrandGradients.ink;
    if (current) border = theme.primary;

    return SizedBox(
      width: 46,
      height: 66,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 2,
              color: border,
            ),
          ),
          if (digit != null)
            TweenAnimationBuilder<double>(
              key: ValueKey(digit),
              tween: Tween(begin: 1, end: 0),
              duration: const Duration(milliseconds: 450),
              curve: const Cubic(0.3, 1.4, 0.5, 1),
              builder: (context, t, child) {
                return Transform.translate(
                  offset: Offset(0, 66 * t),
                  child: child,
                );
              },
              child: Text(
                digit!.toPersianDigit(),
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 44,
                  fontWeight: FontWeight.w900,
                  color: theme.navy,
                  height: 1,
                ),
              ),
            ),
          if (current) const _BlinkCaret(),
        ],
      ),
    );
  }
}

class _BlinkCaret extends StatefulWidget {
  const _BlinkCaret();

  @override
  State<_BlinkCaret> createState() => _BlinkCaretState();
}

class _BlinkCaretState extends State<_BlinkCaret>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 1.0, end: 0.0).animate(_c),
      child: Container(
        width: 2,
        height: 34,
        margin: const EdgeInsets.only(top: 8),
        color: const Color(0xFF1DA5D2),
      ),
    );
  }
}

