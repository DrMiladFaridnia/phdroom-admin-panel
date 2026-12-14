// test/course_taxonomy_dialogs_scroll_test.dart
//
// رگرسیون «اسکرول دیالوگ نوع و دسته‌بندی» — با ۳۰ آیتم، هم در دسکتاپ هم در
// ارتفاع کم صفحه، نباید RenderFlex overflow بدهد؛ لیست باید تا آخرین ردیف
// اسکرول شود.

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/course/pages/course_category_management_dialog.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/course_type_management_dialog.dart';
import 'package:smart_admin_app/shared/_host/app/providers/_dynamic_theme_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class _ManyItemsAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path;
    Object? data = <Object>[];
    if (path.endsWith('/course-types/')) {
      data = [
        for (var i = 1; i <= 30; i++)
          {
            'id': i,
            'title': 'نوع $i',
            'code': 't$i',
            'type': 'online',
            'is_active': true,
            'sort_order': i,
          },
      ];
    } else if (path.endsWith('/course-categories/')) {
      data = [
        for (var i = 1; i <= 30; i++)
          {
            'id': i,
            'title': 'دسته $i',
            'slug': 'c$i',
            'parent': null,
            'icon': null,
            'sort_order': i,
            'is_active': true,
            'children': <Object>[],
          },
      ];
    }
    return ResponseBody.fromString(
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

Future<void> _open(
  WidgetTester tester,
  Future<void> Function(BuildContext) op,
) async {
  FlutterSecureStorage.setMockInitialValues({});
  ApiClient().dio.httpClientAdapter = _ManyItemsAdapter();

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
                onPressed: () => op(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('open'));
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _scrollToLast(WidgetTester tester, String lastTitle) async {
  // تا رسیدن به آخرین ردیف (حداکثر ۴۰ کشش) اسکرول کن
  for (var i = 0; i < 40 && find.text(lastTitle).evaluate().isEmpty; i++) {
    await tester.drag(find.byType(ListView).first, const Offset(0, -220));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(_loadVazirmatn);

  testWidgets('دیالوگ نوع دوره با ۳۰ نوع: بدون اورفلو، تا آخر اسکرول می‌شود', (
    tester,
  ) async {
    await _open(tester, showCourseTypeManagementDialog);
    expect(tester.takeException(), isNull);

    await _scrollToLast(tester, 'نوع 30');
    expect(find.text('نوع 30'), findsOneWidget);
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(seconds: 30)));

  testWidgets(
    'دیالوگ دسته‌بندی با ۳۰ دسته: بدون اورفلو، تا آخر اسکرول می‌شود',
    (tester) async {
      await _open(tester, showCourseCategoryManagementDialog);
      expect(tester.takeException(), isNull);

      await _scrollToLast(tester, 'دسته 30');
      expect(find.text('دسته 30'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(seconds: 30)),
  );

  testWidgets('صفحهٔ کوتاه (۵۰۰px ارتفاع): باز ماندن دیالوگ نوع بدون اورفلو', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    ApiClient().dio.httpClientAdapter = _ManyItemsAdapter();
    tester.view.physicalSize = const Size(900, 500);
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
                  onPressed: () => showCourseTypeManagementDialog(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(seconds: 30)));

  testWidgets('منوی «دسته بالادستی» با ۳۰ دسته: بدون اورفلو و اسکرول می‌شود', (
    tester,
  ) async {
    await _open(tester, showCourseCategoryManagementDialog);
    // فرم ایجاد را باز کن
    await tester.tap(find.text('افزودن دسته‌بندی'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    // پیکر والد (۳۱ گزینه: بدون والد + ۳۰ دسته) را باز کن
    await tester.tap(find.text('بدون دسته والد').last);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.text('دسته 1'), findsWidgets);

    // منو باید داخل خودش اسکرول شود تا آخرین گزینه دیده شود
    for (var i = 0; i < 40 && find.text('دسته 30').evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView).last, const Offset(0, -220));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('دسته 30'), findsWidgets);
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(seconds: 30)));
}
