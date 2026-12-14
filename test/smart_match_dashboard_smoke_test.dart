import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:smart_admin_app/shared/smart_match_dashboard/pages/smart_match_dashboard_view.dart';

void main() {
  Future<void> pumpAt(WidgetTester tester, double width, double height) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ChangeNotifierProvider<DynamicThemeProvider>(create: (_) => DynamicThemeProvider(), child: 
      MaterialApp.router(
        routerConfig: GoRouter(
          initialLocation: '/customer-dashboard/smart-match',
          routes: [
            GoRoute(
              path: '/customer-dashboard/smart-match',
              builder: (context, state) => const SmartMatchDashboardView(),
            ),
          ],
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('renders priorities tab by default at desktop width',
      (tester) async {
    await pumpAt(tester, 1536, 1024);
    expect(tester.takeException(), isNull);
    // تب اولویت‌های پسر پیش‌فرض است
    expect(find.text('اولویت\u200Cهای پسر و پاسخ دختر'), findsOneWidget);
    expect(find.textContaining('تحصیلات'), findsWidgets);
    expect(find.textContaining('سبک زندگی'), findsWidgets);
    expect(find.textContaining('شغل'), findsWidgets);
  });

  testWidgets('switches to profiles tab on desktop', (tester) async {
    await pumpAt(tester, 1536, 1024);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('مقایسه مشخصات فردی'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('عنوان'), findsWidgets);
    expect(find.text('۲۹ ساله'), findsWidgets);
    expect(find.text('۳۲ ساله'), findsWidgets);
  });

  testWidgets('switches to AI tab on desktop', (tester) async {
    await pumpAt(tester, 1536, 1024);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('پیشنهاد AI و تحلیل تطابق'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('گزارش تحلیلی هوش مصنوعی'), findsOneWidget);
    expect(find.text('نتیجه\u200Cگیری نهایی'), findsOneWidget);
  });

  // تب «جزئیات و ثبت جلسه» حذف شده است
  testWidgets('session tab no longer exists on desktop', (tester) async {
    await pumpAt(tester, 1536, 1024);
    expect(tester.takeException(), isNull);
    expect(find.text('جزئیات و ثبت جلسه'), findsNothing);
  });

  testWidgets('renders priorities at phone width without overflow',
      (tester) async {
    await pumpAt(tester, 393, 852);
    expect(tester.takeException(), isNull);
    expect(find.text('تحصیلات'), findsOneWidget);
  });

  testWidgets('renders profiles tab at phone width without overflow',
      (tester) async {
    await pumpAt(tester, 393, 852);
    expect(tester.takeException(), isNull);
    // اسکرول نوار تب موبایل به سمت تب مقایسه مشخصات فردی
    final tabsScrollable = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('مقایسه مشخصات فردی'),
      80,
      scrollable: tabsScrollable,
    );
    await tester.ensureVisible(find.text('مقایسه مشخصات فردی'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مقایسه مشخصات فردی'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('اطلاعات پایه'), findsWidgets);
    expect(find.text('۲۹ ساله'), findsWidgets);
  });

  testWidgets('renders at narrow phone width without overflow', (tester) async {
    await pumpAt(tester, 360, 740);
    expect(tester.takeException(), isNull);
  });
}
