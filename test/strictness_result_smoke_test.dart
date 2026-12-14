import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/matchmaking/pages/strictness_result/strictness_result_view.dart';

void main() {
  Future<void> pumpAt(WidgetTester tester, double width, double height) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ChangeNotifierProvider<DynamicThemeProvider>(create: (_) => DynamicThemeProvider(), child: 
      const MaterialApp(home: StrictnessResultView()),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('renders at desktop width', (tester) async {
    await pumpAt(tester, 1536, 1024);
    expect(tester.takeException(), isNull);
    expect(find.text('شاخص سختگیری کلی'), findsOneWidget);
    expect(find.text('سخت‌گیری به تفکیک هفت معیار'), findsOneWidget);
    expect(find.text('حذف گزینه‌ها با اولویت‌های متقاضی'), findsOneWidget);
    expect(find.text('حذف متقاضی با خط‌قرمزهای گزینه‌ها'), findsOneWidget);
  });

  testWidgets('renders at tablet width without overflow', (tester) async {
    await pumpAt(tester, 900, 1024);
    expect(tester.takeException(), isNull);
    expect(find.text('شاخص سختگیری کلی'), findsOneWidget);
  });

  testWidgets('renders at phone width without overflow', (tester) async {
    await pumpAt(tester, 393, 852);
    expect(tester.takeException(), isNull);
    expect(find.text('شاخص سختگیری کلی'), findsOneWidget);
    expect(find.text('دین و اعتقادات'), findsOneWidget);
  });

  testWidgets('user list expansion toggles', (tester) async {
    await pumpAt(tester, 1536, 1024);
    // باز کردن لیست کاربران ردیف اول جدول سبز
    final bar = find.text('گزینه‌های حذف‌شده با این معیار (۲۰ نفر)').first;
    await tester.ensureVisible(bar);
    await tester.pumpAndSettle();
    await tester.tap(bar);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // بستن دوباره
    await tester.ensureVisible(bar);
    await tester.pumpAndSettle();
    await tester.tap(bar);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
