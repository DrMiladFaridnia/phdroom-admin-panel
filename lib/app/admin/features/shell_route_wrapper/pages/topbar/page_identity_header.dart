// lib/app/pages/shell_route_wrapper/components/topbar/page_identity_header.dart
//
// 🧭 هویت صفحه داخل هدر — جای باکس جداگانه‌ای که زیر تاپ‌بار رسم می‌شد
// (RouteBreadcrumbWidget در شل). در ابتدای خط خوانش (سمت راست زیر RTL):
//  - کاشی آیکون خانه: گرادیان تم‌محور + سایهٔ رنگی + بلند شدن هنگام هاور
//    (مدرن‌تر از آیکون ساده) → لینک صفحهٔ اصلی
//  - سمت چپش دو ردیف: ردیف بالا نام صفحه (بولد) و ردیف پایین آدرس صفحه
//    («والد / صفحهٔ جاری») با فونت ریزتر و کم‌رنگ‌تر
// کلمهٔ «خانه» در آدرس نوشته نمی‌شود — خودِ آیکون همان خانه است.
// باکس قبلی حذف شده؛ فقط همین بلوک در نوار بالا می‌نشیند.

// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 📦 Package imports:
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/customer_back_history.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_desktop_layout.dart';
import 'package:smart_admin_app/shared/shell_route_wrapper/pages/models.dart';

class PageIdentityHeader extends StatelessWidget {
  const PageIdentityHeader({super.key});

  /// قد کاشی آیکون — در نوار ۵۶/۷۰ پیکسلی جا می‌شود.
  static const double _tileSize = 40;
  static const double _tileSizeCompact = 32;

