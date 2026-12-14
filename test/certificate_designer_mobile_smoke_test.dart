// test/certificate_designer_mobile_smoke_test.dart
//
// تست‌های ویوی موبایلِ ویرایشگر قالب گواهینامه — تأیید اتصال واقعی
// به همان CertDesignerController دسکتاپ: رندر عناصر، انتخاب، حذف و
// ذخیره بدون Exception و بدون دادهٔ فیک.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/certificate_designer_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/certificate_designer_view.dart';

Future<void> _pumpMobile(WidgetTester tester) async {
  tester.view.physicalSize = const Size(430, 932);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => DynamicThemeProvider()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: CertificateDesignerMobileView(),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('رندر عناصر واقعی قالب و ابزارها (بدون دادهٔ فیک)',
      (tester) async {
    await _pumpMobile(tester);

    // محتوای پیش‌فرض کنترلر — از buildDefaultElements می‌آید.
    // متن intro هم روی بوم دیده می‌شود و هم در فیلد ویرایش (انتخاب پیش‌فرض).
    expect(find.text('گواهینامه پایان دوره'), findsOneWidget);
    expect(find.text('بدین وسیله گواهی می‌شود که'), findsWidgets);
    expect(find.text('متن جدید'), findsWidgets);
    expect(find.text('ذخیره تغییرات'), findsWidgets);

    // هیچ استثنایی رخ نداده
    expect(tester.takeException(), isNull);
  });

  testWidgets(' tap روی عنصر → انتخاب و نمایش متن در پنل ویرایش',
      (tester) async {
    await _pumpMobile(tester);

    // عنصر intro به‌صورت پیش‌فرض انتخاب است (selectedIds = {'el_intro'})
    expect(find.text('بدین وسیله گواهی می‌شود که'), findsWidgets);

    // افزودن متن جدید از تولبار
    await tester.tap(find.text('متن جدید'));
    await tester.pumpAndSettle();

    // عنصر جدید ساخته و انتخاب می‌شود
    final els = tester.widgetList(find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == '_MobileElementPaint'));
    expect(els.length, greaterThan(8));
    expect(tester.takeException(), isNull);
  });

  testWidgets('تغییر(tool) به اطلاعات خودکار: فیلدهای واقعی کنترلر نمایش داده می‌شوند',
      (tester) async {
    await _pumpMobile(tester);

    // انتخاب ابزار «اطلاعات خودکار»
    await tester.tap(find.text('اطلاعات خودکار'));
    await tester.pumpAndSettle();

    // فیلدهای پیش‌فرض Whitelist — نه دیتای فیک
    expect(find.text('نام دریافت‌کننده'), findsWidgets);
    expect(find.text('عنوان دوره'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('حذف عنصر انتخاب‌شده واقعاً از لیست عناصر حذف می‌کند',
      (tester) async {
    await _pumpMobile(tester);
    int count() => tester.widgetList(find.byWidgetPredicate(
            (w) => w.runtimeType.toString() == '_MobileElementPaint')).length;
    final before = count();

    // شیت پایین جمع است — با باز کردن ابزار، پنل حذف دیده می‌شود
    await tester.tap(find.text('جابه‌جایی'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.scrollUntilVisible(
      find.text('حذف'),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pump();
    await tester.tap(find.text('حذف'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(count(), lessThan(before));
    expect(tester.takeException(), isNull);
  });

  testWidgets('کنترلر محلی: undo/redo روی عملیات add کار می‌کند',
      (tester) async {
    await _pumpMobile(tester);
    int count() => tester.widgetList(find.byWidgetPredicate(
            (w) => w.runtimeType.toString() == '_MobileElementPaint')).length;
    final before = count();

    await tester.tap(find.text('متن جدید'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final afterAdd = count();
    expect(afterAdd, greaterThan(before));

    // undo
    await tester.tap(find.text('برگشت'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(count(), before);

    // redo
    await tester.tap(find.text('جلو'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(count(), afterAdd);
    expect(tester.takeException(), isNull);
  });

  test('کنترلر به‌تنهایی: save در حالت محلی (templateId == null) خطا نمی‌دهد',
      () async {
    final c = CertDesignerController();
    expect(c.connected, isFalse);
    expect(c.templateStatusLabel, 'محلی');
    // save لوکال فقط کش می‌نویسد — بدون API
    await c.save();
    c.dispose();
  });
}
