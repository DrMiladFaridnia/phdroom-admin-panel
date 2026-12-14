// test/customer_header_back_test.dart
//
// خواسته‌ی کاربر: «دکمه بک داخل هدر یهو توی بعضی صفحات کار نمی‌کنه» — در حالت
// اپ نصبی. ریشه‌ی باگ: هدرِ مشتری در ShellRouteWrapper رسم می‌شود، یعنی
// **بالای** Navigatorِ تودرتوی شل؛ پس آن context نه صفحه‌های push‌شده‌ی داخل
// شل را می‌بیند و نه مسیرِ درستِ scope (بعد از push روی صفحه‌ی قبلی می‌ماند).
//
// پوشش:
//   ۱) صفحه‌ای که داخل ناوبریِ تودرتوی شل push شده با بازگشتِ هدر بسته می‌شود
//      (همان حالتِ بی‌عمل)
//   ۲) تاریخچه روی برگِ استک ثبت می‌شود، نه scopeِ کهنه‌ی شل
//   ۳) بازگشتِ مرورگری روی مسیرهای go داخل شل
//   ۴) نگهبانِ PopScope(canPop:false) دور زده نمی‌شود (فرمِ «ذخیره‌نشده»)
//   ۵) ریدایرکتِ برگشتی: ورودی چیده می‌شود تا فشارِ بعدی در حلقه گیر نکند
//   ۶) بی‌تاریخچه: فالبک به لندینگ مشتری

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/customer_back_history.dart';

