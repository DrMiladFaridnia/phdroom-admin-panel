// test/lesson_stream_repository_test.dart
//
// تست دریافت آدرس پخش امضاشده و نگاشت خطاهای دسترسی:
//  • مسیر درخواست: GET /course/enrollments/{e}/stream-url/{f}/
//  • پاکت {success,data} و پاسخ flat (اینترسپتور بازشده) هر دو پذیرفته
//  • کدهای ماشین‌خوان بک‌اند → وضعیت‌های فارسی (قفل/انقضا/لغو/401/403/404)
//  • races: invalidate/فراخوانی تازه، پاسخ درخواست بی‌اعتبار → stale
//  • هیچ URL/توکن/متن فنی در پیام خروجی نفوذ نمی‌کند

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/course/services/course_service.dart';
import 'package:smart_admin_app/shared/course/widgets/course_lesson_player/lesson_stream_repository.dart';
import 'package:smart_admin_app/shared/course/widgets/course_lesson_player/player_error_messages.dart';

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
    return handler(options);
  }
}

ResponseBody _jsonBody(Map<String, dynamic> payload, int status) =>
    ResponseBody.fromString(
      jsonEncode(payload),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

/// پاسخ موفقیت بک‌اند: {success,status_code,message,data:{url,expires_in}}
ResponseBody _streamOk(String url, {Object expiresIn = 600}) => _jsonBody({
  'success': true,
  'status_code': 200,
  'message': 'ok',
  'data': {'url': url, 'expires_in': expiresIn},
}, 200);

/// 4xx با کد دسترسی (دقیقاً قالب course/api/media_stream.py)
ResponseBody _denied(int status, Map<String, dynamic> errors) => _jsonBody({
  'success': false,
  'status_code': status,
  'message': errors['detail']?.toString() ?? 'دسترسی مجاز نیست',
  'errors': errors,
}, status);

/// سرویس stub برای تست‌های بدون شبکهٔ واقعی
class _StubService extends CourseService {
  _StubService(this._impl);

  final Future<Map<String, dynamic>> Function() _impl;
  final List<int> callOrder = [];
  int calls = 0;

  Completer<void>? gate;

  @override
  Future<Map<String, dynamic>> getLessonStreamUrl({
    required int enrollmentId,
    required int fileId,
  }) async {
    calls++;
    callOrder.add(calls);
    final g = gate;
    if (g != null) await g.future;
    return _impl();
  }
}

LessonStreamRepository _repo(CourseService service) =>
    LessonStreamRepository(service: service, enrollmentId: 3, fileId: 21);

void main() {
  final captured = <RequestOptions>[];

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    captured.clear();
  });

  group('استریم — قرارداد درخواست', () {
    test('مسیر GET درست با پاکت استاندارد', () async {
      const signed = '/media/stream/abc123XYZ';
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        captured.add(o);
        return _streamOk(signed);
      });
      final r = await _repo(CourseService()).fetch();
      expect(r.failure, isNull);
      expect(captured.single.method, 'GET');
      expect(
        captured.single.uri.path,
        endsWith('/course/enrollments/3/stream-url/21/'),
      );
      expect(r.info!.absoluteUrl, '${AppConfig.apiBaseUrl}$signed');
      expect(r.info!.isExpired, isFalse);
    });

    test('پاسخ flat (پاکت‌بازشده) هم تفسیر می‌شود', () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        return _jsonBody({
          'url': '/media/stream/flat-token',
          'expires_in': 900,
        }, 200);
      });
      final r = await _repo(CourseService()).fetch();
      expect(r.info!.absoluteUrl, endsWith('/media/stream/flat-token'));
      final untilExpiry = r.info!.expiresAt
          .difference(DateTime.now())
          .inSeconds;
      expect(untilExpiry, inInclusiveRange(890, 900));
      // ۹۰۰ ثانیه → «نزدیک انقضا» نیست
      expect(r.info!.needsRefresh, isFalse);
    });

    test('expires_in رشته‌ای و غایب با پیش‌فرض ۶۰۰', () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter(
        (o) async => _streamOk('/media/stream/x', expiresIn: '45'),
      );
      final r = await _repo(CourseService()).fetch();
      final secs = r.info!.expiresAt.difference(DateTime.now()).inSeconds;
      expect(secs, inInclusiveRange(35, 45));
      // ۴۵ ثانیه با حاشیهٔ ۶۰ → باید همین حالا نیازمند تمدید بداند
      expect(r.info!.needsRefresh, isTrue);
    });

    test('url خالی از سرویس → شکست بازیافتنی، بدون تلاش پخش', () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter(
        (o) async => _streamOk(''),
      );
      final r = await _repo(CourseService()).fetch();
      expect(r.info, isNull);
      expect(r.failure!.retryable, isTrue);
    });

    test('پاکت موفق ولی مسیر نامعتبر → STREAM_INVALID', () async {
      final service = _StubService(
        () async => {
          'success': true,
          'data': {'url': '', 'expires_in': 600},
        },
      );
      final r = await _repo(service).fetch();
      expect(r.info, isNull);
      expect(r.failure!.code, 'STREAM_INVALID');
      expect(r.failure!.retryable, isTrue);
    });
  });

  group('استریم — نگاشت خطاهای دسترسی', () {
    test('LESSON_LOCKED (403) → قفل جلسه', () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter(
        (o) async =>
            _denied(403, {'code': 'LESSON_LOCKED', 'detail': 'جلسه قفل است'}),
      );
      final r = await _repo(CourseService()).fetch();
      expect(r.failure!.code, 'LESSON_LOCKED');
      expect(r.failure!.isLocked, isTrue);
      expect(r.failure!.message, contains('قفل'));
    });

    test('ACCESS_EXPIRED و ACCESS_REVOKED → دسترسی مردود', () async {
      for (final code in ['ACCESS_EXPIRED', 'ACCESS_REVOKED']) {
        ApiClient().dio.httpClientAdapter = _FakeAdapter(
          (o) async => _denied(403, {'code': code, 'detail': 'x'}),
        );
        final r = await _repo(CourseService()).fetch();
        expect(r.failure!.code, code);
        expect(r.failure!.isAccessDenied, isTrue);
        expect(r.failure!.retryable, isFalse);
      }
    });

    test('401/403/404 بدون errors.code از statusCode حدس زده می‌شود', () async {
      final cases = {
        401: 'AUTH_REQUIRED',
        403: 'ACCESS_REVOKED',
        404: 'ENROLLMENT_NOT_FOUND',
      };
      for (final entry in cases.entries) {
        ApiClient().dio.httpClientAdapter = _FakeAdapter(
          (o) async => _jsonBody({'success': false, 'message': 'x'}, entry.key),
        );
        final r = await _repo(CourseService()).fetch();
        expect(r.failure!.code, entry.value, reason: 'status ${entry.key}');
      }
    });

    test('پیام سرور حاوی URL پاک‌سازی می‌شود', () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter(
        (o) async => _jsonBody({
          'success': false,
          'message':
              'invalid stream http://192.168.1.203:8095/media/stream/TOKEN-SECRET',
        }, 400),
      );
      final r = await _repo(CourseService()).fetch();
      expect(r.failure!.message, isNot(contains('TOKEN-SECRET')));
      expect(r.failure!.message, contains('[نشانی حذف شد]'));
    });

    test('خطای ترنسپورت → NETWORK بدون افشای متن خام', () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        throw DioException(
          requestOptions: o,
          type: DioExceptionType.connectionError,
          error: 'SocketException: Failed host lookup: 192.168.1.203',
        );
      });
      final r = await _repo(CourseService()).fetch();
      expect(r.failure!.code, 'NETWORK');
      expect(r.failure!.message, contains('اتصال'));
      expect(r.failure!.message, isNot(contains('SocketException')));
      expect(r.failure!.message, isNot(contains('192.168')));
    });
  });

  group('استریم —race و لغو', () {
    test('invalidate → نتیجهٔ در پرواز stale برمی‌گردد', () async {
      final gate = Completer<void>();
      final service = _StubService(
        () async => {
          'success': true,
          'data': {'url': '/media/stream/t1', 'expires_in': 600},
        },
      )..gate = gate;
      final repo = _repo(service);
      final first = repo.fetch();
      repo.invalidate();
      gate.complete();
      final r = await first;
      expect(r.stale, isTrue);
      expect(r.info, isNull);
      expect(r.failure, isNull);
    });

    test('fetch تازه، پاسخ fetch قبلی را بی‌اعتبار می‌کند', () async {
      final gate = Completer<void>();
      final service = _StubService(
        () async => {
          'success': true,
          'data': {'url': '/media/stream/t2', 'expires_in': 600},
        },
      )..gate = gate;
      final repo = _repo(service);
      final old = repo.fetch();
      gate.complete();
      final newer = await repo.fetch();
      final stale = await old;
      expect(stale.stale, isTrue);
      expect(newer.info, isNotNull);
      expect(service.calls, 2);
    });

    test('قطع ترنسپورت (بدون status) → NETWORK نه UNKNOWN', () async {
      final service = _StubService(() async => {'statusCode': null});
      final r = await _repo(service).fetch();
      expect(r.failure!.code, 'NETWORK');
      expect(r.failure!.message, contains('اتصال اینترنت'));
    });
  });

  group('ترجمهٔ خطا — PlayerErrorMessages', () {
    test('کدهای شناخته‌شده پیام فارسی اختصاصی می‌گیرند', () {
      const codes = {
        'LESSON_LOCKED': 'قفل',
        'ACCESS_REVOKED': 'فعال نیست',
        'ACCESS_EXPIRED': 'پایان یافته',
        'SUBSCRIPTION_REQUIRED': 'اشتراک',
        'VIDEO_NOT_FOUND': 'ویدئو',
      };
      for (final entry in codes.entries) {
        final f = PlayerErrorMessages.fromErrorCode(entry.key);
        expect(f.code, entry.key);
        expect(f.message, contains(entry.value), reason: entry.key);
      }
    });

    test('کدهای بازیافتنی retryable و بقیه نیستند', () {
      expect(
        PlayerErrorMessages.fromErrorCode('AUTH_REQUIRED').retryable,
        isTrue,
      );
      expect(
        PlayerErrorMessages.fromErrorCode('STREAM_EXPIRED').retryable,
        isTrue,
      );
      expect(
        PlayerErrorMessages.fromErrorCode('ACCESS_REVOKED').retryable,
        isFalse,
      );
    });

    test('کد ناشناس با پیام سرور → پاک‌سازی‌شده و کوتاه', () {
      final long = 'x' * 300;
      final f = PlayerErrorMessages.fromErrorCode(
        'WEIRD',
        fallbackMessage: long,
      );
      expect(f.code, 'WEIRD');
      expect(f.message.length, lessThanOrEqualTo(161));
      expect(f.retryable, isTrue);
    });

    test('null/خالی → پیام عمومی فارسی با کد UNKNOWN', () {
      final f = PlayerErrorMessages.fromErrorCode(null, fallbackMessage: '  ');
      expect(f.code, 'UNKNOWN');
      expect(f.message, contains('تلاش'));
    });
  });
}
