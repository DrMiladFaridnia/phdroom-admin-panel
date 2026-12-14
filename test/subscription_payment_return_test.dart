// test/subscription_payment_return_test.dart
//
// خرید و ارتقای اشتراک — قرارداد §74/#30: پرداخت درونیِ همین endpoint است،
// پس کلاینت باید درگاه را از سرور بگیرد و نشانی بازگشت مرورگر را بفرستد.
// بدون آن‌ها کاربر روی آدرس خام callback می‌افتد و نتیجه/رسید هرگز دیده نمی‌شود.

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_subscription_service.dart';

const _receipt =
    'http://127.0.0.1:8080/customer-dashboard/purchase-receipt-mobile';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  Future<ResponseBody> Function(RequestOptions options) handler;
  final List<RequestOptions> calls = [];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add(options);
    return handler(options);
  }
}

ResponseBody _ok(Object data) => ResponseBody.fromString(
      jsonEncode({
        'success': true,
        'status_code': 200,
        'message': 'ok',
        'data': data,
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

Map<String, dynamic> _body(RequestOptions o) =>
    Map<String, dynamic>.from(o.data as Map);

List<RequestOptions> _posted(_FakeAdapter a, String path) =>
    a.calls.where((c) => c.method == 'POST' && c.path.endsWith(path)).toList();

List<RequestOptions> _methods(_FakeAdapter a) =>
    a.calls.where((c) => c.path.endsWith('payments/methods/')).toList();

/// پاسخ خرید اشتراک — سفارش + پرداخت درگاهی که سرور خودش باز کرده است.
Map<String, dynamic> _purchaseJson({bool paymentRequired = true}) => {
      'order_id': 51,
      'order_number': 'ORD-51',
      'status': paymentRequired ? 'PENDING' : 'PAID',
      'payable_amount': '700000',
      'payment_required': paymentRequired,
      if (paymentRequired) ...{
        'payment_id': 77,
        'payment_url': '/sandbox/gateway/77/?auth=TEST-2',
      },
    };

void main() {
  late _FakeAdapter adapter;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    adapter = _FakeAdapter((o) async {
      if (o.path.endsWith('payments/methods/')) {
        return _ok({
          'methods': const [
            {'code': 'test', 'label': 'درگاه آزمایشی', 'is_sandbox': true},
            {'code': 'fake', 'label': 'Fake', 'is_sandbox': true},
          ],
        });
      }
      if (o.path.endsWith('purchase/')) return _ok(_purchaseJson());
      if (o.path.endsWith('upgrade/')) {
        return _ok({..._purchaseJson(), 'upgrade_credit': '300000'});
      }
      return _ok(const {});
    });
    ApiClient().dio.httpClientAdapter = adapter;
  });

  test('§74 — خرید اشتراک return_url را با درخواست می‌فرستد', () async {
    final res = await CustomerSubscriptionService()
        .purchase(planId: 9, returnUrl: _receipt);

    expect(res.orderId, 51);
    expect(res.paymentId, 77, reason: 'پرداخت را همین endpoint ساخته است');
    final body = _body(_posted(adapter, 'purchase/').single);
    expect(body['return_url'], _receipt);
    expect(body['plan_id'], 9);
  });

  test('§30/#33 — درگاه از /payments/methods/ برداشته می‌شود، نه hardcode',
      () async {
    await CustomerSubscriptionService().purchase(planId: 9, returnUrl: _receipt);

    expect(_methods(adapter), hasLength(1));
    expect(_body(_posted(adapter, 'purchase/').single)['gateway'], 'test');
  });

  test('درگاهِ صریح باعث پرس‌وجوی فهرست روش‌ها نمی‌شود', () async {
    await CustomerSubscriptionService()
        .purchase(planId: 9, gateway: 'fake');

    expect(_methods(adapter), isEmpty);
    expect(_body(_posted(adapter, 'purchase/').single)['gateway'], 'fake');
  });

  test('خرید کامل با کیف‌پول: بدون پرداخت، پاسخ سرور دست‌نخورده می‌ماند',
      () async {
    adapter.handler = (o) async => o.path.endsWith('purchase/')
        ? _ok(_purchaseJson(paymentRequired: false))
        : _ok(const {'methods': []});

    final res = await CustomerSubscriptionService().purchase(planId: 9);

    expect(res.paymentId, isNull);
    expect(res.paymentRequired, isFalse);
    expect(_posted(adapter, 'purchase/'), hasLength(1));
  });

  test('بدون return_url کلید در payload نمی‌نشیند', () async {
    await CustomerSubscriptionService().purchase(planId: 9);

    expect(_body(_posted(adapter, 'purchase/').single).containsKey('return_url'),
        isFalse);
  });

  test('§74 — ارتقا هم return_url و درگاه انتخابی را می‌برد', () async {
    final res = await CustomerSubscriptionService()
        .upgrade(3, 9, returnUrl: _receipt);

    expect(res.order?.orderId, 51);
    expect(res.order?.paymentId, 77);
    expect(res.needsPayment, isTrue);
    final body = _body(_posted(adapter, 'upgrade/').single);
    expect(body['target_plan_id'], 9);
    expect(body['return_url'], _receipt);
    expect(body['gateway'], 'test');
  });

  test('ارتقای بدون پرداخت (اعتبار کافی) subscription برمی‌گرداند', () async {
    adapter.handler = (o) async {
      if (o.path.endsWith('upgrade/')) {
        return _ok({
          'id': 3,
          'plan': 9,
          'plan_title': 'VIP',
          'plan_type': 'STANDARD',
          'status': 'ACTIVE',
          'start_date': '2026-09-23',
          'end_date': '2026-10-23',
        });
      }
      return _ok(const {'methods': []});
    };

    final res = await CustomerSubscriptionService().upgrade(3, 9);

    expect(res.order, isNull);
    expect(res.subscription?.status, 'ACTIVE');
    expect(_body(_posted(adapter, 'upgrade/').single).containsKey('return_url'),
        isFalse);
  });
}
