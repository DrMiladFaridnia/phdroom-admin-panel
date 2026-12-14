// بنر تبلیغاتی — اسلایدشوی تمام‌عرض و متحرک (جایگزین باکس ثابت).

import 'dart:math' as math;

import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_atmosphere.dart';

class _PromoSlide {
  const _PromoSlide({
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.icon,
    required this.colors,
  });

  final String badge;
  final String title;
  final String subtitle;
  final String cta;
  final IconData icon;
  final List<Color> colors;
}

const List<_PromoSlide> _staffSlides = [
  _PromoSlide(
    badge: 'نبض امروز',
    title: 'معرفی‌های معوق و اقدام‌های فوری',
    subtitle: 'وضعیت پرونده‌ها، پیشنهادهای تازه و گام بعدی را یک‌جا ببینید.',
    cta: 'مشاهده جزئیات',
    icon: Icons.bolt_rounded,
    colors: [Color(0xFF0B6E4F), Color(0xFF0E8F5C), Color(0xFF0FA9A9)],
  ),
  _PromoSlide(
    badge: 'هوش عملیاتی',
    title: 'نرخ موفقیت مراکز را زنده دنبال کنید',
    subtitle: 'مقایسه منطقه‌ای، روند هفتگی و نقاط ضعف نظرسنجی در یک نگاه.',
    cta: 'کاوش تحلیل',
    icon: Icons.insights_rounded,
    colors: [Color(0xFF1D4ED8), Color(0xFF2563EB), Color(0xFF0EA5E9)],
  ),
  _PromoSlide(
    badge: 'هماهنگی تیم',
    title: 'جلسات امروز و پیگیری‌های معوق',
    subtitle: 'تقویم نقش شما با میان‌برهای سریع برای اقدام فوری.',
    cta: 'باز کردن تقویم',
    icon: Icons.event_available_rounded,
    colors: [Color(0xFFC2410C), Color(0xFFEA580C), Color(0xFFF59E0B)],
  ),
];

const List<_PromoSlide> _customerSlides = [
  _PromoSlide(
    badge: 'مسیر شما',
    title: 'گام بعدی آشنایی را همین حالا بردارید',
    subtitle: 'وضعیت پرونده، معرفی‌ها و پیشنهادهای تازه برای شما آماده‌اند.',
    cta: 'ادامه مسیر',
    icon: Icons.route_rounded,
    colors: [Color(0xFF0B4F6C), Color(0xFF1B7A9E), Color(0xFF2DAAE1)],
  ),
  _PromoSlide(
    badge: 'پیشنهاد ویژه',
    title: 'دوره‌ها و آزمون‌های پیشنهادی امروز',
    subtitle: 'با محتوای تازه مسیر آشنایی را سریع‌تر و مطمئن‌تر طی کنید.',
    cta: 'مشاهده پیشنهادها',
    icon: Icons.auto_awesome_rounded,
    colors: [Color(0xFF0F3D3E), Color(0xFF1A6B5C), Color(0xFF2D9F7F)],
  ),
  _PromoSlide(
    badge: 'همسان‌گزینی',
    title: 'جستجوی هوشمند برای فرصت‌های مناسب',
    subtitle: 'فیلترهای دقیق و پیشنهادهای تازه را در یک اسلاید ببینید.',
    cta: 'شروع جستجو',
    icon: Icons.favorite_rounded,
    colors: [Color(0xFF7A2E1F), Color(0xFFC45C3A), Color(0xFFE08A5C)],
  ),
];

/// اسلایدشوی تبلیغاتی مدرن — ارتفاع هم‌تراز خوش‌آمد (~۲۱۰).
class DashboardPromoBanner extends StatefulWidget {
  const DashboardPromoBanner({
    super.key,
    this.customerScope = false,
    this.height = DashTokens.heroHeight,
  });

  final bool customerScope;
  final double height;

  @override
  State<DashboardPromoBanner> createState() => _DashboardPromoBannerState();
}

class _DashboardPromoBannerState extends State<DashboardPromoBanner> {
  int _index = 0;
  final _controller = CarouselSliderController();

  List<_PromoSlide> get _slides =>
      widget.customerScope ? _customerSlides : _staffSlides;

