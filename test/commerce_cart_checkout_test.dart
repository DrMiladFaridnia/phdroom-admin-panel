// test/commerce_cart_checkout_test.dart
//
// تست یکپارچه‌سازی سبد محلی + Checkout عمومی (Course/TEST):
// - CartProvider: add/duplicate/remove/restore/persistence و نبود pricing معتبر
// - CheckoutProvider: Preview/Order با payload استاندارد بک‌اند
//   (item_type/reference_id/quantity) بدون ارسال هیچ مبلغ trusted.

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_cart_item.dart';
import 'package:smart_admin_app/shared/_host/app/providers/cart_provider.dart';
import 'package:smart_admin_app/app/providers/commerce/checkout_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_order_service.dart';

class _FakeAdapter implements HttpClientAdapter {
  Future<ResponseBody> Function(RequestOptions options) handler;
  _FakeAdapter(this.handler);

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

ResponseBody _err(int status, String code, String message) =>
    ResponseBody.fromString(
      jsonEncode({
        'success': false,
        'status_code': status,
        'message': message,
        'code': code,
        'data': null,
        'errors': {'code': code},
      }),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

Map<String, dynamic> _pricingJson({
  int subtotal = 700000,
  int discount = 0,
  int walletUsable = 0,
  int walletAmount = 0,
}) =>
    {
      'subtotal': '$subtotal',
      'discounts': const [],
      'discount_amount': '$discount',
      'tax_amount': '0',
      'fee_amount': '0',
      'total_amount': '${subtotal - discount}',
      'wallet_usable': '$walletUsable',
      'wallet_amount': '$walletAmount',
      'payable_amount': '${subtotal - discount}',
      'currency': 'IRT',
      'items': [
        {
          'item_type': 'COURSE',
          'reference_id': 12,
          'title': 'دوره مهارت‌های ارتباطی',
          'quantity': 1,
          'unit_price': '500000',
          'discount_amount': '0',
          'final_price': '500000',
          'available': true,
        },
        {
          'item_type': 'TEST',
          'reference_id': 8,
          'title': 'آزمون شخصیت NEO',
          'quantity': 1,
          'unit_price': '200000',
          'discount_amount': '0',
          'final_price': '200000',
          'available': true,
        },
      ],
    };

CommerceCartItem _course() => const CommerceCartItem(
      itemType: CommerceCartItem.typeCourse,
      referenceId: 12,
      title: 'دوره مهارت‌های ارتباطی',
      displayPrice: 500000,
    );

CommerceCartItem _test() => const CommerceCartItem(
      itemType: CommerceCartItem.typeTest,
      referenceId: 8,
      title: 'آزمون شخصیت NEO',
      displayPrice: 200000,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CartProvider — سبد محلی Frontend', () {
    late CartProvider cart;

    setUp(() async {
      FlutterSecureStorage.setMockInitialValues({});
      SharedPreferences.setMockInitialValues({});
      cart = CartProvider();
    });

    test('add/contains/remove و شمارش آیتم‌ها (نه جمع quantity)', () {
      expect(cart.add(_course()), isTrue);
      expect(cart.add(_test()), isTrue);
      expect(cart.itemCount, 2);
      expect(cart.isCourseInCart(12), isTrue);
      expect(cart.isTestInCart(8), isTrue);
      expect(cart.estimatedSubtotal, 700000);

      cart.remove(CommerceCartItem.typeCourse, 12);
      expect(cart.isCourseInCart(12), isFalse);
      expect(cart.itemCount, 1);
    });

    test('آیتم تکراری ساخته نمی‌شود', () {
      expect(cart.add(_course()), isTrue);
      expect(cart.add(_course()), isFalse);
      expect(cart.itemCount, 1);
    });

    test('سبد با Restart (restore از SharedPreferences) برمی‌گردد', () async {
      cart.add(_course());
      cart.add(_test());
      await pumpEventQueue();

      final reopened = CartProvider();
      await reopened.restore();
      expect(reopened.itemCount, 2);
      expect(reopened.isCourseInCart(12), isTrue);
      expect(reopened.isTestInCart(8), isTrue);
    });

    test('آیتم رایگان (قیمت ۰) هم به سبد اضافه می‌شود و می‌ماند', () async {
      final freeCourse = _course().copyWith(displayPrice: 0);
      final freeTest = _test().copyWith(displayPrice: 0);
      expect(cart.add(freeCourse), isTrue);
      expect(cart.add(freeTest), isTrue);
      expect(cart.add(freeCourse), isFalse);
      expect(cart.estimatedSubtotal, 0);
      await pumpEventQueue();

      final reopened = CartProvider();
      await reopened.restore();
      expect(reopened.isCourseInCart(12), isTrue);
      expect(reopened.isTestInCart(8), isTrue);
    });

    test('پس از Order موفق فقط آیتم‌های خریداری‌شده حذف می‌شوند', () {
      cart.add(_course());
      cart.add(_test());
      cart.removePurchased([_course()]);
      expect(cart.isCourseInCart(12), isFalse);
      expect(cart.isTestInCart(8), isTrue);
    });
  });

