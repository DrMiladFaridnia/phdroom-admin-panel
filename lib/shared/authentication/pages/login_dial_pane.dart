// Desktop dial / gauge pane from login-admin-desktop.html.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'package:smart_admin_app/shared/authentication/pages/login_style.dart';

class LoginDialPane extends StatefulWidget {
  const LoginDialPane({
    super.key,
    required this.step,
    this.phoneDigitCount = 0,
    this.otpDigits = const [],
    this.otpClock = '',
    this.otpFocusIndex = 0,
    this.roleTitle,
    this.roleSubtitle,
    this.pointerProgress,
    this.onOtpDigitTap,
  });

  final LoginVisualStep step;
  final int phoneDigitCount;
  final List<int> otpDigits;
  final String otpClock;
  final int otpFocusIndex;
  final String? roleTitle;
  final String? roleSubtitle;

  /// 0..1 arc progress; if null, derived from step/phone.
  final double? pointerProgress;

  /// تپ روی رقم OTP روی حلقهٔ گاوصندوق.
  final ValueChanged<int>? onOtpDigitTap;

  @override
  State<LoginDialPane> createState() => _LoginDialPaneState();
}

class _LoginDialPaneState extends State<LoginDialPane>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _elapsed = Duration.zero;
  double _ang = -20;
  double _angT = -20;
  double _prog = 0;
  double? _mouseAng;

  static const _cx = 290.0;
  static const _cy = 450.0;
  /// زوایای شش رقم OTP روی حلقه (مثل HTML `OA`).
  static const _otpAngles = [-150.0, -90.0, -30.0, 30.0, 90.0, 150.0];

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((d) {
      _elapsed = d;
      _tick();
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  double get _progT {
    if (widget.pointerProgress != null) return widget.pointerProgress!;
    switch (widget.step) {
      case LoginVisualStep.phone:
      case LoginVisualStep.signup:
        // HTML: .25 * min(c.length,10)/10 — بدون صفر اول
        final n = widget.phoneDigitCount.clamp(0, 11);
        final c = n > 0 ? (n - 1).clamp(0, 10) : 0;
        return 0.25 * c / 10;
      case LoginVisualStep.otp:
        // HTML: .25 + .25 * n/6
        return 0.25 + 0.25 * (widget.otpDigits.length.clamp(0, 6) / 6);
      case LoginVisualStep.role:
        return 0.75;
      case LoginVisualStep.fallback:
        return 0.25;
      case LoginVisualStep.blocked:
        return 0.5;
    }
  }

  @override
  void didUpdateWidget(covariant LoginDialPane old) {
    super.didUpdateWidget(old);
    if (old.step != widget.step) {
      switch (widget.step) {
        case LoginVisualStep.otp:
          _angT = _otpAngles.first; // -150
        case LoginVisualStep.fallback:
          _angT = -140;
        case LoginVisualStep.blocked:
          _angT = 0;
        case LoginVisualStep.phone:
        case LoginVisualStep.signup:
          _angT = -20;
        case LoginVisualStep.role:
          break;
      }
    }
    // HTML: هر رقم شماره → angT+=8
    if (old.phoneDigitCount != widget.phoneDigitCount &&
        (widget.step == LoginVisualStep.phone ||
            widget.step == LoginVisualStep.signup)) {
      final delta = widget.phoneDigitCount - old.phoneDigitCount;
      if (delta != 0) _angT += 8.0 * delta;
    }
    // HTML: عقربه روی زاویهٔ رقم فعلی OTP
    if (old.otpDigits.length != widget.otpDigits.length &&
        widget.step == LoginVisualStep.otp &&
        _mouseAng == null) {
      final i = widget.otpDigits.length.clamp(0, 5);
      _angT = _otpAngles[i];
    }
  }

  void _tick() {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_mouseAng != null &&
        (widget.step == LoginVisualStep.phone ||
            widget.step == LoginVisualStep.otp ||
            widget.step == LoginVisualStep.fallback ||
            widget.step == LoginVisualStep.signup)) {
      _angT = _mouseAng!;
    } else if (_mouseAng == null &&
        (widget.step == LoginVisualStep.phone ||
            widget.step == LoginVisualStep.signup)) {
      // HTML: idle sway فقط وقتی mouse نیست
      _angT = -20 + math.sin(_elapsed.inMilliseconds / 2400) * 14;
    }
    var d = ((_angT - _ang) % 360 + 540) % 360 - 180;
    _ang += d * 0.09;
    _prog += (_progT - _prog) * 0.08;
    if (!reduce && mounted) setState(() {});
  }

  void _onHover(Offset local, Size size) {
    final sx = size.width / 840;
    final sy = size.height / 900;
    final x = local.dx / sx;
    final y = local.dy / sy;
    setState(() {
      _mouseAng = math.atan2(y - _cy, x - _cx) * 180 / math.pi;
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        return MouseRegion(
          onHover: (e) => _onHover(e.localPosition, Size(c.maxWidth, c.maxHeight)),
          onExit: (_) => setState(() => _mouseAng = null),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // HTML .dialpane: linear mint + radial white glow
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment(-0.4, -1),
                    end: Alignment(0.6, 1),
                    colors: [Color(0xFFF3F7FB), Color(0xFFEDF5F3)],
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(
                      (_cx / 840) * 2 - 1,
                      (_cy / 900) * 2 - 1,
                    ),
                    radius: 0.72,
                    colors: const [
                      Color(0xFFFFFFFF),
                      Color(0x00FFFFFF),
                    ],
                    stops: const [0.0, 0.7],
                  ),
                ),
              ),
              CustomPaint(
                painter: _DialDotsPainter(
                  cx: _cx * c.maxWidth / 840,
                  cy: _cy * c.maxHeight / 900,
                ),
              ),
              CustomPaint(
                painter: _DialPainter(
                  angle: _ang,
                  progress: _prog,
                  // HTML #spin — 60s full rotation
                  spinTurns: _elapsed.inMilliseconds / 60000.0,
                  step: widget.step,
                  otpDigits: widget.otpDigits,
                  otpFocusIndex: widget.otpFocusIndex,
                ),
              ),
              // تپ‌تارگت روی هر رقم OTP (دایره‌های حلقه)
              if (widget.step == LoginVisualStep.otp &&
                  widget.onOtpDigitTap != null)
                ...List.generate(6, (i) {
                  final sx = c.maxWidth / 840;
                  final sy = c.maxHeight / 900;
                  final a = _otpAngles[i] * math.pi / 180;
                  const r = 190.0;
                  final px = _cx + r * math.cos(a);
                  final py = _cy + r * math.sin(a);
                  const hit = 56.0;
                  return Positioned(
                    left: (px - hit / 2) * sx,
                    top: (py - hit / 2) * sy,
                    width: hit * sx,
                    height: hit * sy,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => widget.onOtpDigitTap!(i),
                      child: const SizedBox.expand(),
                    ),
                  );
                }),
              // HTML .hub: left:290; top:450; margin:-150 — مرکز دقیق روی (cx,cy)
              Positioned(
                left: (_cx - 150) * (c.maxWidth / 840),
                top: (_cy - 150) * (c.maxHeight / 900),
                width: 300 * (c.maxWidth / 840),
                height: 300 * (c.maxHeight / 900),
                child: _HubCard(
                  step: widget.step,
                  phoneDigitCount: widget.phoneDigitCount,
                  otpClock: widget.otpClock,
                  roleTitle: widget.roleTitle,
                  roleSubtitle: widget.roleSubtitle,
                ),
              ),
              Positioned(
                left: 44 * c.maxWidth / 840,
                bottom: 36 * c.maxHeight / 900,
                child: const _BrandLine(),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BrandLine extends StatelessWidget {
  const _BrandLine();

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: const Color(0xFF00B243),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF00B243).withValues(alpha: 0.15),
                  spreadRadius: 4,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            'HATEF · ADMIN CONSOLE',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12.5,
              color: Color(0xFF7D8A91),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _HubCard extends StatelessWidget {
  const _HubCard({
    required this.step,
    required this.phoneDigitCount,
    required this.otpClock,
    this.roleTitle,
    this.roleSubtitle,
  });

  final LoginVisualStep step;
  final int phoneDigitCount;
  final String otpClock;
  final String? roleTitle;
  final String? roleSubtitle;

  @override
  Widget build(BuildContext context) {
    final theme = LoginTheme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: LoginBrandGradients.ink.withValues(alpha: 0.18),
            blurRadius: 60,
            offset: const Offset(0, 30),
            spreadRadius: -30,
          ),
          BoxShadow(
            color: LoginBrandGradients.ink.withValues(alpha: 0.06),
            spreadRadius: 1,
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Center(child: _hubBody(theme)),
    );
  }

  Widget _hubBody(LoginTheme theme) {
    switch (step) {
      case LoginVisualStep.phone:
      case LoginVisualStep.signup:
        final n = phoneDigitCount.clamp(0, 11);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              LoginAssets.hubMark,
              package: 'hatef',
              width: 54,
              errorBuilder: (_, __, ___) {
                return Image.asset(
                  LoginAssets.brandLogo,
                  package: 'hatef',
                  width: 54,
                );
              },
            ),
            const SizedBox(height: 10),
            Text('گام ۱ از ۴', style: _k(theme)),
            Text(n >= 11 ? 'آماده' : 'شماره', style: _v(theme)),
            Text.rich(
              TextSpan(
                style: _n(theme),
                children: [
                  TextSpan(
                    text: _faDigit(n),
                    style: _n(theme).copyWith(
                      color: theme.navy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const TextSpan(text: ' از ۱۱ رقم'),
                ],
              ),
            ),
          ],
        );
      case LoginVisualStep.otp:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('گام ۲ از ۴ · کد تأیید', style: _k(theme)),
            Text(
              otpClock.isEmpty ? '—' : otpClock,
              style: _v(theme),
            ),
            Text('تا ارسال مجدد', style: _n(theme)),
          ],
        );
      case LoginVisualStep.role:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('گام ۳ از ۴ · نقش', style: _k(theme)),
            Text(
              roleTitle ?? 'انتخاب نقش',
              textAlign: TextAlign.center,
              style: _v(theme).copyWith(fontSize: 26),
            ),
            if (roleSubtitle != null)
              Text(
                roleSubtitle!,
                textAlign: TextAlign.center,
                style: _n(theme),
              ),
          ],
        );
      case LoginVisualStep.fallback:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: theme.softFill,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(Icons.badge_outlined, color: theme.primaryDark),
            ),
            Text('ورود جایگزین', style: _k(theme)),
            Text('کد ملی', style: _v(theme).copyWith(fontSize: 26)),
          ],
        );
      case LoginVisualStep.blocked:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0EE),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.gpp_bad_outlined, color: Color(0xFFC23B2F)),
            ),
            Text('حساب متقاضی', style: _k(theme)),
            Text('بدون دسترسی', style: _v(theme).copyWith(fontSize: 26)),
          ],
        );
    }
  }

  TextStyle _k(LoginTheme t) => TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 12.5,
        fontWeight: FontWeight.w800,
        color: t.muted,
      );

  TextStyle _v(LoginTheme t) => TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 40,
        fontWeight: FontWeight.w900,
        height: 1.25,
        color: t.navy,
      );

  TextStyle _n(LoginTheme t) => TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 13,
        color: t.muted,
      );

  static String _faDigit(int n) {
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    return n.toString().split('').map((c) => fa[int.parse(c)]).join();
  }
}