  @override
  Widget build(BuildContext context) {
    final slides = _slides;
    return ClipRRect(
      borderRadius: BorderRadius.circular(DashTokens.radiusXl),
      child: SizedBox(
        height: widget.height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CarouselSlider.builder(
              carouselController: _controller,
              itemCount: slides.length,
              itemBuilder: (context, i, _) => _PromoSlideCard(slide: slides[i]),
              options: CarouselOptions(
                height: widget.height,
                viewportFraction: 1,
                autoPlay: true,
                autoPlayInterval: const Duration(seconds: 5),
                autoPlayAnimationDuration: const Duration(milliseconds: 780),
                enlargeCenterPage: false,
                enableInfiniteScroll: true,
                onPageChanged: (i, _) => setState(() => _index = i),
              ),
            ),
            PositionedDirectional(
              start: 20,
              bottom: 16,
              child: Row(
                children: [
                  for (var i = 0; i < slides.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      margin: const EdgeInsetsDirectional.only(end: 6),
                      width: _index == i ? 26 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(
                          alpha: _index == i ? 0.95 : 0.32,
                        ),
                        borderRadius: BorderRadius.circular(99),
                        boxShadow: _index == i
                            ? [
                                BoxShadow(
                                  color: Colors.white.withValues(alpha: 0.35),
                                  blurRadius: 8,
                                ),
                              ]
                            : null,
                      ),
                    ),
                ],
              ),
            ),
            PositionedDirectional(
              end: 14,
              bottom: 12,
              child: Row(
                children: [
                  _NavChip(
                    icon: Icons.chevron_right_rounded,
                    onTap: () => _controller.previousPage(
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutCubic,
                    ),
                  ),
                  const SizedBox(width: 6),
                  _NavChip(
                    icon: Icons.chevron_left_rounded,
                    onTap: () => _controller.nextPage(
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutCubic,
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

class _NavChip extends StatelessWidget {
  const _NavChip({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.22),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, size: 20, color: Colors.white),
        ),
      ),
    );
  }
}

class _PromoSlideCard extends StatelessWidget {
  const _PromoSlideCard({required this.slide});

  final _PromoSlide slide;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: slide.colors,
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        ),
        const Positioned.fill(child: _PromoMotionOverlay()),
        PositionedDirectional(
          end: -28,
          top: -40,
          child: Transform.rotate(
            angle: -0.28,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(48),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.14),
                  width: 1.5,
                ),
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          end: 22,
          bottom: 22,
          child: Icon(
            slide.icon,
            size: 78,
            color: Colors.white.withValues(alpha: 0.12),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(22, 22, 22, 22),
          child: LayoutBuilder(
            builder: (context, c) {
              final compact = c.maxWidth < 480;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.28),
                          ),
                        ),
                        child: Text(
                          slide.badge,
                          style: AdminText.ts(
                            11,
                            FontWeight.w800,
                            Colors.white,
                          ),
                        ),
                      ),
                      if (!compact) ...[
                        const Spacer(),
                        Container(
                          width: 48,
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.28),
                            ),
                          ),
                          child: Icon(slide.icon, color: Colors.white, size: 22),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    slide.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AdminText.ts(
                      compact ? 18 : 22,
                      FontWeight.w900,
                      Colors.white,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    slide.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AdminText.ts(
                      13,
                      FontWeight.w500,
                      Colors.white.withValues(alpha: 0.9),
                      height: 1.4,
                    ),
                  ),
                  const Spacer(),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 16,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.38),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            slide.cta,
                            style: AdminText.ts(
                              12.5,
                              FontWeight.w800,
                              Colors.white,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.arrow_back_rounded,
                            size: 15,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// لایه‌ی موشن ملایم روی اسلاید — بدون وابستگی به دادهٔ سرور.
class _PromoMotionOverlay extends StatefulWidget {
  const _PromoMotionOverlay();

  @override
  State<_PromoMotionOverlay> createState() => _PromoMotionOverlayState();
}

class _PromoMotionOverlayState extends State<_PromoMotionOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        return CustomPaint(painter: _OrbPainter(t: _c.value));
      },
    );
  }
}

class _OrbPainter extends CustomPainter {
  _OrbPainter({required this.t});
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final sway = math.sin(t * math.pi * 2);
    final paint = Paint()..style = PaintingStyle.fill;
    paint.color = Colors.white.withValues(alpha: 0.09);
    canvas.drawCircle(
      Offset(
        size.width * (0.16 + 0.05 * sway),
        size.height * 0.28,
      ),
      52 + 12 * sway.abs(),
      paint,
    );
    paint.color = Colors.white.withValues(alpha: 0.06);
    canvas.drawCircle(
      Offset(size.width * (0.84 - 0.04 * t), size.height * 0.74),
      70,
      paint,
    );

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.1);
    canvas.drawCircle(
      Offset(size.width * 0.78, size.height * 0.3),
      36 + 6 * sway,
      ring,
    );
  }

  @override
  bool shouldRepaint(_OrbPainter old) => old.t != t;
}

/// هیرو یکپارچه — یک باکس واحد (نه دو تکهٔ کنار هم).
class DashboardHeroRow extends StatelessWidget {
  const DashboardHeroRow({super.key, this.customerScope = false});

  final bool customerScope;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final height = customerScope
        ? (width < 560 ? 210.0 : 248.0)
        : DashTokens.heroHeight;
    return SizedBox(
      height: height,
      child: DashboardWelcomeHero(customerScope: customerScope),
    );
  }
}
