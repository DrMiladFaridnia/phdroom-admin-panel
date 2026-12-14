// lib/app/widgets/customer_footer_nav/customer_courses_footer_nav.dart
//
// فوتر دوره‌های مشتری — همان استایل `CustomerFinanceFooterNav` (curved bar).
// فقط روی خوشهٔ دوره: کاتالوگ، دوره‌های من، و جزئیات/یادگیری.
// تب‌ها از راست (خوانش فارسی): خانه، دوره‌ها، کتابخانهٔ من
// (انیمیشن عمودی دوره من ↔ آزمون من) — بدون سبد خرید.

import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/curved_footer_nav/curved_footer_host.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/customer_footer_nav/hatef_my_library_swap.dart';

typedef _Tab = ({String label, IconData icon, String route});

const _Tab _home = (
  label: 'خانه',
  icon: Icons.home_rounded,
  route: '/customer-dashboard/smart-home',
);
const _Tab _courses = (
  label: 'دوره‌ها',
  icon: Icons.school_rounded,
  route: '/customer-dashboard/courses',
);
const _Tab _myCourses = (
  label: 'دوره‌های من',
  icon: Icons.menu_book_rounded,
  route: '/customer-dashboard/my-courses-exams',
);

/// ترتیب خوانش فارسی (راست → چپ): خانه، دوره‌ها، دوره‌های من.
const List<_Tab> _tabs = [_home, _courses, _myCourses];

/// جزئیات و یادگیری تب جدا ندارند؛ روی تب «دوره‌ها» می‌نشینند.
const Set<String> _detailRoutes = {
  '/customer-dashboard/course-details',
  '/customer-dashboard/course-learn',
  '/customer-dashboard/course-details-mobile',
  '/customer-dashboard/course-details-mobile-new',
  '/customer-dashboard/course-details-desktop-new',
};

/// مسیرهایی که این فوتر رویشان رسم می‌شود (خانه فقط مقصد ناوبری است).
final Set<String> _coursesRoutes = {
  _courses.route,
  _myCourses.route,
  ..._detailRoutes,
};

String _cleanPath(String raw) {
  final q = raw.indexOf('?');
  var p = q == -1 ? raw : raw.substring(0, q);
  if (p.length > 1 && p.endsWith('/')) {
    p = p.substring(0, p.length - 1);
  }
  return p;
}

/// آیا فوتر دوره‌ها روی این مسیر رسم می‌شود؟
bool customerCoursesFooterShowsOn(BuildContext context) {
  if (!appChromeModeOf(context)) return false;
  try {
    return _coursesRoutes.contains(
      _cleanPath(GoRouterState.of(context).matchedLocation),
    );
  } on Object {
    return false;
  }
}

abstract final class _Bar {
  static const double lift = 32;
  static const double cardHeight = 64;
  static const double margin = 16;
  static const double radius = 24;
  static const double gap = 0;
  static const double iconSize = 24;
  static const double labelSize = 11;
  static const double slot = lift + cardHeight + gap;
  static const Duration anim = Duration(milliseconds: 600);
  static const Curve curve = Curves.easeOutCubic;
}

class CustomerCoursesFooterNav extends StatefulWidget {
  const CustomerCoursesFooterNav({super.key});

  /// ارتفاع رزرو بدنه (بدون safe-area) — عین فوتر اصلی.
  static const double bodyClearance = _Bar.slot + 28;

  static int? lastDisplay;

  @override
  State<CustomerCoursesFooterNav> createState() =>
      _CustomerCoursesFooterNavState();
}

class _CustomerCoursesFooterNavState extends State<CustomerCoursesFooterNav> {
  int? _startDisplay;
  bool _swapped = false;

  @override
  Widget build(BuildContext context) {
    if (!appChromeModeOf(context)) return const SizedBox.shrink();
    if (!customerCoursesFooterShowsOn(context)) {
      return const SizedBox.shrink();
    }

    final String path;
    try {
      path = GoRouterState.of(context).matchedLocation;
    } on GoError {
      return const SizedBox.shrink();
    }

    final clean = _cleanPath(path);
    var currentIndex = _tabs.indexWhere((t) => t.route == clean);
    if (currentIndex == -1 && _detailRoutes.contains(clean)) {
      currentIndex = _tabs.indexWhere((t) => t.route == _courses.route);
    }
    if (currentIndex == -1) return const SizedBox.shrink();

    const length = 3;
    final displayCurrent = length - 1 - currentIndex;
    if (_startDisplay == null) {
      _startDisplay = CustomerCoursesFooterNav.lastDisplay ?? displayCurrent;
      CustomerCoursesFooterNav.lastDisplay = displayCurrent;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _swapped = true);
      });
    }
    final bubbleDisplay = _swapped ? displayCurrent : _startDisplay!;

    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final colors = context.palette;
    final inactive = colors.onSurfaceVariant;
    int logicalOf(int display) => length - 1 - display;

    final idleIcon = colors.onSurface.withValues(alpha: 0.78);
    return CurvedFooterShell(
      lift: _Bar.lift,
      cardHeight: _Bar.cardHeight,
      gap: _Bar.gap,
      margin: _Bar.margin,
      bottomSafe: bottomSafe,
      bottomFill: colors.surfaceContainerLowest,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: _Bar.cardHeight,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.all(
                    Radius.circular(_Bar.radius),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: colors.cardShadowColor.withValues(alpha: 0.08),
                      blurRadius: 14,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              top: 0,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(_Bar.radius),
                ),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: CurvedNavigationBar(
                    index: bubbleDisplay,
                    height: _Bar.cardHeight,
                    color: colors.surfaceContainerLowest,
                    backgroundColor: Colors.transparent,
                    buttonBackgroundColor: colors.primary500,
                    animationDuration: _Bar.anim,
                    animationCurve: _Bar.curve,
                    onTap: (display) =>
                        context.go(_tabs[logicalOf(display)].route),
                    items: <Widget>[
                      for (var display = 0; display < length; display++)
                        logicalOf(display) == 2
                            ? HatefMyLibrarySwap.icon(
                                size: _Bar.iconSize,
                                idleColor: idleIcon,
                                bubbleColor: colors.onPrimary,
                              )
                            : HatefFooterBubbleIcon(
                                icon: _tabs[logicalOf(display)].icon,
                                label: _tabs[logicalOf(display)].label,
                                size: _Bar.iconSize,
                                idleColor: idleIcon,
                                bubbleColor: colors.onPrimary,
                              ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 4,
              child: Row(
                children: <Widget>[
                  for (var display = 0; display < length; display++)
                    Expanded(
                      child: logicalOf(display) == 2
                          ? HatefMyLibrarySwap.label(
                              fontSize: _Bar.labelSize,
                              activeColor: colors.primary500,
                              inactiveColor: inactive,
                              isActive: currentIndex == 2,
                            )
                          : Text(
                              _tabs[logicalOf(display)].label,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: _Bar.labelSize,
                                height: 1.3,
                                letterSpacing: 0.1,
                                fontWeight: logicalOf(display) == currentIndex
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: logicalOf(display) == currentIndex
                                    ? colors.primary500
                                    : inactive,
                              ),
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
