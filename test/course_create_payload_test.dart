// test/course_create_payload_test.dart
//
// تست قرارداد Payload «ایجاد/ویرایش دوره» — آداپتر fake روی dio
// بررسی: همه فیلدهای مجاز CourseWriteSerializer ارسال شوند
// (title/slug/summary/description/course_type/category/level/duration/
// capacity/is_free/price/start_at/end_at/publish_at/tag_ids + فایل‌ها)

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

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
    return handler(options);
  }
}

const _courseJson = {
  'id': 11,
  'title': 'دوره تست',
  'slug': 'c-11',
  'course_type': 2,
  'price': '500000',
  'is_free': false,
  'status': 'draft',
  'is_active': true,
  'is_published': false,
};

ResponseBody _ok([Map<String, dynamic> data = const {}]) =>
    ResponseBody.fromString(
      jsonEncode({
        'success': true,
        'status_code': 201,
        'message': 'با موفقیت ایجاد شد',
        'data': data,
      }),
      201,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );

void main() {
  late CourseService service;
  late Directory tmpDir;
  final captured = <RequestOptions>[];

  XFile makeXFile(String name, List<int> bytes) {
    final f = File('${tmpDir.path}/$name')..writeAsBytesSync(bytes);
    return XFile(f.path);
  }

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    captured.clear();
    tmpDir = Directory.systemTemp.createTempSync('course_payload');
    ApiClient().dio.httpClientAdapter = _FakeAdapter((options) async {
      captured.add(options);
      return _ok(_courseJson);
    });
    service = CourseService();
  });

  tearDown(() {
    try {
      tmpDir.deleteSync(recursive: true);
    } catch (_) {}
  });

  group('createCourse payload', () {
    test('همه فیلدهای Contract در FormData ارسال می‌شود', () async {
      final result = await service.createCourse(
        title: 'دوره جامع',
        description: 'توضیح کامل دوره',
        summary: 'خلاصه',
        slug: 'custom-slug',
        courseType: 3,
        category: 5,
        level: 'intermediate',
        duration: 240,
        capacity: 30,
        isFree: false,
        price: '500000',
        status: 'draft',
        startAtIso: '2030-01-01T00:00:00.000',
        endAtIso: '2030-02-01T00:00:00.000',
        publishAtIso: '2030-01-15T00:00:00.000',
        tagIds: const [7, 8],
      );

      expect(result['success'], isTrue);
      expect((result['data'] as Course).id, 11);

      final req = captured.last;
      expect(req.method, 'POST');
      expect(req.uri.path, endsWith('/course/courses/'));
      final form = req.data as FormData;
      final fields = {for (final f in form.fields) f.key: f.value};
      expect(fields['title'], 'دوره جامع');
      expect(fields['slug'], 'custom-slug');
      expect(fields['summary'], 'خلاصه');
      expect(fields['description'], 'توضیح کامل دوره');
      expect(fields['course_type'], '3');
      expect(fields['category'], '5');
      expect(fields['level'], 'intermediate');
      expect(fields['duration'], '240');
      expect(fields['capacity'], '30');
      expect(fields['is_free'], 'false');
      expect(fields['price'], '500000');
      expect(fields['status'], 'draft');
      expect(fields['start_at'], '2030-01-01T00:00:00.000');
      expect(fields['end_at'], '2030-02-01T00:00:00.000');
      expect(fields['publish_at'], '2030-01-15T00:00:00.000');
      final tagEntries =
          form.fields.where((f) => f.key == 'tag_ids').map((f) => f.value);
      expect(tagEntries, ['7', '8']);
    });

    test('رایگان: price صفر و بدون capacity/null رد نمی‌شود', () async {
      final result = await service.createCourse(
        title: 'رایگان',
        description: 'desc',
        courseType: 1,
        isFree: true,
        price: '1000',
        status: 'draft',
      );
      expect(result['success'], isTrue);
      final form = captured.last.data as FormData;
      final fields = {for (final f in form.fields) f.key: f.value};
      expect(fields['price'], '0');
      expect(fields.containsKey('capacity'), isFalse);
    });

    test('رسانه‌ها با نام کلید صحیح بک‌اند ارسال می‌شوند', () async {
      final img = makeXFile('cover.png', [1, 2, 3]);
      final vid = makeXFile('intro.mp4', [4, 5, 6]);
      await service.createCourse(
        title: 'x',
        description: 'y',
        courseType: 1,
        isFree: true,
        price: '0',
        status: 'draft',
        coverImage: img,
        introVideo: vid,
      );
      final form = captured.last.data as FormData;
      final keys = form.files.map((f) => f.key).toList();
      expect(keys, containsAll(<String>['cover_image', 'intro_video']));
    });
  });

  group('updateCourse payload', () {
    test('PATCH با tag_ids و slug و publish_at', () async {
      final result = await service.updateCourse(
        id: 11,
        title: 'ویرایش',
        slug: 'edited-slug',
        level: 'advanced',
        publishAtIso: '2030-03-01T00:00:00.000',
        tagIds: const [2],
      );
      expect(result['success'], isTrue);
      final req = captured.last;
      expect(req.method, 'PATCH');
      expect(req.uri.path, endsWith('/course/courses/11/'));
      final form = req.data as FormData;
      final fields = {for (final f in form.fields) f.key: f.value};
      expect(fields['title'], 'ویرایش');
      expect(fields['slug'], 'edited-slug');
      expect(fields['level'], 'advanced');
      expect(fields['publish_at'], '2030-03-01T00:00:00.000');
      expect(
        form.fields.where((f) => f.key == 'tag_ids').map((f) => f.value),
        ['2'],
      );
    });

    test('PATCH با clear_cover_image و clear_intro_video', () async {
      final result = await service.updateCourse(
        id: 11,
        title: 'ویرایش رسانه',
        clearCoverImage: true,
        clearIntroVideo: true,
        clearIntroVideoThumbnail: true,
      );
      expect(result['success'], isTrue);
      final form = captured.last.data as FormData;
      final fields = {for (final f in form.fields) f.key: f.value};
      expect(fields['clear_cover_image'], 'true');
      expect(fields['clear_intro_video'], 'true');
      expect(fields['clear_intro_video_thumbnail'], 'true');
    });
  });

  group('course files', () {
    test('createCourseFile → multipart به /courses/{id}/files/', () async {
      final file = makeXFile('lesson.png', [9]);
      final result = await service.createCourseFile(
        courseId: 11,
        title: 'lesson.png',
        file: file,
        fileType: 'image',
      );
      expect(result['success'], isTrue);
      final req = captured.last;
      expect(req.method, 'POST');
      expect(req.uri.path, endsWith('/course/courses/11/files/'));
      final form = req.data as FormData;
      final fields = {for (final f in form.fields) f.key: f.value};
      expect(fields['title'], 'lesson.png');
      expect(fields['file_type'], 'image');
      expect(form.files.map((f) => f.key), contains('file'));
    });

    test('getCourseFiles → لیست CourseFile', () async {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((options) async {
        captured.add(options);
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'status_code': 200,
            'message': 'ok',
            'data': [
              {
                'id': 3,
                'course': 11,
                'title': 'اسلاید ۱',
                'file_url': '/media/course_file/1/x.png',
                'file_type': 'image',
                'file_size': 100,
                'is_downloadable': true,
                'is_preview': false,
                'sort_order': 0,
              },
            ],
          }),
          200,
          headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
        );
      });
      final result = await service.getCourseFiles(11);
      expect(result['success'], isTrue);
      final list = result['data'] as List<CourseFile>;
      expect(list.single.title, 'اسلاید ۱');
      expect(list.single.isVideo, isFalse);
    });

    test('deleteCourseFile → DELETE /course-files/{id}/', () async {
      await service.deleteCourseFile(3);
      final req = captured.last;
      expect(req.method, 'DELETE');
      expect(req.uri.path, endsWith('/course/course-files/3/'));
    });
  });
}
