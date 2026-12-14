// test/course_category_picker_tree_test.dart
//
// رگرسیون تکرار دسته‌بندی در پیکر «ایجاد دوره»:
// API هر دسته را هم به‌صورت ردیف مستقل و هم داخل children والد می‌فرستد؛
// پیکر باید هر عنوان را دقیقاً یک‌بار نشان دهد و مسیر کامل انتخاب را بسازد.

import 'dart:convert';
import 'dart:typed_data';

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

Map<String, dynamic> _page(List<Object> results) => {
  'success': true,
  'status_code': 200,
  'message': 'ok',
  'data': {
    'results': results,
    'count': results.length,
    'total_pages': 1,
    'current_page': 1,
    'has_next': false,
    'has_previous': false,
  },
};

const Map<String, dynamic> _leaf = {
  'id': 3,
  'title': 'برگ',
  'slug': 'leaf',
  'parent': 2,
  'sort_order': 0,
  'is_active': true,
  'children': <Object>[],
};

const Map<String, dynamic> _middle = {
  'id': 2,
  'title': 'وسط',
  'slug': 'mid',
  'parent': 1,
  'sort_order': 0,
  'is_active': true,
  'children': [_leaf],
};

const Map<String, dynamic> _root = {
  'id': 1,
  'title': 'ریشه',
  'slug': 'root',
  'parent': null,
  'sort_order': 0,
  'is_active': true,
  'children': [_middle],
};

class _CatalogAdapter implements HttpClientAdapter {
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
    if (path.endsWith('/user-permissions/')) {
      data = {
        'success': true,
        'status_code': 200,
        'message': 'ok',
        'data': {
          'user_id': 1,
          'center_id': -1,
          'region_id': -1,
          'menus': [
            {
              'route': '/course/courses',
              'permissions': {
                'view': true,
                'add': true,
                'edit': true,
                'delete': true,
              },
            },
          ],
        },
      };
    } else if (path.endsWith('/course-categories/')) {
      // همان رفتار بک‌اند: هر نود هم سطح‌بالا و هم داخل والد تکرار شده
      data = _page([_root, _middle, _leaf]);
    } else if (path.endsWith('/course-types/')) {
      data = _page([
        {
          'id': 11,
          'title': 'کارگاه',
          'code': 'workshop',
          'type': 'workshop',
          'is_active': true,
          'sort_order': 0,
        },
      ]);
    } else if (path.endsWith('/course-tags/')) {
      data = _page([]);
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
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

Future<void> _loadVazirmatn() async {
  final loader = FontLoader('Vazirmatn');
  loader.addFont(rootBundle.load('fonts/vazirmatn/IRANYekanX-Regular.ttf'));
  loader.addFont(rootBundle.load('fonts/vazirmatn/IRANYekanX-Medium.ttf'));
  loader.addFont(rootBundle.load('fonts/vazirmatn/IRANYekanX-Bold.ttf'));
  loader.addFont(rootBundle.load('fonts/vazirmatn/IRANYekanX-DemiBold.ttf'));
  await loader.load();
}

void main() {
  setUpAll(_loadVazirmatn);

  testWidgets(
    'پیکر دسته‌بندی هر نود را یک‌بار نشان می‌دهد و مسیر کامل می‌سازد',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      ApiClient().dio.httpClientAdapter = _CatalogAdapter();

      tester.view.physicalSize = const Size(1536, 2400);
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
              child: const CourseCreateDesktopView(),
            ),
          ),
        ),
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }
      expect(tester.takeException(), isNull);

      // باز کردن پیکر دسته‌بندی
      await tester.tap(find.text('انتخاب نشده').first);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull);

      // هر عنوان دقیقاً یک‌بار (بازگشت نبودِ تکرار: قبلاً ۱/۲/۳ بار)
      expect(find.text('ریشه'), findsOneWidget);
      expect(find.text('وسط'), findsOneWidget);
      expect(find.text('برگ'), findsOneWidget);

      // انتخاب برگ → فیلد مسیر سلسله‌مراتبی را نشان می‌دهد
      await tester.tap(find.text('برگ'));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('ریشه › وسط › برگ'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(seconds: 60)),
  );

  testWidgets(
    '«تاریخ انقضا» برای همه نوع‌ها (حتی قبل از انتخاب نوع) نمایش داده می‌شود',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      ApiClient().dio.httpClientAdapter = _CatalogAdapter();

      tester.view.physicalSize = const Size(1536, 2400);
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
              child: const CourseCreateDesktopView(),
            ),
          ),
        ),
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }
      expect(tester.takeException(), isNull);

      expect(find.text('تاریخ انقضا'), findsOneWidget);
      // و تاریخ شروع هنوز فقط برای نوع‌های زمان‌بندی‌شده است
      expect(find.text('تاریخ شروع'), findsNothing);
    },
    timeout: const Timeout(Duration(seconds: 60)),
  );
}
