// test/customer_footer_nav_smoke_test.dart
//
// فوتر مشتری فقط روی صفحاتِ لینک‌شده رسم می‌شود (خواست کاربر) — و از این
// رو هر سه صفحهٔ مرحلهٔ گردش‌کار (path-wizard / ai-chat / my-case) هم
// «لینک‌شده» شمار می‌شوند و تبِ سوم فعال می‌ماند؛ فوتر اصلی روی
// کیف پول/اشتراک/فاکتور رسم نمی‌شود (آنجا فوتر مالی جداست).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/customer_footer_nav/customer_footer_nav.dart';

/// صفحهٔ بی‌محتوا روی مسیر داده‌شده، با فوتر کاستومر در bottomNavigationBar.
Future<void> pumpFooterPage(WidgetTester tester, String path) async {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: path,
    routes: [
      for (final r in <String>[
        path,
        '/customer-dashboard/services-hub',
        '/customer-dashboard/smart-home',
        '/customer-dashboard/courses',
        '/customer-dashboard/profile',
      ])
        GoRoute(
          path: r,
          builder: (context, state) => Scaffold(
            // برچسبِ مسیر، بدنه را هم یکتا می‌کند تا find.text روی فوتر
            // با بدنه قاطع نشود.
            body: Center(child: Text('body:${state.uri.path}')),
            bottomNavigationBar: const CustomerFooterNav(),
          ),
        ),
    ],
  );

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DynamicThemeProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void expectFiveTabs() {
  for (final label in [
    'خانه',
    'خدمات ما',
    'همسان‌گزینی',
    'دوره‌ها',
    'پروفایل',
  ]) {
    expect(find.text(label), findsOneWidget, reason: 'تب $label');
  }
}

void main() {
  testWidgets('footer shows on the ai-chat stage page via workflow alias', (
    tester,
  ) async {
    // بدون SidebarMenuProvider تب سوم روی پیش‌فرض (همسان‌گزینی) است؛
    // با این حال کاربر داخل ai-chat است و فوتر دیده می‌شود و تبِ سوم
    // (همان alias) فعال می‌ماند — حبابِ فعال آیکن را دو بار رسم می‌کند.
    // عینِ قالب همهٔ آیکن‌ها توپُرند؛ بی‌فعال‌ها فقط کم‌رنگ‌ترند.
    await pumpFooterPage(tester, '/customer-dashboard/ai-chat');
    expect(tester.takeException(), isNull);
    expectFiveTabs();
    expect(find.byIcon(Icons.favorite_rounded), findsWidgets);
    expect(find.byIcon(Icons.favorite_outline), findsNothing);
    expect(find.byIcon(Icons.home_outlined), findsNothing);
  });

  testWidgets('footer shows on the my-case stage page via workflow alias', (
    tester,
  ) async {
    await pumpFooterPage(tester, '/customer-dashboard/my-case');
    expect(tester.takeException(), isNull);
    expectFiveTabs();
    // alias تبِ سوم را فعال می‌کند؛ بدون درخت همان پیش‌فرضِ فرم نشان داده
    // می‌شود (با درختِ تازه، آیکن همان مرحلهٔ فعلی می‌نشیند).
    expect(find.byIcon(Icons.favorite_rounded), findsWidgets);
    expect(find.byIcon(Icons.favorite_outline), findsNothing);
  });

  testWidgets('footer is hidden on pages that are not linked to it', (
    tester,
  ) async {
    await pumpFooterPage(tester, '/customer-dashboard/wallet');
    expect(tester.takeException(), isNull);
    // ویجت mount است اما خودش را خالی رسم می‌کند (SizedBox.shrink)
    expect(find.text('خانه'), findsNothing);
    expect(find.text('همسان‌گزینی'), findsNothing);
  });

  testWidgets('tapping a tab navigates to its linked page', (tester) async {
    await pumpFooterPage(tester, '/customer-dashboard/ai-chat');
    // عینِ قالب: بی‌فعال‌ها هم توپُرند — «خانه» بی‌فعال است پس
    // home_rounded یک‌بار رسم شده و یکتا و قابل لمس است
    await tester.tap(find.byIcon(Icons.home_rounded));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // روی صفحهٔ خانه، تب خانه فعال می‌شود (توپُر دو بار: ردیف + حباب)
    expect(find.byIcon(Icons.home_rounded), findsWidgets);
    expect(find.text('body:/customer-dashboard/smart-home'), findsOneWidget);
  });
}
