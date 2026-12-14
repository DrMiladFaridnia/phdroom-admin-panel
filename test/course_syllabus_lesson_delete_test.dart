// test/course_syllabus_lesson_delete_test.dart
//
// رگرسیون «حذف جلسه» — ردیف هر جلسه دکمه حذف دارد؛ با تأیید، DELETE
// /course/syllabus/<id>/ زده و پس از موفقیت درخت بدون آن جلسه ریلود می‌شود.

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/course/pages/course_syllabus_manager_dialog.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/_host/app/providers/_dynamic_theme_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Map<String, dynamic> _lesson(int id, String title) => {
  'id': id,
  'course': 7,
  'parent': 1,
  'title': title,
  'type': 'lesson',
  'sort_order': id == 2 ? 1 : 2,
  'duration': null,
  'is_preview': false,
  'is_active': true,
  'children': <Object>[],
  'files': <Object>[],
};

class _DeleteAdapter implements HttpClientAdapter {
  bool lesson2Deleted = false;
  final List<String> deletePaths = [];

  ResponseBody _json(Object? data) => ResponseBody.fromString(
    jsonEncode({
      'success': true,
      'status_code': 200,
      'message': 'ok',
      'data': data,
    }),
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path;
    if (options.method == 'DELETE' && path.contains('/syllabus/')) {
      deletePaths.add(path);
      if (path.endsWith('/syllabus/2/')) lesson2Deleted = true;
      return _json(null);
    }
    if (path.endsWith('/syllabus/')) {
      return _json([
        {
          'id': 1,
          'course': 7,
          'parent': null,
          'title': 'بخش تست',
          'type': 'section',
          'sort_order': 1,
          'duration': null,
          'is_preview': false,
          'is_active': true,
          'children': [
            if (!lesson2Deleted) _lesson(2, 'جلسه یک'),
            _lesson(3, 'جلسه دو'),
          ],
          'files': <Object>[],
        },
      ]);
    }
    if (path.endsWith('/courses/7/')) {
      return _json({
        'id': 7,
        'title': 'دوره',
        'slug': 'c-7',
        'course_type': 2,
        'price': '0',
        'is_free': true,
        'status': 'published',
        'is_active': true,
        'is_published': true,
        'tags': <Object>[],
      });
    }
    if (path.endsWith('/course-tags/')) {
      return _json({
        'results': <Object>[],
        'count': 0,
        'total_pages': 1,
        'current_page': 1,
        'has_next': false,
        'has_previous': false,
      });
    }
    return _json(<Object>[]);
  }
}

void main() {
  testWidgets('هر جلسه دکمه حذف دارد و با تأیید، جلسه از درخت می‌رود', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    final adapter = _DeleteAdapter();
    ApiClient().dio.httpClientAdapter = adapter;

    tester.view.physicalSize = const Size(1536, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => CenterProvider()),
          ChangeNotifierProvider(create: (_) => PermissionCacheProvider()),
          ChangeNotifierProvider(create: (_) => DynamicThemeProvider()),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showCourseSyllabusManagerDialog(
                    context,
                    courseId: 7,
                    courseTitle: 'دوره تست',
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    Future<void> settle() async {
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump(const Duration(seconds: 1));
    }

    await tester.tap(find.text('open'));
    await settle();
    expect(tester.takeException(), isNull);

    // ردیف «جلسه یک» دکمه حذف مخصوص خودش را دارد
    // (find.ancestor از نزدیک‌ترین شروع می‌کند → .first = ردیف خود جلسه)
    final lessonRow = find
        .ancestor(of: find.text('جلسه یک'), matching: find.byType(Row))
        .first;
    final deleteBtn = find
        .descendant(
          of: lessonRow,
          matching: find.byIcon(Icons.delete_outline_rounded),
        )
        .first;
    expect(deleteBtn, findsOneWidget);

    await tester.tap(deleteBtn);
    await settle();
    // دیالوگ تأیید باید مخصوص همان جلسه باشد
    expect(find.textContaining('«جلسه یک»'), findsOneWidget);
    await tester.tap(find.text('حذف').last);
    await settle();
    expect(tester.takeException(), isNull);

    expect(adapter.deletePaths, ['/course/syllabus/2/']);
    expect(find.text('جلسه یک'), findsNothing);
    expect(find.text('جلسه دو'), findsOneWidget);
  }, timeout: const Timeout(Duration(seconds: 30)));
}
