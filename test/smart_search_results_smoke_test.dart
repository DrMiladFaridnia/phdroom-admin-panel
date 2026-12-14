// lib/test/smart_search_results_smoke_test.dart
//
// آزمون دود صفحه «نتایج جستجوی هوشمند» (دسکتاپ — Main Content)
//  - موبایل (393 و 360): بدون overflow رندر شود.
//  - دسکتاپ (1536): وجود تمام بخش‌های اصلی بررسی می‌شود.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/matchmaking/pages/views/smart_search_desktop_view.dart';

void main() {
  Future<void> pumpAt(WidgetTester tester, double width, double height) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ChangeNotifierProvider<DynamicThemeProvider>(create: (_) => DynamicThemeProvider(), child: 
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'Vazirmatn'),
        home: const SmartSearchDesktopView(),
      ),
    ));
    await tester.pump();
  }

  testWidgets('renders desktop at 1536x1024 without overflow',
      (tester) async {
    await pumpAt(tester, 1536, 1024);
    expect(tester.takeException(), isNull);
    expect(find.text('آرمان محمدی'), findsOneWidget);
    expect(find.text('نتایج جستجوی هوشمند'), findsOneWidget);
    expect(find.text('سارا رضایی'), findsOneWidget);
    expect(find.text('الهام حسینی'), findsOneWidget);
  });

  testWidgets('renders at phone width 393x852 without overflow',
      (tester) async {
    await pumpAt(tester, 393, 852);
    expect(tester.takeException(), isNull);
    expect(find.text('آرمان محمدی'), findsOneWidget);
    expect(find.text('سارا رضایی'), findsOneWidget);
  });

  testWidgets('renders at narrow phone 360x740 without overflow',
      (tester) async {
    await pumpAt(tester, 360, 740);
    expect(tester.takeException(), isNull);
    expect(find.text('آماده معرفی'), findsWidgets);
    expect(find.text('مشاهده جزئیات'), findsWidgets);
  });
}