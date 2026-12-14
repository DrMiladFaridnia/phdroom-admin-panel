import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/matchmaking/pages/compatibility_report/compatibility_report_view.dart';

void main() {
  Future<void> pumpAt(WidgetTester tester, double width, double height) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ChangeNotifierProvider<DynamicThemeProvider>(create: (_) => DynamicThemeProvider(), child: 
      const MaterialApp(home: CompatibilityReportView()),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('renders at desktop width', (tester) async {
    await pumpAt(tester, 1536, 1024);
    expect(tester.takeException(), isNull);
    expect(find.text('درصدهای اصلی سازگاری'), findsOneWidget);
    expect(find.text('درصدهای تکمیلی'), findsOneWidget);
    expect(find.text('موارد قابل توجه'), findsOneWidget);
  });

  testWidgets('renders at narrow phone width without overflow',
      (tester) async {
    await pumpAt(tester, 393, 852);
    expect(tester.takeException(), isNull);
    expect(find.text('درصدهای اصلی سازگاری'), findsOneWidget);
    expect(find.text('نقاط قوت این رابطه'), findsOneWidget);
  });
}
