// Smoke test برای دیالوگ واحد «برنامه ات چیه؟» (انتخاب نوع برنامه)
// رندر دسکتاپ 1536×1024 — باز شدن خودکار Modal و بسته‌شدن بدون Overflow.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/app/admin/features/program_type/pages/program_type_selector_view.dart';

void main() {
  Future<void> pumpDialog(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1536, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: ProgramTypeSelectorView()));
    await tester.pumpAndSettle();
  }

  testWidgets('dialog renders type cards without overflow or description',
      (tester) async {
    await pumpDialog(tester);

    expect(find.text('برنامه ات چیه؟'), findsOneWidget);
    expect(find.text('رویداد'), findsOneWidget);
    expect(find.text('دوره'), findsOneWidget);
    expect(find.text('مشاوره'), findsOneWidget);
    expect(find.text('اتاق'), findsOneWidget);
    expect(find.text('وبینار یک جلسه ای'), findsWidgets);
    expect(find.text('وبینار چندجلسه‌ای'), findsOneWidget);
    expect(find.text('رویداد حضوری'), findsOneWidget);
    expect(find.text('رویداد حضوری و آنلاین'), findsOneWidget);

    // بخش توضیحات حذف شده
    expect(find.text('توضیحات و کاربردها'), findsNothing);
    expect(find.text('توضیحات تکمیلی:'), findsNothing);
    expect(find.text('کاربردها و مثال ها:'), findsNothing);
    expect(find.text('وبینار رایگان هفت راهکار درآمد دلاری'), findsNothing);

    // فوتر
    expect(find.text('انصراف'), findsOneWidget);
    expect(find.text('ایجاد وبینار یک جلسه ای'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('tab switch changes the cards', (tester) async {
    await pumpDialog(tester);

    await tester.tap(find.text('دوره'));
    await tester.pumpAndSettle();
    expect(find.text('ترکیبی آفلاین و حضوری'), findsOneWidget);
    expect(find.text('ایجاد وبینار'), findsOneWidget);
    expect(find.text('وبینار یک جلسه ای'), findsNothing);

    expect(tester.takeException(), isNull);
  });

  testWidgets('انصراف closes the dialog back to the empty host page',
      (tester) async {
    await pumpDialog(tester);

    await tester.tap(find.text('انصراف'));
    await tester.pumpAndSettle();

    expect(find.text('برنامه ات چیه؟'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('narrow shell clamps the modal without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(700, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: ProgramTypeSelectorView()));
    await tester.pumpAndSettle();

    expect(find.text('برنامه ات چیه؟'), findsOneWidget);
    expect(find.text('توضیحات و کاربردها'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  // ── حالت «ایجاد دوره» (courseOnly): انواع ثابت + id از API ──

  testWidgets('courseOnly shows static course types without tabs/description',
      (tester) async {
    tester.view.physicalSize = const Size(1536, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: ProgramTypeSelectorDialog(
        courseOnly: true,
        loadCourseTypes: () async => const [
          ProgramTypeApiOption(id: 1, title: 'آموزش مجازی سامانه', key: 'online'),
          ProgramTypeApiOption(id: 2, title: 'کارگاه حضوری ویژه', key: 'workshop'),
        ],
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('نوع دوره را انتخاب کنید'), findsOneWidget);
    expect(find.text('وبینار'), findsWidgets);
    expect(find.text('آفلاین'), findsWidgets);
    expect(find.text('حضوری'), findsWidgets);
    expect(find.text('کارگاه'), findsWidgets);
    expect(find.text('ترکیبی وبینار و حضوری'), findsOneWidget);
    expect(find.text('ترکیبی آفلاین و حضوری'), findsOneWidget);
    expect(find.text('رویداد'), findsNothing);
    expect(find.text('مشاوره'), findsNothing);
    expect(find.text('توضیحات و کاربردها'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
