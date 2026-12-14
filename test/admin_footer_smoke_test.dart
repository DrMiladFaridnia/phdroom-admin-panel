// سموک تست فوتر ادمین (AdminFooterNav) — فقط اپ نصب‌شده، چهار تب:
// منو (دریور را باز می‌کند، ناوبری نیست)، داشبورد، مدیریت متقاضی،
// تقویم و جلسه. فعال‌سازی تب با تطبیق مسیر (پرونده‌های جزئیات زیرِ همان
// تب) و صفحه‌های دیگر روی «منو» می‌نشینند.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/admin_footer_nav/admin_footer_nav.dart';

Future<void> pumpAdminPage(
  WidgetTester tester,
  String path, {
  VoidCallback? onMenuTap,
}) async {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  Widget page(BuildContext _) => Scaffold(
    body: const SizedBox.expand(),
    bottomNavigationBar: AdminFooterNav(onMenuTap: onMenuTap),
  );

  final router = GoRouter(
    initialLocation: path,
    routes: [
      GoRoute(path: '/dashboard', builder: (c, s) => page(c)),
      GoRoute(path: '/matchmaking/cases', builder: (c, s) => page(c)),
      GoRoute(path: '/matchmaking/cases/:id', builder: (c, s) => page(c)),
      GoRoute(
        path: '/customer-dashboard/meetings-calendar',
        builder: (c, s) => page(c),
      ),
      GoRoute(path: '/other-page', builder: (c, s) => page(c)),
    ],
  );

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DynamicThemeProvider()),
        // کاربر تستی بدون لاگین = غیرکاستومر ⇒ فوتر ادمین رسم می‌شود.
        ChangeNotifierProvider(create: (_) => AuthProvider()),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('four tabs render on dashboard', (tester) async {
    await pumpAdminPage(tester, '/dashboard');
    expect(tester.takeException(), isNull);
    expect(find.text('منو'), findsOneWidget);
    expect(find.text('داشبورد'), findsOneWidget);
    expect(find.text('مدیریت متقاضی'), findsOneWidget);
    expect(find.text('تقویم و جلسه'), findsOneWidget);
    // عینِ قالب همهٔ آیکن‌ها توپُرند؛ تب فعال داشبورد است ⇒ آیکنِ آن
    // دو بار رسم می‌شود (ردیف + حباب) و بی‌فعال‌ها یک‌بار کم‌رنگ.
    expect(find.byIcon(Icons.space_dashboard_rounded), findsWidgets);
    expect(find.byIcon(Icons.space_dashboard_outlined), findsNothing);
    expect(find.byIcon(Icons.menu_rounded), findsOneWidget);
  });

  testWidgets('منو tab opens the drawer instead of navigating', (tester) async {
    var opened = 0;
    await pumpAdminPage(tester, '/dashboard', onMenuTap: () => opened++);
    // آیکن «منو» (بی‌فعال، یک‌بار رسم‌شده و یکتا) را می‌زنیم — overlay
    // برچسب خودِ نوار را می‌پوشاند، پس روی آیکن ضربه می‌نشیند.
    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pump(const Duration(milliseconds: 100));
    expect(opened, 1);
    // و مسیر عوض نشده: هنوز همان تب داشبورد توپُر است (ناوبری انجام نشده).
    expect(find.byIcon(Icons.space_dashboard_rounded), findsWidgets);
  });

  testWidgets('case detail hides footer (only list root shows it)', (
    tester,
  ) async {
    await pumpAdminPage(tester, '/matchmaking/cases/7');
    expect(tester.takeException(), isNull);
    expect(find.text('منو'), findsNothing);
    expect(find.text('مدیریت متقاضی'), findsNothing);
  });

  testWidgets('unlinked page hides footer entirely', (tester) async {
    await pumpAdminPage(tester, '/other-page');
    expect(tester.takeException(), isNull);
    expect(find.text('منو'), findsNothing);
    expect(find.text('داشبورد'), findsNothing);
  });
}