  @override
  Widget build(BuildContext context) {
    // گوش به روتر: شل گاهی بدون rebuild عنوان می‌ماند (مسیر عوض شده ولی
    // AppBar const است). با ListenableBuilder هر تغییر مسیر عنوان را تازه می‌کند.
    GoRouter? router;
    try {
      router = GoRouter.of(context);
    } on Object {
      router = null;
    }

    Widget content() {
      final String location = _safeMatchedLocation(context);
      final RouteBreadcrumbModel? model = getBreadcrumbForRoute(location);
      // اول نقشهٔ عنوان فارسی، بعد مدل breadcrumb — تا مسیرهای فقط در
      // pageHeaderTitleMap عنوان انگلیسیِ ساخته‌شده از URL نگیرند.
      final String fromHeader = getPageHeaderTitle(location);
      final String title = fromHeader.isNotEmpty
          ? fromHeader
          : (model?.title ?? '');
      final List<String> path = _pathParts(model);
      final bool showTitle = title.isNotEmpty;
      final bool compactDesktop = AdminDesktopLayout.isCompactOf(context);
      // موبایل ادمین: بدون کاشی خانه و بدون آدرس‌دهی — فقط عنوان.
      bool mobileAdmin = false;
      try {
        final auth = Provider.of<AuthProvider>(context, listen: false);
        mobileAdmin = appChromeModeOf(context) && !(auth.userType == 'customer');
      } on Object {
        mobileAdmin = false;
      }

      return Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          // titleSpacing صفر است؛ این پدینگ همان فاصلهٔ استاندارد ابتدای نوار
          // را برمی‌گرداند (روی موبایل بعد از دکمهٔ منو هم خوانا می‌ماند).
          padding: EdgeInsetsDirectional.only(
            start: compactDesktop ? 10 : 16,
            end: 8,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (!mobileAdmin) ...[
                _HomeTile(
                  compact: compactDesktop,
                  onTap: () => context.go(
                    location.startsWith('/customer-dashboard')
                        ? '/customer-dashboard'
                        : '/dashboard',
                  ),
                ),
                SizedBox(width: compactDesktop ? 8 : 10),
              ],

              // عرض متن‌ها محدود تا در صفحه‌های باریک هدر سرریز نکند.
              Flexible(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: compactDesktop ? 280 : 360,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (showTitle)
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          // سرتیتر صفحه — هم‌تراز دیالوگ مرجع (۱۷ / w800)
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: mobileAdmin
                                ? 16
                                : (compactDesktop ? 15 : 17),
                            fontWeight: FontWeight.w800,
                            height: compactDesktop ? 1.2 : 1.3,
                            letterSpacing: 0,
                            color: context.onSurface,
                          ),
                        ),
                      // آدرس فقط دسکتاپ راحت؛ در compact برای ارتفاع کمتر مخفی.
                      if (!mobileAdmin &&
                          !compactDesktop &&
                          path.isNotEmpty) ...[
                        const SizedBox(height: 1),
                        _PathLine(parts: path),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (router == null) return content();
    return ListenableBuilder(
      listenable: router.routerDelegate,
      builder: (context, _) => content(),
    );
  }

  /// اجزای آدرس از راست به چپ: والد ← صفحهٔ جاری.
  /// «خانه» نمی‌آید (آیکونِ کنارش همان خانه است)، عنوانِ ردیف بالا تکرار
  /// نمی‌شود و اجزای تکراری حذف می‌شوند.
  static List<String> _pathParts(RouteBreadcrumbModel? model) {
    if (model == null) return const <String>[];
    final raw = <String>[model.parentRoute, model.childRoute];
    final parts = <String>[];
    for (final part in raw) {
      if (part.trim().isEmpty) continue;
      if (part == model.title) continue;
      if (parts.contains(part)) continue;
      // هیچ جزء انگلیسی در آدرس هدر (خواست کاربر).
      if (RegExp(r'^[A-Za-z0-9][A-Za-z0-9\s\-_./]*$').hasMatch(part.trim())) {
        continue;
      }
      parts.add(part);
    }
    return parts;
  }

  /// خواندن امن مسیر فعلی — خارج از درخت go_router خطا نمی‌دهد.
  /// برگِ استک خوانده می‌شود (نه stateِ scope): این هدر مثل هدر موبایل
  /// **بالای** Navigatorِ تودرتوی شل رسم می‌شود و scope‌اش بعد از pushِ یک
  /// صفحه‌ی داخل شل روی مسیرِ قبلی می‌ماند (نام/آدرس صفحه اشتباه می‌افتاد).
  static String _safeMatchedLocation(BuildContext context) =>
      customerCurrentLocation(context) ?? '';
}

/// 🏠 کاشی خانه — گرادیان تم‌محور (primary400 ← primary600) با حلقهٔ نازک
/// و سایهٔ رنگی نرم؛ روی هاور کمی بالا می‌آید و سایه پهن‌تر می‌شود، هنگام
/// فشار جمع می‌شود (فیدبک لمسی). لمس = رفتن به صفحهٔ اصلی.
class _HomeTile extends StatefulWidget {
  const _HomeTile({required this.onTap, this.compact = false});

  final VoidCallback onTap;
  final bool compact;

  @override
  State<_HomeTile> createState() => _HomeTileState();
}

class _HomeTileState extends State<_HomeTile> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final Color primary = context.primary;
    final double scale = _pressed ? 0.95 : (_hovered ? 1.06 : 1.0);
    final double tile = widget.compact
        ? PageIdentityHeader._tileSizeCompact
        : PageIdentityHeader._tileSize;

    return Tooltip(
      message: 'خانه',
      waitDuration: const Duration(milliseconds: 350),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() {
          _hovered = false;
          _pressed = false;
        }),
        child: GestureDetector(
          onTap: widget.onTap,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          child: AnimatedScale(
            scale: scale,
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              width: tile,
              height: tile,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.compact ? 10 : 13),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [context.primary400, context.primary600],
                ),
                border: Border.all(
                  color: context.onPrimary.withValues(
                    alpha: _hovered ? 0.45 : 0.22,
                  ),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: primary.withValues(
                      alpha: widget.compact
                          ? (_hovered ? 0.32 : 0.18)
                          : (_hovered ? 0.42 : 0.26),
                    ),
                    blurRadius: widget.compact
                        ? (_hovered ? 10 : 6)
                        : (_hovered ? 16 : 10),
                    spreadRadius: _hovered && !widget.compact ? 1 : 0,
                    offset: Offset(0, _hovered ? 6 : 4),
                  ),
                ],
              ),
              child: Icon(
                Icons.home_rounded,
                size: widget.compact ? 16 : 20,
                color: context.onPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// ردیف آدرس — یک Text.rich تا حذفِ تدریجی (ellipsis) روی کل رشته کار کند.
class _PathLine extends StatelessWidget {
  const _PathLine({required this.parts});

  final List<String> parts;

  @override
  Widget build(BuildContext context) {
    final Color dim = context.onSurfaceVariant;
    final List<InlineSpan> spans = <InlineSpan>[];
    for (int i = 0; i < parts.length; i++) {
      if (i > 0) {
        spans.add(
          TextSpan(
            text: ' / ',
            style: TextStyle(color: dim.withValues(alpha: 0.55)),
          ),
        );
      }
      // آخرین جزء = صفحهٔ جاری؛ کمی پررنگ‌تر از بقیهٔ مسیر.
      spans.add(
        TextSpan(
          text: parts[i],
          style: TextStyle(
            color: i == parts.length - 1 ? dim.withValues(alpha: 0.95) : dim,
            fontWeight: i == parts.length - 1
                ? FontWeight.w600
                : FontWeight.w500,
          ),
        ),
      );
    }

    return Text.rich(
      TextSpan(children: spans),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textDirection: TextDirection.rtl,
      // زیرتیتر مسیر — هم‌تراز دیالوگ مرجع (۱۳ / w500)
      style: TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 13,
        fontWeight: FontWeight.w500,
        height: 1.4,
        letterSpacing: 0,
        color: dim,
      ),
    );
  }
}
