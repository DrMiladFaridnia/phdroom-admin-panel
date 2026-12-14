// test/course_my_enrollment_empty_test.dart
//
// رگرسیون «enrollments/0 → 401»: وقتی دوره ثبت‌نامی ندارد، بک‌اند
// {success:true, data:null} می‌دهد و اینترسپتور چون data تهی است پاکت را باز
// نمی‌کند؛ getMyEnrollment باید همان را «بدون ثبت‌نام» (data=null) بداند، نه یک
// EnrollmentModel با id=0 (که باعث GET /enrollments/0/... و 401 می‌شد).

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/course/services/course_service.dart';

/// پاسخ بک‌اند را عیناً برمی‌گرداند؛ بازکردن پاکت با ResponseInterceptor واقعی
/// (روی ApiClient().dio) انجام می‌شود تا مسیر واقعی تست شود.
class _EnvelopeAdapter implements HttpClientAdapter {
  _EnvelopeAdapter(this.payload);

  /// مقدار کلید «data» در پاکت — null یعنی «ثبت‌نامی وجود ندارد»
  final Object? payload;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      jsonEncode({
        'success': true,
        'status_code': 200,
        'message': 'ثبت‌نامی برای این دوره وجود ندارد',
        'data': payload,
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('ثبت‌نام نبود → data=null (نه مدل با id=0)', () async {
    ApiClient().dio.httpClientAdapter = _EnvelopeAdapter(null);

    final r = await CourseService().getMyEnrollment(7);

    expect(r['success'], isTrue);
    expect(
      r['data'],
      isNull,
      reason: 'پاکتِ بدون data نباید به ثبت‌نام با id=0 تبدیل شود',
    );
  });

  test('ثبت‌نام وجود دارد → id واقعی حفظ می‌شود', () async {
    ApiClient().dio.httpClientAdapter = _EnvelopeAdapter({
      'id': 42,
      'course': 7,
      'status': 'active',
      'progress': {
        'progress_percent': 25,
        'total_items': 4,
        'completed_items': 1,
      },
    });

    final r = await CourseService().getMyEnrollment(7);

    expect(r['success'], isTrue);
    expect(r['data'], isA<Map>());
    expect((r['data'] as Map)['id'], 42);
    expect((r['data'] as Map)['progress_percent'], 25);
  });
}
