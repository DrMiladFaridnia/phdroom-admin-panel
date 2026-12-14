// test/commerce_admin_service_test.dart
//
// Integration/payload tests for the Commerce admin services that were wired to
// the real backend during the frontend→backend connection task.
// Focus (spec §37/#59/#60): the exact paths & query params actually sent, and
// machine-readable error-code extraction — no UI, no guessing.

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/subscription_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/wallet_admin_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/payments_admin_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/orders_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/wheels_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/campaigns_admin_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/discounts_admin_service.dart';

class _FakeAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;
  _FakeAdapter(this.handler);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (requestStream != null) {
      final bytes = await requestStream.fold<List<int>>(
        <int>[],
        (acc, chunk) => acc..addAll(chunk),
      );
      options.extra['body'] = utf8.decode(bytes, allowMalformed: true);
    }
    return handler(options);
  }
}

ResponseBody _json(Object body, [int status = 200]) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

/// Envelope that the Commerce base service unwraps via ResponseHelper.
ResponseBody _ok(Object data) => _json({
      'success': true,
      'status_code': 200,
      'message': 'ok',
      'data': data,
    });

ResponseBody _err(String code, String msg, {int status = 400, Object? data}) =>
    _json({
      'success': false,
      'status_code': status,
      'message': msg,
      'code': code,
      'data': data,
      'errors': {'code': code},
    }, status);