class _DialDotsPainter extends CustomPainter {
  _DialDotsPainter({required this.cx, required this.cy});
  final double cx;
  final double cy;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF0C4F64).withValues(alpha: 0.10);
    const step = 24.0;
    for (var x = 0.0; x < size.width; x += step) {
      for (var y = 0.0; y < size.height; y += step) {
        final dx = x - cx;
        final dy = y - cy;
        final d = math.sqrt(dx * dx + dy * dy);
        if (d > size.shortestSide * 0.35) {
          canvas.drawCircle(Offset(x, y), 1.1, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DialDotsPainter old) =>
      old.cx != cx || old.cy != cy;
}

class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.angle,
    required this.progress,
    required this.spinTurns,
    required this.step,
    required this.otpDigits,
    this.otpFocusIndex = 0,
  });

  final double angle;
  final double progress;
  /// Full rotations (HTML `spinr 60s linear`).
  final double spinTurns;
  final LoginVisualStep step;
  final List<int> otpDigits;
  final int otpFocusIndex;

  static const cx = 290.0;
  static const cy = 450.0;

  Offset _pol(double r, double aDeg) {
    final a = aDeg * math.pi / 180;
    return Offset(cx + r * math.cos(a), cy + r * math.sin(a));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 840;
    final sy = size.height / 900;
    canvas.save();
    canvas.scale(sx, sy);

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0xFFDBE6EA)
      ..strokeWidth = 1;
    canvas.drawCircle(const Offset(cx, cy), 372, ring);

    final bad = step == LoginVisualStep.blocked;
    for (var i = 0; i < 180; i++) {
      final a = i * 2.0;
      final mj = i % 10 == 0;
      final p1 = _pol(mj ? 300 : 312, a);
      final p2 = _pol(326, a);
      var d = (((a - angle) % 360) + 540) % 360 - 180;
      d = d.abs();
      final k = math.max(0.0, 1 - d / 16);
      final paint = Paint()
        ..strokeWidth = mj ? 2.5 : 2
        ..strokeCap = StrokeCap.round
        ..color = k > 0
            ? (bad
                ? Color.fromRGBO(228, 15, 15, 0.25 + 0.75 * k)
                : Color.fromRGBO(0, 97, 252, 0.25 + 0.75 * k))
            : (mj ? const Color(0xFF9FB3BC) : const Color(0xFFC9D6DC));
      canvas.drawLine(p1, p2, paint);
    }

    canvas.drawCircle(
      const Offset(cx, cy),
      284,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0xFFE4EDF0)
        ..strokeWidth = 16,
    );

    if (progress > 0.006) {
      final f = progress.clamp(0.001, 0.9999);
      final a0 = -90.0;
      final a1 = -90 + 360 * f;
      final rect = Rect.fromCircle(center: const Offset(cx, cy), radius: 284);
      final shader = const LinearGradient(
        colors: [
          LoginBrandGradients.logoA,
          Color(0xFF1DA5D2),
          LoginBrandGradients.logoB,
        ],
      ).createShader(rect);
      canvas.drawArc(
        rect,
        a0 * math.pi / 180,
        (a1 - a0) * math.pi / 180,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 16
          ..strokeCap = StrokeCap.round
          ..shader = shader,
      );
    }

    // dashed spin ring (HTML #spin stroke-dasharray 2 10, 60s rotate)
    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(spinTurns * 2 * math.pi);
    canvas.translate(-cx, -cy);
    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0xFFB9CFD7)
      ..strokeWidth = 1.2;
    const dashR = 262.0;
    // approximate stroke-dasharray="2 10" → dash 2°, gap 10° at this radius
    for (var a = 0.0; a < 360; a += 12) {
      final p1 = _pol(dashR, a);
      final p2 = _pol(dashR, a + 2);
      canvas.drawLine(p1, p2, dash);
    }
    canvas.restore();

    // OTP ring segments + digits (HTML #otpring / .dg)
    if (step == LoginVisualStep.otp) {
      const oa = [-150.0, -90.0, -30.0, 30.0, 90.0, 150.0];
      final grad = const LinearGradient(
        colors: [LoginBrandGradients.logoA, LoginBrandGradients.logoB],
      ).createShader(Rect.fromCircle(center: const Offset(cx, cy), radius: 222));
      for (var i = 0; i < 6; i++) {
        final a = oa[i];
        final filled = i < otpDigits.length;
        final current = !filled && i == otpFocusIndex;
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = filled || current ? 8 : 6
          ..strokeCap = StrokeCap.round;
        if (filled || current) {
          paint.shader = grad;
        } else {
          paint.color = const Color(0xFFDFE9EC);
        }
        final rect = Rect.fromCircle(center: const Offset(cx, cy), radius: 222);
        canvas.drawArc(
          rect,
          (a - 22) * math.pi / 180,
          44 * math.pi / 180,
          false,
          paint,
        );
        final tp = _pol(190, a);
        if (filled) {
          const fa = '۰۱۲۳۴۵۶۷۸۹';
          final ch = fa[otpDigits[i].clamp(0, 9)];
          final tpainter = TextPainter(
            text: TextSpan(
              text: ch,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 36,
                fontWeight: FontWeight.w900,
                color: i == otpFocusIndex
                    ? const Color(0xFF1DA5D2)
                    : LoginBrandGradients.ink,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tpainter.paint(
            canvas,
            tp - Offset(tpainter.width / 2, tpainter.height / 2),
          );
        } else if (current) {
          final caret = TextPainter(
            text: const TextSpan(
              text: '_',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 36,
                fontWeight: FontWeight.w900,
                color: Color(0xFF1DA5D2),
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          caret.paint(
            canvas,
            tp - Offset(caret.width / 2, caret.height / 2),
          );
        }
      }
    }

    // beam
    final a = angle;
    final path = Path()
      ..moveTo(_pol(150, a - 13).dx, _pol(150, a - 13).dy)
      ..lineTo(_pol(330, a - 13).dx, _pol(330, a - 13).dy)
      ..arcTo(
        Rect.fromCircle(center: const Offset(cx, cy), radius: 330),
        (a - 13) * math.pi / 180,
        26 * math.pi / 180,
        false,
      )
      ..lineTo(_pol(150, a + 13).dx, _pol(150, a + 13).dy)
      ..arcTo(
        Rect.fromCircle(center: const Offset(cx, cy), radius: 150),
        (a + 13) * math.pi / 180,
        -26 * math.pi / 180,
        false,
      )
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(
            (cx / 840) * 2 - 1,
            (cy / 900) * 2 - 1,
          ),
          radius: 1.2,
          colors: bad
              ? [
                  const Color(0xFFE40F0F).withValues(alpha: 0),
                  const Color(0xFFE40F0F).withValues(alpha: 0.07),
                ]
              : [
                  const Color(0xFF1DA5D2).withValues(alpha: 0),
                  const Color(0xFF1DA5D2).withValues(alpha: 0.16),
                  const Color(0xFF00DDFC).withValues(alpha: 0.02),
                ],
          stops: bad ? const [0.4, 1.0] : const [0.4, 0.8, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, 840, 900)),
    );

    // needle
    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(angle * math.pi / 180);
    canvas.translate(-cx, -cy);
    final needle = Paint()
      ..color = LoginBrandGradients.ink
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(452, 450), const Offset(584, 450), needle);
    canvas.drawCircle(
      const Offset(592, 450),
      9,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      const Offset(592, 450),
      9,
      Paint()
        ..color = LoginBrandGradients.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawCircle(
      const Offset(592, 450),
      3,
      Paint()..color = const Color(0xFF1DA5D2),
    );
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DialPainter old) =>
      old.angle != angle ||
      old.progress != progress ||
      old.spinTurns != spinTurns ||
      old.step != step ||
      old.otpFocusIndex != otpFocusIndex ||
      old.otpDigits.join() != otpDigits.join();
}

