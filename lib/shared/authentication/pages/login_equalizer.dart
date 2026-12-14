// Admin mobile equalizer — login-admin-app.html (10 cols phone / 6 otp).

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'package:smart_admin_app/shared/authentication/pages/login_style.dart';

class LoginEqualizer extends StatefulWidget {
  const LoginEqualizer({
    super.key,
    this.digits = const [],
    this.hidden = false,
    this.columns = 10,
  });

  /// Phone or OTP digits 0-9 driving column heights; empty = idle wave.
  final List<int> digits;
  final bool hidden;
  final int columns;

  @override
  State<LoginEqualizer> createState() => _LoginEqualizerState();
}

class _LoginEqualizerState extends State<LoginEqualizer>
    with SingleTickerProviderStateMixin {
  static const _rows = 10;
  late final Ticker _ticker;
  double _idleT = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((_) {
      if (widget.digits.isEmpty && !widget.hidden && mounted) {
        setState(() => _idleT += 0.35);
      }
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOut,
      height: widget.hidden ? 0 : 146,
      margin: EdgeInsets.only(top: widget.hidden ? 0 : 28),
      child: widget.hidden
          ? const SizedBox.shrink()
          : ClipRect(
              child: Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: List.generate(widget.columns, (c) {
                  final idle = widget.digits.isEmpty;
                  int h;
                  if (c < widget.digits.length) {
                    h = 1 +
                        ((widget.digits[c] * (_rows - 1)) / 9)
                            .round()
                            .clamp(0, _rows);
                  } else if (idle && !reduce) {
                    h = math
                        .max(
                          0,
                          (2 + 1.6 * math.sin(_idleT + c * 0.7)).round(),
                        )
                        .clamp(0, _rows);
                  } else {
                    h = idle ? 2 : 0;
                  }
                  final last =
                      c == widget.digits.length - 1 && widget.digits.isNotEmpty;
                  return Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        for (var fromBottom = _rows - 1;
                            fromBottom >= 0;
                            fromBottom--)
                          Padding(
                            padding: EdgeInsets.only(
                              bottom: fromBottom == 0 ? 0 : 6,
                            ),
                            child: Builder(
                              builder: (_) {
                                final on = fromBottom < h;
                                final pk = last && fromBottom == h - 1;
                                final t = 1 - fromBottom / _rows;
                                final color = Color.lerp(
                                  LoginBrandGradients.logoB,
                                  LoginBrandGradients.logoA,
                                  t,
                                )!;
                                return AnimatedScale(
                                  scale: pk ? 1.45 : (on ? 1.1 : 1.0),
                                  duration: const Duration(milliseconds: 300),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 300),
                                    width: 9,
                                    height: 9,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: on
                                          ? color.withValues(
                                              alpha: idle ? 0.5 : 1,
                                            )
                                          : const Color(0xFFE8EEF1),
                                      boxShadow: pk
                                          ? [
                                              BoxShadow(
                                                color: const Color(0xFF1DA5D2)
                                                    .withValues(alpha: 0.15),
                                                spreadRadius: 3,
                                              ),
                                            ]
                                          : null,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  );
                }),
              ),
            ),
            ),
    );
  }
}
