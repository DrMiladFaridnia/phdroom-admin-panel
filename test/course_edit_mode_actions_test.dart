// test/course_edit_mode_actions_test.dart
//
// «توی حالت ویرایش دکمه باید ویرایش باشه و پیش‌نویس نباشه» — فرم دوره برای
// دورهٔ موجود فقط ذخیرهٔ تغییرات می‌کند؛ اکشن publish نمی‌زند (۴۰۹ روی
// دورهٔ منتشرشده) و دکمهٔ پیش‌نویس هم نمایش داده نمی‌شود.

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/course/pages/course_create_desktop_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/_dynamic_theme_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

/// دورهٔ منتشرشدهٔ کامل — همان چیزی که ویرایشش publish دوباره می‌خواست
const Map<String, dynamic> _publishedCourse = {
  'id': 7,
  'title': 'دورهٔ منتشرشده',
  'slug': 'published-course',
  'summary': 'خلاصه',
  'description': '<p>توضیحات کامل دوره برای عبور از اعتبارسنجی</p>',
  'level': 'beginner',
  'duration': 120,
  'price': '0',
  'is_free': true,
  'status': 'published',
  'is_published': true,
  'is_active': true,
  'course_type': 3,
  'course_type_detail': {
    'id': 3,
    'title': 'آنلاین',
    'code': 'on-1',
    'type': 'online',
    'is_active': true,
    'sort_order': 1,
  },
  'tags': <Object>[],
  'instructors': <Object>[],
};

class _CourseAdapter implements HttpClientAdapter {
  /// «METHOD path» هر درخواستی که به سرور رفته
  final List<String> requests = [];

  /// فیلدهای FormData آخرین POST/PATCH روی /courses/ (برای بررسی بدنه)
  Map<String, String>? lastWriteFields;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path;
    requests.add('${options.method} $path');

    final isWrite =
        (options.method == 'POST' || options.method == 'PATCH') &&
        RegExp(r'/courses/(\d+)?/?$').hasMatch(path);
    if (isWrite && options.data is FormData) {
      lastWriteFields = {
        for (final e in (options.data as FormData).fields) e.key: e.value,
      };
    }

    Object? payload;
    if (path.endsWith('/courses/7/')) {
      payload = _publishedCourse;
    } else if (path.endsWith('/tags/')) {
      payload = {
        'results': <Object>[],
        'count': 0,
        'total_pages': 1,
        'current_page': 1,
        'has_next': false,
        'has_previous': false,
      };
    } else {
      payload = <Object>[];
    }
    return ResponseBody.fromString(
      jsonEncode({
        'success': true,
        'status_code': options.method == 'POST' ? 201 : 200,
        'message': 'ok',
        'data': payload,
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

Future<void> _loadVazirmatn() async {
  final loader = FontLoader('Vazirmatn');
  const files = [
    'IRANYekanX-Thin.ttf',
    'IRANYekanX-Light.ttf',
    'IRANYekanX-Regular.ttf',
    'IRANYekanX-Medium.ttf',
    'IRANYekanX-DemiBold.ttf',
    'IRANYekanX-Bold.ttf',
  ];
  for (final f in files) {
    loader.addFont(rootBundle.load('fonts/vazirmatn/$f'));
  }
  await loader.load();
}

Future<_CourseAdapter> _openForm(WidgetTester tester, {int? courseId}) async {
  final adapter = _CourseAdapter();
  ApiClient().dio.httpClientAdapter = adapter;
  tester.view.physicalSize = const Size(1536, 2600);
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
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: CourseCreateDesktopView(courseId: courseId),
        ),
      ),
    ),
  );
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
  expect(tester.takeException(), isNull);
  return adapter;
}

void main() {
  setUpAll(_loadVazirmatn);
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('حالت ویرایش: دکمه «ذخیرهٔ ویرایش» است و پیش‌نویس/انتشار نیست', (
    tester,
  ) async {
    await _openForm(tester, courseId: 7);

    expect(find.text('ذخیرهٔ ویرایش'), findsOneWidget);
    expect(find.text('انتشار دوره'), findsNothing);
    expect(find.text('ذخیره به عنوان پیش نویس'), findsNothing);
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('ذخیرهٔ ویرایش فقط PATCH می‌زند، نه اکشن publish', (
    tester,
  ) async {
    final adapter = await _openForm(tester, courseId: 7);
    adapter.requests.clear();

    await tester.tap(find.text('ذخیرهٔ ویرایش'));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }

    expect(
      adapter.requests.where((r) => r.contains('/publish/')),
      isEmpty,
      reason: adapter.requests.join(' | '),
    );
    expect(
      adapter.requests.any((r) => r.startsWith('PATCH /course/courses/7/')),
      isTrue,
      reason: adapter.requests.join(' | '),
    );
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('حالت ایجاد: همان جفت «انتشار دوره» و «پیش‌نویس» می‌ماند', (
    tester,
  ) async {
    await _openForm(tester);

    expect(find.text('انتشار دوره'), findsOneWidget);
    expect(find.text('ذخیره به عنوان پیش نویس'), findsOneWidget);
    expect(find.text('ذخیرهٔ ویرایش'), findsNothing);
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('اسلاگ از فرم حذف و سوییچ «فعال بودن دوره» اضافه شده است', (
    tester,
  ) async {
    await _openForm(tester, courseId: 7);

    // فیلد اسلاگ هرگز نباید باشد (همیشه خودکار در بک‌اند)
    expect(find.text('اسلاگ (اختیاری)'), findsNothing);
    // فیلد 0/1 فعال/غیرفعال باید قابل دیدن و تغییر باشد
    expect(find.text('فعال بودن دوره'), findsOneWidget);
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets(
    'خاموش‌کردن «فعال بودن دوره» → PATCH با is_active=false و بدون slug',
    (tester) async {
      final adapter = await _openForm(tester, courseId: 7);

      // تپ روی برچسب، InkWell پوششی سوییچ را فعال می‌کند → true به false
      await tester.tap(find.text('فعال بودن دوره'));
      await tester.pump(const Duration(milliseconds: 120));

      adapter.requests.clear();
      adapter.lastWriteFields = null;
      await tester.tap(find.text('ذخیرهٔ ویرایش'));
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }

      final fields = adapter.lastWriteFields;
      expect(fields, isNotNull, reason: 'PATCH ارسال نشد');
      expect(fields!['is_active'], 'false');
      expect(fields.containsKey('slug'), isFalse);
    },
    timeout: const Timeout(Duration(seconds: 60)),
  );
}
