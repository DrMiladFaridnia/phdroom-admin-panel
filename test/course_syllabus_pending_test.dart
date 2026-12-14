// test/course_syllabus_pending_test.dart
//
// «قبل از سیو دوره هم بشه سرفصل اضافه کرد» — دیالوگ سرفصل در حالت موقت
// (بدون courseId) هیچ درخواست سرور نمی‌زند، درخت را در حافظه نگه می‌دارد
// و با onLocalChanged به فرم ایجاد گزارش می‌کند.

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/course/models/course_models.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/course_syllabus_manager_dialog.dart';
import 'package:smart_admin_app/shared/_host/app/providers/_dynamic_theme_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class _CountingAdapter implements HttpClientAdapter {
  int syllabusRequests = 0;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.uri.path.contains('syllabus')) syllabusRequests++;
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

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pump(const Duration(seconds: 1));
}

Future<_CountingAdapter> _open(
  WidgetTester tester, {
  List<SyllabusNode> seed = const [],
  required ValueChanged<List<SyllabusNode>> onChanged,
}) async {
  final adapter = _CountingAdapter();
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
                  courseTitle: 'دوره آزمایشی',
                  initialSyllabus: seed,
                  onLocalChanged: onChanged,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  return adapter;
}

void main() {
  setUpAll(_loadVazirmatn);
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('حالت موقت: افزودن بخش فقط در حافظه — بدون درخواست سرور', (
    tester,
  ) async {
    List<SyllabusNode> reported = const [];
    final adapter = await _open(tester, onChanged: (n) => reported = n);
    await tester.tap(find.text('open'));
    await _settle(tester);
    expect(adapter.syllabusRequests, 0);

    await tester.tap(find.text('افزودن بخش'));
    await _settle(tester);
    await tester.enterText(
      find.widgetWithText(TextField, 'مثال: فصل اول: آشنایی با فلاتر'),
      'بخش معلق',
    );
    await tester.tap(find.text('ذخیره سرفصل'));
    await _settle(tester);

    expect(find.text('بخش معلق'), findsWidgets);
    expect(reported.length, 1);
    expect(reported.single.type, 'section');
    expect(reported.single.title, 'بخش معلق');
    expect(adapter.syllabusRequests, 0);
  }, timeout: const Timeout(Duration(seconds: 40)));

  testWidgets('حالت موقت: سید نمایش داده و حذفش گزارش می‌شود', (tester) async {
    List<SyllabusNode> reported = const [];
    final adapter = await _open(
      tester,
      seed: const [SyllabusNode(id: -1, title: 'بخش پیش‌تر', type: 'section')],
      onChanged: (n) => reported = n,
    );
    await tester.tap(find.text('open'));
    await _settle(tester);
    expect(find.text('بخش پیش‌تر'), findsWidgets);
    expect(adapter.syllabusRequests, 0);

    final row = find
        .ancestor(of: find.text('بخش پیش‌تر'), matching: find.byType(Row))
        .first;
    await tester.tap(
      find
          .descendant(
            of: row,
            matching: find.byIcon(Icons.delete_outline_rounded),
          )
          .first,
    );
    await _settle(tester);
    await tester.tap(find.text('حذف').last);
    await _settle(tester);

    expect(reported, isEmpty);
    expect(find.text('بخش پیش‌تر'), findsNothing);
    expect(adapter.syllabusRequests, 0);
  }, timeout: const Timeout(Duration(seconds: 40)));
}
