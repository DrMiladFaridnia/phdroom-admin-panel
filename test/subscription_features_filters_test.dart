// test/subscription_features_filters_test.dart
//
// فهرست «قابلیت‌های اشتراک» دو چیز را باید درست بگوید: برچسب هر نوع و دامنه
// همان نام بک‌اند باشد، و هر گزینهٔ فیلتر واقعاً همان ردیف‌ها را نگه دارد.
// «مناطق» با «منطقهٔ» ردیف نمی‌خواند، پس آن فیلتر بی‌نتیجه بود؛ و ستون
// عملیات آن‌قدر تنگ بود که ردیف سرریز می‌کرد.

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/app/admin/features/subscription_admin/pages/subscription_features_view.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.rows);

  final List<Map<String, dynamic>> rows;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? c,
  ) async => ResponseBody.fromString(
    jsonEncode({
      'success': true,
      'status_code': 200,
      'message': 'ok',
      'data': rows,
    }),
    200,
    headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
  );
}

Map<String, dynamic> row({
  required int id,
  required String code,
  required String title,
  String type = 'QUOTA',
  String scope = 'CUSTOMER',
  String module = 'matchmaking',
}) => {
  'id': id,
  'code': code,
  'title': title,
  'module_code': module,
  'full_key': '$module.$code',
  'feature_type': type,
  'unit': type == 'ACCESS' ? 'boolean' : 'count',
  'scope_type': scope,
  'default_reset_type': 'MONTHLY',
  'is_metered': true,
  'supports_addon': true,
  'supports_override': true,
  'is_active': true,
};

Future<void> _mount(WidgetTester tester, List<Map<String, dynamic>> rows) async {
  tester.view.physicalSize = const Size(1536, 1024);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  ApiClient().dio.httpClientAdapter = _FakeAdapter(rows);
  await tester.pumpWidget(
    const MaterialApp(home: SubscriptionFeaturesView()),
  );
  await tester.pumpAndSettle();
}

/// باز کردن یکی از فیلترهای نوار بالا و انتخاب گزینه.
Future<void> _choose(WidgetTester tester, String buttonLabel, String option) async {
  await tester.tap(find.text(buttonLabel).first);
  await tester.pumpAndSettle();
  await tester.tap(
    find.widgetWithText(DropdownMenuItem<String>, option).last,
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  final catalog = [
    row(id: 1, code: 'smart_search', title: 'جستجوی هوشمند'),
    row(
      id: 2,
      code: 'storage_gb',
      title: 'فضای ذخیره‌سازی',
      type: 'LIMIT',
      scope: 'REGION',
      module: 'cloud',
    ),
    row(
      id: 3,
      code: 'free_consult',
      title: 'مشاورهٔ رایگان',
      type: 'BENEFIT',
      scope: 'CENTER',
    ),
  ];

  testWidgets('ردیف‌ها بی‌سرریز چیده می‌شوند و نام‌ها از بک‌اند می‌آید',
      (tester) async {
    await _mount(tester, catalog);

    expect(tester.takeException(), isNull);
    expect(find.text('سقف'), findsWidgets);
    expect(find.text('مزیت'), findsWidgets);
    expect(find.text('موسسه'), findsOneWidget);
    expect(find.text('مشتری'), findsNothing);
  });

  testWidgets('فیلتر دامنه «موسسه» همان یک ردیف را نگه می‌دارد',
      (tester) async {
    await _mount(tester, catalog);

    await _choose(tester, 'همه دامنه‌ها', 'موسسه');
    expect(find.text('فضای ذخیره‌سازی'), findsOneWidget);
    expect(find.text('جستجوی هوشمند'), findsNothing);
    expect(find.text('مشاورهٔ رایگان'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('فیلتر نوع «مزیت» ردیف BENEFIT را پیدا می‌کند',
      (tester) async {
    await _mount(tester, catalog);

    await _choose(tester, 'همه انواع', 'مزیت');
    expect(find.text('مشاورهٔ رایگان'), findsOneWidget);
    expect(find.text('جستجوی هوشمند'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
