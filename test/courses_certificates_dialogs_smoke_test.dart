// test/courses_certificates_dialogs_smoke_test.dart
//
// اسموک‌تست مهاجرت دیالوگ‌های «دوره‌ها و گواهینامه‌ها» به کیت‌ها:
//   • موبایل ۴۳۰×۹۳۲ — Bottom Sheet (MobileDialogSheet)
//   • دسکتاپ ۱۵۳۶×۱۰۲۴ — Modal (KitModal)
// بدون حتی ۱ پیکسل overflow/exception.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:smart_admin_app/shared/course/models/cart_models.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/course_category_management_dialog.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/course_syllabus_manager_dialog.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/course_type_management_dialog.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/course_type_picker_dialog.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/order_management_desktop_view.dart'
    show showOrderDetailsDialog;
import 'package:smart_admin_app/shared/certificate_template/pages/certificate_details_view.dart';
import 'package:smart_admin_app/shared/certificate_template/pages/certificate_template_create_view.dart';
import 'package:smart_admin_app/shared/certificate_template/pages/certificate_text_add_view.dart';
import 'package:smart_admin_app/shared/certificate_template/pages/dynamic_field_select_view.dart';

Future<void> _loadVazirmatn() async {
  final loader = FontLoader('Vazirmatn');
  const files = [
    'IRANYekanX-Thin.ttf',
    'IRANYekanX-UltraLight.ttf',
    'IRANYekanX-Light.ttf',
    'IRANYekanX-Regular.ttf',
    'IRANYekanX-Medium.ttf',
    'IRANYekanX-DemiBold.ttf',
    'IRANYekanX-Bold.ttf',
    'IRANYekanX-ExtraBold.ttf',
    'IRANYekanX-Black.ttf',
    'IRANYekanX-Heavy.ttf',
    'IRANYekanX-ExtraBlack.ttf',
  ];
  for (final f in files) {
    loader.addFont(rootBundle.load('fonts/vazirmatn/$f'));
  }
  await loader.load();
}

