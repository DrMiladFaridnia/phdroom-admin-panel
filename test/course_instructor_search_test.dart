// test/course_instructor_search_test.dart
//
// «مدرسین نباید فقط با شناسه باشه» — تب مدرسین دیالوگ سرفصل با نوشتن نام
// یا شماره کاربر از /accounts/users/ پیشنهاد می‌گیرد و انتخاب می‌کند؛
// هیچ تایپِ شناسه‌ای باقی نمانده و افزودن مدرس با همان انتخاب انجام می‌شود.

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/course/pages/course_syllabus_manager_dialog.dart';
import 'package:smart_admin_app/shared/_host/app/providers/_dynamic_theme_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

const String _searchHint = 'جستجوی مدرس با نام یا شماره کاربر';

class _InstructorAdapter implements HttpClientAdapter {
  _InstructorAdapter({this.users = const []});

  final List<Map<String, dynamic>> users;

  /// q هایی که جستجوی کاربر با آن‌ها به سرور رفته
  final List<String> queries = [];

  /// بدنهٔ هر POST /instructors/
  final List<Map<String, dynamic>> added = [];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path;
    ResponseBody json(Object? data, [int code = 200]) =>
        ResponseBody.fromString(
          jsonEncode(data),
          code,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );

    if (path.endsWith('/accounts/users/')) {
      final q = options.uri.queryParameters['q'] ?? '';
      queries.add(q);
      final matches = users
          .where(
            (u) => '${u['full_name'] ?? ''}${u['username'] ?? ''}'.contains(q),
          )
          .toList();
      return json({
        'success': true,
        'status_code': 200,
        'message': 'لیست کاربران با موفقیت دریافت شد',
        'data': {
          'results': matches,
          'count': matches.length,
          'total_pages': 1,
          'current_page': 1,
          'has_next': false,
          'has_previous': false,
        },
      });
    }

    if (options.method == 'POST' && path.endsWith('/instructors/')) {
      final chunks = <int>[];
      await for (final c in requestStream!) {
        chunks.addAll(c);
      }
      final body = Map<String, dynamic>.from(
        jsonDecode(utf8.decode(chunks)) as Map,
      );
      added.add(body);
      return json({
        'success': true,
        'status_code': 201,
        'message': 'ایجاد شد',
        'data': {
          'id': 9,
          'course': 5,
          'user': body['user'],
          'username': 'ali.reza',
          'full_name': 'علی رضایی',
          'role': body['role'],
          'sort_order': body['sort_order'],
        },
      }, 201);
    }

    return json({'success': true, 'status_code': 200, 'data': <Object>[]});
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
  for (var i = 0; i < 14; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
  await tester.pump(const Duration(seconds: 1));
}

Future<_InstructorAdapter> _openInstructorsTab(
  WidgetTester tester, {
  List<Map<String, dynamic>> users = const [],
}) async {
  final adapter = _InstructorAdapter(users: users);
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
                  courseId: 5,
                  courseTitle: 'دوره آزمایشی',
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await _settle(tester);
  await tester.tap(find.text('مدرسین'));
  await _settle(tester);
  return adapter;
}

void main() {
  setUpAll(_loadVazirmatn);
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('نام را می‌نویسی → پیشنهاد از سرور، سپس انتخاب و افزودن', (
    tester,
  ) async {
    final adapter = await _openInstructorsTab(
      tester,
      users: const [
        {'id': 42, 'username': 'ali.reza', 'full_name': 'علی رضایی'},
        {'id': 7, 'username': 'reza.m', 'full_name': 'رضا محمدی'},
      ],
    );

    // هیچ فیلد تایپِ شناسه‌ای نمانده
    expect(find.text('شناسه کاربر مدرس'), findsNothing);

    await tester.enterText(find.widgetWithText(TextField, _searchHint), 'علی');
    await _settle(tester);

    expect(adapter.queries, ['علی']);
    expect(find.text('علی رضایی'), findsOneWidget);
    expect(find.text('رضا محمدی'), findsNothing);
    expect(find.text('شناسه ۴۲'), findsOneWidget);

    await tester.tap(find.text('علی رضایی'));
    await _settle(tester);
    expect(find.text('علی رضایی (@ali.reza)'), findsOneWidget);

    await tester.tap(find.text('افزودن مدرس'));
    await _settle(tester);

    expect(adapter.added, hasLength(1));
    expect(adapter.added.single['user'], 42);
    expect(adapter.added.single['role'], 'assistant');
    // پس از افزودن، فهرست از سرور دوباره خوانده می‌شود
    expect(find.text('علی رضایی (@ali.reza)'), findsNothing);
  }, timeout: const Timeout(Duration(seconds: 40)));

  testWidgets('نتیجه‌ای نیست → پیام؛ بدون انتخاب چیزی POST نمی‌رود', (
    tester,
  ) async {
    final adapter = await _openInstructorsTab(tester);

    await tester.enterText(find.widgetWithText(TextField, _searchHint), 'xyz');
    await _settle(tester);
    expect(find.text('کاربری با این نام یا شماره یافت نشد'), findsOneWidget);

    await tester.tap(find.text('افزودن مدرس'));
    await _settle(tester);
    expect(adapter.added, isEmpty);
    expect(adapter.queries, ['xyz']);
  }, timeout: const Timeout(Duration(seconds: 40)));
}
