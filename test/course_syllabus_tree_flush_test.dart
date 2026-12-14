// test/course_syllabus_tree_flush_test.dart
//
// createSyllabusTree — ثبت درخت سرفصل موقت پس از ساخته‌شدن دوره:
// ریشه اول ساخته می‌شود، فرزندان با شناسهٔ سروریِ والد؛ در خطای فرزند،
// زیردرخت ناموفق در remaining برمی‌گردد تا با ذخیرهٔ بعدی تکرار شود.

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/course/models/course_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/course/services/course_service.dart';

class _TreeAdapter implements HttpClientAdapter {
  _TreeAdapter({this.failOnTitle});

  /// عنوانی که سرور روی آن ۴۰۰ می‌دهد (شبیه‌سازی خطای ثبت)
  final String? failOnTitle;

  /// بدنهٔ هر POST /syllabus/ که سرور پذیرفت: {title, parent?}
  final List<Map<String, dynamic>> accepted = [];
  int _nextId = 100;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path;
    if (options.method == 'POST' && path.endsWith('/syllabus/')) {
      final body = <String, dynamic>{};
      if (requestStream != null) {
        final chunks = <int>[];
        await for (final c in requestStream) {
          chunks.addAll(c);
        }
        final raw = utf8.decode(chunks);
        // بدنهٔ JSON خام (نه multipart) — از QueryParams می‌خوانیم
        body.addAll(Map<String, dynamic>.from(jsonDecode(raw) as Map));
      }
      final title = body['title'].toString();
      if (title == failOnTitle) {
        return ResponseBody.fromString(
          jsonEncode({
            'success': false,
            'status_code': 400,
            'message': 'عنوان تکراری است',
            'data': null,
            'errors': <String>[],
          }),
          400,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      }
      accepted.add(body);
      return ResponseBody.fromString(
        jsonEncode({
          'success': true,
          'status_code': 201,
          'message': 'ساخته شد',
          'data': {
            'id': _nextId++,
            'course': 5,
            'parent': body['parent'],
            'title': title,
            'type': body['type'],
            'sort_order': 1,
            'is_preview': false,
            'is_active': true,
            'children': <Object>[],
            'files': <Object>[],
          },
        }),
        201,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return ResponseBody.fromString(
      jsonEncode({'success': true, 'status_code': 200, 'data': <Object>[]}),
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

  const root1 = SyllabusNode(
    id: -1,
    title: 'بخش الف',
    type: 'section',
    children: [SyllabusNode(id: -2, title: 'جلسه یک', type: 'lesson')],
  );
  const root2 = SyllabusNode(id: -3, title: 'بخش ب', type: 'section');

  test('درخت کامل: ریشه‌ها اول، فرزند با parent سروریِ ریشه', () async {
    final adapter = _TreeAdapter();
    ApiClient().dio.httpClientAdapter = adapter;

    final result = await CourseService().createSyllabusTree(
      courseId: 5,
      nodes: const [root1, root2],
    );

    expect(result['success'], true, reason: result['error']?.toString());
    expect(result['created'], 3);
    // ترتیب: بخش الف → جلسه یک → بخش ب
    expect(adapter.accepted.map((b) => b['title']).toList(), [
      'بخش الف',
      'جلسه یک',
      'بخش ب',
    ]);
    // id سروری بخش الف = 100 (اولین ساخته‌شده)
    expect(adapter.accepted[1]['parent'], 100);
    expect(adapter.accepted[0].containsKey('parent'), false);
    expect(adapter.accepted[2].containsKey('parent'), false);
  });

  test(
    'خطای فرزند: پیام سرور برمی‌گردد و زیردرخت در remaining می‌ماند',
    () async {
      final adapter = _TreeAdapter(failOnTitle: 'جلسه یک');
      ApiClient().dio.httpClientAdapter = adapter;

      final result = await CourseService().createSyllabusTree(
        courseId: 5,
        nodes: const [root1, root2],
      );

      expect(result['success'], isNot(true));
      expect(result['error'].toString(), contains('عنوان تکراری'));
      final remaining = (result['remaining'] as List).cast<SyllabusNode>();
      expect(remaining.map((n) => n.title), ['بخش الف']);
      expect(remaining.single.children.length, 1);
      // بخش ب مستقل ثبت شده
      expect(adapter.accepted.map((b) => b['title']), contains('بخش ب'));
    },
  );
}