void main() {
  const backKey = Key('header-back');
  late GoRouter router;
  late bool xBlocked;
  final guardAttempts = <String>[];

  setUp(() {
    CustomerBackHistory.instance.reset();
    xBlocked = false;
    guardAttempts.clear();
  });

  tearDown(() => CustomerBackHistory.instance.reset());

  /// روترِ تست با یک شل (ناوبریِ تودرتو) و هدری که — مثل
  /// ShellRouteWrapper — **بالای** آن ناوبری رسم می‌شود و بازگشت را با
  /// contextِ خودش صدا می‌زند.
  Future<void> pumpApp(WidgetTester tester, {required String initial}) async {
    router = GoRouter(
      initialLocation: initial,
      routes: <RouteBase>[
        GoRoute(
          path: '/dashboard',
          builder: (context, state) => const _Page(label: 'DESKTOP'),
        ),
        ShellRoute(
          navigatorKey: GlobalKey<NavigatorState>(),
          builder: (context, state, child) => _ShellWrapper(
            backKey: backKey,
            child: child,
          ),
          routes: <RouteBase>[
            GoRoute(
              path: '/customer-dashboard/smart-home',
              builder: (context, state) => const _Page(label: 'SMART-HOME'),
            ),
            GoRoute(
              path: '/customer-dashboard/x',
              redirect: (context, state) =>
                  xBlocked ? '/customer-dashboard/y' : null,
              builder: (context, state) => const _Page(label: 'X'),
            ),
            GoRoute(
              path: '/customer-dashboard/y',
              builder: (context, state) => const _Page(label: 'Y'),
            ),
            GoRoute(
              path: '/customer-dashboard/pushed',
              builder: (context, state) => const _Page(label: 'PUSHED'),
            ),
            GoRoute(
              path: '/customer-dashboard/guarded',
              builder: (context, state) => _GuardedPage(attempts: guardAttempts),
            ),
          ],
        ),
      ],
    );
    CustomerBackHistory.instance.attach(router);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
  }

  Future<void> tapHeaderBack(WidgetTester tester) async {
    await tester.tap(find.byKey(backKey));
    await tester.pumpAndSettle();
  }

  String leaf() {
    final cfg = router.routerDelegate.currentConfiguration;
    return cfg.last.matchedLocation;
  }

  testWidgets(
    'صفحه‌ی push‌شده داخل ناوبریِ تودرتوی شل با بازگشتِ هدر بسته می‌شود',
    (tester) async {
      await pumpApp(tester, initial: '/customer-dashboard/smart-home');
      router.push('/customer-dashboard/pushed');
      await tester.pumpAndSettle();
      expect(find.text('PUSHED'), findsOneWidget);

      await tapHeaderBack(tester);

      expect(find.text('PUSHED'), findsNothing);
      expect(find.text('SMART-HOME'), findsOneWidget);
      expect(leaf(), '/customer-dashboard/smart-home');
    },
  );

  testWidgets(
    'تاریخچه روی برگِ استک ثبت می‌شود، نه مسیرِ کهنه‌ی scopeِ شل',
    (tester) async {
      await pumpApp(tester, initial: '/customer-dashboard/smart-home');
      router.push('/customer-dashboard/pushed');
      await tester.pumpAndSettle();

      // باگِ قبل از fix: ثبت روی matchedLocationِ ShellRouteMatch می‌ماند
      // (یعنی smart-home) و صفحه‌ی push‌شده هرگز در تاریخچه نمی‌آمد.
      expect(
        CustomerBackHistory.instance.previous('/customer-dashboard/pushed'),
        '/customer-dashboard/smart-home',
      );
    },
  );

  testWidgets(
    'بازگشتِ مرورگری روی مسیرهای go داخل شل، یک صفحه عقب می‌رود',
    (tester) async {
      await pumpApp(tester, initial: '/customer-dashboard/smart-home');
      router.go('/customer-dashboard/x');
      await tester.pumpAndSettle();
      router.go('/customer-dashboard/y');
      await tester.pumpAndSettle();

      await tapHeaderBack(tester);
      expect(leaf(), '/customer-dashboard/x');

      await tapHeaderBack(tester);
      expect(leaf(), '/customer-dashboard/smart-home');
    },
  );

  testWidgets(
    'نگهبانِ PopScope(canPop:false) دور زده نمی‌شود؛ هدر از صفحه خارج نمی‌کند',
    (tester) async {
      await pumpApp(tester, initial: '/customer-dashboard/smart-home');
      router.push('/customer-dashboard/guarded');
      await tester.pumpAndSettle();
      expect(find.text('GUARDED'), findsOneWidget);

      await tapHeaderBack(tester);

      // خودِ صفحه صدا زده می‌شود (دیالوگِ ذخیره) و ما نباید با go خارج شویم.
      expect(guardAttempts, ['attempt']);
      expect(find.text('GUARDED'), findsOneWidget);
      expect(leaf(), '/customer-dashboard/guarded');
    },
  );

  testWidgets(
    'ریدایرکتِ برگشتی مقصد را روی همان صفحه می‌نشاند؛ ورودی چیده می‌شود و '
    'فشارِ بعدی حرکت می‌کند',
    (tester) async {
      await pumpApp(tester, initial: '/customer-dashboard/x'); // stack: [x]
      router.go('/customer-dashboard/y'); // stack: [x, y]
      await tester.pumpAndSettle();
      xBlocked = true; // حالا x به y ریدایرکت می‌شود

      await tapHeaderBack(tester); // target=x → ریدایرکت → روی y می‌نشیند
      expect(leaf(), '/customer-dashboard/y');
      expect(find.text('Y'), findsOneWidget);

      await tapHeaderBack(tester); // x چیده شده → فالبک لندینگِ مشتری
      expect(leaf(), '/customer-dashboard/smart-home');
      expect(find.text('SMART-HOME'), findsOneWidget);
    },
  );

  testWidgets(
    'بی‌تاریخچه (شروعِ سرد): بازگشتِ هدر به لندینگِ مشتری می‌رود',
    (tester) async {
      await pumpApp(tester, initial: '/customer-dashboard/y');

      await tapHeaderBack(tester);

      expect(leaf(), '/customer-dashboard/smart-home');
    },
  );
}

/// هدرِ شل — مثل ShellRouteWrapper: AppBar بالای `child` (یعنی بیرونِ
/// Navigatorِ تودرتو) و فلش بازگشت با customerHeaderBack(contextِ خود شل).
class _ShellWrapper extends StatelessWidget {
  const _ShellWrapper({required this.backKey, required this.child});

  final Key backKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: IconButton(
            key: backKey,
            icon: const Icon(Icons.arrow_back),
            onPressed: () => customerHeaderBack(context),
          ),
        ),
        body: child,
      ),
    );
  }
}

/// صفحه‌ی نگهبان‌دار (کاربرگِ «ذخیره‌نشده»): هر تلاشِ بازگشت ثبت می‌شود.
class _GuardedPage extends StatelessWidget {
  const _GuardedPage({required this.attempts});

  final List<String> attempts;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        attempts.add('attempt');
      },
      child: const _Page(label: 'GUARDED'),
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: Text(label)));
  }
}