void main() {
  final captured = <RequestOptions>[];

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    captured.clear();
    ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
      captured.add(o);
      return _ok(const {});
    });
  });

  Map<String, dynamic> _sentBody(RequestOptions o) {
    final raw = o.extra['body'] ?? o.data;
    if (raw is String) return jsonDecode(raw) as Map<String, dynamic>;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return const {};
  }

  group('Subscription admin endpoints', () {
    test('plans list hits admin/plans/', () async {
      await SubscriptionAdminService().listPlans();
      expect(captured.single.method, 'GET');
      expect(captured.single.path, 'api/v1/subscriptions/admin/plans/');
    });

    test('usage adjust hits admin/usage/<id>/adjust/ with reason+amount',
        () async {
      await SubscriptionAdminService()
          .adjustUsage(usageSubscriptionId: 42, featureKey: 'messages', amount: 10, reason: 'gift');
      final o = captured.single;
      expect(o.method, 'POST');
      expect(o.path, 'api/v1/subscriptions/admin/usage/42/adjust/');
      expect(_sentBody(o)['reason'], 'gift');
      expect(_sentBody(o)['feature_key'], 'messages');
    });

    test('suspend/resume/cancel share the admin subscription action route',
        () async {
      await SubscriptionAdminService()
          .subscriptionAction(7, 'suspend', reason: 'abuse');
      await SubscriptionAdminService().subscriptionAction(7, 'resume');
      await SubscriptionAdminService()
          .subscriptionAction(7, 'cancel', reason: 'req');
      expect(captured.map((o) => o.path), [
        'api/v1/subscriptions/admin/subscriptions/7/suspend/',
        'api/v1/subscriptions/admin/subscriptions/7/resume/',
        'api/v1/subscriptions/admin/subscriptions/7/cancel/',
      ]);
    });

    test('add-on grant posts subscription_id + plan_id', () async {
      await SubscriptionAdminService()
          .assignAddon(subscriptionId: 5, planId: 9);
      final body = _sentBody(captured.single);
      expect(body['subscription_id'], 5);
      expect(body['plan_id'], 9);
    });

    test('PLAN_IMMUTABLE_AFTER_SALE is surfaced as a machine code', () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        captured.add(o);
        return _err('PLAN_IMMUTABLE_AFTER_SALE', 'immutable',
            status: 409, data: {'locked_fields': ['price']});
      });
      await expectLater(
        SubscriptionAdminService().updatePlan(1, {'price': 2}),
        throwsA(isA<CommerceApiException>()
            .having((e) => e.code, 'code', 'PLAN_IMMUTABLE_AFTER_SALE')),
      );
    });
  });

  group('Wallet admin endpoints', () {
    test('transactions list scopes by wallet id', () async {
      await WalletAdminService().listTransactions(page: 1, walletId: 3);
      expect(captured.single.path, 'api/v1/wallet/admin/transactions/');
      expect(captured.single.queryParameters['wallet'], 3);
    });

    test('adjust is signed, always carries a reason + idempotency key (§17)',
        () async {
      await WalletAdminService().adjust(
          walletId: 8,
          amount: -500,
          reason: 'x',
          idempotencyKey: 'adj-test-1');
      final body = _sentBody(captured.single);
      expect(captured.single.path, 'api/v1/wallet/admin/adjust/');
      expect(body['amount'], -500);
      expect(body['wallet_id'], 8);
      expect(body['reason'], 'x');
      expect(body['idempotency_key'], 'adj-test-1');
    });

    test('setStatus posts to <id>/status/ with reason', () async {
      await WalletAdminService()
          .setStatus(walletId: 4, status: 'BLOCKED', reason: 'abuse');
      final o = captured.single;
      expect(o.method, 'POST');
      expect(o.path, 'api/v1/wallet/admin/4/status/');
      expect(_sentBody(o)['status'], 'BLOCKED');
      expect(_sentBody(o)['reason'], 'abuse');
    });

    test('reverseTransaction posts reason to <id>/reverse/', () async {
      await WalletAdminService()
          .reverseTransaction(txId: 12, reason: 'wrong amount');
      final o = captured.single;
      expect(o.method, 'POST');
      expect(o.path, 'api/v1/wallet/admin/transactions/12/reverse/');
      expect(_sentBody(o)['reason'], 'wrong amount');
    });

    test('transactionsSummary hits summary/ in one request (§74)', () async {
      await WalletAdminService().transactionsSummary();
      expect(captured.single.method, 'GET');
      expect(captured.single.path, 'api/v1/wallet/admin/transactions/summary/');
    });

    test('scope forwards mode + center_id to admin/scope/', () async {
      await WalletAdminService().scope(mode: 'center', centerId: 7);
      final o = captured.single;
      expect(o.method, 'GET');
      expect(o.path, 'api/v1/wallet/admin/scope/');
      expect(o.queryParameters['mode'], 'center');
      expect(o.queryParameters['center_id'], 7);
    });

    test('scope parses the backend aggregate and targets', () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        captured.add(o);
        return _ok({
          'mode': 'region',
          'adjustable': false,
          'wallet': null,
          'region_id': 3,
          'region_name': 'موسسه یک',
          'aggregate': {
            'wallet_count': 2,
            'balance': '550000',
            'blocked_amount': '20000',
            'available_balance': '530000',
          },
          'members': [
            {
              'wallet_id': 11,
              'center_id': 4,
              'center_name': 'مرکز الف',
              'balance': '300000',
              'blocked_amount': '0',
              'available_balance': '300000',
              'status': 'ACTIVE',
            },
          ],
          'targets': [
            {'kind': 'me', 'id': null, 'label': 'کیف پول من'},
            {'kind': 'region', 'id': 3, 'label': 'موسسه یک'},
          ],
        });
      });
      final s = await WalletAdminService().scope(mode: 'region', regionId: 3);
      expect(s.wallet, isNull);
      expect(s.adjustable, isFalse);
      expect(s.aggregate!.balance, 550000);
      expect(s.aggregate!.availableBalance, 530000);
      expect(s.members.single.walletId, 11);
      expect(s.members.single.centerName, 'مرکز الف');
      expect(s.targets.map((t) => t.kind), ['me', 'region']);
    });

    test('org topup posts owner target and parses the gateway payment',
        () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        captured.add(o);
        return _ok({
          'order_id': 88,
          'order_number': 'ORD-88',
          'payable_amount': '500000',
          'status': 'AWAITING_PAYMENT',
          'payment_required': true,
          'payment_id': 12,
          'payment_url': 'https://pay.example/12',
        });
      });
      final r = await WalletAdminService().scopeTopup(
          ownerType: 'center', ownerId: 4, amount: 500000);
      final o = captured.single;
      expect(o.method, 'POST');
      expect(o.path, 'api/v1/wallet/admin/scope/topup/');
      final body = _sentBody(o);
      expect(body['owner_type'], 'center');
      expect(body['owner_id'], 4);
      expect(body['amount'], 500000);
      expect(r.orderId, 88);
      expect(r.paymentId, 12);
      expect(r.paymentUrl, 'https://pay.example/12');
    });

    test('target.can_adjust comes from the backend, not from the UI',
        () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        captured.add(o);
        return _ok({
          'mode': 'center',
          'adjustable': false,
          'wallet': null,
          'aggregate': {
            'wallet_count': 1,
            'balance': '0',
            'blocked_amount': '0',
            'available_balance': '0',
          },
          'members': const [],
          'targets': [
            {'kind': 'me', 'id': null, 'label': 'کیف پول من', 'can_adjust': true},
            {'kind': 'center', 'id': 4, 'label': 'مرکز الف', 'can_adjust': false},
          ],
        });
      });
      final s = await WalletAdminService().scope(mode: 'center', centerId: 4);
      expect(
        {for (final t in s.targets) t.kind: t.canAdjust},
        {'me': true, 'center': false},
      );
    });
  });

  group('مقصد سازمانیِ صفحهٔ ولت (§51/§52)', () {
    Map<String, dynamic> centerScope([int walletId = 63]) => {
          'mode': 'center',
          'adjustable': false,
          'wallet': {
            'id': walletId,
            'owner_type': 'center',
            'owner_id': 4,
            'owner_label': 'مرکز الف',
            'balance': '480000',
            'blocked_amount': '0',
            'available_balance': '480000',
            'currency': 'IRT',
            'status': 'ACTIVE',
          },
          'aggregate': {
            'wallet_count': 1,
            'balance': '480000',
            'blocked_amount': '0',
            'available_balance': '480000',
          },
          'members': const [],
          'targets': const [
            {'kind': 'me', 'id': null, 'label': 'کیف پول من'},
            {'kind': 'center', 'id': 4, 'label': 'مرکز الف'},
          ],
        };

    Map<String, dynamic> pagedTx() => {
          'results': const [
            {
              'id': 5,
              'wallet': 63,
              'amount': '480000',
              'transaction_type': 'CREDIT',
              'category': 'TOPUP',
              'status': 'COMPLETED',
              'created_at': '2026-09-12T10:00:00Z',
            },
          ],
          'count': 1,
          'total_pages': 1,
          'current_page': 1,
          'has_next': false,
          'has_previous': false,
        };

    test('کیف‌پول مرکز از admin/scope خوانده می‌شود، نه از endpoint مشتری',
        () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        captured.add(o);
        return _ok(centerScope());
      });
      final w = await OrgWalletService(mode: 'center', ownerId: 4).myWallet();
      final o = captured.single;
      expect(o.path, 'api/v1/wallet/admin/scope/');
      expect(o.queryParameters['mode'], 'center');
      expect(o.queryParameters['center_id'], 4);
      expect(o.queryParameters.containsKey('region_id'), isFalse);
      expect(w.id, 63);
      expect(w.ownerType, 'center');
    });

    test('تراکنش‌های سازمان فقط به همان wallet_id فیلتر می‌شوند', () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        captured.add(o);
        return _ok(
            o.path.endsWith('transactions/') ? pagedTx() : centerScope(77));
      });
      final s = OrgWalletService(mode: 'region', ownerId: 3);
      await s.myWallet();
      captured.clear();
      final page = await s.transactions(page: 2, type: 'CREDIT');
      final o = captured.single;
      expect(o.path, 'api/v1/wallet/admin/transactions/');
      expect(o.queryParameters['wallet'], 77);
      expect(o.queryParameters['page'], 2);
      expect(o.queryParameters['type'], 'CREDIT');
      expect(page.results.single.id, 5);
    });

    test('شارژ سازمان همان scope/topup با مقصد دامنه است (§51)', () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        captured.add(o);
        return _ok({
          'order_id': 88,
          'order_number': 'ORD-88',
          'payable_amount': '500000',
          'status': 'AWAITING_PAYMENT',
          'payment_required': true,
          'payment_id': 12,
          'payment_url': 'https://pay.example/12',
        });
      });
      final r = await OrgWalletService(mode: 'region', ownerId: 3)
          .topup(amount: 500000);
      final o = captured.single;
      expect(o.method, 'POST');
      expect(o.path, 'api/v1/wallet/admin/scope/topup/');
      final body = _sentBody(o);
      expect(body['owner_type'], 'region');
      expect(body['owner_id'], 3);
      expect(body['amount'], 500000);
      expect(r.paymentId, 12);
    });

    test('اشتراک/قابلیت/سهمیهٔ سازمان از یک درخواست admin/scope می‌آید',
        () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        captured.add(o);
        return _ok({
          'mode': 'center',
          'owner_id': 4,
          'owner_label': 'مرکز الف',
          'subscriptions': [
            {
              'id': 7,
              'plan': 5,
              'plan_title': 'طلایی',
              'status': 'ACTIVE',
              'remaining_days': 10,
            },
          ],
          'features': [
            {
              'code': 'matchmaking.smart_search',
              'title': 'جستجو',
              'remaining': '2',
              'unlimited': false,
            },
          ],
          'usage': [
            {'subscription_id': 7, 'plan': 5, 'usages': const []},
          ],
        });
      });
      final s = OrgSubscriptionService(mode: 'center', ownerId: 4);
      final results = await Future.wait([
        s.mySubscriptions(),
        s.myFeatures(),
        s.myUsage(),
      ]);
      expect(captured.length, 1, reason: 'سه خواندن = یک درخواست');
      final o = captured.single;
      expect(o.path, 'api/v1/subscriptions/admin/scope/');
      expect(o.queryParameters['mode'], 'center');
      expect(o.queryParameters['center_id'], 4);
      expect(
          (results[0] as List<SubscriptionModel>).single.planTitle, 'طلایی');
      expect((results[1] as List<FeatureCatalogItem>).single.code,
          'matchmaking.smart_search');
      expect((results[2] as List<SubscriptionUsageGroupModel>).single
          .subscriptionId, 7);
    });
  });

  group('Payments / refunds admin endpoints', () {
    test('payments list forwards status/type/gateway/q/order', () async {
      await PaymentsAdminService().listPayments(
          page: 2, status: 'PENDING', type: 'GATEWAY', order: 11);
      final o = captured.single;
      expect(o.path, 'api/v1/payments/admin/');
      expect(o.queryParameters['page'], 2);
      expect(o.queryParameters['status'], 'PENDING');
      expect(o.queryParameters['type'], 'GATEWAY');
      expect(o.queryParameters['order'], 11);
    });

    test('refund creation posts amount/destination/reason', () async {
      await PaymentsAdminService().createRefund(
          paymentId: 4, amount: 1000, destination: 'WALLET', reason: 'bad');
      final body = _sentBody(captured.single);
      expect(body['amount'], 1000);
      expect(body['destination'], 'WALLET');
      expect(body['reason'], 'bad');
    });

    test('refunds list can scope by order', () async {
      await PaymentsAdminService().listRefunds(page: 1, order: 21);
      expect(captured.single.queryParameters['order'], 21);
    });
  });

  group('Orders / ops endpoints', () {
    test('fulfillment retry is a POST on the retry route', () async {
      await OrdersAdminService().retryFulfillment(6);
      expect(captured.single.method, 'POST');
      expect(captured.single.path, 'api/v1/orders/6/fulfillment/retry/');
    });

    test('fulfillment failures queue reads the ops list', () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        captured.add(o);
        return _ok(const []);
      });
      await OrdersAdminService().fulfillmentFailures();
      expect(captured.single.path, 'api/v1/ops/fulfillment-failures/');
    });
  });

  group('Wheel + campaign + discount endpoints', () {
    test('spin grant-retry is scoped to the spin id', () async {
      await WheelsAdminService().retryGrant(13);
      expect(captured.single.path, 'api/v1/wheels/spins/13/grant-retry/');
    });

    test('campaign status uses the single set-status route', () async {
      await CampaignsAdminService().setStatus(2, 'pause');
      expect(captured.single.method, isNot(isNull));
      expect(captured.single.path, contains('api/v1/campaigns/admin/'));
    });

    test('discount deactivate is its own endpoint (no physical delete)',
        () async {
      await DiscountsAdminService().deactivate(19);
      expect(captured.single.method, 'POST');
      expect(captured.single.path, contains('19/deactivate/'));
    });
  });

  group('Discount targeting + issuance endpoints', () {
    test('target-kinds carries the selectable options of each target',
        () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        captured.add(o);
        return _ok(const {
          'kinds': [
            {'kind': 'COURSE', 'label': 'دوره', 'pickable': true, 'options': [
              {'value': 6, 'label': 'دوره یک'},
            ]},
          ],
          'categories': [
            {
              'kind': 'COURSE_CATEGORY',
              'label': 'دستهٔ دوره',
              'parent': 'COURSE',
              'pickable': true,
              'options': [
                {'value': 3, 'label': 'برنامه‌نویسی'},
              ],
            },
          ],
        });
      });
      final kinds = await DiscountsAdminService().targetKinds();
      expect(captured.single.path, 'api/v1/discounts/admin/target-kinds/');
      expect(kinds.labelFor('COURSE_CATEGORY'), 'دستهٔ دوره');
      expect(kinds.optionsFor('COURSE_CATEGORY').single.value, 3);
      expect(kinds.selectable.first.kind, 'ALL');
      expect(kinds.isPickable('COURSE_CATEGORY'), isTrue);
      expect(kinds.isPickable('ALL'), isFalse);
    });

    test('audience filters come from the backend registry', () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        captured.add(o);
        return _ok(const [
          {
            'key': 'center_ids',
            'label': 'مرکزها',
            'kind': 'ids',
            'options': true,
          },
          {
            'key': 'verified',
            'label': 'تأییدشده',
            'kind': 'bool',
            'options': false,
          },
        ]);
      });
      final filters = await DiscountsAdminService().audienceFilters();
      expect(
          captured.single.path, 'api/v1/discounts/admin/audience-filters/');
      expect(filters.map((f) => f.key), ['center_ids', 'verified']);
      expect(filters.first.kind, 'ids');
      expect(filters.first.pickable, isTrue);
      expect(filters.last.pickable, isFalse);
    });

    test('taxonomy options hit their own endpoint with q and limit',
        () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        captured.add(o);
        return _ok(const [
          {'value': 12, 'label': 'دورهٔ پایتون'},
        ]);
      });
      final rows = await DiscountsAdminService()
          .taxonomyOptions('COURSE', q: 'پایتون');
      final o = captured.single;
      expect(o.path, 'api/v1/discounts/admin/taxonomy-options/');
      expect(o.queryParameters['kind'], 'COURSE');
      expect(o.queryParameters['q'], 'پایتون');
      expect(o.queryParameters['limit'], 50);
      expect(rows.single.label, 'دورهٔ پایتون');
      expect(rows.single.value, 12);
    });

    test('an empty taxonomy search still asks the server for the first page',
        () async {
      await DiscountsAdminService().taxonomyOptions('COURSE_CATEGORY');
      final o = captured.single;
      expect(o.queryParameters['q'], '');
      expect(o.queryParameters['kind'], 'COURSE_CATEGORY');
    });

    test('audience options carry the filter key of the picker', () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        captured.add(o);
        return _ok(const [
          {'value': 441, 'label': 'سارا ۰۹۱۲'},
        ]);
      });
      final rows = await DiscountsAdminService()
          .audienceOptions('customer_ids', q: '۰۹۱۲');
      final o = captured.single;
      expect(o.path, 'api/v1/discounts/admin/audience-options/');
      expect(o.queryParameters['key'], 'customer_ids');
      expect(o.queryParameters['q'], '۰۹۱۲');
      expect(rows.single.value, 441);
    });

    test('discount list can search and stay on coded coupons', () async {
      await DiscountsAdminService().listDiscounts(q: 'نوروز', couponsOnly: true);
      final o = captured.single;
      expect(o.queryParameters['q'], 'نوروز');
      expect(o.queryParameters['coupons_only'], '1');
    });

    test('batch create posts audience and delivery channels', () async {
      await DiscountsAdminService().createBatch(const {
        'title': 'تولید',
        'discount': 4,
        'audience': {'center_ids': ['7']},
        'random_sample': true,
        'sample_count': 20,
        'send_sms': true,
        'send_in_app': true,
      });
      final o = captured.single;
      final body = _sentBody(o);
      expect(o.method, 'POST');
      expect(o.path, 'api/v1/discounts/admin/batches/');
      expect(body['discount'], 4);
      expect(body['sample_count'], 20);
      expect((body['audience'] as Map)['center_ids'], ['7']);
    });

    test('batch actions keep their own routes', () async {
      await DiscountsAdminService().previewBatch(5);
      await DiscountsAdminService().issueBatch(5);
      await DiscountsAdminService().deliverBatch(5);
      await DiscountsAdminService().cancelBatch(5);
      await DiscountsAdminService().batchGrants(5);
      expect(captured.map((o) => '${o.method} ${o.path}'), [
        'POST api/v1/discounts/admin/batches/5/preview/',
        'POST api/v1/discounts/admin/batches/5/issue/',
        'POST api/v1/discounts/admin/batches/5/deliver/',
        'POST api/v1/discounts/admin/batches/5/cancel/',
        'GET api/v1/discounts/admin/batches/5/grants/',
      ]);
    });

    test('preview reads the capacity guard fields', () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        captured.add(o);
        return _ok(const {
          'total': 120,
          'already_issued': 3,
          'remaining_capacity': 100,
          'shared_public_code': true,
          'sample': [
            {'id': 9, 'name': 'سارا', 'phone': '0912', 'center_id': 7},
          ],
        });
      });
      final p = await DiscountsAdminService().previewBatch(5);
      expect(p.total, 120);
      expect(p.remainingCapacity, 100);
      expect(p.sharedPublicCode, isTrue);
      expect(p.sample.single['name'], 'سارا');
    });

    test('usages list is scoped by discount and status', () async {
      await DiscountsAdminService()
          .listUsages(page: 2, discountId: 8, status: 'REVERSED');
      final o = captured.single;
      expect(o.path, 'api/v1/discounts/admin/usages/');
      expect(o.queryParameters['discount'], 8);
      expect(o.queryParameters['status'], 'REVERSED');
      expect(o.queryParameters['page'], 2);
    });

    test('restore keeps the note and reissue returns the new grant code',
        () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        captured.add(o);
        return _ok(const {
          'id': 77,
          'code': 'NEW-CODE',
          'owner': '09120000000',
          'status': 'ACTIVE',
        });
      });
      await DiscountsAdminService().restoreUsage(3, note: 'پرداخت ناموفق');
      final grant = await DiscountsAdminService().reissueUsage(3, note: 'x');
      expect(captured.map((o) => o.path), [
        'api/v1/discounts/admin/usages/3/restore/',
        'api/v1/discounts/admin/usages/3/reissue/',
      ]);
      expect(_sentBody(captured.first)['note'], 'پرداخت ناموفق');
      expect(grant.code, 'NEW-CODE');
    });

    test('grant revoke is its own route', () async {
      await DiscountsAdminService().revokeGrant(31);
      expect(captured.single.path, 'api/v1/discounts/admin/grants/31/revoke/');
    });

    test('per-person grants list sends only the filters it was given',
        () async {
      await DiscountsAdminService().listGrants(
        page: 2,
        customerId: 41,
        status: 'ACTIVE',
        q: '0912',
      );
      final o = captured.single;
      expect(o.path, 'api/v1/discounts/admin/grants/');
      expect(o.queryParameters, {
        'page': 2,
        'customer': 41,
        'status': 'ACTIVE',
        'q': '0912',
      });

      await DiscountsAdminService().listGrants(userId: 7);
      expect(captured.last.queryParameters, {'page': 1, 'user': 7});
    });

    test('per-person grants read validity from ends_at and is_usable',
        () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        captured.add(o);
        return _json({
          'success': true,
          'status_code': 200,
          'count': 1,
          'total_pages': 1,
          'current_page': 1,
          'results': [
            const {
              'id': 3,
              'code': 'NWRUZ-AB12CD34',
              'discount': 8,
              'discount_title': 'کد نوروز',
              'ends_at': '2026-12-01T10:00:00Z',
              'is_usable': true,
              'customer': 41,
              'owner': 'متقاضی',
              'status': 'ACTIVE',
            },
          ],
        });
      });
      final res = await DiscountsAdminService().listGrants(customerId: 41);
      final g = res.results.single;
      expect(g.code, 'NWRUZ-AB12CD34');
      expect(g.discountTitle, 'کد نوروز');
      expect(g.endsAt, DateTime.utc(2026, 12, 1, 10));
      expect(g.isUsable, isTrue);
    });
  });
}
