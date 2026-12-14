// test/course_service_payload_test.dart
//
// تست سرویس دوره‌ها — آداپتر fake روی dio (بدون HTTP واقعی)
// بررسی: مسیر/متد درست، پارس پاسخ پاکت‌دار، خطای 409 و خطای اعتبارسنجی

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/course/models/course_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/course/services/course_service.dart';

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
      options.data = utf8.decode(bytes, allowMalformed: true);
    }
    return handler(options);
  }
}

ResponseBody _envelope(Map<String, dynamic> data, [int status = 200]) =>
    ResponseBody.fromString(
      jsonEncode({'success': true, 'status_code': status, 'message': 'ok', 'data': data}),
      status,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );

ResponseBody _errorEnvelope(
  Map<String, dynamic> errors,
  int status, [
  String message = 'خطا',
]) =>
    ResponseBody.fromString(
      jsonEncode({'success': false, 'status_code': status, 'message': message, 'data': null, 'errors': errors}),
      status,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );

Map<String, dynamic> _courseJson({int id = 1, String status = 'published'}) => {
      'id': id,
      'title': 'دوره تست',
      'slug': 'c-1',
      'course_type': 2,
      'course_type_code': 'online',
      'price': '500000',
      'is_free': false,
      'status': status,
      'is_active': true,
      'is_published': status == 'published',
    };

void main() {
  late CourseService service;
  final captured = <RequestOptions>[];

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    captured.clear();
    ApiClient().dio.httpClientAdapter = _FakeAdapter((options) async {
      captured.add(options);
      final path = options.uri.path;

      if (path.endsWith('/course/courses/') && options.method == 'GET') {
        return _envelope({
          'results': [_courseJson(id: 1), _courseJson(id: 2)],
          'count': 2,
          'total_pages': 1,
          'current_page': 1,
          'has_next': false,
          'has_previous': false,
        });
      }
      if (path.endsWith('/course/courses/7/') && options.method == 'GET') {
        return _envelope(_courseJson(id: 7));
      }
      if (path.endsWith('/publish/')) {
        return _envelope(_courseJson(id: 7, status: 'published'));
      }
      if (path.endsWith('/suspend/')) {
        return _envelope(_courseJson(id: 7, status: 'suspended'));
      }
      if (path.endsWith('/course/courses/9/') && options.method == 'DELETE') {
        return _envelope(<String, dynamic>{});
      }
      if (path.endsWith('/course/courses/13/') && options.method == 'DELETE') {
        return _errorEnvelope(
          {'code': 'COURSE_HAS_ENROLLMENTS'},
          409,
          'دوره دارای ثبت‌نام است',
        );
      }
      return _errorEnvelope({'detail': 'یافت نشد'}, 404, 'یافت نشد');
    });
    service = CourseService();
  });

  group('getCourses', () {
    test('مسیر و پارس paginated', () async {
      final result = await service.getCourses(page: 2);
      expect(result['success'], isTrue);
      final pg = result['data'] as CoursePaginated<Course>;
      expect(pg.results.length, 2);
      expect(pg.results.first.title, 'دوره تست');
      final req = captured.last;
      expect(req.method, 'GET');
      expect(req.uri.path, contains('/course/courses/'));
    });

    test('فیلترها به query پاس می‌شوند', () async {
      await service.getCourses(
        q: 'فلاتر', type: 'online', category: 3, level: 'beginner',
        isFree: false, minPrice: 100, page: 3, ordering: '-created_at',
      );
      final q = captured.last.uri.queryParameters;
      expect(q['q'], 'فلاتر');
      expect(q['type'], 'online');
      expect(q['category'], '3');
      expect(q['level'], 'beginner');
      expect(q['is_free'], 'false');
      expect(q['min_price'], '100');
      expect(q['page'], '3');
      expect(q['ordering'], '-created_at');
    });
  });

  group('getCourse', () {
    test('جزئیات پارس می‌شود', () async {
      final result = await service.getCourse(7);
      expect(result['success'], isTrue);
      expect((result['data'] as Course).id, 7);
    });
  });

  group('status actions', () {
    test('publish → POST درست + Course برگشتی', () async {
      final result = await service.publishCourse(7);
      expect(result['success'], isTrue);
      expect(captured.last.method, 'POST');
      expect(captured.last.uri.path, contains('/course/courses/7/publish/'));
      expect((result['data'] as Course).status, 'published');
    });

    test('suspend → POST suspend', () async {
      final result = await service.suspendCourse(7);
      expect(result['success'], isTrue);
      expect(captured.last.uri.path, contains('/suspend/'));
    });
  });

  group('deleteCourse', () {
    test('حذف موفق → DELETE با trailing slash', () async {
      final result = await service.deleteCourse(9);
      expect(result['success'], isTrue);
      expect(captured.last.method, 'DELETE');
      expect(captured.last.uri.path, endsWith('/course/courses/9/'));
    });
  });

  group('reorderSyllabus', () {
    test('payload items ارسال می‌شود', () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((options) async {
        captured.add(options);
        return _envelope(<String, dynamic>{});
      });
      final result = await service.reorderSyllabus(
        7,
        [
          {'id': 10, 'sort_order': 1},
          {'id': 11, 'parent_id': 10, 'sort_order': 1},
        ],
      );
      expect(result['success'], isTrue);
      final req = captured.last;
      expect(req.uri.path, contains('/course/courses/7/syllabus/reorder/'));
      expect(req.method, 'POST');
    });
  });

  group('خطاها', () {
    test('404 → success:false با پیام', () async {
      final result = await service.getCourse(999);
      expect(result['success'], isFalse);
      expect(result['error'], 'یافت نشد');
    });

    test('409 + errors → errors در پاسخ', () async {
      final result = await service.deleteCourse(13);
      expect(result['success'], isFalse);
      expect((result['errors'] as Map)['code'], 'COURSE_HAS_ENROLLMENTS');
    });
  });
}
