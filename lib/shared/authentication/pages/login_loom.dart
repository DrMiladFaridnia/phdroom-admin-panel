// Hatef mobile loom — exact motion/stroke from login-app.html.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'package:smart_admin_app/shared/authentication/pages/login_style.dart';

class LoginLoom extends StatefulWidget {
  const LoginLoom({
    super.key,
    required this.step,
    this.otpDigits = const [],
    this.otpFocusIndex = 0,
    this.otpError = false,
    this.otpOk = false,
    this.compact = false,
    this.onDigitTap,
  });

  final LoginVisualStep step;
  final List<int> otpDigits;
  final int otpFocusIndex;
  final bool otpError;
  final bool otpOk;
  final bool compact;
  final ValueChanged<int>? onDigitTap;

  @override
  State<LoginLoom> createState() => _LoginLoomState();
}

class _LoginLoomState extends State<LoginLoom>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double p = 0, pt = 0, ph = 0, pluck = 0, lock = 0, lockT = 0, amp = 1, ampT = 1;

  static const w = 390.0;
  static const cy = 125.0;
  static const k = math.pi / 62;
  static const bx = [40.0, 102.0, 164.0, 226.0, 288.0, 350.0];
  static const phLock = math.pi - 40 * k;

  @override
  void initState() {
    super.initState();
    _applyStep(widget.step);
    _ticker = createTicker((_) {
      final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      p += (pt - p) * 0.08;
      pluck *= 0.9;
      lock += (lockT - lock) * 0.06;
      amp += (ampT - amp) * 0.08;
      if (lockT > 0) {
        var d = ((phLock - ph) % (2 * math.pi) + 3 * math.pi) % (2 * math.pi) -
            math.pi;
        ph += d * 0.07;
      } else if (!reduce) {
        ph += 0.014;
      }
      if (mounted) setState(() {});
    })..start();
  }

  @override
  void didUpdateWidget(covariant LoginLoom old) {
    super.didUpdateWidget(old);
    if (old.step != widget.step) _applyStep(widget.step);
    if (old.otpDigits.length != widget.otpDigits.length) pluck = 1;
  }

  void _applyStep(LoginVisualStep step) {
    switch (step) {
      case LoginVisualStep.phone:
        pt = 0;
        lockT = 0;
        ampT = 1;
      case LoginVisualStep.otp:
        pt = 0.55;
        lockT = 1;
        ampT = 0.35;
      case LoginVisualStep.signup:
        pt = 1;
        lockT = 1;
        ampT = 0.2;
      case LoginVisualStep.fallback:
      case LoginVisualStep.role:
      case LoginVisualStep.blocked:
        pt = 0.2;
        lockT = 0;
        ampT = 0.6;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  bool get _tied =>
      widget.step == LoginVisualStep.signup ||
      widget.step == LoginVisualStep.blocked;

  @override
  Widget build(BuildContext context) {
    final h = widget.compact ? 130.0 : 230.0;
    return SizedBox(
      height: h,
      width: double.infinity,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: AnimatedOpacity(
              opacity: _tied ? 0 : 1,
              duration: const Duration(milliseconds: 600),
              child: CustomPaint(
                painter: _LoomPainter(
                  p: p,
                  ph: ph,
                  pluck: pluck,
                  lock: lock,
                  amp: amp,
                ),
              ),
            ),
          ),
          if (widget.step == LoginVisualStep.otp)
            ...List.generate(6, (i) {
              final xFrac = bx[i] / w;
              final filled = i < widget.otpDigits.length;
              final cur = i == widget.otpFocusIndex && !filled;
              return Align(
                alignment: Alignment(xFrac * 2 - 1, 0),
                child: _Bead(
                  digit: filled ? widget.otpDigits[i] : null,
                  current: cur,
                  error: widget.otpError,
                  ok: widget.otpOk,
                  onTap: widget.onDigitTap == null
                      ? null
                      : () => widget.onDigitTap!(i),
                ),
              );
            }),
          if (_tied)
            Center(
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: LoginBrandGradients.logoB.withValues(alpha: 0.45),
                      blurRadius: 40,
                      offset: const Offset(0, 20),
                      spreadRadius: -14,
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Image.asset(
                  LoginAssets.hubMark,
                  width: 52,
                  errorBuilder: (_, __, ___) =>
                      Image.asset(LoginAssets.brandLogo, width: 52),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Bead extends StatelessWidget {
  const _Bead({
    this.digit,
    required this.current,
    required this.error,
    required this.ok,
    this.onTap,
  });

  final int? digit;
  final bool current;
  final bool error;
  final bool ok;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final filled = digit != null;
    Decoration deco;
    if (ok && filled) {
      deco = const BoxDecoration(
        color: Color(0xFF00B243),
        shape: BoxShape.circle,
      );
    } else if (filled) {
      deco = BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(width: 2, color: LoginBrandGradients.logoB),
        boxShadow: [
          BoxShadow(
            color: LoginBrandGradients.logoB.withValues(alpha: 0.4),
            blurRadius: 22,
            offset: const Offset(0, 10),
            spreadRadius: -8,
          ),
        ],
      );
    } else if (error) {
      deco = BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFE40F0F), width: 2),
      );
    } else if (current) {
      deco = BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1DA5D2).withValues(alpha: 0.16),
            spreadRadius: 7,
          ),
          const BoxShadow(color: Color(0xFF1DA5D2), spreadRadius: 2),
        ],
      );
    } else {
      deco = BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: LoginBrandGradients.ink.withValues(alpha: 0.12),
            spreadRadius: 1.5,
          ),
        ],
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedScale(
      scale: filled ? 1.12 : 1,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutBack,
      child: Container(
        width: 42,
        height: 42,
        decoration: deco,
        alignment: Alignment.center,
        child: filled
            ? Text(
                '$digit',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: ok ? Colors.white : LoginBrandGradients.ink,
                ),
              )
            : (current
                ? Container(
                    width: 2,
                    height: 20,
                    color: const Color(0xFF1DA5D2),
                  )
                : null),
      ),
      ),
    );
  }
}

