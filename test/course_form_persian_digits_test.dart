// test/course_form_persian_digits_test.dart
//
// رگرسیون «اعداد فارسی با ویرگول هزارگان» — فیلدهای عددی فرم ایجاد دوره
// باید فارسیِ گروه‌بندی‌شده نشان دهند (۴۰۰,۰۰۰) و ورودی انگلیسی/فارسی را
// یکسان نرمال کنند؛ پیش‌نمایش قیمت هم فارسی است.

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
import 'package:smart_admin_app/app/admin/features/course/pages/course_create_desktop_view.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class _StubAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final data = <String, dynamic>{
      'success': true,
      'status_code': 200,
      'message': 'ok',
      'data': <Object>[],
    };
    if (options.uri.path.endsWith('-tags/') ||
        options.uri.path.endsWith('/tags/')) {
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

Finder _fieldFor(String label) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first,
  matching: find.byType(TextFormField),
);

void main() {
  setUpAll(_loadVazirmatn);

  testWidgets('فیلد قیمت: ورودی انگلیسی به فارسی گروه‌بندی می‌شود', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    ApiClient().dio.httpClientAdapter = _StubAdapter();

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

    await tester.enterText(_fieldFor('قیمت (تومان)'), '400000');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('۴۰۰,۰۰۰'), findsOneWidget);

    // ورودی فارسی هم فقط گروه‌بندی می‌شود
    await tester.enterText(_fieldFor('قیمت (تومان)'), '۱۲۳۴۵۶۷');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('۱,۲۳۴,۵۶۷'), findsOneWidget);

    // کاراکتر غیرعددی و ویرگول دستی حذف/بازسازی می‌شود
    await tester.enterText(_fieldFor('قیمت (تومان)'), '4,00abc0');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('۴,۰۰۰'), findsOneWidget);

    // مدت دوره هم گروه‌بندی فارسی دارد
    await tester.enterText(_fieldFor('مدت دوره (دقیقه)'), '123456');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('۱۲۳,۴۵۶'), findsOneWidget);
  }, timeout: const Timeout(Duration(seconds: 60)));
}
