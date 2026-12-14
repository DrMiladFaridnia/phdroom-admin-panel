// lib/app/pages/dashboard/ecommerce_admin_dashboard/components/banner_slider.dart

// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 📦 Package imports:
import 'package:carousel_slider/carousel_slider.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/static/static.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

class BannerSlider extends StatefulWidget {
  const BannerSlider({super.key});

  @override
  State<BannerSlider> createState() => _BannerSliderState();
}

class _BannerSliderState extends State<BannerSlider> {
  int _currentIndex = 0;
  final CarouselSliderController _controller = CarouselSliderController();

  final List<BannerData> _banners = [
    BannerData(
      title: 'تخفیف تابستانه!',
      subtitle: 'تا ۵۰٪ تخفیف برای محصولات منتخب',
      buttonText: 'خرید کنید',
      imagePath:
          'assets/images/static_images/product_images/product_image_05.png',
      color: AcnooAppColors.kPrimary600,
    ),
    BannerData(
      title: 'محصولات جدید',
      subtitle: 'جدیدترین مجموعه را کشف کنید',
      buttonText: 'مشاهده',
      imagePath:
          'assets/images/static_images/product_images/product_image_06.png',
      color: AcnooAppColors.kWarning,
    ),
    BannerData(
      title: 'ارسال رایگان',
      subtitle: 'برای سفارش‌های بالای ۵۰ دلار',
      buttonText: 'اطلاعات بیشتر',
      imagePath:
          'assets/images/static_images/product_images/product_image_07.png',
      color: AcnooAppColors.kSuccess,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);
    final _mqSize = MediaQuery.sizeOf(context);
    final _isDark = _theme.brightness == Brightness.dark;
    final _bannerHeight = _mqSize.width < 600 ? 170.0 : 200.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CarouselSlider(
          carouselController: _controller,
          options: CarouselOptions(
            height: _bannerHeight,
            viewportFraction: 1.0,
            enableInfiniteScroll: true,
            autoPlay: true,
            autoPlayInterval: const Duration(seconds: 5),
            autoPlayAnimationDuration: const Duration(milliseconds: 800),
            autoPlayCurve: Curves.easeInOut,
            enlargeCenterPage: false,
            scrollDirection: Axis.horizontal,
            onPageChanged: (index, reason) {
              setState(() {
                _currentIndex = index;
              });
            },
          ),
          items: _banners.map((banner) {
            return _BannerItem(banner: banner, isDark: _isDark, theme: _theme);
          }).toList(),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: _banners.asMap().entries.map((entry) {
            return GestureDetector(
              onTap: () => _controller.animateToPage(entry.key),
              child: Container(
                width: _currentIndex == entry.key ? 24 : 8,
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: _currentIndex == entry.key
                      ? _theme.colorScheme.primary
                      : _isDark
                      ? _theme.colorScheme.onSurface.withValues(alpha: 0.3)
                      : _theme.colorScheme.outline,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _BannerItem extends StatelessWidget {
  const _BannerItem({
    required this.banner,
    required this.isDark,
    required this.theme,
  });

  final BannerData banner;
  final bool isDark;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final _mqSize = MediaQuery.sizeOf(context);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [
                  theme.colorScheme.surfaceContainerHighest,
                  theme.colorScheme.surfaceContainer,
                ]
              : [
                  theme.colorScheme.primaryContainer,
                  theme.colorScheme.secondaryContainer,
                ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: banner.color.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'HOT',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: banner.color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  banner.title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  banner.subtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isDark
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                if (banner.buttonText != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      banner.buttonText!,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (_mqSize.width > 480)
            Expanded(
              flex: 4,
              child: Center(
                child: SmartImage.asset(
                  banner.imagePath,
                  height: 120,
                  fit: BoxFit.contain,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class BannerData {
  final String title;
  final String subtitle;
  final String? buttonText;
  final String imagePath;
  final Color color;

  const BannerData({
    required this.title,
    required this.subtitle,
    this.buttonText,
    required this.imagePath,
    required this.color,
  });
}
