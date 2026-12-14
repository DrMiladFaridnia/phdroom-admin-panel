// test/plans_management_create_action_test.dart
//
// نوار «مدیریت پلن‌ها»: دکمهٔ «ایجاد پلن» در انتهای چپ ردیف است (RTL:
// آخرین فرزند = سمت چپ)، دکمهٔ «جستجو» حذف شده چون فیلد سرچ زنده
// فیلتر می‌کند، و کلیک روی «ایجاد پلن» ویزارد را همان‌جا باز می‌کند —
// بدون صفحهٔ جداگانه.

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/app/admin/features/plans/pages/plans_management_view.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Future<void> _loadVazirmatn() async {
  final loader = FontLoader('Vazirmatn');
  for (final f in const [
    'IRANYekanX-Regular.ttf',
    'IRANYekanX-Medium.ttf',
    'IRANYekanX-Bold.ttf',
  ]) {
    loader.addFont(rootBundle.load('fonts/vazirmatn/$f'));
  }
  await loader.load();
}

class _FakeAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? c,
  ) async {
    return ResponseBody.fromString(
      jsonEncode({
        'success': true,
        'status_code': 200,
        'message': 'ok',
        'data': [
          {
            'id': 1,
            'code': 'PRO-1',
            'title': 'پلن نمونه',
            'description': 'توضیح',
            'plan_type': 'SUBSCRIPTION',
            'audience_type': 'CUSTOMER',
            'duration_value': 1,
            'duration_unit': 'MONTH',
            'price': '90000',
            'original_price': '0',
            'renewable': true,
            'is_public': true,
            'is_active': true,
            'is_sold': false,
            'items': const [],
          },
        ],
      }),
      200,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );
  }
}

void main() {
  setUpAll(_loadVazirmatn);

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1536, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    ApiClient().dio.httpClientAdapter = _FakeAdapter();
    await tester.pumpWidget(const MaterialApp(
      home: Directionality(textDirection: TextDirection.rtl,
          child: Scaffold(body: PlansManagementView())),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('دکمهٔ جستجو حذف شده و «ایجاد پلن» در سمت چپ نوار است',
      (tester) async {
    await open(tester);

    expect(find.text('جستجو'), findsNothing);
    expect(find.text('ایجاد پلن'), findsOneWidget);

    final create = tester.getCenter(find.text('ایجاد پلن'));
    final search = tester.getCenter(find.byType(TextField).last);
    expect(create.dx, lessThan(search.dx),
        reason: 'دکمهٔ ایجاد باید چپ‌تر از فیلد جستجو باشد');
  });

  testWidgets('کلیک روی «ایجاد پلن» ویزارد را همان‌جا باز می‌کند',
      (tester) async {
    await open(tester);

    await tester.tap(find.text('ایجاد پلن'));
    await tester.pumpAndSettle();

    expect(find.text('یک شروع قدرتمند!'), findsOneWidget);
    expect(find.text('اطلاعات پایه'), findsWidgets);
  });
}
