// lib/app/core/utils/app_back_guard.dart
//
// نگهبان دکمه‌ی بازگشتِ سیستمیِ موبایل (همان سه‌دکمه‌ی ثابت پایین صفحه —
// نه دکمه‌ی بازگشتِ هدر). خواسته‌ی کاربر: فشار بازگشت نباید از برنامه
// خارج کند؛ تا جایی که ممکن است باید لای صفحات عقب برود و فقط وقتی به
// انتهای تاریخچه رسیدیم، پیام «برای خروج دوباره بزنید» نشان داده شود و
// با فشارِ دومِ داخلِ بازه، برنامه بسته شود.
//
// چرا WidgetsBindingObserver و نه PopScope:
//   * PopScope فقط داخلِ ModalRoute اثر دارد (پیاده‌سازیِ فریمورک با
//     ModalRoute.of وصل می‌شود) و در MaterialApp.router هیچ روتِ مشترکی
//     بالایِ همه‌ی صفحه‌ها وجود ندارد؛ گذاشتنش در builder بی‌اثر است.
//   * زنجیره‌ی فریمورک برای popRoute: ناظرهای WidgetsBinding به ترتیبِ
//     ثبت. دیسپچرِ خودِ Router (RootBackButtonDispatcher) موقع اولین
//     فریم ثبت می‌شود و هر چیزِ قابل‌پاپی را همان‌جا مصرف می‌کند:
//     دیالوگ/شیت، روت‌های push، و نگهبان‌های PopScopeِ صفحه‌ها (مثل
//     فرمِ «ذخیره‌نشده» یا دروازه‌ی بازخورد جلسه). فقط وقتی delegate
//     نتواند pop کند، صف به ما می‌رسد — آنگاه خروجِ پیش‌فرض
//     (SystemNavigator.pop توسط بایندینگ) بلوکه می‌شود.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemNavigator;
import 'package:go_router/go_router.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/customer_back_history.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';

class AppBackButtonGuard with WidgetsBindingObserver {
  AppBackButtonGuard._();

  static final AppBackButtonGuard instance = AppBackButtonGuard._();

  /// پنجره‌ی «دو بار فشار» برای خروج.
  static const Duration exitWindow = Duration(milliseconds: 2500);

  static const String exitHint = 'برای خروج از برنامه، دوباره بازگشت را بزنید';

  GoRouter? _router;
  ScaffoldMessengerState? Function()? _messenger;
  bool _observerAdded = false;
  DateTime? _lastExitHintAt;

  /// یک‌بار در main() (کنارِ CustomerBackHistory.instance.attach) صدا زده
  /// می‌شود. messenger از GlobalKey سراسریِ MaterialApp گرفته می‌شود.
  void attach(
    GoRouter router, {
    ScaffoldMessengerState? Function()? messenger,
  }) {
    _router = router;
    _messenger = messenger;
    if (_observerAdded) return;
    _observerAdded = true;
    // post-frame: دیسپچرِ Router داخلِ اولین فریم ثبت می‌شود؛ ما عمداً
    // «بعد از او» ثبت می‌شویم تا اول pop عادیِ فریمورک شانس بیاورد و
    // نگهبان‌های سطح‌صفحه هیچ‌وقت دور زده نشوند.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WidgetsBinding.instance.addObserver(this);
    });
  }

  @visibleForTesting
  void detach() {
    if (_observerAdded) {
      WidgetsBinding.instance.removeObserver(this);
      _observerAdded = false;
    }
    _router = null;
    _messenger = null;
    _lastExitHintAt = null;
  }

  @override
  Future<bool> didPopRoute() async {
    final router = _router;
    // وب/دسکتاپ: بازگشت همان تاریخچه‌ی مرورگر است؛ دخالت نمی‌کنیم.
    if (router == null || !isNativeApp) return false;

    final current = _currentLocation(router);
    final prev = current == null
        ? null
        : CustomerBackHistory.instance.previous(current);

    // ۱) هنوز صفحه‌ی قبلی در تاریخچه هست (همان منطقِ دکمه‌ی بازگشتِ هدر،
    // چون جابه‌جایی با go استکِ روتر را پاک می‌کند و pop واقعی نیست):
    // عقب می‌رویم و خروج اتفاق نمی‌افتد.
    if (prev != null && prev != current) {
      _lastExitHintAt = null;
      router.go(prev);
      // اگر ریدایرکتِ امنیتی مقصد را به همان صفحه‌ی فعلی برگرداند (مثل
      // بازگشتِ به صفحه‌ی ورود بعد از لاگین)، آن ورودی را می‌چینیم تا
      // فشارِ بعدی در حلقه‌ی بی‌حرکت گیر نکند.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_currentLocation(router) == current) {
          CustomerBackHistory.instance.prune(prev);
        }
      });
      return true;
    }

    // ۲) انتهای تاریخچه: بارِ اول پیام، بارِ دوم (داخل بازه) خروج.
    final now = DateTime.now();
    if (_lastExitHintAt != null &&
        now.difference(_lastExitHintAt!) <= exitWindow) {
      _lastExitHintAt = null;
      SystemNavigator.pop();
      return true;
    }
    _lastExitHintAt = now;
    _showExitHint();
    return true;
  }

  String? _currentLocation(GoRouter router) => routerLeafLocation(router);

  void _showExitHint() {
    final messenger = _messenger?.call();
    if (messenger == null) return;
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: const Text(exitHint, textAlign: TextAlign.center),
          duration: const Duration(milliseconds: 2000),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(32, 0, 32, 28),
        ),
      );
  }
}
