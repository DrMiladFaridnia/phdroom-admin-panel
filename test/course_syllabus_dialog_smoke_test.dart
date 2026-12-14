// test/course_syllabus_dialog_smoke_test.dart
//
// رگرسیون قفل‌شدن دیالوگ مدیریت سرفصل — باز شدن، انتخاب نود، تب مدرسین/برچسب‌ها
// و افزودن بخش بدون استثنای layout/hang (با Adapter فیک، بدون HTTP واقعی)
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

class _OkAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path;
    Map<String, dynamic> data;
    if (path.endsWith('/syllabus/')) {
      data = {
        'success': true,
        'status_code': 200,
        'message': 'ok',
        'data': [
          {
            'id': 1,
            'course': 7,
            'parent': null,
            'title': 'بخش تست',
            'type': 'section',
            'sort_order': 0,
            'duration': null,
            'is_preview': false,
            'is_active': true,
            'children': [
              {
                'id': 2,
                'course': 7,
                'parent': 1,
                'title': 'جلسه تست',
                'type': 'lesson',
                'sort_order': 1,
                'duration': 120,
                'is_preview': true,
                'is_active': true,
                'children': <Object>[],
                'files': <Object>[],
              },
            ],
            'files': <Object>[],
          },
        ],
      };
    } else if (path.contains('/instructors')) {
      data = {
        'success': true,
        'status_code': 200,
        'message': 'ok',
        'data': <Object>[],
      };
    } else if (path.endsWith('/courses/7/')) {
      data = {
        'success': true,
        'status_code': 200,
        'message': 'ok',
        'data': {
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
        },
      };
    } else if (path.endsWith('/course-tags/')) {
      data = {
        'success': true,
        'status_code': 200,
        'message': 'ok',
        'data': {
          'results': <Object>[],
          'count': 0,
          'total_pages': 1,
          'current_page': 1,
          'has_next': false,
          'has_previous': false,
        },
      };
    } else {
      data = {
        'success': true,
        'status_code': 200,
        'message': 'ok',
        'data': <Object>[],
      };
    }
    return ResponseBody.fromString(
      jsonEncode(data),
      200,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );
  }
}

void main() {
  testWidgets('syllabus dialog opens without freeze', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    ApiClient().dio.httpClientAdapter = _OkAdapter();

    tester.view.physicalSize = const Size(1536, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MultiProvider(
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
    ));

    await tester.tap(find.text('open'));
    // چند فریم — اگر حلقه بی‌نهایت باشد این lines timeout می‌شود
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);

    // باز شدن تب‌ها و انتخاب نودها
    expect(find.text('بخش تست'), findsWidgets);
    await tester.tap(find.text('بخش تست').last);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);

    // تب مدرسین
    await tester.tap(find.text('مدرسین'));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);

    // تب برچسب‌ها
    await tester.tap(find.text('برچسب‌ها'));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);

    // بازگشت به تب سرفصل‌ها و افزودن بخش (پنل فرم)
    await tester.tap(find.text('سرفصل‌ها').last);
    await tester.pump(const Duration(milliseconds: 100));
    if (find.text('انصراف').evaluate().isNotEmpty) {
      await tester.tap(find.text('انصراف'));
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.tap(find.text('افزودن بخش'));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(seconds: 30)));
}
