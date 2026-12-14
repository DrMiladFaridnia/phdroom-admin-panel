// test/course_file_bytes_upload_test.dart
//
// رگرسیون آپلود ضمیمه: فایل‌های انتخاب‌شده با FilePicker (withData) یک
// XFile حافظه‌ای با مسیر دیسک جعلی می‌دهند؛ قبلاً MultipartFile.fromFile
// روی همان مسیر FileSystemException می‌داد و صف آپلود با پیام
// «بعداً دوباره آپلود کنید» می‌سوخت. حالا باید بایت‌ها با MIME درست
// (از روی نام فایل) ارسال شوند.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/course/services/course_service.dart';

class _UploadCaptureAdapter implements HttpClientAdapter {
  String? contentTypeHeader;
  String body = '';

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.method == 'POST' && options.uri.path.endsWith('/files/')) {
      contentTypeHeader = options.headers['Content-Type'] as String?;
      if (requestStream != null) {
        final chunks = <int>[];
        await for (final c in requestStream) {
          chunks.addAll(c);
        }
        body = utf8.decode(chunks, allowMalformed: true);
      }
      return ResponseBody.fromString(
        jsonEncode({
          'success': true,
          'status_code': 201,
          'message': 'فایل دوره با موفقیت ایجاد شد',
          'data': {
            'id': 99,
            'course': 5,
            'title': 'جزوه',
            'file': 'files/src.pdf',
            'file_url': 'http://x/files/src.pdf',
            'file_type': 'pdf',
            'mime_type': 'application/pdf',
            'file_size': 4,
            'duration': null,
            'description': '',
            'is_downloadable': true,
            'is_preview': false,
            'sort_order': 0,
          },
        }),
        201,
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
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test(
    'XFile حافظه‌ای (FilePicker با withData): بایت‌ها با MIME واقعی می‌روند',
    () async {
      final adapter = _UploadCaptureAdapter();
      ApiClient().dio.httpClientAdapter = adapter;

      // دقیقاً ساختِ دیالوگ پس از رفع باگ: نام فایل در path می‌نشیند
      // (پارامتر name در IO نادیده گرفته می‌شود)
      final picked = XFile.fromData(
        Uint8List.fromList(utf8.encode('%PDF')),
        path: 'src.pdf',
        length: 4,
      );

      final result = await CourseService().createCourseFile(
        courseId: 5,
        title: 'جزوه',
        file: picked,
        fileType: 'pdf',
      );

      expect(result['success'], true, reason: result['error']?.toString());
      expect(adapter.body, contains('filename="src.pdf"'));
      expect(adapter.body, contains('application/pdf'));
      expect((result['data'] as dynamic).id, 99);
    },
  );

  test('XFile مسیر‌دار عادی هم از همان کد می‌گذرد', () async {
    final adapter = _UploadCaptureAdapter();
    ApiClient().dio.httpClientAdapter = adapter;

    final dir = await Directory.systemTemp.createTemp('upload_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}${Platform.pathSeparator}src.pdf')
      ..writeAsStringSync('%PDF');
    final picked = XFile(file.path);

    final result = await CourseService().createCourseFile(
      courseId: 5,
      title: 'جزوه',
      file: picked,
      fileType: 'pdf',
    );

    expect(result['success'], true, reason: result['error']?.toString());
    expect(adapter.body, contains('filename="src.pdf"'));
  });
}
