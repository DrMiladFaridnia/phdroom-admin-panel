// lib/app/pages/onboarding/onboarding_screen.dart

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:smart_admin_app/shared/_host/app/core/static/static_content.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/providers/static_content_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/shared/onboarding/pages/premium_illustration.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _SlideData {
  const _SlideData({
    required this.title,
    required this.description,
    required this.variant,
    required this.contentKey,
  });

  final String title;
  final String description;
  final int variant;

  /// کلید محتوای ثابت (رجیستری «راهنما»)؛ نبود محتوا ⇒ fallbackهای متن‌ها
  final String contentKey;
}

const _slides = [
  _SlideData(
    title: 'انتخابی آگاهانه،\nآینده‌ای بهتر',
    description:
        'با سنجش تخصصی و همسان‌سازی هوشمند، همراهِ متناسب خود را بشناسید و آگاهانه انتخاب کنید.',
    variant: 0,
    contentKey: StaticContentKeys.onboardingSlide1,
  ),
  _SlideData(
    title: 'یاد بگیر، آگاهانه قدم بردار',
    description:
        'آموزش‌های تخصصی و همراهی مشاوران، مسیر تصمیم‌گیری درست برای یک زندگی مشترک را ساده می‌کند.',
    variant: 1,
    contentKey: StaticContentKeys.onboardingSlide2,
  ),
  _SlideData(
    title: 'زندگی مشترکی مطمئن بساز',
    description:
        'با اعتماد، همراهی و ابزارهای هوشمند، آینده‌ای روشن برای خانواده‌ی خود رقم بزنید.',
    variant: 2,
    contentKey: StaticContentKeys.onboardingSlide3,
  ),
];

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const Color _navy = Color(0xFF0F172A);
  static const Color _green = Color(0xFF00B243);

  final PageController _pageController = PageController();
  int _current = 0;

  bool get _isLast => _current == _slides.length - 1;

  @override
  void initState() {
    super.initState();
    _pageController.addListener(() {
      if (!mounted) return;
      final page = _pageController.page?.round() ?? 0;
      if (page != _current) {
        setState(() => _current = page);
      }
    });
    // تلاش برای بار محتوای ثابت اسلایدها (بی‌صدا اگر provider نبود)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        Provider.of<StaticContentProvider>(context, listen: false).loadKeys(
          [for (final s in _slides) s.contentKey],
        );
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goNext() {
    if (_isLast) {
      context.go('/authentication/signin');
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AcnooAppColors.kWhiteColor,
        body: Stack(
          children: [
            // ---------- پس‌زمینه‌ی بسیار ظریف ----------
            const Positioned(
              top: -140,
              right: -110,
              child: _BackdropBlob(
                size: 320,
                color: Color(0xFF00B243),
                alpha: 0.06,
              ),
            ),
            const Positioned(
              bottom: -160,
              left: -120,
              child: _BackdropBlob(
                size: 360,
                color: Color(0xFF0F172A),
                alpha: 0.05,
              ),
            ),
            const Positioned(
              top: 150,
              left: -70,
              child: _BackdropBlob(
                size: 200,
                color: Color(0xFFFB7185),
                alpha: 0.04,
              ),
            ),

            SafeArea(
              child: Column(
                children: [
                  // ---------- لوگوی کوچک ----------
                  Padding(
                    padding: const EdgeInsets.fromLTRB(0, 24, 0, 0),
                    child: Column(
                      children: [
                        SmartImage.asset(
                          AppConfig.appIcon,
                          width: 44,
                          height: 44,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          AppConfig.appName,
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _navy,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // ---------- اسلایدها ----------
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: _slides.length,
                      itemBuilder: (context, index) => _SlideView(
                        slide: _slides[index],
                        width: screenW,
                      ),
                    ),
                  ),

                  // ---------- کنترل‌ها ----------
                  Padding(
                    padding: const EdgeInsets.fromLTRB(0, 6, 0, 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Indicator
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(_slides.length, (i) {
                            return Padding(
                              padding: EdgeInsets.only(
                                left: i == _slides.length - 1 ? 0 : 8,
                              ),
                              child: _PageDot(active: i == _current),
                            );
                          }),
                        ),
                        const SizedBox(height: 26),

                        // CTA اصلی
                        Center(
                          child: SizedBox(
                            width: screenW * 0.85,
                            height: 56,
                            child: ElevatedButton(
                              onPressed: _goNext,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _green,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shadowColor: _green.withValues(alpha: 0.35),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _isLast ? 'شروع کنید' : 'بعدی',
                                    style: const TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // CTA ثانویه
                        TextButton(
                          onPressed: () =>
                              context.go('/authentication/signin'),
                          style: TextButton.styleFrom(
                            foregroundColor: _navy,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 8,
                            ),
                          ),
                          child: const Text(
                            'ورود به حساب کاربری',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide, required this.width});

  final _SlideData slide;
  final double width;

  @override
  Widget build(BuildContext context) {
    final index = slide.variant;

    // محتوای مدیریت‌شده (رجیستری «راهنما»، ردیف‌های کارت): عنوان|توضیح|تصویر
    // — ستون تصویر با انتخاب فایل در پنل پر می‌شود (مسیر رسانه، نه لینک).
    final post = staticPost(context, slide.contentKey);
    final rows = staticPipeRows(post?.body);
    final row = rows.isEmpty ? const <String>[] : rows.first;
    final parts = staticRowParts(row);
    final title = (parts.texts.isNotEmpty && parts.texts[0].trim().isNotEmpty)
        ? parts.texts[0]
        : slide.title;
    final description =
        (parts.texts.length > 1 && parts.texts[1].trim().isNotEmpty)
        ? parts.texts[1]
        : slide.description;
    final imageUrl =
        staticImageUrl(parts.image) ?? staticCoverUrl(post);

    return LayoutBuilder(
      builder: (context, constraints) {
        final areaH = constraints.maxHeight;
        final illSlot = math.max(areaH * 0.42, 100.0).clamp(0.0, 260.0);

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: TweenAnimationBuilder<double>(
            key: ValueKey('slide_$index'),
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeOutCubic,
            builder: (context, t, _) {
              return Opacity(
                opacity: t,
                child: Transform.translate(
                  offset: Offset(0, (1 - t) * 22),
                  child: Transform.scale(
                    scale: 0.94 + 0.06 * t,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // ---------- Illustration ----------
                          SizedBox(
                            height: illSlot,
                            width: double.infinity,
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 22),
                              child: FittedBox(
                                fit: BoxFit.contain,
                                alignment: Alignment.bottomCenter,
                                child: SizedBox(
                                  width: 240,
                                  height: 265,
                                  child: imageUrl != null
                                      ? CachedNetImage(
                                          imageUrl,
                                          fit: BoxFit.contain,
                                          errorBuilder: (_, __, ___) =>
                                              PremiumIllustration(
                                            variant: slide.variant,
                                          ),
                                        )
                                      : PremiumIllustration(
                                          variant: slide.variant,
                                        ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),

                          // ---------- عنوان ----------
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 28),
                            child: Text(
                              title,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: math.min(width * 0.052, 25),
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF0F172A),
                                height: 1.45,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),

                          // ---------- توضیحات ----------
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 34),
                            child: Text(
                              description,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 15,
                                fontWeight: FontWeight.w400,
                                color: Color(0xFF64748B),
                                height: 1.8,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _PageDot extends StatelessWidget {
  const _PageDot({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      width: active ? 26 : 8,
      height: 8,
      decoration: BoxDecoration(
        color: active ? const Color(0xFF00B243) : const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}

class _BackdropBlob extends StatelessWidget {
  const _BackdropBlob({
    required this.size,
    required this.color,
    required this.alpha,
  });

  final double size;
  final Color color;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          stops: const [0.0, 0.7, 1.0],
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: alpha * 0.4),
            color.withValues(alpha: 0.0),
          ],
        ),
      ),
    );
  }
}