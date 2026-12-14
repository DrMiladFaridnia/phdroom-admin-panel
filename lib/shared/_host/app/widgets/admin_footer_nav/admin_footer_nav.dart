// lib/app/widgets/admin_footer_nav/admin_footer_nav.dart
//
// منوی پایین ادمین — خواست کاربر: همان فوترِ خمیدۀ مشتری در پنل ادمین هم
// باشد، اما فقط در اپ نصب‌شده (اندروید/iOS). دقیقاً چهار تب، به ترتیب
// خوانش فارسی (راست‌به‌چپ):
//  - «منو» (راست‌ترین): ناوبری نیست — همین‌جا ساید‌بار/دریور را باز می‌کند
//    (Callback از شل: scaffoldKey.currentState?.openDrawer())
//  - «داشبورد»: /dashboard
//  - «مدیریت متقاضی»: /matchmaking/cases (صفحه‌های زیرِ پرونده هم همین تب)
//  - «تقویم و جلسه»: /customer-dashboard/meetings-calendar (همین‌صفحهٔ
//    تقویم/جلساتِ داخل شل — تنها صفحهٔ Flutter این حوزه)
//
// هندسه و حرکت عینِ CustomerFooterNav است (همان پکیج curved_navigation_bar،
// lift 32 / کارت 64 / حباب 600ms easeOutCubic). تفاوت ساختمانی: این نوار
// روی bottomNavigationBarِ خودِ شل سوار می‌شود و شل بین ناوبری‌ها زنده
// می‌ماند، پس State پکیج نمی‌میرد و نی به‌جا «حبابِ از-کجا-آمده» لازم نیست —
// تغییر index را خودِ پکیج انیمیت می‌کند.
//
// - رنگ‌ها از تم داینامیک (ادمین در اپ هم تم داینامیک دارد)
// - نگاشت LTR/RTL مثل مشتری: پکیج به LTR میخکوب، تب منطقیِ فارسی برگردانده
//   می‌شود، پس «منو» سمت راست می‌ایستد
// - تب فعال: تطبیق مسیر (داشبورد دقیق؛ پرونده/تقویم پیش‌وندی)؛ هر صفحهٔ
//   دیگریِ ادمین روی تب «منو» می‌نشیند (ابزار ناوبری همان‌جاست)
// - در مرورگر و برای مشتری رسم نمی‌شود.

import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/curved_footer_nav/curved_footer_host.dart';

/// یک تب: برچسب و آیکن (عینِ قالب، یک آیکنِ توپُر) و مسیر ('' برای تب غیرناوبریِ «منو»).
typedef _Tab = ({String label, IconData icon, String route});

/// تب راست‌ترین (منطقی ۰) — مسیر ندارد؛ دریور را باز می‌کند.
const _Tab _menu = (
  label: 'منو',
  icon: Icons.menu_rounded,
  route: '',
);
const _Tab _dashboard = (
  label: 'داشبورد',
  icon: Icons.space_dashboard_rounded,
  route: '/dashboard',
);
const _Tab _cases = (
  label: 'مدیریت متقاضی',
  icon: Icons.badge_rounded,
  route: '/matchmaking/cases',
);
const _Tab _calendar = (
  label: 'تقویم و جلسه',
  icon: Icons.calendar_month_rounded,
  route: '/customer-dashboard/meetings-calendar',
);

/// مسیر تمیز بدون کوئری و اسلش انتهایی — مثلِ نسخهٔ مشتری.
String _cleanPath(String raw) {
  final q = raw.indexOf('?');
  var p = q == -1 ? raw : raw.substring(0, q);
  if (p.length > 1 && p.endsWith('/')) {
    p = p.substring(0, p.length - 1);
  }
  return p;
}

/// ریشه‌های لینک‌شدهٔ فوتر ادمین (بدون «منو» که مسیر ندارد).
/// پرونده و تقویم پیش‌وندی‌اند تا جزئیات/گزارش/زیرصفحه‌ها هم فوتر داشته باشند.
/// پیشنهاد گزینه و تشخیص سخت‌گیری از کیس‌دیتیل هم همین خوشه‌اند.
bool adminFooterShowsOnPath(String path) {
  final p = _cleanPath(path);
  if (p == _dashboard.route) return true;
  if (p == _cases.route || p.startsWith('${_cases.route}/')) return true;
  if (p == _calendar.route || p.startsWith('${_calendar.route}/')) {
    return true;
  }
  if (p == '/matchmaking/smart-search') return true;
  if (p == '/customer-dashboard/strictness-result' ||
      p == '/customer-dashboard/strictness-result-mobile') {
    return true;
  }
  return false;
}

/// برای `BuildContext` — گارد عرض + ادمین + مسیر.
bool adminFooterShowsOn(BuildContext context) {
  if (!appChromeModeOf(context)) return false;
  try {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if ((auth.userType == 'customer')) return false;
    return adminFooterShowsOnPath(GoRouterState.of(context).matchedLocation);
  } on Object {
    return false;
  }
}

