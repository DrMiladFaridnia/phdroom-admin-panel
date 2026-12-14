// test/wallet_topup_payment_test.dart
//
// شارژ کیف‌پول — قرارداد §74/#15: پاسخ /wallet/topup/ فقط سفارش است.
// اگر درگاه از /payments/create/ باز نشود، CommercePaymentFlow بی‌هیچ
// پرسشی «موفق» برمی‌گرداند و موجودی هرگز زیاد نمی‌شود.

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_wallet_service.dart';

const _receipt = 'http://127.0.0.1:8080/customer-dashboard/purchase-receipt-mobile';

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

List<RequestOptions> _creates(_FakeAdapter a) =>
    a.calls.where((c) => c.path.endsWith('payments/create/')).toList();

Map<String, dynamic> _body(RequestOptions o) =>
    Map<String, dynamic>.from(o.data as Map);

/// پاسخ /wallet/topup/ — دقیقاً همان چیزی که سرور برمی‌گرداند: سفارش،
/// بدون هیچ payment_id (برخلاف مسیر خرید).
Map<String, dynamic> _topupJson({bool paymentRequired = true, int? paymentId}) =>
    {
      'order_id': 71,
      'order_number': 'ORD-71',
      'status': paymentRequired ? 'PENDING' : 'PAID',
      'payable_amount': '400000',
      'payment_required': paymentRequired,
      'payment_id': ?paymentId,
    };

void main() {
  late _FakeAdapter adapter;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    adapter = _FakeAdapter((o) async {
      if (o.path.endsWith('wallet/topup/')) return _ok(_topupJson());
      if (o.path.endsWith('payments/methods/')) {
        return _ok({
          'methods': const [
            {'code': 'test', 'label': 'درگاه آزمایشی', 'is_sandbox': true},
            {'code': 'fake', 'label': 'Fake', 'is_sandbox': true},
          ],
        });
      }
      if (o.path.endsWith('payments/create/')) {
        return _ok({
          'payment_id': 88,
          'payment_url': '/sandbox/gateway/88/?auth=TEST-1',
          'gateway_ref': 'TEST-1',
        });
      }
      return _ok(const {});
    });
    ApiClient().dio.httpClientAdapter = adapter;
  });

  List<RequestOptions> methodsCalls() => adapter.calls
      .where((c) => c.path.endsWith('payments/methods/'))
      .toList();

  test('§74 — شارژ شخصی درگاه را با return_url از /payments/create/ باز می‌کند',
      () async {
    final res = await CustomerWalletService().topup(
      amount: 400000,
      returnUrl: _receipt,
    );

    expect(res.paymentId, 88);
    expect(res.paymentUrl, '/sandbox/gateway/88/?auth=TEST-1');
    // نتیجهٔ سفارش گم نمی‌شود — دیالوگ مبلغ و شناسهٔ سفارش را می‌خواهد.
    expect(res.orderId, 71);
    expect(res.payableAmount, 400000);
    expect(res.paymentRequired, isTrue);

    expect(_creates(adapter), hasLength(1));
    expect(_body(_creates(adapter).single)['order_id'], 71);
    expect(_body(_creates(adapter).single)['return_url'], _receipt);
  });

  test('§30/#33 — درگاه از /payments/methods/ برداشته می‌شود، نه hardcode',
      () async {
    await CustomerWalletService().topup(amount: 400000, returnUrl: _receipt);

    expect(methodsCalls(), hasLength(1));
    expect(_body(_creates(adapter).single)['gateway'], 'test');
  });

  test('سرویس درگاه‌ها خطا بدهد، پرداخت باز هم ساخته می‌شود (سرور انتخاب می‌کند)',
      () async {
    adapter.handler = (o) async {
      if (o.path.endsWith('payments/methods/')) {
        return ResponseBody.fromString('boom', 500);
      }
      if (o.path.endsWith('wallet/topup/')) return _ok(_topupJson());
      return _ok({'payment_id': 88, 'payment_url': '/sandbox/gateway/88/'});
    };

    final res = await CustomerWalletService().topup(amount: 400000);

    expect(res.paymentId, 88);
    expect(_body(_creates(adapter).single).containsKey('gateway'), isFalse);
  });

  test('سفارش کامل‌شده با کیف‌پول درگاه صدا نمی‌کند', () async {
    adapter.handler = (o) async => o.path.endsWith('wallet/topup/')
        ? _ok(_topupJson(paymentRequired: false))
        : _ok(const {});

    final res =
        await CustomerWalletService().topup(amount: 400000, returnUrl: _receipt);

    expect(res.paymentId, isNull);
    expect(_creates(adapter), isEmpty);
    expect(methodsCalls(), isEmpty, reason: 'بدون پرداخت، پرس‌وجوی درگاه بی‌مورد است');
  });

  test('اگر سرور خودش پرداخت داده (شارژ سازمانی) پرداخت دوم ساخته نمی‌شود',
      () async {
    adapter.handler = (o) async => o.path.endsWith('wallet/topup/')
        ? _ok(_topupJson(paymentId: 91))
        : _ok(const {});

    final res = await CustomerWalletService().topup(amount: 400000);

    expect(res.paymentId, 91);
    expect(_creates(adapter), isEmpty,
        reason: 'دو رکورد Payment یعنی یک attempt یتیم');
  });

  test('بدون return_url کلید در payload نمی‌نشیند', () async {
    await CustomerWalletService().topup(amount: 400000);

    expect(_creates(adapter), hasLength(1));
    expect(_body(_creates(adapter).single).containsKey('return_url'), isFalse);
  });
}
