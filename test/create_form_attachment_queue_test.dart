// test/create_form_attachment_queue_test.dart
//
// رگرسیون «اول رکورد را بساز»: فرم ایجاد خبر و فرم ایجاد دوره هر دو باید
// همان‌جا امکان انتخاب فایل/پیوست بدهند، نه پیام «ابتدا ذخیره کنید».
//
// دادهای HTTP با HttpClientAdapter فیک سرو می‌شوند (بدون سرور).

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/providers/_dynamic_theme_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/app/admin/features/blog/pages/blog_create_desktop_view.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/course_create_desktop_view.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class _StubAdapter implements HttpClientAdapter {
  final List<String> paths = [];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path;
    paths.add(path);
    final data = <String, dynamic>{
      'success': true,
      'status_code': 200,
      'message': 'ok',
      'data': <Object>[],
    };
    if (path.endsWith('/user-permissions/')) {
      data['data'] = {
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
          {
            'route': '/blog/management',
            'permissions': {
              'view': true,
              'add': true,
              'edit': true,
              'delete': true,
            },
          },
        ],
      };
    } else if (path.endsWith('-tags/') || path.endsWith('/tags/')) {
      data['data'] = {
        'results': <Object>[],
        'count': 0,
        'total_pages': 1,
        'current_page': 1,
        'has_next': false,
        'has_previous': false,
      };
    }
    return ResponseBody.fromString(
      jsonEncode(data),
      200,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );
  }
}

Future<void> _loadVazirmatn() async {
  final loader = FontLoader('Vazirmatn');
  const files = [
    'IRANYekanX-Thin.ttf',
    'IRANYekanX-UltraLight.ttf',
    'IRANYekanX-Light.ttf',
    'IRANYekanX-Regular.ttf',
    'IRANYekanX-Medium.ttf',
    'IRANYekanX-DemiBold.ttf',
    'IRANYekanX-Bold.ttf',
    'IRANYekanX-ExtraBold.ttf',
    'IRANYekanX-Black.ttf',
    'IRANYekanX-Heavy.ttf',
    'IRANYekanX-ExtraBlack.ttf',
  ];
  for (final f in files) {
    loader.addFont(rootBundle.load('fonts/vazirmatn/$f'));
  }
  await loader.load();
}

Future<_StubAdapter> _pump(WidgetTester tester, Widget page) async {
  FlutterSecureStorage.setMockInitialValues({});
  final adapter = _StubAdapter();
  ApiClient().dio.httpClientAdapter = adapter;

  tester.view.physicalSize = const Size(1536, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => CenterProvider()),
      ChangeNotifierProvider(create: (_) => PermissionCacheProvider()),
      ChangeNotifierProvider(create: (_) => DynamicThemeProvider()),
    ],
    child: MaterialApp(
      home: Directionality(textDirection: TextDirection.rtl, child: page),
    ),
  ));
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
  return adapter;
}

void main() {
  setUpAll(_loadVazirmatn);

  testWidgets('فرم ایجاد خبر: گالری و پیوست بدون ساختن خبر دیده می‌شوند',
      (tester) async {
    await _pump(tester, const BlogCreateDesktopView());

    expect(tester.takeException(), isNull);
    expect(find.text('گالری تصاویر و پیوست‌ها'), findsOneWidget);
    expect(find.text('آپلود تصویر'), findsOneWidget);
    expect(find.textContaining('آپلود پیوست'), findsOneWidget);
    expect(
      find.textContaining('بلافاصله پس از انتشار خبر آپلود'),
      findsOneWidget,
    );
  });

  testWidgets('فرم ایجاد دوره: کارت فایل ضمیمه در همان مرحله فعال است',
      (tester) async {
    await _pump(tester, const CourseCreateDesktopView());

    expect(tester.takeException(), isNull);
    expect(find.text('فایل‌های ضمیمه'), findsOneWidget);
    // دکمه‌های افزودن فایل باید در حالت ایجاد هم باشند
    expect(find.text('ویدیو'), findsWidgets);
    expect(find.text('سایر فایل‌ها'), findsOneWidget);
    // و هیچ‌کس دیگر کاربر را به «اول ذخیره کن» نمی‌فرستد
    expect(
      find.text('برای آپلود فایل ابتدا دوره را ذخیره کنید.'),
      findsNothing,
    );
    expect(find.text('ابتدا دوره را ذخیره کنید.'), findsNothing);
  });
}
