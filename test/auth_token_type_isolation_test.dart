// test/auth_token_type_isolation_test.dart
//
// تفکیک توکن دو نوع حساب — نشست «متقاضی مشخص نیست»:
// کلیدِ خالیِ یک نوع حساب هرگز با توکن نوعِ دیگر پر نمی‌شود، وگرنه درخواستِ
// self-service مشتری با توکن ادمین می‌رود و سرور CUSTOMER_REQUIRED می‌دهد.

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_admin_app/shared/_host/app/services/storage_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/interceptors/auth_interceptor.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.statusCode);

  final int statusCode;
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
    return ResponseBody.fromString(
      jsonEncode({'success': false, 'status_code': statusCode, 'message': 'x'}),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

Future<void> _seed(Map<String, String> values) async {
  final storage = StorageService();
  for (final key in [
    'user_type',
    'access_token',
    'refresh_token',
    'customer_access_token',
    'customer_refresh_token',
  ]) {
    await storage.delete(key);
  }
  for (final e in values.entries) {
    await storage.write(e.key, e.value);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final storage = StorageService();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  group('گرفتن توکن فقط از کلیدِ همان نوع حساب', () {
    test('مشتری با توکن خالی، توکن ادمین را قرض نمی‌گیرد', () async {
      await _seed({
        'user_type': 'customer',
        'access_token': 'STAFF-ACCESS',
        'refresh_token': 'STAFF-REFRESH',
      });

      expect(await storage.getAccessToken(), isNull);
      expect(await storage.getRefreshToken(), isNull);
    });

    test(
      'مشتریِ لاگین‌شده، با وجود توکن ادمین در حافظه، توکن خودش را می‌دهد',
      () async {
        await _seed({
          'user_type': 'customer',
          'access_token': 'STAFF-ACCESS',
          'customer_access_token': 'CUSTOMER-ACCESS',
        });

        expect(await storage.getAccessToken(), 'CUSTOMER-ACCESS');
      },
    );

    test('ادمین هم توکن مشتری را جای خودش برنمی‌دارد', () async {
      await _seed({
        'user_type': 'staff',
        'customer_access_token': 'CUSTOMER-ACCESS',
      });

      expect(await storage.getAccessToken(), isNull);
      expect(await storage.getRefreshToken(), isNull);
    });

    test('pre_auth روی کلید مشتری می‌نشیند (همان مسیر verify-otp)', () async {
      await _seed({
        'user_type': 'pre_auth',
        'access_token': 'STAFF-ACCESS',
        'customer_access_token': 'PRE-AUTH-ACCESS',
      });

      expect(await storage.getAccessToken(), 'PRE-AUTH-ACCESS');
    });
  });

  test(
    '401 مشتری بدون refresh: تلاش refresh نمی‌شود و توکن ادمین جایگزین نمی‌شود',
    () async {
      await _seed({
        'user_type': 'customer',
        'access_token': 'STAFF-ACCESS',
        'refresh_token': 'STAFF-REFRESH',
        'customer_access_token': 'CUSTOMER-ACCESS',
      });

      final adapter = _StubAdapter(401);
      late final Dio dio;
      dio = Dio(BaseOptions(baseUrl: 'http://api.test/'))
        ..httpClientAdapter = adapter
        ..interceptors.add(AuthInterceptor(storage, client: () => dio));

      DioException? error;
      try {
        await dio.get('api/v1/subscriptions/purchase/');
      } on DioException catch (e) {
        error = e;
      }

      expect(error?.response?.statusCode, 401);
      expect(
        adapter.calls.map((c) => c.path),
        isNot(contains(contains('token/refresh'))),
      );
      // درخواست اصلی باید با توکن مشتری رفته باشد، نه توکن ادمین.
      expect(
        adapter.calls.single.headers['Authorization'],
        'Bearer CUSTOMER-ACCESS',
      );
      // و بعد از خطا هم کلید مشتری همان توکن خودش باشد.
      expect(await storage.getAccessToken(), 'CUSTOMER-ACCESS');
    },
  );
}
