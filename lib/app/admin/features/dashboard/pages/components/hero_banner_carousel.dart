// lib/app/pages/dashboard/ecommerce_admin_dashboard/components/hero_banner.dart

// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 📦 Package imports:
import 'package:flutter/scheduler.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

class HeroBanner extends StatefulWidget {
  const HeroBanner({super.key, required this.storyId});

  final String storyId;

  @override
  State<HeroBanner> createState() => _HeroBannerState();
}

class _HeroBannerState extends State<HeroBanner> with TickerProviderStateMixin {
  late final AnimationController _fadeController;
  late final AnimationController _slideController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _buttonAnimation;

  String _currentId = '';
  int _currentIndex = 0;

  final List<BannerModel> _banners = [
    BannerModel(
      id: '1',
      title: 'تخفیف تابستانه',
      subtitle: 'فصل جدید، قیمت‌های جدید',
      description: 'تا ۵۰٪ تخفیف برای محصولات منتخب با کد تخفیف SUMMER50',
      image: 'assets/images/static_images/product_images/product_image_05.png',
      buttonTitle: 'خرید کنید',
      action: 'shop',
    ),
    BannerModel(
      id: '2',
      title: 'مجموعه جدید',
      subtitle: 'ترندهای بهار و تابستان',
      description: 'جدیدترین مدل‌ها و محصولات با کیفیت عالی',
      image: 'assets/images/static_images/product_images/product_image_06.png',
      buttonTitle: 'مشاهده',
      action: 'view',
    ),
    BannerModel(
      id: '3',
      title: 'ارسال رایگان',
      subtitle: 'بدون هزینه اضافی',
      description: 'برای سفارش‌های بالای ۵۰ دلار ارسال رایگان است',
      image: 'assets/images/static_images/product_images/product_image_07.png',
      buttonTitle: 'اطلاعات بیشتر',
      action: 'learn',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _currentId = widget.storyId;
    _updateIndex(_currentId);

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0.3, 0), end: Offset.zero).animate(
          CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
        );
    _buttonAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: const Interval(0.3, 1.0, curve: Curves.easeOut),
    );

    _fadeController.forward();
    _slideController.forward();
  }

  @override
  void didUpdateWidget(HeroBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.storyId != _currentId) {
      _currentId = widget.storyId;
      _updateIndex(_currentId);
      _animateTransition();
    }
  }

  void _updateIndex(String id) {
    final index = _banners.indexWhere((b) => b.id == id);
    if (index != -1) {
      _currentIndex = index;
    }
  }

  void _animateTransition() {
    _fadeController.reset();
    _slideController.reset();
    _fadeController.forward();
    _slideController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);
    final _isDark = _theme.brightness == Brightness.dark;
    final _mqSize = MediaQuery.sizeOf(context);

    final _banner = _banners[_currentIndex];
    final _isSmall = _mqSize.width < 600;
    final _isTablet = _mqSize.width >= 600 && _mqSize.width < 900;

    final _bannerHeight = _isSmall
        ? 200.0
        : _isTablet
        ? 220.0
        : 240.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
      height: _bannerHeight,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _theme.colorScheme.shadow.withValues(alpha: 0.08),
            blurRadius: 30,
            offset: const Offset(0, 8),
            spreadRadius: -4,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            // Background Gradient
            _buildBackgroundGradient(context),

            // Mesh Gradient Overlay
            _buildMeshOverlay(context),

            // Glass Layer
            _buildGlassLayer(context),

            // Content
            FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: _isSmall ? 16 : 24,
                    vertical: _isSmall ? 12 : 20,
                  ),
                  child: _isSmall
                      ? _buildMobileLayout(context, _banner)
                      : _buildDesktopLayout(context, _banner),
                ),
              ),
            ),

            // Reflection Effect
            _buildReflectionEffect(context),
          ],
        ),
      ),
    );
  }

  Widget _buildBackgroundGradient(BuildContext context) {
    final _theme = Theme.of(context);
    final _isDark = _theme.brightness == Brightness.dark;

    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: _isDark
                ? [
                    _theme.colorScheme.surfaceContainer,
                    _theme.colorScheme.surfaceContainerHighest,
                    _theme.colorScheme.surfaceContainerHigh,
                  ]
                : [
                    _theme.colorScheme.primaryContainer,
                    _theme.colorScheme.secondaryContainer,
                    _theme.colorScheme.tertiaryContainer,
                  ],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
      ),
    );
  }

  Widget _buildMeshOverlay(BuildContext context) {
    final _theme = Theme.of(context);
    final _isDark = _theme.brightness == Brightness.dark;

    return Positioned.fill(
      child: CustomPaint(
        painter: _MeshGradientPainter(
          color1: _theme.colorScheme.primary.withValues(
            alpha: _isDark ? 0.05 : 0.08,
          ),
          color2: _theme.colorScheme.secondary.withValues(
            alpha: _isDark ? 0.03 : 0.05,
          ),
          color3: _theme.colorScheme.tertiary.withValues(
            alpha: _isDark ? 0.04 : 0.06,
          ),
        ),
      ),
    );
  }

  Widget _buildGlassLayer(BuildContext context) {
    final _theme = Theme.of(context);
    final _isDark = _theme.brightness == Brightness.dark;

    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              _theme.colorScheme.surface.withValues(
                alpha: _isDark ? 0.02 : 0.04,
              ),
              _theme.colorScheme.surface.withValues(alpha: 0.0),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReflectionEffect(BuildContext context) {
    final _theme = Theme.of(context);

    return Positioned(
      right: -20,
      top: -20,
      child: Container(
        width: 120,
        height: 120,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              _theme.colorScheme.primary.withValues(alpha: 0.04),
              Colors.transparent,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopLayout(BuildContext context, BannerModel banner) {
    final _theme = Theme.of(context);
    final _isDark = _theme.brightness == Brightness.dark;
    final _mqSize = MediaQuery.sizeOf(context);

    return Row(
      children: [
        Expanded(
          flex: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Badge
              _buildBadge(context),
              const SizedBox(height: 8),

              // Title
              Text(
                banner.title,
                style: _theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: _isDark
                      ? _theme.colorScheme.onSurface
                      : _theme.colorScheme.onSurface,
                  height: 1.1,
                ),
                maxLines: 1,
              ),
              const SizedBox(height: 4),

              // Subtitle
              Text(
                banner.subtitle,
                style: _theme.textTheme.titleMedium?.copyWith(
                  color: _isDark
                      ? _theme.colorScheme.onSurfaceVariant
                      : _theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
              ),
              const SizedBox(height: 6),

              // Description
              Text(
                banner.description,
                style: _theme.textTheme.bodyMedium?.copyWith(
                  color: _isDark
                      ? _theme.colorScheme.onSurfaceVariant
                      : _theme.colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.8,
                        ),
                  height: 1.4,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 14),

              // CTA Button
              FadeTransition(
                opacity: _buttonAnimation,
                child: _buildCTAButton(context),
              ),
            ],
          ),
        ),

        // Image
        if (_mqSize.width > 480)
          Expanded(
            flex: 4,
            child: Center(
              child: Hero(
                tag: 'banner_image_${banner.id}',
                child: SmartImage.asset(
                  banner.image,
                  height: 140,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMobileLayout(BuildContext context, BannerModel banner) {
    final _theme = Theme.of(context);
    final _isDark = _theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Badge
        _buildBadge(context),
        const SizedBox(height: 6),

        // Title
        Text(
          banner.title,
          style: _theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: _isDark
                ? _theme.colorScheme.onSurface
                : _theme.colorScheme.onSurface,
            height: 1.1,
          ),
          maxLines: 1,
        ),
        const SizedBox(height: 2),

        // Subtitle
        Text(
          banner.subtitle,
          style: _theme.textTheme.bodyMedium?.copyWith(
            color: _isDark
                ? _theme.colorScheme.onSurfaceVariant
                : _theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
          maxLines: 1,
        ),
        const SizedBox(height: 4),

        // Description
        Text(
          banner.description,
          style: _theme.textTheme.bodySmall?.copyWith(
            color: _isDark
                ? _theme.colorScheme.onSurfaceVariant
                : _theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
            height: 1.3,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 10),

        // CTA Button
        FadeTransition(
          opacity: _buttonAnimation,
          child: _buildCTAButton(context),
        ),

        // Image in mobile (below content)
        const SizedBox(height: 8),
        Center(
          child: Hero(
            tag: 'banner_image_${banner.id}',
            child: SmartImage.asset(banner.image, height: 60, fit: BoxFit.contain),
          ),
        ),
      ],
    );
  }

  Widget _buildBadge(BuildContext context) {
    final _theme = Theme.of(context);
    final _isDark = _theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _isDark
            ? _theme.colorScheme.primary.withValues(alpha: 0.15)
            : _theme.colorScheme.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _isDark
              ? _theme.colorScheme.primary.withValues(alpha: 0.2)
              : _theme.colorScheme.primary.withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, size: 12, color: _theme.colorScheme.primary),
          const SizedBox(width: 4),
          Text(
            'ویژه',
            style: _theme.textTheme.labelSmall?.copyWith(
              color: _theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
              fontSize: 10,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCTAButton(BuildContext context) {
    final _theme = Theme.of(context);
    final _isDark = _theme.brightness == Brightness.dark;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: FilledButton(
        onPressed: () {
          // Handle action
        },
        style: FilledButton.styleFrom(
          backgroundColor: _isDark
              ? _theme.colorScheme.primary
              : _theme.colorScheme.primary,
          foregroundColor: _theme.colorScheme.onPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          elevation: 0,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'خرید کنید',
              style: _theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.arrow_forward_rounded, size: 16),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// Custom Painter for Mesh Gradient
// ============================================================

class _MeshGradientPainter extends CustomPainter {
  final Color color1;
  final Color color2;
  final Color color3;

  const _MeshGradientPainter({
    required this.color1,
    required this.color2,
    required this.color3,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    // First blob
    final path1 = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(size.width * 0.8, size.height * 0.2),
          radius: size.width * 0.3,
        ),
      );
    paint.color = color1;
    canvas.drawPath(path1, paint);

    // Second blob
    final path2 = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(size.width * 0.2, size.height * 0.7),
          radius: size.width * 0.25,
        ),
      );
    paint.color = color2;
    canvas.drawPath(path2, paint);

    // Third blob
    final path3 = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(size.width * 0.6, size.height * 0.8),
          radius: size.width * 0.2,
        ),
      );
    paint.color = color3;
    canvas.drawPath(path3, paint);
  }

  @override
  bool shouldRepaint(_MeshGradientPainter oldDelegate) {
    return oldDelegate.color1 != color1 ||
        oldDelegate.color2 != color2 ||
        oldDelegate.color3 != color3;
  }
}

// ============================================================
// Model
// ============================================================

class BannerModel {
  final String id;
  final String title;
  final String subtitle;
  final String description;
  final String image;
  final String buttonTitle;
  final String action;

  const BannerModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.image,
    required this.buttonTitle,
    required this.action,
  });
}