void _useCanvas(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

const Size _kMobile = Size(430, 932);
const Size _kDesktop = Size(1536, 1024);

Future<void> _open(
  WidgetTester tester,
  Size size,
  Future<void> Function(BuildContext) show,
) async {
  _useCanvas(tester, size);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => show(context),
              child: const Text('open-dialog'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.tap(find.text('open-dialog'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

void _expectClean(WidgetTester tester) {
  expect(tester.takeException(), isNull);
}

final _demoOrder = const OrderModel(
  id: 1,
  orderNumber: 'ORD-1403-1',
  status: 'paid',
  totalAmount: '1200000',
  itemsCount: 2,
);

final _demoItems = const [
  OrderItemModel(id: 1, courseTitle: 'دوره مهارت‌های ارتباطی', finalPrice: '700000'),
  OrderItemModel(id: 2, courseTitle: 'دوره مدیریت استرس', finalPrice: '500000'),
];

void main() {
  setUpAll(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  setUp(_loadVazirmatn);

  group('mobile_430x932_sheets', () {
    testWidgets('انتخاب نوع دوره', (tester) async {
      await _open(tester, _kMobile, showCourseTypePickerDialog);
      expect(find.text('انتخاب نوع دوره'), findsOneWidget);
      _expectClean(tester);
      await tester.pump(const Duration(seconds: 5));
      _expectClean(tester);
    });

    testWidgets('مدیریت انواع دوره', (tester) async {
      await _open(tester, _kMobile, showCourseTypeManagementDialog);
      expect(find.text('مدیریت انواع دوره'), findsOneWidget);
      _expectClean(tester);
      await tester.pump(const Duration(seconds: 5));
      _expectClean(tester);
    });

    testWidgets('مدیریت دسته‌بندی‌ها', (tester) async {
      await _open(tester, _kMobile, showCourseCategoryManagementDialog);
      expect(find.text('دسته‌بندی‌های دوره'), findsOneWidget);
      _expectClean(tester);
      await tester.pump(const Duration(seconds: 5));
      _expectClean(tester);
    });

    testWidgets('سرفصل‌ها و فایل‌ها', (tester) async {
      await _open(
        tester,
        _kMobile,
        (ctx) => showCourseSyllabusManagerDialog(
          ctx,
          courseId: 1,
          courseTitle: 'دوره تست',
        ),
      );
      expect(find.text('سرفصل‌ها و فایل‌ها'), findsOneWidget);
      _expectClean(tester);
      await tester.pump(const Duration(seconds: 5));
      _expectClean(tester);
    });

    testWidgets('جزئیات سفارش', (tester) async {
      await _open(
        tester,
        _kMobile,
        (ctx) => showOrderDetailsDialog(ctx, order: _demoOrder, items: _demoItems),
      );
      expect(find.text('جزئیات سفارش'), findsOneWidget);
      expect(find.text('مبلغ کل سفارش'), findsOneWidget);
      _expectClean(tester);
    });

    testWidgets('ایجاد قالب گواهینامه', (tester) async {
      await _open(tester, _kMobile, showCertificateTemplateCreateDialog);
      expect(find.text('ایجاد قالب گواهینامه'), findsOneWidget);
      _expectClean(tester);
    });

    testWidgets('افزودن متن به قالب', (tester) async {
      await _open(tester, _kMobile, showCertificateTextAddDialog);
      expect(find.text('افزودن متن'), findsWidgets);
      _expectClean(tester);
    });

    testWidgets('جزئیات گواهینامه', (tester) async {
      await _open(tester, _kMobile, showCertificateDetailsDialog);
      expect(find.text('جزئیات گواهینامه'), findsOneWidget);
      _expectClean(tester);
    });

    testWidgets('انتخاب فیلد پویا', (tester) async {
      await _open(tester, _kMobile, showDynamicFieldSelectDialog);
      expect(find.text('انتخاب فیلد پویا'), findsOneWidget);
      expect(find.text('افزودن فیلد'), findsWidgets);
      _expectClean(tester);
    });
  });

  group('desktop_1536x1024_modals', () {
    testWidgets('انتخاب نوع دوره', (tester) async {
      await _open(tester, _kDesktop, showCourseTypePickerDialog);
      expect(find.text('انتخاب نوع دوره'), findsOneWidget);
      _expectClean(tester);
      await tester.pump(const Duration(seconds: 5));
      _expectClean(tester);
    });

    testWidgets('مدیریت انواع دوره', (tester) async {
      await _open(tester, _kDesktop, showCourseTypeManagementDialog);
      expect(find.text('مدیریت انواع دوره'), findsWidgets);
      _expectClean(tester);
      await tester.pump(const Duration(seconds: 5));
      _expectClean(tester);
    });

    testWidgets('مدیریت دسته‌بندی‌ها', (tester) async {
      await _open(tester, _kDesktop, showCourseCategoryManagementDialog);
      expect(find.text('مدیریت دسته‌بندی‌های دوره'), findsOneWidget);
      _expectClean(tester);
      await tester.pump(const Duration(seconds: 5));
      _expectClean(tester);
    });

    testWidgets('سرفصل‌ها و فایل‌ها', (tester) async {
      await _open(
        tester,
        _kDesktop,
        (ctx) => showCourseSyllabusManagerDialog(
          ctx,
          courseId: 1,
          courseTitle: 'دوره تست',
        ),
      );
      expect(find.text('مدیریت سرفصل‌ها'), findsOneWidget);
      _expectClean(tester);
      await tester.pump(const Duration(seconds: 5));
      _expectClean(tester);
    });

    testWidgets('جزئیات سفارش', (tester) async {
      await _open(
        tester,
        _kDesktop,
        (ctx) => showOrderDetailsDialog(ctx, order: _demoOrder, items: _demoItems),
      );
      expect(find.text('جزئیات سفارش'), findsOneWidget);
      _expectClean(tester);
    });

    testWidgets('ایجاد قالب گواهینامه', (tester) async {
      await _open(tester, _kDesktop, showCertificateTemplateCreateDialog);
      expect(find.text('ایجاد قالب گواهینامه'), findsOneWidget);
      expect(find.text('نام قالب'), findsOneWidget);
      expect(find.text('جهت کاغذ A4'), findsOneWidget);
      _expectClean(tester);
    });

    testWidgets('افزودن متن به قالب', (tester) async {
      await _open(tester, _kDesktop, showCertificateTextAddDialog);
      expect(find.text('افزودن متن'), findsAtLeastNWidgets(1));
      _expectClean(tester);
    });

    testWidgets('جزئیات گواهینامه', (tester) async {
      await _open(tester, _kDesktop, showCertificateDetailsDialog);
      expect(find.text('جزئیات گواهینامه'), findsOneWidget);
      _expectClean(tester);
    });

    testWidgets('انتخاب فیلد پویا', (tester) async {
      await _open(tester, _kDesktop, showDynamicFieldSelectDialog);
      expect(find.text('انتخاب فیلد پویا'), findsOneWidget);
      _expectClean(tester);
    });
  });
}