/// تب فعال از روی مسیر: داشبورد دقیق؛ پرونده/تقویم و صفحات وابسته پیش‌وندی.
int _activeIndex(String path) {
  final p = _cleanPath(path);
  if (p == _dashboard.route) return 1;
  if (p == _cases.route ||
      p.startsWith('${_cases.route}/') ||
      p == '/matchmaking/smart-search' ||
      p == '/customer-dashboard/strictness-result' ||
      p == '/customer-dashboard/strictness-result-mobile') {
    return 2;
  }
  if (p == _calendar.route || p.startsWith('${_calendar.route}/')) return 3;
  return 0;
}

/// ابعاد و حرکت — عینِ `_Bar` در CustomerFooterNav.
abstract final class _Bar {
  static const double lift = 32;
  static const double cardHeight = 64;
  static const double margin = 16; // curvedBarMargin — حاشیهٔ شناور چپ/راست
  static const double radius = 24; // curvedBarRadius — گردیِ کارتِ شناور
  static const double gap = 0; // کارت روی باند کف می‌نشیند
  static const double iconSize = 24;
  static const double labelSize = 11; // چهار تب ⇒ برچسب‌های بلندتر، ریزتر

  static const double slot = lift + cardHeight + gap;

  static const Duration anim = Duration(milliseconds: 600);
  static const Curve curve = Curves.easeOutCubic;
}

class AdminFooterNav extends StatelessWidget {
  const AdminFooterNav({super.key, this.onMenuTap});

  /// ارتفاع رزرو بدنه برای فوتر شناور (lift + card + gap + تنفس)، بدون safe-area.
  /// تنفس اضافه تا آخرین محتوا زیر کارت سفید نرود (استایل فوتر دست‌نخورده).
  static const double bodyClearance = _Bar.slot + 28;

  /// تب «منو» — همان کاری که همبرگرِ تاپ‌بار می‌کرد: باز کردن دریور
  /// (یا جمع/باز کردن سایدبار در عرض‌های بالا).
  final VoidCallback? onMenuTap;

  @override
  Widget build(BuildContext context) {
    // فقط چیدمان موبایل (اپ نصب‌شده یا مرورگرِ باریک) و فقط ادمین (در شل هم
    // همین شرط برقرار است، ولی ویجت خودش گارد می‌کند تا بی‌خطر همه‌جا
    // قابل استفاده بماند).
    if (!appChromeModeOf(context)) return const SizedBox.shrink();
    final authProvider = Provider.of<AuthProvider>(context);
    if ((authProvider.userType == 'customer')) return const SizedBox.shrink();

    // خارج از go_router — منو رسم نمی‌شود (مثل نسخهٔ مشتری).
    final String path;
    try {
      path = GoRouterState.of(context).matchedLocation;
    } on GoError {
      return const SizedBox.shrink();
    }
    // فقط ریشه‌های لینک‌شدهٔ فوتر — نه همهٔ صفحات ادمین.
    if (!adminFooterShowsOnPath(path)) return const SizedBox.shrink();

    const tabs = <_Tab>[_menu, _dashboard, _cases, _calendar];
    final length = tabs.length;
    final currentIndex = _activeIndex(path);

    // viewPadding نه padding — شل ممکن است padding پایین را برای اسکرول
    // بزرگ کرده باشد؛ ارتفاع خودِ فوتر نباید از آن متورم شود.
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final colors = context.palette;
    // روی نوار همیشه تیره؛ فقط داخل حباب آبی سفید می‌شود (_BubbleAwareIcon).
    // اگر آیکن فعال را از روی route سفید کنیم، وسط انیمیشن روی کارت سفید
    // غیب/سایه می‌شود (باگ گزارش‌شده برای منو و داشبورد).
    final Color idleIcon = colors.onSurface.withValues(alpha: 0.78);
    final Color bubbleIcon = colors.onPrimary;
    final Color idleLabel = colors.onSurface.withValues(alpha: 0.72);
    final Color activeLabel = colors.primary500;

    // پکیج LTR است؛ تب منطقیِ فارسی برگردانده می‌شود تا «منو» راست بایستد.
    int logicalOf(int display) => length - 1 - display;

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
              top: 0,
              bottom: 0,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(_Bar.radius),
                ),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: CurvedNavigationBar(
                    index: length - 1 - currentIndex,
                    height: _Bar.cardHeight,
                    color: colors.surfaceContainerLowest,
                    backgroundColor: Colors.transparent,
                    buttonBackgroundColor: colors.primary500,
                    animationDuration: _Bar.anim,
                    animationCurve: _Bar.curve,
                    onTap: (display) {
                      final t = tabs[logicalOf(display)];
                      if (t.route.isEmpty) {
                        onMenuTap?.call();
                      } else {
                        context.go(t.route);
                      }
                    },
                    items: <Widget>[
                      for (var display = 0; display < length; display++)
                        HatefFooterBubbleIcon(
                          icon: tabs[logicalOf(display)].icon,
                          label: tabs[logicalOf(display)].label,
                          size: _Bar.iconSize,
                          idleColor: idleIcon,
                          bubbleColor: bubbleIcon,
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
              child: IgnorePointer(
                child: Row(
                  children: <Widget>[
                    for (var display = 0; display < length; display++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.center,
                            child: Text(
                              tabs[logicalOf(display)].label,
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: _Bar.labelSize,
                                height: 1.3,
                                letterSpacing: 0.1,
                                fontWeight: logicalOf(display) == currentIndex
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: logicalOf(display) == currentIndex
                                    ? activeLabel
                                    : idleLabel,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