class _LoomPainter extends CustomPainter {
  _LoomPainter({
    required this.p,
    required this.ph,
    required this.pluck,
    required this.lock,
    required this.amp,
  });

  final double p, ph, pluck, lock, amp;

  Path _wave(double sign, double shift, Size size) {
    final path = Path();
    final scaleX = size.width / 390;
    final scaleY = size.height / 250;
    var first = true;
    for (var x = -30.0; x <= 390 + 30; x += 4) {
      final s = math.sin(_LoginLoomState.k * x + ph);
      final sep = 64 * (1 - p) * (1 - lock);
      final A = (10 + 30 * p + pluck * math.sin(x * 0.05 + ph * 3)) * amp;
      final y = _LoginLoomState.cy + sign * (sep + A * s) + shift;
      final px = x * scaleX;
      final py = y * scaleY;
      if (first) {
        path.moveTo(px, py);
        first = false;
      } else {
        path.lineTo(px, py);
      }
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    // HTML stroke-width 15 with drop shadow
    final shadow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 15
      ..strokeCap = StrokeCap.round
      ..color = LoginBrandGradients.ink.withValues(alpha: 0.10)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);

    final blue = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 15
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        colors: [
          LoginBrandGradients.logoA,
          Color(0xFF1DA5D2),
          LoginBrandGradients.logoB,
        ],
        stops: [0.0, 0.55, 1.0],
      ).createShader(Offset.zero & size);

    final peach = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 15
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFC9AE), LoginBrandGradients.peach, Color(0xFFEE7F52)],
        stops: [0.0, 0.5, 1.0],
      ).createShader(Offset.zero & size);

    final glossB = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.45);

    final glossP = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.5);

    final pathB = _wave(1, 0, size);
    final pathP = _wave(-1, 0, size);

    canvas.drawPath(pathB, shadow);
    canvas.drawPath(pathP, shadow);
    canvas.drawPath(pathB, blue);
    canvas.drawPath(pathP, peach);

    // braid over: every other crossing redraws blue on top
    canvas.save();
    final over = Path();
    for (var n = -2; n < 10; n++) {
      if (n % 2 != 0) continue;
      final x = (n * math.pi - ph) / _LoginLoomState.k;
      final scaleX = size.width / 390;
      over.addRect(
        Rect.fromLTWH((x - 22) * scaleX, 0, 44 * scaleX, size.height),
      );
    }
    canvas.clipPath(over);
    canvas.drawPath(pathB, blue);
    canvas.restore();

    canvas.drawPath(_wave(1, -4, size), glossB);
    canvas.drawPath(_wave(-1, -4, size), glossP);
  }

  @override
  bool shouldRepaint(covariant _LoomPainter old) =>
      old.p != p ||
      old.ph != ph ||
      old.pluck != pluck ||
      old.lock != lock ||
      old.amp != amp;
}


