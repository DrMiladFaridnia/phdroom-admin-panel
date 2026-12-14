// lib/app/core/utils/... نگهبان دکمه‌ی بازگشتِ سیستمی — تست‌های دایمی
//
// خواسته‌ی کاربر: فشارِ دکمه‌ی بازگشتِ موبایل (سه‌دکمه‌ی پایین) نباید از
// برنامه خارج کند؛ تا پایانِ تاریخچه باید لای صفحات عقب برود، آن‌جا پیام
// «برای خروج دوباره بازگشت را بزنید» بیاید و فقط فشارِ دوم خارج کند.
//
// پوشش:
//   ۱) pop واقعیِ فریمورک (دیالوگ باز) اول دیالوگ را می‌بندد، نه تاریخچه
//   ۲) عقب‌رفتنِ مرورگری روی تاریخچه‌ی go بدون خروج
//   ۳) انتهای تاریخچه: بارِ اول پیام، بارِ دوم داخلِ بازه خروج
//   ۴) ریدایرکتِ برگشتی (ورودِ ازپیش‌لاگین‌شده): چیدنِ تاریخچه و گیر
//      نکردن در حلقه — پیام خروج در نهایت نمایش داده می‌شود

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_admin_app/app/core/utils/app_back_guard.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/customer_back_history.dart';

void main() {
  final messengerKey = GlobalKey<ScaffoldMessengerState>();
  late GoRouter router;
  late int exits;
  late bool authed;

  setUp(() {
    exits = 0;
    authed = false;
    AppBackButtonGuard.instance.detach();
    CustomerBackHistory.instance.reset();
  });

  tearDown(() {
    AppBackButtonGuard.instance.detach();
    CustomerBackHistory.instance.reset();
  });

  /// روترِ تست با یک ریدایرکتِ امنیتی روی /login (برگشتِ لاگین‌شده به /home)
  Future<void> pumpApp(WidgetTester tester, {String initial = '/a'}) async {
    router = GoRouter(
      initialLocation: initial,
      routes: [
        GoRoute(
          path: '/login',
          redirect: (context, state) => authed ? '/home' : null,
          builder: (context, state) => const _Page(label: 'LOGIN'),
        ),
        GoRoute(
          path: '/home',
          builder: (context, state) => const _Page(label: 'HOME'),
        ),
        GoRoute(
          path: '/a',
          builder: (context, state) => const _Page(label: 'A'),
        ),
        GoRoute(
          path: '/b',
          builder: (context, state) => const _Page(label: 'B'),
        ),
        GoRoute(
          path: '/c',
          builder: (context, state) => const _Page(label: 'C'),
        ),
      ],
    );
    CustomerBackHistory.instance.attach(router);
    AppBackButtonGuard.instance.attach(
      router,
      messenger: () => messengerKey.currentState,
    );
    // SystemNavigator.pop در تست واقعی صدا زده نمی‌شود؛ شمارش می‌کنیم.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') exits++;
        return null;
      },
    );
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        scaffoldMessengerKey: messengerKey,
      ),
    );
    // ثبتِ ناظرِ نگهبان در post-frame انجام می‌شود (عمداً بعد از دیسپچرِ
    // Router) — یک فریم اضافه لازم است.
    await tester.pumpAndSettle();
  }

  Future<void> pressBack(WidgetTester tester) async {
    // همان نقطه‌ای که popRoute اندروید وارد می‌شود: زنجیره‌ی ناظرهای
    // WidgetsBinding (دیسپچرِ روتر، بعد نگهبانِ ما) — API رسمی تست.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  String currentLocation() {
    final matches = router.routerDelegate.currentConfiguration.matches;
    return matches.last.matchedLocation;
  }

  testWidgets('دیالوگِ باز با بازگشت بسته می‌شود؛ تاریخچه دست‌نخورده', (
    tester,
  ) async {
    await pumpApp(tester);
    showDialog(
      context: tester.element(find.text('A')),
      builder: (_) => const AlertDialog(title: Text('D')),
    );
    await tester.pumpAndSettle();
    expect(find.text('D'), findsOneWidget);

    await pressBack(tester);

    expect(find.text('D'), findsNothing); // دیسپچر مصرف کرد، نگهبان اجرا نشد
    expect(currentLocation(), '/a');
    expect(find.text(AppBackButtonGuard.exitHint), findsNothing);
    expect(exits, 0);
  });

  testWidgets('بازگشت روی تاریخچه‌ی go لای صفحات عقب می‌رود، بدون خروج', (
    tester,
  ) async {
    await pumpApp(tester);
    router.go('/b');
    await tester.pumpAndSettle();
    router.go('/c');
    await tester.pumpAndSettle();
    expect(find.text('C'), findsOneWidget);

    await pressBack(tester);
    expect(find.text('B'), findsOneWidget);
    expect(exits, 0);

    await pressBack(tester);
    expect(find.text('A'), findsOneWidget);
    expect(exits, 0);
  });

  testWidgets('انتهای تاریخچه: بارِ اول پیام، فشارِ دوم خروج', (tester) async {
    await pumpApp(tester); // /a تنها ورودیِ تاریخچه است

    await pressBack(tester);
    expect(find.text(AppBackButtonGuard.exitHint), findsOneWidget);
    expect(exits, 0);

    await pressBack(tester); // داخلِ بازه‌ی ۲.۵ ثانیه
    expect(exits, 1);
  });

  testWidgets(
    'برگشت به ورودِ لاگین‌شده ریدایرکت می‌خورد؛ تاریخچه می‌چیند و به پیام خروج می‌رسد',
    (tester) async {
      await pumpApp(tester, initial: '/login'); // نالاگین: /login واقعی
      router.go('/home');
      await tester.pumpAndSettle(); // تاریخچه: [login, home]
      authed = true; // حالا /login به /home ریدایرکت می‌شود

      await pressBack(tester); // prev=login → go → برمی‌گردد home و چیده می‌شود
      expect(currentLocation(), '/home');
      expect(exits, 0);
      expect(find.text(AppBackButtonGuard.exitHint), findsNothing);

      await pressBack(tester); // تاریخچه خالی شد → پیام
      expect(find.text(AppBackButtonGuard.exitHint), findsOneWidget);
      expect(exits, 0);
    },
  );
}

class _Page extends StatelessWidget {
  const _Page({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: Text(label)));
  }
}