  group('CartProvider — آیتمی که کاربر قبلاً خریده از سبد بیرون', () {
    late _FakeAdapter adapter;
    late CartProvider cart;

    void serve({
      List<Map<String, dynamic>> enrollments = const [],
      List<Map<String, dynamic>> accesses = const [],
      bool failing = false,
    }) {
      adapter.handler = (o) async {
        if (failing) return _err(500, 'SERVER_ERROR', 'سرور در دسترس نیست');
        if (o.path.contains('enrollments')) {
          return _ok({'results': enrollments, 'total_pages': 1});
        }
        return _ok({'results': accesses, 'total_pages': 1});
      };
    }

    setUp(() {
      FlutterSecureStorage.setMockInitialValues({});
      SharedPreferences.setMockInitialValues({});
      adapter = _FakeAdapter(
        (o) async => _ok({'results': const [], 'total_pages': 1}),
      );
      ApiClient().dio.httpClientAdapter = adapter;
      cart = CartProvider()
        ..add(_course())
        ..add(_test());
    });

    test('ثبت‌نام فعال + دسترسی زنده → هر دو حذف و یک‌بار اطلاع داده می‌شود',
        () async {
      serve(
        enrollments: [
          {'course': 12, 'status': 'ACTIVE'}
        ],
        accesses: [
          {'test_id': 8, 'access_status': 'COMPLETED'}
        ],
      );

      final dropped = await cart.prunePurchased();

      expect(dropped.map((i) => i.key), ['COURSE:12', 'TEST:8']);
      expect(cart.itemCount, 0);
      expect(cart.takePrunedNotice(), contains('دوره مهارت‌های ارتباطی'));
      expect(cart.takePrunedNotice(), isNull, reason: 'اطلاع یک‌بارمصرف است');
    });

    test('ثبت‌نام لغوشده و دسترسی REVOKED خرید محسوب نمی‌شوند', () async {
      serve(
        enrollments: [
          {'course': 12, 'status': 'CANCELLED'}
        ],
        accesses: [
          {'test_id': 8, 'access_status': 'REVOKED'}
        ],
      );

      expect(await cart.prunePurchased(), isEmpty);
      expect(cart.itemCount, 2);
    });

    test('خطای سرور سبد را نمی‌شکند و هیچ آیتمی حذف نمی‌کند', () async {
      serve(failing: true);

      expect(await cart.prunePurchased(), isEmpty);
      expect(cart.itemCount, 2);
    });
  });

