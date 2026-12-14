import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/matchmaking/models/smart_match_model.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/strictness_result/strictness_result_view.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/strictness_result/strictness_result_mobile_view.dart';

void main() {
  testWidgets('parses real server payload — desktop table renders all rows',
      (tester) async {
    final json =
        jsonDecode(File('test/fixtures_redline_response.json').readAsStringSync())
            as Map<String, dynamic>;
    final data = RedlineDiagnosisResponse.fromJson(json);

    // جدول قرمز باید ۱۷ ردیف داشته باشد
    expect(data.candidateBreakdown.length, 17);
    expect(data.ownBreakdown.length, 2);
    // ردیف اول قرمز
    expect(data.candidateBreakdown.first.removedCount, 57);
    expect(data.candidateBreakdown.first.users.length, 57);
    expect(data.candidateBreakdown.first.importance, 'خط قرمز');

    // رندر ویجت دسکتاپ با داده واقعی
    tester.view.physicalSize = const Size(1536, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(home: StrictnessResultView(initialData: data)),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // ردیف‌های جدول قرمز باید دیده شوند
    expect(find.text('حذف متقاضی با خط‌قرمزهای گزینه‌ها'), findsOneWidget);
    // چند عنوان از جدول قرمز
    expect(find.text('اختلاف سنی'), findsWidgets);
    // شماره ردیف ۱۷
    expect(find.text('۱۷'), findsWidgets);
  });

  testWidgets('parses real server payload — mobile view renders red rows',
      (tester) async {
    final json =
        jsonDecode(File('test/fixtures_redline_response.json').readAsStringSync())
            as Map<String, dynamic>;
    final data = RedlineDiagnosisResponse.fromJson(json);

    tester.view.physicalSize = const Size(393, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: StrictnessResultMobileView(
              initialData: data,
              embeddedCustomerId: 1,
              embeddedCustomerName: 'تست',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // جدول قرمز در تب دوم است — با skipOffstage بررسی می‌شود
    expect(
      find.text('حذف متقاضی با خط‌قرمزهای گزینه‌ها', skipOffstage: false),
      findsOneWidget,
    );
    expect(
      find.text('اختلاف سنی', skipOffstage: false),
      findsWidgets,
    );
  });
}
