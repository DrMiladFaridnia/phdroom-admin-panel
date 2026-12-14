// lib/app/pages/onboarding/splash_screen.dart

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

/// یک Splash Screen مدرن، مینیمال و پریمیوم
///
/// Timeline:
///  - 0→300ms   : نور بسیار ظریف در مرکز شکل می‌گیرد
///  - 300→900ms : لوگو با Fade In + Scale Up (0.72 → 1.0) ظاهر می‌شود
///  - 900→1300ms: یک Glow کوتاه و ظریف دور لوگو
///  - 1300→1800 : یک Light Sweep نرم از روی لوگو عبور می‌کند
///  - 1800→2300 : لوگو ~۱۶px بالا می‌رود و نام برند + Tagline ظاهر می‌شوند
///  - سپس خروج با Fade + Slight Scale به صفحه Welcome
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  static const _totalMs = 2600;

  late final AnimationController _controller;
  late final AnimationController _exitController;
  late final AnimationController _ambientController;

  late final Animation<double> _lightAnim;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _glowAnim;
  late final Animation<double> _sweepAnim;
  late final Animation<double> _riseAnim;
  late final Animation<double> _brandFade;
  late final Animation<double> _exitFade;
  late final Animation<double> _exitScale;

  double _frac(double ms) => ms / _totalMs;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _totalMs),
    );
    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 9000),
    )..repeat(reverse: true);

    Animation<double> staged(double startMs, double endMs, Curve curve) {
      return CurvedAnimation(
        parent: _controller,
        curve: Interval(_frac(startMs), _frac(endMs), curve: curve),
      );
    }

    // مرحله ۱: نور مرکزی
    _lightAnim = staged(0, 300, Curves.easeOut);

    // مرحله ۲: ورود لوگو
    _logoFade = staged(300, 900, Curves.easeIn);
    _logoScale = Tween<double>(begin: 0.72, end: 1.0).animate(
      staged(300, 900, Curves.easeOutCubic),
    );

    // مرحله ۳: Glow کوتاه دور لوگو
    _glowAnim = staged(900, 1300, Curves.easeInOut);

    // مرحله ۴: Light Sweep
    _sweepAnim = staged(1300, 1800, Curves.easeInOutSine);

    // مرحله ۵: بالا رفتن لوگو + نام برند
    _riseAnim = Tween<double>(begin: 0, end: 1).animate(
      staged(1800, 2300, Curves.easeOutCubic),
    );
    _brandFade = staged(1800, 2150, Curves.easeIn);

    // خروج نرم
    _exitFade = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(parent: _exitController, curve: Curves.easeIn),
    );
    _exitScale = Tween<double>(begin: 1.0, end: 1.045).animate(
      CurvedAnimation(parent: _exitController, curve: Curves.easeInCubic),
    );

    _controller.forward().then((_) => _exitController.forward());
    _exitController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        context.go('/welcome');
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _exitController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AcnooAppColors.kWhiteColor,
        body: AnimatedBuilder(
          animation: _exitController,
          builder: (context, child) {
            return Opacity(
              opacity: _exitFade.value,
              child: Transform.scale(scale: _exitScale.value, child: child),
            );
          },
          child: LayoutBuilder(
            builder: (context, constraints) {
              final logoSize = math.min(constraints.maxWidth * 0.3, 150.0);
              return Stack(
                fit: StackFit.expand,
                children: [
                  // پس‌زمینه زنده و بسیار ظریف (ذرات + هاله)
                  AnimatedBuilder(
                    animation: _ambientController,
                    builder: (context, _) => CustomPaint(
                      painter: AmbientBackdropPainter(
                        progress: _ambientController.value,
                      ),
                    ),
                  ),
                  Center(
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        final glowOpacity = (_lightAnim.value * 0.16 +
                                math.sin(math.pi * _glowAnim.value) * 0.14)
                            .clamp(0.0, 0.3);
                        final sweepX = -1.35 + 2.7 * _sweepAnim.value;
                        final lift = _riseAnim.value * 16.0;

                        return Transform.translate(
                          offset: Offset(0, -lift),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: logoSize * 1.55,
                                height: logoSize * 1.55,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    _SoftGlow(
                                      opacity: glowOpacity,
                                      color: AcnooAppColors.kSuccess,
                                      radius: logoSize * 1.05,
                                    ),
                                    Opacity(
                                      opacity: _logoFade.value,
                                      child: Transform.scale(
                                        scale: _logoScale.value,
                                        child: SizedBox(
                                          width: logoSize,
                                          height: logoSize,
                                          child: SmartImage.asset(
                                            AppConfig.appIcon,
                                            fit: BoxFit.contain,
                                          ),
                                        ),
                                      ),
                                    ),
                                    ClipRect(
                                      child: Align(
                                        alignment: Alignment(sweepX, 0),
                                        child: Transform.rotate(
                                          angle: -0.35,
                                          child: Container(
                                            width: logoSize * 0.55,
                                            height: logoSize * 1.7,
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                begin:
                                                    Alignment.centerLeft,
                                                end: Alignment.centerRight,
                                                colors: [
                                                  Colors.white.withValues(
                                                    alpha: 0.0,
                                                  ),
                                                  Colors.white.withValues(
                                                    alpha: 0.55,
                                                  ),
                                                  Colors.white.withValues(
                                                    alpha: 0.0,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 26),
                              Opacity(
                                opacity: _brandFade.value,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 28,
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        AppConfig.appName,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily: 'Vazirmatn',
                                          fontSize: 26,
                                          fontWeight: FontWeight.w700,
                                          color: AcnooAppColors.kDark1,
                                          height: 1.2,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        'هوشمندانه انتخاب کن، آگاهانه زندگی کن',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily: 'Vazirmatn',
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w500,
                                          color: AcnooAppColors.kNeutral600
                                              .withValues(alpha: 0.85),
                                          height: 1.6,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// هاله نرم گرادیانی
class _SoftGlow extends StatelessWidget {
  const _SoftGlow({
    required this.opacity,
    required this.color,
    required this.radius,
  });

  final double opacity;
  final Color color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: SizedBox(
        width: radius * 2,
        height: radius * 2,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              stops: const [0.0, 0.55, 1.0],
              colors: [
                color.withValues(alpha: 0.45),
                color.withValues(alpha: 0.12),
                color.withValues(alpha: 0.0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ذرات نورانی، خطوط منحنی و هاله‌های محو پشت لوگو
class AmbientBackdropPainter extends CustomPainter {
  AmbientBackdropPainter({required this.progress});

  final double progress;

  static const List<Color> _palette = [
    Color(0xFF00B243),
    Color(0xFF0F172A),
    Color(0xFF1DA5D2),
    Color(0xFFFB7185),
  ];

  late final List<_AmbientParticle> _particles = List.generate(
    16,
    (i) => _AmbientParticle._(i),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // هاله مرکزی بسیار محو
    final haloCenter = Offset(w * 0.5, h * 0.46);
    final haloRadius = math.min(w, h) * 0.62;
    final haloPaint = Paint()
      ..shader = RadialGradient(
        stops: const [0.0, 0.6, 1.0],
        colors: [
          const Color(0xFF00B243).withValues(alpha: 0.06),
          const Color(0xFF00B243).withValues(alpha: 0.02),
          const Color(0xFF00B243).withValues(alpha: 0.0),
        ],
      ).createShader(
        Rect.fromCircle(center: haloCenter, radius: haloRadius),
      );
    canvas.drawCircle(haloCenter, haloRadius, haloPaint);

    // قوس‌های بسیار ظریف
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0xFF0F172A).withValues(alpha: 0.05);
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.52),
        width: w * 0.78,
        height: h * 0.52,
      ),
      math.pi * 1.02,
      math.pi * 0.96,
      false,
      arcPaint,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.52),
        width: w * 0.9,
        height: h * 0.6,
      ),
      math.pi * 1.02,
      math.pi * 0.96,
      false,
      arcPaint,
    );

    // ذرات در حال حرکت آرام
    for (final p in _particles) {
      final yPos = (p.y - progress * p.speed * 0.06) % 1.0;
      final twinkle = 0.55 + 0.45 * math.sin(p.speed * 5.0 * progress + p.phase);
      final color = _palette[p.colorIndex].withValues(
        alpha: p.baseAlpha * twinkle,
      );
      canvas.drawCircle(
        Offset(p.x * w, yPos * h),
        math.max(p.radius * math.min(w, h) * 0.006, 1.2),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant AmbientBackdropPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _AmbientParticle {
  _AmbientParticle._(int seed)
      : _seed = seed,
        _random = math.Random(seed + 11);

  final int _seed;
  final math.Random _random;

  late final double x = _random.nextDouble();
  late final double y = _random.nextDouble();
  late final double radius = 1.5 + _random.nextDouble() * 2.6;
  late final double phase = _random.nextDouble() * math.pi * 2;
  late final double speed = 0.4 + _random.nextDouble() * 0.8;
  late final double baseAlpha = 0.05 + _random.nextDouble() * 0.12;
  late final int colorIndex = _seed % AmbientBackdropPainter._palette.length;
}