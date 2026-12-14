// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 📦 Package imports:
import 'package:go_router/go_router.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/shell_route_wrapper/pages/models.dart';

class RouteBreadcrumbWidget extends StatelessWidget {
  const RouteBreadcrumbWidget({super.key, required this.breadcrumbModel});
  final RouteBreadcrumbModel breadcrumbModel;

  @override
  Widget build(BuildContext context) {
    final _mqSize = MediaQuery.sizeOf(context);
    final _isMobile = _mqSize.width < 576;

    // در موبایل هیچ چیزی نمایش داده نشود
    if (_isMobile) {
      return const SizedBox.shrink();
    }

    final String? parentTarget = _resolveParentRouteKey();
    final String currentLocation = GoRouterState.of(context).matchedLocation;

    // استایل مطابق هدر صفحه «لیست پرونده‌ها»:
    // باکس سفید با ردیوس گرد + عنوان درشت، بدون فاصله به محتوای زیرین می‌چسبد.
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title
                Text(
                  breadcrumbModel.title,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                    letterSpacing: 0,
                    color: context.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                // آدرس صفحه — آیکون هوم + لینک‌های قابل کلیک
                // دکمه «بازگشت» در انتهای چپِ همین ردیف قرار می‌گیرد.
                Row(
                  textDirection: TextDirection.rtl,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Wrap(
                        textDirection: TextDirection.rtl,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        runSpacing: 4,
                        children: [
                          _homeLink(context),
                          _separator(context),
                          _link(
                            context,
                            label: breadcrumbModel.childRoute,
                            color: context.onSurface,
                            onTap: () => context.go(currentLocation),
                          ),
                          // والد اختیاری است — با parentRoute خالی نمایش داده نمی‌شود
                          if (breadcrumbModel.parentRoute.isNotEmpty) ...[
                            _separator(context),
                            _link(
                              context,
                              label: breadcrumbModel.parentRoute,
                              color: context.primary,
                              onTap: parentTarget == null
                                  ? null
                                  : () => context.go(parentTarget),
                            ),
                          ],
                        ],
                      ),
                    ),
                    _backButton(context),
                  ],
                ),
                if ((breadcrumbModel.subtitle ?? '').isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    breadcrumbModel.subtitle!,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                      letterSpacing: 0,
                      color: context.primary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // 🧭 لینک‌ها
  // ------------------------------------------------------------

  /// 🔙 دکمه «بازگشت» — در انتهای چپِ ردیف آدرس (سمتِ چپِ آیکون هوم) قرار
  /// می‌گیرد و کاربر را به صفحه‌ای که قبل از این صفحه بوده برمی‌گرداند.
  Widget _backButton(BuildContext context) {
    final canGoBack = context.canPop() || Navigator.of(context).canPop();

    return InkWell(
      onTap: canGoBack
          ? () {
              if (context.canPop()) {
                context.pop();
              } else {
                Navigator.of(context).maybePop();
              }
            }
          : null,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          textDirection: TextDirection.rtl,
          children: [
            Icon(
              Icons.arrow_back,
              size: 18,
              color: canGoBack
                  ? context.onSurfaceVariant
                  : context.onSurfaceVariant.withValues(alpha: 0.38),
            ),
            const SizedBox(width: 4),
            Text(
              'بازگشت',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: canGoBack
                    ? context.onSurfaceVariant
                    : context.onSurfaceVariant.withValues(alpha: 0.38),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _homeLink(BuildContext context) {
    return InkWell(
      onTap: () => context.go('/dashboard'),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(
          Icons.home_outlined,
          size: 20,
          color: context.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _separator(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        '/',
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: context.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _link(
    BuildContext context, {
    required String label,
    required Color color,
    VoidCallback? onTap,
  }) {
    final Widget text = Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
    );

    if (onTap == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: text,
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: text,
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // 🔎 پیدا کردن مسیرِ بخش والد (اولین مسیری که parentRoute یکسانی دارد)
  // ------------------------------------------------------------

  String? _resolveParentRouteKey() {
    for (final entry in routeBreadcrumbMap.entries) {
      if (entry.value.parentRoute == breadcrumbModel.parentRoute) {
        return entry.key;
      }
    }
    return null;
  }
}
