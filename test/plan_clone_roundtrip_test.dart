// test/plan_clone_roundtrip_test.dart
//
// «ساخت نسخهٔ جدید» آیتم‌های پلن را از نو می‌فرستد، پس هر چیزی که مدل
// نخوانده باشد گم می‌شود: پیش از این شناسهٔ ماژول/قابلیت هرگز از سرور
// خوانده نمی‌شد و value_text (مبنای نوع آزمون) و auto_renew_allowed اصلاً در
// بارگذاری نبودند. این تست همان دور رفت‌وبرگشت را می‌سنجد.

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/app/admin/features/plans/pages/plans_admin_dialogs.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

const _planRow = <String, dynamic>{
  'id': 12,
  'code': 'PRO-12',
  'title': 'پلن حرفه‌ای',
  'description': 'توضیح',
  'plan_type': 'SUBSCRIPTION',
  'audience_type': 'CUSTOMER',
  'duration_value': 1,
  'duration_unit': 'MONTH',
  'price': '120000',
  'original_price': '0',
  'trial_days': 0,
  'grace_days': 3,
  'renewable': true,
  'auto_renew_allowed': true,
  'upgrade_allowed': true,
  'upgrade_rank': 4,
  'purchase_limit': null,
  'is_featured': false,
  'items': [
    {
      'id': 1,
      'item_type': 'FEATURE',
      'module': null,
      'feature': 5,
      'feature_key': 'matchmaking.smart_search',
      'resource_type': null,
      'resource_id': null,
      'value_number': 30,
      'value_boolean': null,
      'value_text': null,
      'is_unlimited': false,
      'reset_type': 'MONTHLY',
      'carry_over': false,
      'access_lifetime': 'SUBSCRIPTION',
      'consumption_priority': 0,
      'is_active': true,
    },
    {
      'id': 2,
      'item_type': 'MODULE',
      'module': 7,
      'feature': null,
      'feature_key': '',
      'resource_type': null,
      'resource_id': null,
      'value_number': null,
      'value_boolean': true,
      'value_text': null,
      'is_unlimited': false,
      'reset_type': 'NONE',
      'carry_over': false,
      'access_lifetime': 'SUBSCRIPTION',
      'consumption_priority': 0,
      'is_active': true,
    },
    {
      'id': 3,
      'item_type': 'TEST',
      'module': null,
      'feature': null,
      'feature_key': '',
      'resource_type': 'exam_type',
      'resource_id': null,
      'value_number': null,
      'value_boolean': null,
      'value_text': 'NEO',
      'is_unlimited': false,
      'reset_type': 'NONE',
      'carry_over': false,
      'access_lifetime': 'SUBSCRIPTION',
      'consumption_priority': 0,
      'is_active': true,
    },
  ],
};

class _FakeAdapter implements HttpClientAdapter {
  final created = <Map<String, dynamic>>[];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? c,
  ) async {
    if (o.method == 'POST' && o.data is Map) {
      created.add(Map<String, dynamic>.from(o.data as Map));
    }
    return ResponseBody.fromString(
      jsonEncode({
        'success': true,
        'status_code': 200,
        'message': 'ok',
        'data': {..._planRow, 'id': 99},
      }),
      200,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );
  }
}

Future<void> _openClone(WidgetTester tester, _FakeAdapter adapter) async {
  tester.view.physicalSize = const Size(1280, 1024);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  ApiClient().dio.httpClientAdapter = adapter;
  final source = PlanModel.fromJson(Map<String, dynamic>.from(_planRow));
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () => showPlanCloneDialog(context, source),
          child: const Text('کپی'),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('کپی').last);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('مدل پلن، پیوند ماژول/قابلیت و مبنای متنی را می‌خواند', () {
    final plan = PlanModel.fromJson(Map<String, dynamic>.from(_planRow));
    expect(plan.autoRenewAllowed, isTrue);
    expect(plan.items.first.featureId, 5);
    expect(plan.items[1].moduleId, 7);
    expect(plan.items[2].valueText, 'NEO');
  });

  testWidgets('نسخهٔ جدید همان آیتم‌ها و اجازهٔ تمدید خودکار را می‌فرستد',
      (tester) async {
    final adapter = _FakeAdapter();
    await _openClone(tester, adapter);

    await tester.tap(find.text('ساخت نسخه جدید'));
    await tester.pumpAndSettle();

    expect(adapter.created, hasLength(1));
    final payload = adapter.created.single;
    expect(payload['auto_renew_allowed'], isTrue);

    final items = (payload['items'] as List).cast<Map<String, dynamic>>();
    expect(items, hasLength(3));
    expect(items[0]['feature'], 5);
    expect(items[0]['value_number'], 30);
    expect(items[1]['module'], 7);
    expect(items[2]['resource_type'], 'exam_type');
    expect(items[2]['value_text'], 'NEO');
  });
}