  group('CheckoutProvider — Preview/Order عمومی', () {
    late _FakeAdapter adapter;
    late CheckoutProvider checkout;

    setUp(() {
      FlutterSecureStorage.setMockInitialValues({});
      adapter = _FakeAdapter((o) async => _ok(_pricingJson()));
      ApiClient().dio.httpClientAdapter = adapter;
      checkout = CheckoutProvider();
    });

    test('preview همان payload استاندارد سفارش عمومی را می‌فرستد؛ بدون قیمت',
        () async {
      await checkout.start([_course(), _test()]);

      final body = Map<String, dynamic>.from(
        adapter.calls
            .firstWhere((c) => c.path.endsWith('orders/preview/'))
            .data as Map,
      );
      final items = body['items'] as List;
      expect(items[0], {
        'item_type': 'COURSE',
        'reference_id': 12,
        'quantity': 1,
      });
      expect(items[1], {
        'item_type': 'TEST',
        'reference_id': 8,
        'quantity': 1,
      });
      // #22 — هیچ مبلغ trusted از کلاینت نمی‌رود
      for (final i in items) {
        expect((i as Map).containsKey('amount'), isFalse);
      }
      expect(checkout.pricing?.subtotal, 700000);
      expect(checkout.pricing?.items.length, 2);
      expect(checkout.pricing?.items.first.typeLabel, 'دوره آموزشی');
    });

    test('coupon به preview سرور می‌رود و در همان Preview می‌ماند', () async {
      await checkout.start([_course(), _test()]);
      checkout.applyCoupon('WELCOME20');
      await pumpEventQueue();

      final last = Map<String, dynamic>.from(adapter.calls.last.data as Map);
      expect(last['coupon'], 'WELCOME20');
    });

    test('wallet: مبلغ قابل‌استفاده را Server تعیین می‌کند (#31)', () async {
      adapter.handler = (o) async {
        // GET payments/methods بدنه ندارد — پاسخ pricing خالی می‌دهد
        if (o.data is! Map) return _ok(_pricingJson(walletUsable: 300000));
        final body = Map<String, dynamic>.from(o.data as Map);
        if (body.containsKey('wallet_amount')) {
          return _ok(_pricingJson(
            walletUsable: 300000,
            walletAmount: 300000,
          ));
        }
        return _ok(_pricingJson(walletUsable: 300000));
      };
      await checkout.start([_course(), _test()]);
      checkout.setWalletToggle(true);
      await pumpEventQueue();

      final walletReq = adapter.calls
          .where((c) => c.data is Map)
          .map((c) => Map<String, dynamic>.from(c.data as Map))
          .firstWhere((b) => b.containsKey('wallet_amount'));
      expect(walletReq['wallet_amount'], 300000);
      expect(checkout.pricing?.gatewayAmount, 400000);
    });

    test('wallet: مبلغ جزئی → پرداخت ترکیبی با باقی‌مانده روی درگاه (§128)',
        () async {
      adapter.handler = (o) async {
        if (o.data is! Map) return _ok(_pricingJson(walletUsable: 300000));
        final body = Map<String, dynamic>.from(o.data as Map);
        final w = body['wallet_amount'];
        if (w is num && w > 0) {
          return _ok(_pricingJson(
            walletUsable: 300000,
            walletAmount: w.toInt(),
          ));
        }
        return _ok(_pricingJson(walletUsable: 300000));
      };
      await checkout.start([_course(), _test()]);

      checkout.setWalletAmount(120000);
      await pumpEventQueue();

      final req = adapter.calls
          .where((c) => c.data is Map)
          .map((c) => Map<String, dynamic>.from(c.data as Map))
          .lastWhere((b) => b.containsKey('wallet_amount'));
      expect(req['wallet_amount'], 120000);
      expect(checkout.pricing?.walletAmount, 120000);
      expect(checkout.pricing?.gatewayAmount, 580000);
      expect(checkout.walletFullyCovers, isFalse);
      expect(checkout.payableOnGateway, 580000);
    });

    test('wallet: درخواست بیشتر از سقف سرور clamp می‌شود (§113)', () async {
      adapter.handler = (o) async {
        if (o.data is! Map) return _ok(_pricingJson(walletUsable: 300000));
        final body = Map<String, dynamic>.from(o.data as Map);
        final w = body['wallet_amount'];
        if (w is num && w > 0) {
          return _ok(_pricingJson(
            walletUsable: 300000,
            walletAmount: w.toInt(),
          ));
        }
        return _ok(_pricingJson(walletUsable: 300000));
      };
      await checkout.start([_course(), _test()]);

      checkout.setWalletAmount(900000);
      await pumpEventQueue();

      final req = adapter.calls
          .where((c) => c.data is Map)
          .map((c) => Map<String, dynamic>.from(c.data as Map))
          .lastWhere((b) => b.containsKey('wallet_amount'));
      expect(req['wallet_amount'], 300000);
    });

    test('submit — Order عمومی با آیتم‌های Mixed می‌سازد و درگاه لازم را می‌دهد',
        () async {
      adapter.handler = (o) async {
        if (o.path.endsWith('api/v1/orders/')) {
          return _ok({
            'id': 55,
            'order_number': 'ORD-1',
            'status': 'AWAITING_PAYMENT',
            'subtotal': '700000',
            'payable_amount': '700000',
            'paid_amount': '0',
            'currency': 'IRT',
            'items': const [],
            'buyer': {'type': 'USER', 'id': 1, 'name': 'کاربر'},
            'payment_required': true,
            'payment_id': 77,
            'payment_url': 'https://pay.test/77',
          });
        }
        return _ok(_pricingJson());
      };
      await checkout.start([_course(), _test()]);
      final res = await checkout.submit();
      expect(res.outcome, CheckoutSubmitOutcome.continuePayment);
      expect(res.paymentId, 77);
      expect(res.order?.id, 55);

      final orderBody = Map<String, dynamic>.from(
        adapter.calls
            .lastWhere((c) => c.path.endsWith('api/v1/orders/'))
            .data as Map,
      );
      expect((orderBody['items'] as List).length, 2);
    });

    test('submit با کیف‌پول جزئی — Order wallet_amount و باقی‌مانده به درگاه',
        () async {
      adapter.handler = (o) async {
        if (o.path.endsWith('api/v1/orders/')) {
          return _ok({
            'id': 59,
            'order_number': 'ORD-9',
            'status': 'AWAITING_PAYMENT',
            'subtotal': '700000',
            'payable_amount': '700000',
            'paid_amount': '120000',
            'currency': 'IRT',
            'items': const [],
            'buyer': {'type': 'USER', 'id': 1, 'name': 'کاربر'},
            'payment_required': true,
            'payment_id': 79,
            'payment_url': 'https://pay.test/79',
          });
        }
        final body = o.data;
        if (body is Map && body['wallet_amount'] == 120000) {
          return _ok(_pricingJson(walletUsable: 300000, walletAmount: 120000));
        }
        return _ok(_pricingJson(walletUsable: 300000));
      };
      await checkout.start([_course(), _test()]);
      checkout.setWalletAmount(120000);
      await pumpEventQueue();

      final res = await checkout.submit();
      expect(res.outcome, CheckoutSubmitOutcome.continuePayment);
      expect(res.gatewayAmount, 580000);

      final orderBody = Map<String, dynamic>.from(
        adapter.calls
            .lastWhere((c) => c.path.endsWith('api/v1/orders/'))
            .data as Map,
      );
      expect(orderBody['wallet_amount'], 120000);
    });

    test('§74 — create نشانی بازگشت درگاه را می‌فرستد و اگر نبود حذف می‌کند',
        () async {
      const orderJson = {
        'id': 61,
        'order_number': 'ORD-11',
        'status': 'AWAITING_PAYMENT',
        'subtotal': '700000',
        'payable_amount': '700000',
        'paid_amount': '0',
        'currency': 'IRT',
        'items': [],
        'buyer': {'type': 'USER', 'id': 1, 'name': 'کاربر'},
        'payment_required': true,
        'payment_id': 81,
        'payment_url': 'https://pay.test/81',
      };
      adapter.handler = (o) async => _ok(orderJson);
      final svc = CustomerOrderService();

      await svc.create(
        items: const [],
        gateway: 'test',
        returnUrl: 'http://127.0.0.1:8080/customer-dashboard/purchase-receipt-mobile',
      );
      final withReturn = Map<String, dynamic>.from(
        adapter.calls.last.data as Map,
      );
      expect(withReturn['return_url'],
          'http://127.0.0.1:8080/customer-dashboard/purchase-receipt-mobile');

      await svc.create(items: const [], gateway: 'test');
      final withoutReturn = Map<String, dynamic>.from(
        adapter.calls.last.data as Map,
      );
      expect(withoutReturn.containsKey('return_url'), isFalse);
    });

    test('submit با سفارش صفر-پرداختی درگاه صدا نمی‌زند (#32)', () async {
      adapter.handler = (o) async {
        if (o.path.endsWith('api/v1/orders/')) {
          return _ok({
            'id': 56,
            'order_number': 'ORD-2',
            'status': 'PAID',
            'subtotal': '0',
            'payable_amount': '0',
            'paid_amount': '0',
            'currency': 'IRT',
            'items': const [],
            'buyer': {'type': 'USER', 'id': 1, 'name': 'کاربر'},
            'payment_required': false,
          });
        }
        return _ok(_pricingJson(
          subtotal: 0,
        ));
      };
      await checkout.start([_course().copyWith(displayPrice: 0)]);
      final res = await checkout.submit();
      expect(res.outcome, CheckoutSubmitOutcome.success);
      expect(
        adapter.calls.where((c) => c.path.contains('payments/create')),
        isEmpty,
      );
    });

    test('خطای کسب‌وکاری Preview: آیتم مربوط نامعتبر علامت می‌خورد (#55)',
        () async {
      adapter.handler = (o) async =>
          _err(409, 'COURSE_ALREADY_PURCHASED', 'قبلاً خریده‌اید');
      await checkout.start([_course(), _test()]);
      expect(checkout.errorCode, 'COURSE_ALREADY_PURCHASED');
      expect(
        checkout.itemStatus['COURSE:12'],
        CheckoutItemStatus.purchased,
      );
      expect(checkout.itemStatus['TEST:8'], isNot(CheckoutItemStatus.purchased));
    });

    test('double-submit محافظت می‌شود (#76)', () async {
      adapter.handler = (o) async {
        if (o.path.endsWith('api/v1/orders/')) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          return _ok({
            'id': 57,
            'order_number': 'ORD-3',
            'status': 'AWAITING_PAYMENT',
            'items': const [],
            'buyer': const {},
            'payment_required': true,
            'payment_id': 78,
            'payment_url': 'https://pay.test/78',
          });
        }
        return _ok(_pricingJson());
      };
      await checkout.start([_course()]);
      final a = checkout.submit();
      final b = checkout.submit();
      final results = await Future.wait([a, b]);
      expect(
        results.where((r) => r.outcome == CheckoutSubmitOutcome.busy).length,
        1,
      );
      expect(
        adapter.calls.where((c) => c.path.endsWith('api/v1/orders/')).length,
        1,
      );
    });
  });
}
