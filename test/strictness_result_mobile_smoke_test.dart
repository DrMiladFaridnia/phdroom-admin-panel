import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/matchmaking/pages/strictness_result/strictness_result_mobile_view.dart';

void main() {
  Future<void> pumpAt(WidgetTester tester, double width, double height) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ChangeNotifierProvider<DynamicThemeProvider>(create: (_) => DynamicThemeProvider(), child: 
      const MaterialApp(home: StrictnessResultMobileView()),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('renders at phone width without overflow', (tester) async {
    await pumpAt(tester, 393, 852);
    expect(tester.takeException(), isNull);
    expect(find.text('شاخص سختگیری کلی'), findsOneWidget);
    expect(find.text('سخت‌گیری به تفکیک هفت معیار'), findsOneWidget);
    // تب‌های بالای جدول (نه زیر هم)
    expect(find.text('حذف با اولویت‌های متقاضی'), findsOneWidget);
    expect(find.text('حذف با خط‌قرمز گزینه‌ها'), findsOneWidget);
    // تب سبز پیش‌فرض
    expect(find.text('حذف گزینه‌ها با اولویت‌های متقاضی'), findsOneWidget);
    expect(find.text('اعتقادات دینی'), findsOneWidget);
    // جدول قرمز نباید هم‌زمان دیده شود
    expect(find.text('حذف متقاضی با خط‌قرمزهای گزینه‌ها'), findsNothing);
  });

  testWidgets('switching tabs shows the other table', (tester) async {
    await pumpAt(tester, 393, 852);
    expect(find.text('اعتقادات دینی'), findsOneWidget);
    await tester.tap(find.text('حذف با خط‌قرمز گزینه‌ها'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('دین و اعتقادات'), findsOneWidget);
    expect(find.text('با باورهای من همخوانی ندارد'), findsOneWidget);
    expect(find.text('حذف متقاضی با خط‌قرمزهای گزینه‌ها'), findsOneWidget);
    expect(find.text('حذف گزینه‌ها با اولویت‌های متقاضی'), findsNothing);
    await tester.tap(find.text('حذف با اولویت‌های متقاضی'));
    await tester.pumpAndSettle();
    expect(find.text('اعتقادات دینی'), findsOneWidget);
  });

  testWidgets('renders at small phone width without overflow',
      (tester) async {
    await pumpAt(tester, 360, 740);
    expect(tester.takeException(), isNull);
    expect(find.text('گزینه‌های تأیید نهایی'), findsOneWidget);
  });

  testWidgets('renders at desktop width', (tester) async {
    await pumpAt(tester, 1536, 1024);
    expect(tester.takeException(), isNull);
    expect(find.text('حذف با خط‌قرمز گزینه‌ها'), findsOneWidget);
  });

  testWidgets('user list expansion toggles', (tester) async {
    await pumpAt(tester, 393, 852);
    const barText = 'گزینه‌های حذف‌شده با این معیار (۲۰ نفر)';
    final bar = find.text(barText).first;
    await tester.ensureVisible(bar);
    await tester.pumpAndSettle();
    await tester.tap(bar);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(bar);
    await tester.pumpAndSettle();
    await tester.tap(bar);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });
}
