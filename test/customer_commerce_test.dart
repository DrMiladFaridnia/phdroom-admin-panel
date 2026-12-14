// test/customer_commerce_test.dart
//
// تست‌های لایه اتصال مشتری Commerce: مدل‌ها، مسیر endpointها،
// استخراج کد خطا، هندلر مشترک، providerها (اشتراک/کیف‌پول/سفارش/گردونه)
// و رفتار quota-exceeded بدون optimistic update (§46).

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/commerce/customer_commerce_providers.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_campaign_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_discount_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_order_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_subscription_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_wallet_service.dart';

class _FakeAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;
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

ResponseBody _ok(Object data, {String message = 'ok'}) =>
    ResponseBody.fromString(
      jsonEncode({
        'success': true,
        'status_code': 200,
        'message': message,
        'data': data,
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

ResponseBody _paged(List<Object> results, int count) => _ok({
      'results': results,
      'count': count,
      'total_pages': (count / 20).ceil().clamp(1, 999),
      'current_page': 1,
      'has_next': count > 20,
      'has_previous': false,
    });

ResponseBody _err(int status, String code, String message) =>
    ResponseBody.fromString(
      jsonEncode({
        'success': false,
        'status_code': status,
        'message': message,
        'data': null,
        'errors': {'code': code},
      }),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

void main() {
  late _FakeAdapter adapter;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    adapter = _FakeAdapter((o) async => _ok(const []));
    ApiClient().dio.httpClientAdapter = adapter;
  });

  group('Models — server is the only source of truth', () {
    test('SubscriptionModel parses trial/grace/remaining from server', () {
      final s = SubscriptionModel.fromJson({
        'id': 1,
        'plan': 5,
        'plan_title': 'طلایی',
        'status': 'TRIAL',
        'trial_ends_at': '2026-09-20T10:00:00Z',
        'grace_ends_at': null,
        'price_paid': '990000',
        'remaining_days': 3,
        'auto_renew': true,
      });
      expect(s.status, 'TRIAL');
      expect(s.pricePaid, 990000);
      expect(s.remainingDays, 3);
      expect(s.trialEndsAt, isNotNull);
      expect(s.autoRenew, isTrue);
    });

    test('UsageModel carries granted/bonus/carry/used/reserved/remaining', () {
      final u = UsageModel.fromJson({
        'id': 9,
        'feature_key': 'matchmaking.smart_search',
        'granted_amount': '20',
        'bonus_amount': '5',
        'carry_over_amount': '1',
        'used_amount': '12',
        'reserved_amount': '1',
        'is_unlimited': false,
        'total_granted': '26',
        'remaining': '13',
        'period_end': '2026-10-01T00:00:00Z',
      });
      expect(u.granted, 20);
      expect(u.bonus, 5);
      expect(u.carryOver, 1);
      expect(u.used, 12);
      expect(u.reserved, 1);
      expect(u.remaining, 13);
      expect(u.isUnlimited, isFalse);
    });

    test('UpgradePreviewModel maps all money fields as strings', () {
      final p = UpgradePreviewModel.fromJson({
        'current_plan_id': 2,
        'current_plan_title': 'پایه',
        'target_plan_id': 4,
        'target_plan_title': 'طلایی',
        'remaining_days': 12,
        'total_days': 30,
        'remaining_value': '200000',
        'target_price': '1000000',
        'discount': '50000',
        'final_upgrade_price': '750000',
      });
      expect(p.remainingValue, 200000);
      expect(p.finalUpgradePrice, 750000);
    });

    test('Pricing/Order/Coupon/Spin envelopes parse', () {
      final pricing = PricingModel.fromJson({
        'subtotal': '1000000',
        'discounts': [
          {'id': 1, 'code': 'X', 'title': 'Y', 'amount': '100000'}
        ],
        'discount_amount': '100000',
        'wallet_amount': '50000',
        'payable_amount': '850000',
      });
      expect(pricing.discounts.single.amount, 100000);
      expect(pricing.payableAmount, 850000);

      final coupon = CouponValidationModel.fromJson({
        'valid': false,
        'discount_amount': '0',
        'message': 'کد منقضی شده است',
      });
      expect(coupon.valid, isFalse);
      expect(coupon.message, contains('منقضی'));

      final spin = SpinResultModel.fromJson({
        'spin_id': 4,
        'segment_id': 2,
        'segment_title': '۲۰٪ تخفیف',
        'reward_type': 'DISCOUNT',
        'reward_display': 'کد تخفیف ۲۰٪',
        'status': 'GRANTED',
        'remaining_spins': {
          'remaining_total': 1,
          'remaining_today': 0,
          'max_total': 3,
          'max_daily': 1,
          'used_total': 2,
        },
      });
      expect(spin.isWin, isTrue);
      expect(spin.granted, isTrue);
      expect(spin.remaining.remainingToday, 0);
    });

    test('FeatureCatalogItem parses interval, unlock time and grantor level', () {
      final later = DateTime.now().add(const Duration(days: 2, hours: 3));
      final f = FeatureCatalogItem.fromJson({
        'code': 'matchmaking.smart_search',
        'title': 'جستجوی هوشمند',
        'feature_type': 'QUOTA',
        'unit': 'TIMES',
        'remaining': '4',
        'min_interval_days': 3,
        'next_available_at': later.toIso8601String(),
        'granted_by': {'level': 'center', 'id': 7},
      });
      expect(f.minIntervalDays, 3);
      expect(f.grantedByLevel, 'center');
      expect(f.onCooldown, isTrue);
      expect(f.cooldownRemaining, isNotNull);
      expect(
          CommerceErrorHandler.durationText(f.cooldownRemaining!), contains('روز'));

      final open = FeatureCatalogItem.fromJson({'code': 'x'});
      expect(open.minIntervalDays, 0);
      expect(open.nextAvailableAt, isNull);
      expect(open.onCooldown, isFalse);
      expect(open.grantedByLevel, '');
    });

    test('Order preview keeps subscription coverage separate from discount',
        () {
      final pricing = PricingModel.fromJson({
        'subtotal': '500000',
        'discount_amount': '50000',
        'coverage_amount': '300000',
        'payable_amount': '150000',
        'items': [
          {
            'item_type': 'COURSE',
            'reference_id': 3,
            'unit_price': '300000',
            'discount_amount': '0',
            'subscription_covered': true,
            'final_price': '0',
          },
          {
            'item_type': 'TEST',
            'reference_id': 8,
            'unit_price': '200000',
            'discount_amount': '50000',
            'subscription_covered': false,
            'final_price': '150000',
          },
        ],
      });
      expect(pricing.coverageAmount, 300000);
      expect(pricing.discountAmount, 50000);
      expect(pricing.items[0].subscriptionCovered, isTrue);
      expect(pricing.items[0].finalPrice, 0);
      expect(pricing.items[1].subscriptionCovered, isFalse);
      expect(pricing.items[1].finalPrice, 150000);
    });

    test('PlanItem parses reset_value and defaults is_active to true', () {
      final item = PlanItemModel.fromJson({
        'item_type': 'FEATURE',
        'feature_key': 'matchmaking.smart_search',
        'value_number': '20',
        'reset_type': 'EVERY_N_DAYS',
        'reset_value': 3,
        'is_active': false,
      });
      expect(item.resetType, 'EVERY_N_DAYS');
      expect(item.resetValue, 3);
      expect(item.isActive, isFalse);
      expect(PlanItemModel.fromJson({'item_type': 'MODULE'}).isActive, isTrue);
    });
  });

  group('Services hit real registered routes', () {
    test('subscription: my / usage / features / upgrade preview', () async {
      final subs = CustomerSubscriptionService();
      adapter = _FakeAdapter((o) async {
        if (o.path.contains('my/usage/')) {
          return _ok([
            {
              'subscription_id': 1,
              'plan': 5,
              'usages': [
                {'id': 1, 'feature_key': 'matchmaking.smart_search', 'remaining': '2'}
              ],
            }
          ]);
        }
        if (o.path.contains('my/features/')) {
          return _ok([
            {'code': 'matchmaking.smart_search', 'title': 'جستجو', 'remaining': '2', 'unlimited': false}
          ]);
        }
        if (o.path.contains('upgrade/preview/')) {
          return _ok({'target_plan_id': 4, 'final_upgrade_price': '750000'});
        }
        return _ok([
          {'id': 1, 'plan': 5, 'plan_title': 'طلایی', 'status': 'ACTIVE', 'remaining_days': 10}
        ]);
      });
      ApiClient().dio.httpClientAdapter = adapter;

      final my = await subs.mySubscriptions();
      expect(my.single.planTitle, 'طلایی');
      final usage = await subs.myUsage();
      expect(usage.single.usages.single.remaining, 2);
      final feats = await subs.myFeatures();
      expect(feats.single.code, 'matchmaking.smart_search');
      final preview = await subs.upgradePreview(1, 4);
      expect(preview.finalUpgradePrice, 750000);

      expect(
        adapter.calls.map((c) => c.path).toList(),
        containsAll(<String>[
          'api/v1/subscriptions/my/',
          'api/v1/subscriptions/my/usage/',
          'api/v1/subscriptions/my/features/',
        ]),
      );
      expect(adapter.calls.last.path, 'api/v1/subscriptions/1/upgrade/preview/');
      expect(adapter.calls.last.data, {'target_plan_id': 4});
    });

    test('purchase + topup + order create payloads match serializer', () async {
      adapter = _FakeAdapter((o) async {
        return _ok({
          'order_id': 12,
          'order_number': 'ORD-12',
          'status': 'AWAITING_PAYMENT',
          'payable_amount': '990000',
          'payment_required': true,
          'payment_id': 3,
          'payment_url': 'https://pay.example/3',
        });
      });
      ApiClient().dio.httpClientAdapter = adapter;

      final res = await CustomerSubscriptionService()
          .purchase(planId: 5, useWallet: true, coupon: 'X');
      expect(res.paymentUrl, isNotEmpty);
      expect(res.paymentId, 3);
      final body = adapter.calls
          .singleWhere(
              (c) => c.path == 'api/v1/subscriptions/purchase/')
          .data as Map;
      expect(body['plan_id'], 5);
      expect(body['use_wallet'], isTrue);
      expect(body['coupon'], 'X');

      await CustomerWalletService().topup(amount: 500000);
      final topupBody = adapter.calls.last.data as Map;
      expect(topupBody['amount'], 500000);
      expect(adapter.calls.last.path, 'api/v1/wallet/topup/');

      await CustomerOrderService().create(items: [
        const OrderItemPayload(
            itemType: 'ADDON', referenceId: 77, quantity: 1),
      ]);
      final created = adapter.calls.last.data as Map;
      final item = (created['items'] as List).single as Map;
      expect(item['item_type'], 'ADDON');
      expect(item['reference_id'], 77);
      expect(adapter.calls.last.path, 'api/v1/orders/');
    });

    test('wallet list/transactions paginate server-side; orders filter status',
        () async {
      adapter = _FakeAdapter((o) async {
        if (o.path == 'api/v1/wallet/') {
          return _ok({
            'id': 1,
            'balance': '450000',
            'blocked_amount': '0',
            'available_balance': '450000',
            'status': 'ACTIVE',
          });
        }
        if (o.path.contains('wallet/transactions/')) {
          return _paged([
            {
              'id': 1,
              'wallet': 1,
              'transaction_type': 'CREDIT',
              'category': 'TOPUP',
              'amount': '100000',
              'balance_before': '350000',
              'balance_after': '450000',
              'status': 'COMPLETED',
              'created_at': '2026-09-10T10:00:00Z',
            }
          ], 41);
        }
        if (o.path.contains('orders/list/')) {
          return _paged([
            {
              'id': 3,
              'order_number': 'ORD-3',
              'status': o.queryParameters['status'] ?? 'PENDING',
              'payable_amount': '250000',
            }
          ], 1);
        }
        return _ok(const []);
      });
      ApiClient().dio.httpClientAdapter = adapter;

      final wallet = await CustomerWalletService().myWallet();
      expect(wallet.availableBalance, 450000);
      final tx = await CustomerWalletService().transactions(page: 2);
      expect(tx.hasNext, isTrue);
      expect(tx.results.single.transactionType, 'CREDIT');

      final orders =
          await CustomerOrderService().list(page: 1, status: 'PAID');
      expect(orders.results.single.status, 'PAID');
      final listCall = adapter.calls
          .firstWhere((c) => c.path.contains('orders/list/'));
      expect(listCall.queryParameters['status'], 'PAID');
    });

    test('coupon validate reads data.valid (invalid = HTTP 200)', () async {
      adapter = _FakeAdapter((o) async => _ok({
            'valid': false,
            'discount_amount': '0',
            'message': 'سقف استفاده پر شده',
          }));
      ApiClient().dio.httpClientAdapter = adapter;
      final r = await CustomerDiscountService().validate(
        code: 'FULL',
        items: const [OrderItemPayload(itemType: 'SUBSCRIPTION', referenceId: 2)],
      );
      expect(r.valid, isFalse);
      expect(r.message, 'سقف استفاده پر شده');
      expect(adapter.calls.single.path, 'api/v1/discounts/validate/');
    });

    test('wheel spin posts idempotency key to real route', () async {
      adapter = _FakeAdapter((o) async => _ok({
            'spin_id': 1,
            'segment_id': 2,
            'segment_title': '۵۰ هزار',
            'reward_type': 'WALLET_CREDIT',
            'reward_display': '۵۰ هزار تومان',
            'status': 'GRANTED',
            'remaining_spins': {
              'remaining_total': 2,
              'remaining_today': 0,
              'max_total': 3,
              'max_daily': 1,
              'used_total': 1,
            },
          }));
      ApiClient().dio.httpClientAdapter = adapter;
      final r = await CustomerCampaignService()
          .spin(wheelId: 4, idempotencyKey: 'abc');
      expect(r.granted, isTrue);
      expect(adapter.calls.single.path, 'api/v1/lucky-wheels/4/spin/');
      expect((adapter.calls.single.data as Map)['idempotency_key'], 'abc');
    });

    test('payment status route + fields', () async {
      adapter = _FakeAdapter((o) async => _ok({
            'payment_id': 3,
            'order_id': 12,
            'status': 'SUCCESSFUL',
            'amount': '990000',
            'paid_at': '2026-09-11T10:00:00Z',
            'tracking_code': 'TRK-TEST-1',
          }));
      ApiClient().dio.httpClientAdapter = adapter;
      final st = await CustomerOrderService().paymentStatus(3);
      expect(st.isPaid, isTrue);
      expect(st.trackingCode, 'TRK-TEST-1');
      expect(adapter.calls.single.path, 'api/v1/payments/3/status/');
    });
  });

  group('Error codes → machine-readable handling (§37/#38/#46)', () {
    test('CommerceApiException carries backend code + handler kindOf', () async {
      final subs = CustomerSubscriptionService();
      adapter = _FakeAdapter((o) async =>
          _err(409, 'SUBSCRIPTION_QUOTA_EXCEEDED', 'سهمیه تمام شده'));
      ApiClient().dio.httpClientAdapter = adapter;

      await expectLater(
        subs.mySubscriptions(),
        throwsA(isA<CommerceApiException>()
            .having((e) => e.code, 'code', 'SUBSCRIPTION_QUOTA_EXCEEDED')),
      );
    });

    test('error-kind mapping covers gates/wallet/wheel/discount', () {
      expect(CommerceErrorHandler.kindOf('SUBSCRIPTION_REQUIRED'),
          CommerceErrorKind.subscriptionGate);
      expect(CommerceErrorHandler.kindOf('SUBSCRIPTION_QUOTA_EXCEEDED'),
          CommerceErrorKind.quotaExceeded);
      expect(CommerceErrorHandler.kindOf('WALLET_INSUFFICIENT_BALANCE'),
          CommerceErrorKind.walletInsufficient);
      expect(CommerceErrorHandler.kindOf('DISCOUNT_USAGE_LIMIT_REACHED'),
          CommerceErrorKind.discountInvalid);
      expect(CommerceErrorHandler.kindOf('WHEEL_SPIN_LIMIT_REACHED'),
          CommerceErrorKind.wheelLimit);
      expect(CommerceErrorHandler.kindOf('PAYMENT_VERIFY_FAILED'),
          CommerceErrorKind.paymentFailed);
      expect(CommerceErrorHandler.kindOf('ORDER_EXPIRED'),
          CommerceErrorKind.orderExpired);
      expect(CommerceErrorHandler.fallbackMessage('WALLET_INSUFFICIENT_BALANCE'),
          contains('موجودی'));
    });

    test('entitlement codes map to their own kinds, not generic', () {
      expect(CommerceErrorHandler.kindOf('SUBSCRIPTION_COOLDOWN'),
          CommerceErrorKind.cooldown);
      expect(CommerceErrorHandler.kindOf('PROFILE_PHOTO_NOT_GRANTED'),
          CommerceErrorKind.subscriptionGate);
      expect(CommerceErrorHandler.kindOf('CERTIFICATE_NOT_GRANTED'),
          CommerceErrorKind.subscriptionGate);
      expect(CommerceErrorHandler.kindOf('AUTO_RENEW_NOT_ALLOWED'),
          CommerceErrorKind.autoRenewDenied);
      expect(CommerceErrorHandler.kindOf('AUTO_RENEW_NOT_AVAILABLE'),
          CommerceErrorKind.autoRenewDenied);
      expect(CommerceErrorHandler.kindOf('SUBSCRIPTION_OUT_OF_SCOPE'),
          CommerceErrorKind.scopeDenied);

      const generic = 'خطایی رخ داد. لطفاً دوباره تلاش کنید.';
      for (final code in const [
        'SUBSCRIPTION_COOLDOWN',
        'PROFILE_PHOTO_NOT_GRANTED',
        'AUTO_RENEW_NOT_ALLOWED',
        'SUBSCRIPTION_OUT_OF_SCOPE',
      ]) {
        expect(CommerceErrorHandler.fallbackMessage(code), isNot(generic),
            reason: code);
      }
    });

    test('cooldown details carry next_available_at and a Persian label', () {
      final due = DateTime.now().add(const Duration(days: 1, hours: 2));
      final e = CommerceApiException(
        code: 'SUBSCRIPTION_COOLDOWN',
        message: 'فاصلهٔ مجاز هنوز نگذشته است.',
        details: {'next_available_at': due.toIso8601String(), 'feature': 'x'},
      );
      expect(CommerceErrorHandler.nextAvailableAt(e), isNotNull);
      expect(CommerceErrorHandler.nextAvailableAt(e)!.isAfter(DateTime.now()),
          isTrue);
      expect(
          CommerceErrorHandler.durationText(const Duration(days: 2, hours: 5)),
          '۲ روز و ۵ ساعت');
      expect(CommerceErrorHandler.durationText(const Duration(hours: 3)),
          '۳ ساعت');
      expect(
          CommerceErrorHandler.durationText(const Duration(minutes: 45)), '۴۵ دقیقه');
      expect(CommerceErrorHandler.nextAvailableAt(
              CommerceApiException(code: 'X', message: '')),
          isNull);
    });

    test('upgrade not-allowed surfaces code without breaking envelope',
        () async {
      adapter = _FakeAdapter((o) async =>
          _err(409, 'SUBSCRIPTION_DOWNGRADE_NOT_ALLOWED', 'امکان تنزل نیست'));
      ApiClient().dio.httpClientAdapter = adapter;
      try {
        await CustomerSubscriptionService().upgrade(1, 2);
        fail('should throw');
      } on CommerceApiException catch (e) {
        expect(e.code, 'SUBSCRIPTION_DOWNGRADE_NOT_ALLOWED');
        expect(CommerceErrorHandler.kindOf(e.code),
            CommerceErrorKind.upgradeNotAllowed);
      }
    });
  });

  group('Providers — refresh-limited, no optimistic updates (§45/#46)', () {
    test('WalletProvider.load fills from server; failure keeps last data',
        () async {
      adapter = _FakeAdapter((o) async {
        if (o.path == 'api/v1/wallet/') {
          return _ok({'id': 1, 'balance': '300000', 'available_balance': '300000'});
        }
        if (o.path.contains('wallet/transactions/')) {
          return _paged([
            {'id': 1, 'wallet': 1, 'amount': '1000', 'transaction_type': 'CREDIT'}
          ], 1);
        }
        return _ok(const {});
      });
      ApiClient().dio.httpClientAdapter = adapter;
      final p = WalletProvider();
      await p.load();
      expect(p.wallet?.availableBalance, 300000);
      expect(p.transactions, hasLength(1));

      adapter = _FakeAdapter((o) async => _err(500, 'SERVER_ERROR', 'خطا'));
      ApiClient().dio.httpClientAdapter = adapter;
      await p.load(force: true);
      expect(p.wallet?.availableBalance, 300000); // حفظ داده قبلی
      expect(p.state.error, isNotEmpty);
    });

    test('SubscriptionProvider computes usage map + smartSearchRemaining',
        () async {
      adapter = _FakeAdapter((o) async {
        if (o.path.contains('my/usage/')) {
          return _ok([
            {
              'subscription_id': 7,
              'plan': 5,
              'usages': [
                {
                  'id': 1,
                  'feature_key': 'matchmaking.smart_search',
                  'granted_amount': '20',
                  'used_amount': '18',
                  'reserved_amount': '0',
                  'bonus_amount': '0',
                  'carry_over_amount': '0',
                  'total_granted': '20',
                  'remaining': '2',
                  'is_unlimited': false,
                }
              ],
            }
          ]);
        }
        if (o.path.contains('my/features/')) {
          return _ok(const []);
        }
        return _ok([
          {'id': 7, 'plan': 5, 'plan_title': 'طلایی', 'status': 'ACTIVE', 'remaining_days': 9}
        ]);
      });
      ApiClient().dio.httpClientAdapter = adapter;
      final p = SubscriptionProvider();
      await p.load();
      expect(p.primary?.planTitle, 'طلایی');
      expect(p.usageByFeature['matchmaking.smart_search']?.remaining, 2);
      expect(p.smartSearchRemaining, 2);
    });

    test('SubscriptionProvider.capability reads the chain catalog, not just usage',
        () async {
      final due = DateTime.now().add(const Duration(days: 1, hours: 6));
      adapter = _FakeAdapter((o) async {
        if (o.path.contains('my/usage/')) {
          return _ok([
            {
              'subscription_id': 7,
              'plan': 5,
              'usages': [
                {
                  'id': 1,
                  'feature_key': 'matchmaking.smart_search',
                  'remaining': '2',
                  'is_unlimited': false,
                }
              ],
            }
          ]);
        }
        if (o.path.contains('my/features/')) {
          return _ok([
            {
              'code': 'matchmaking.smart_search',
              'title': 'جستجوی هوشمند',
              'remaining': '4',
              'unlimited': false,
              'min_interval_days': 3,
              'next_available_at': due.toIso8601String(),
              'granted_by': {'level': 'center', 'id': 3},
            },
            {
              'code': 'matchmaking.profile_photo',
              'title': 'تصویر پروفایل',
              'unlimited': true,
              'granted_by': {'level': 'region', 'id': 1},
            },
          ]);
        }
        return _ok([
          {'id': 7, 'plan': 5, 'plan_title': 'طلایی', 'status': 'ACTIVE'}
        ]);
      });
      ApiClient().dio.httpClientAdapter = adapter;
      final p = SubscriptionProvider();
      await p.load();

      final ent = p.capability('matchmaking.smart_search');
      expect(ent.granted, isTrue);
      expect(ent.grantedByLevel, 'center');
      expect(ent.minIntervalDays, 3);
      expect(ent.onCooldown, isTrue);
      expect(ent.verdict, CommerceGateVerdict.cooldown);
      // کاتالوگ زنجیره مرجع است، نه usage اشتراک اصلی
      expect(ent.remaining, 4);
      expect(p.smartSearchRemaining, 4);

      final photo = p.capability('matchmaking.profile_photo');
      expect(photo.granted, isTrue);
      expect(photo.unlimited, isTrue);
      expect(photo.remaining, isNull);
      expect(photo.exhausted, isFalse);
      expect(photo.verdict, CommerceGateVerdict.usable);

      final none = p.capability('commerce.certificate');
      expect(none.granted, isFalse);
      expect(none.verdict, CommerceGateVerdict.notGranted);
    });

    test('OrdersProvider status filter triggers server query', () async {
      adapter = _FakeAdapter((o) async {
        return _paged([
          {
            'id': 1,
            'order_number': 'ORD-1',
            'status': o.queryParameters['status'] ?? 'PENDING',
          }
        ], 1);
      });
      ApiClient().dio.httpClientAdapter = adapter;
      final p = OrdersProvider();
      await p.load();
      p.statusFilter = 'PAID';
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(p.orders.single.status, 'PAID');
      final statuses = adapter.calls
          .map((c) => c.queryParameters['status'])
          .toList();
      expect(statuses, contains('PAID'));
    });

    test('WheelProvider.spin failure keeps state; success stores server result',
        () async {
      adapter = _FakeAdapter((o) async {
        if (o.path.contains('/spin/')) {
          return _err(409, 'WHEEL_DAILY_LIMIT_REACHED', 'سقف روزانه');
        }
        if (o.path.contains('lucky-wheels/active/')) {
          return _ok([
            {'id': 1, 'title': 'گردونه', 'segments': []}
          ]);
        }
        return _ok({'id': 1, 'title': 'گردونه'});
      });
      ApiClient().dio.httpClientAdapter = adapter;
      final p = WheelProvider();
      await p.load();
      expect(p.wheel?.title, 'گردونه');
      final res = await p.spin();
      expect(res.ok, isFalse);
      expect(res.code, 'WHEEL_DAILY_LIMIT_REACHED');
      expect(p.canSpin, isFalse); // remaining هنوز صفر
      expect(p.sessionResults, isEmpty);

      adapter = _FakeAdapter((o) async => _ok({
            'spin_id': 9,
            'segment_id': 1,
            'segment_title': 'جایزه',
            'reward_type': 'WALLET_CREDIT',
            'reward_display': '۱۰۰۰۰۰ تومان',
            'status': 'GRANTED',
            'remaining_spins': {
              'remaining_total': 5,
              'remaining_today': 1,
              'max_total': 10,
              'max_daily': 2,
              'used_total': 5,
            },
          }));
      ApiClient().dio.httpClientAdapter = adapter;
      final ok = await p.spin();
      expect(ok.ok, isTrue);
      expect(p.remaining.remainingToday, 1);
      expect(p.sessionResults, hasLength(1));
      expect(p.canSpin, isTrue);
    });

    test('CampaignsProvider parses active campaigns', () async {
      adapter = _FakeAdapter((o) async => _ok([
            {
              'id': 2,
              'code': 'AUT',
              'title': 'کمپین پاییز',
              'description': 'توضیح',
              'campaign_type': 'LUCKY_WHEEL',
              'starts_at': '2026-09-01T00:00:00Z',
              'ends_at': '2026-10-01T00:00:00Z',
              'status': 'ACTIVE',
            }
          ]));
      ApiClient().dio.httpClientAdapter = adapter;
      final p = CampaignsProvider();
      await p.load();
      expect(p.campaigns.single.campaignType, 'LUCKY_WHEEL');
      expect(p.campaigns.single.description, 'توضیح');
      expect(adapter.calls.single.path, 'api/v1/campaigns/active/');
    });
  });

  // ============================================================
  // Self-service endpoints: auto-renew / available discounts / my spins
  // ============================================================
  group('Self-service endpoints', () {
    test('toggleAutoRenew posts to auto-renew path and parses result',
        () async {
      adapter = _FakeAdapter((o) async {
        expect(o.path, 'api/v1/subscriptions/7/auto-renew/');
        expect((o.data as Map)['auto_renew'], true);
        return _ok({
          'id': 7,
          'plan_id': 2,
          'plan_code': 'TST_GOLD',
          'status': 'ACTIVE',
          'auto_renew': true,
          'starts_at': '2026-09-01T00:00:00Z',
          'ends_at': '2026-10-01T00:00:00Z',
        });
      });
      ApiClient().dio.httpClientAdapter = adapter;
      final s = await CustomerSubscriptionService().toggleAutoRenew(7, true);
      expect(s.autoRenew, isTrue);
    });

    test('availableDiscounts lists parsed models', () async {
      adapter = _FakeAdapter((o) async {
        expect(o.path, 'api/v1/discounts/available/');
        return _ok([
          {
            'id': 15,
            'title': 'کوپن پاییز',
            'code': 'AUT20',
            'discount_type': 'PERCENT',
            'value': '20',
            'max_amount': '50000',
            'min_order_amount': '100000',
            'starts_at': '2026-09-01T00:00:00Z',
            'ends_at': '2026-10-01T00:00:00Z',
            'usage_limit': null,
            'per_customer_limit': 1,
            'first_purchase_only': false,
            'target_type': 'SUBSCRIPTION',
            'target_id': null,
            'audience_type': 'CUSTOMER',
            'priority': 10,
            'is_stackable': false,
            'stack_group': null,
            'is_automatic': false,
            'is_active': true,
          }
        ]);
      });
      ApiClient().dio.httpClientAdapter = adapter;
      final list = await CustomerDiscountService().availableDiscounts();
      expect(list.single.code, 'AUT20');
      expect(list.single.discountType, 'PERCENT');
    });

    test('mySpins paginates with wrapper data key', () async {
      adapter = _FakeAdapter((o) async {
        expect(o.path, 'api/v1/lucky-wheels/spins/my/');
        return _paged([
          {
            'id': 16,
            'wheel': 7,
            'wheel_title': 'گردونه پاییز',
            'segment_title': 'شارژ کیف پول',
            'reward_type': 'WALLET_CREDIT',
            'status': 'GRANTED',
            'spun_at': '2026-09-14T10:00:00Z',
            'reward_granted_at': '2026-09-14T10:00:01Z',
          }
        ], 41);
      });
      ApiClient().dio.httpClientAdapter = adapter;
      final p = await CustomerCampaignService().mySpins(page: 2);
      expect(p.count, 41);
      expect(p.hasNext, isTrue);
      expect(p.results.single.segmentTitle, 'شارژ کیف پول');
    });
  });
}
