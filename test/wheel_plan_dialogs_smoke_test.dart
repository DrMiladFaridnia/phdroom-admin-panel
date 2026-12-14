// Smoke test برای دیالوگ «ایجاد پلن جدید»
// رندر دسکتاپ 1536×1024 — باز شدن خودکار Modal روی Overlay تیره و بستن آن
// (فرم بخش گردونه در test/wheel_segment_form_test.dart پوشیده می‌شود.)

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/app/admin/features/plans/pages/create_plan_wizard_view.dart';

void main() {
  testWidgets('CreatePlanWizardDialog opens the wizard at 1536x1024',
      (tester) async {
    tester.view.physicalSize = const Size(1536, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: CreatePlanWizardDialog()),
    ));
    await tester.pumpAndSettle();

    expect(find.text('ایجاد پلن جدید'), findsWidgets);
    expect(find.text('اطلاعات پایه'), findsWidgets);
    expect(find.text('بازبینی و انتشار'), findsOneWidget);
    expect(find.text('نکات مهم:'), findsOneWidget);
    // مرحلهٔ پیش‌فرض مخاطب: «ماژول‌ها» نیست و «دوره‌ها و آزمون‌ها» هست.
    expect(find.text('ماژول‌ها'), findsNothing);
    expect(find.text('دوره‌ها و آزمون‌ها'), findsOneWidget);
    // بدون دادهٔ نمونه؛ همهٔ خانه‌ها خالی باز می‌شوند.
    expect(find.text('PRO-001'), findsNothing);
    for (final item in find.byType(TextField).evaluate()) {
      expect((item.widget as TextField).controller!.text, isEmpty);
    }

    await tester.tap(find.text('انصراف'));
    await tester.pumpAndSettle();
  });
}
