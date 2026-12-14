// test/region_entitlement_service_test.dart
//
// قرارداد endpointهای سطح منطقهٔ اشتراک (وتوی ماژول، استخر سهمیه، فضای مرکز):
// مسیر، متد، بدنه و پارامترهای کوئری دقیقاً همان چیزی باشد که بک‌اند
// `subscriptions/api/region_views.py` می‌خواند — و خطای REGION_POOL_EXCEEDED
// با کد ماشین‌خوان به دست UI برسد.

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/subscription_admin_service.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    if (stream != null) {
      final bytes = await stream.fold<List<int>>(
        <int>[],
        (acc, chunk) => acc..addAll(chunk),
      );
      o.extra['body'] = utf8.decode(bytes, allowMalformed: true);
    }
    return handler(o);
  }
}

ResponseBody _json(Object body, [int status = 200]) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );

ResponseBody _ok(Object data) =>
    _json({'success': true, 'status_code': 200, 'message': 'ok', 'data': data});

ResponseBody _err(String code, String msg, {int status = 409}) => _json({
      'success': false,
      'status_code': status,
      'message': msg,
      'errors': {'code': code, 'available': '40'},
    }, status);

void main() {
  final captured = <RequestOptions>[];
  ResponseBody Function(RequestOptions) responder = (_) => _ok(const {});

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    captured.clear();
    responder = (_) => _ok(const {});
    ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
      captured.add(o);
      return responder(o);
    });
  });

  Map<String, dynamic> body(RequestOptions o) {
    final raw = o.extra['body'] ?? o.data;
    if (raw is String) return jsonDecode(raw) as Map<String, dynamic>;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return const {};
  }

  group('region modules', () {
    test('GET reads region info together with the module rows', () async {
      responder = (_) => _ok({
            'region': {'id': 3, 'name': 'موسسهٔ نمونه'},
            'results': [
              {
                'module_id': 7,
                'code_name': 'matchmaking',
                'name': 'همسان‌گزینی',
                'module_type': 'CLOUD',
                'is_purchased': true,
                'is_expired': true,
                'expire_date': '2026-09-01T00:00:00Z',
              },
              {
                'module_id': 8,
                'code_name': 'learning',
                'name': 'آموزش',
                'module_type': 'CLOUD',
                'is_purchased': false,
                'is_expired': false,
                'expire_date': null,
              },
            ],
          });

      final bundle = await SubscriptionAdminService().listRegionModules(3);
      final o = captured.single;
      expect(o.method, 'GET');
      expect(o.path, 'api/v1/subscriptions/regions/3/modules/');
      expect(bundle.regionName, 'موسسهٔ نمونه');
      expect(bundle.modules.length, 2);
      // منقضی = خریداری‌شده ولی قابل استفاده نیست
      expect(bundle.modules.first.isPurchased, isTrue);
      expect(bundle.modules.first.usable, isFalse);
      expect(bundle.purchasedCount, 0);
      expect(bundle.expiredCount, 1);
    });

    test('grant POST sends module id, is_active and omits expire_date when unset',
        () async {
      responder = (_) => _ok({'id': 1, 'created': true});
      await SubscriptionAdminService()
          .setRegionModule(3, module: 7, isActive: false);

      final o = captured.single;
      expect(o.method, 'POST');
      expect(o.path, 'api/v1/subscriptions/regions/3/modules/');
      expect(body(o)['module'], 7);
      expect(body(o)['is_active'], 'false');
      expect(body(o).containsKey('expire_date'), isFalse);
    });

    test('grant POST keeps the existing expiry as an ISO date', () async {
      responder = (_) => _ok({'id': 1, 'created': false});
      await SubscriptionAdminService().setRegionModule(3,
          module: 'matchmaking',
          isActive: true,
          expireDate: DateTime.utc(2026, 12, 5));

      expect(body(captured.single)['expire_date'], '2026-12-05T00:00:00.000Z');
      expect(body(captured.single)['is_active'], 'true');
    });
  });

  group('region quota pool', () {
    test('list pools hits quota-pool/ without a feature param', () async {
      responder = (_) => _ok({
            'region_id': 3,
            'pools': [
              {
                'region_id': 3,
                'feature': 'cloud.storage_gb',
                'purchased': '100',
                'allocated': '60',
                'unallocated': '40',
                'centers': [
                  {
                    'center_id': 11,
                    'center': 'مرکز الف',
                    'quantity': '60',
                    'used': '12.5',
                    'reserved': '0',
                    'remaining': '47.5',
                    'is_active': true,
                  }
                ],
              }
            ],
          });

      final pools = await SubscriptionAdminService().listRegionPools(3);
      final o = captured.single;
      expect(o.method, 'GET');
      expect(o.path, 'api/v1/subscriptions/regions/3/quota-pool/');
      expect(o.queryParameters.containsKey('feature'), isFalse);
      expect(pools.single.feature, 'cloud.storage_gb');
      expect(pools.single.purchased, 100);
      expect(pools.single.unallocated, 40);
      expect(pools.single.centers.single.used, 12.5);
      expect(pools.single.centers.single.remaining, 47.5);
    });

    test('single-feature summary is parsed too', () async {
      responder = (_) => _ok({
            'region_id': 3,
            'feature': 'cloud.storage_gb',
            'purchased': null,
            'allocated': '0',
            'unallocated': null,
            'centers': [],
          });

      final pools = await SubscriptionAdminService()
          .listRegionPools(3, feature: 'cloud.storage_gb');
      expect(captured.single.queryParameters['feature'], 'cloud.storage_gb');
      expect(pools.single.unlimited, isTrue);
      expect(pools.single.free, isNull);
    });

    test('allocate POST sends center_id/feature/quantity', () async {
      responder = (_) => _ok({'id': 4, 'remaining': '40'});
      await SubscriptionAdminService().allocateRegionQuota(
        3,
        centerId: 11,
        feature: 'cloud.storage_gb',
        quantity: 20,
      );

      final o = captured.single;
      expect(o.method, 'POST');
      expect(o.path, 'api/v1/subscriptions/regions/3/quota-pool/');
      expect(body(o)['center_id'], 11);
      expect(body(o)['feature'], 'cloud.storage_gb');
      expect(body(o)['quantity'], '20');
    });

    test('over-allocation surfaces REGION_POOL_EXCEEDED with its code',
        () async {
      responder = (_) => _err('REGION_POOL_EXCEEDED',
          'مجموع تخصیص‌های مراکز نمی‌تواند از سهمیهٔ موسسه بیشتر شود.');

      Object? thrown;
      try {
        await SubscriptionAdminService().allocateRegionQuota(3,
            centerId: 11, feature: 'cloud.storage_gb', quantity: 999);
      } catch (e) {
        thrown = e;
      }
      final err = thrown as CommerceApiException;
      expect(err.code, 'REGION_POOL_EXCEEDED');
      expect(err.details['available'], '40');
      expect(err.message, contains('سهمیه'));
    });
  });

  group('center storage', () {
    test('report parses bytes and the unlimited case', () async {
      responder = (_) => _ok({
            'center_id': 11,
            'used_bytes': 3221225472,
            'files_bytes': 2147483648,
            'record_bytes': 1073741824,
            'quota_bytes': 107374182400,
            'remaining_bytes': 104152956928,
            'within_quota': true,
            'measured_at': '2026-09-21T10:00:00Z',
            'center': {'id': 11, 'name': 'مرکز الف'},
          });

      final model = await SubscriptionAdminService().centerStorage(11);
      final o = captured.single;
      expect(o.method, 'GET');
      expect(o.path, 'api/v1/subscriptions/centers/11/storage/');
      expect(o.queryParameters.containsKey('refresh'), isFalse);
      expect(model.centerName, 'مرکز الف');
      expect(model.usedBytes, 3221225472);
      expect(model.metered, isTrue);
      expect(model.usedRatio, closeTo(0.03, 0.001));
    });

    test('refresh=1 is sent only when asked and null quota means unmetered',
        () async {
      responder = (_) => _ok({
            'center_id': 12,
            'used_bytes': 0,
            'files_bytes': 0,
            'record_bytes': 0,
            'quota_bytes': null,
            'remaining_bytes': null,
            'within_quota': true,
            'measured_at': null,
            'center': {'id': 12, 'name': 'مرکز ب'},
          });

      final model =
          await SubscriptionAdminService().centerStorage(12, refresh: true);
      expect(captured.single.queryParameters['refresh'], '1');
      expect(model.metered, isFalse);
      expect(model.usedRatio, isNull);
    });
  });
}
