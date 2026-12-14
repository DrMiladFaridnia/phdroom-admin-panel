// test/course_type_delete_409_test.dart
//
// «نوعی که دوره داشته باشه نباید پاک بشه» — بک‌اند با 409 و پیام فارسی
// جلویش را می‌گیرد؛ این تست قفل می‌کند که سرویس همان پیام را در
// result['error'] به دیالوگ می‌رساند (دیالوگ با ToastService نمایش می‌دهد).

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/course/services/course_service.dart';

class _InUseAdapter implements HttpClientAdapter {
  String? deletePath;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path;
    if (options.method == 'DELETE' && path.contains('/course-types/')) {
      deletePath = path;
      return ResponseBody.fromString(
        jsonEncode({
          'success': false,
          'status_code': 409,
          'message':
              'این نوع دوره روی دوره‌های ثبت‌شده استفاده شده و قابل حذف نیست؛ '
              'در صورت نیاز آن را از حالت فعال خارج کنید.',
          'data': null,
          'errors': {'code': 'TYPE_IN_USE'},
        }),
        409,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return ResponseBody.fromString(
      jsonEncode({
        'success': true,
        'status_code': 200,
        'message': 'ok',
        'data': <Object>[],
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

  test('حذف نوع پرکاربرد: 409 سرور با پیام فارسی به دیالوگ می‌رسد', () async {
    final adapter = _InUseAdapter();
    ApiClient().dio.httpClientAdapter = adapter;

    final result = await CourseService().deleteCourseType(7);

    expect(adapter.deletePath, '/course/course-types/7/');
    expect(result['success'], isNot(true));
    expect(result['error'].toString(), contains('قابل حذف نیست'));
    expect(result['error'].toString(), contains('این نوع دوره'));
  });
}
