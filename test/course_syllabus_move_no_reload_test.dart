// test/course_syllabus_move_no_reload_test.dart
//
// رگرسیون «جابه‌جایی بدون ریلود» — جابه‌جایی جلسات با درگ‌اند‌دراپ (به‌جای
// فلش) و جابه‌جایی بخش‌ها با دستهٔ درگ. ترتیب همان‌جا محلی عوض می‌شود و
// POST reorder درست می‌رود؛ هرگز GET /syllabus/ دوم (ریلود دیالوگ) زده
// نمی‌شود. فقط در خطای سرور ریلود/rollback رخ می‌دهد.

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

Map<String, dynamic> _lesson(int id, int order) => {
  'id': id,
  'course': 7,
  'parent': 1,
  'title': id == 2 ? 'جلسه یک' : 'جلسه دو',
  'type': 'lesson',
  'sort_order': order,
  'duration': null,
  'is_preview': false,
  'is_active': true,
  'children': <Object>[],
  'files': <Object>[],
};

Map<String, dynamic> _course() => {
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
};

Map<String, dynamic> _tagsPage() => {
  'results': <Object>[],
  'count': 0,
  'total_pages': 1,
  'current_page': 1,
  'has_next': false,
  'has_previous': false,
};

/// آدابتور مشترک: شمارش GET /syllabus/ + ثبت بدنهٔ POST reorder
class _SyllabusAdapter implements HttpClientAdapter {
  _SyllabusAdapter(this.sections);

  final List<Map<String, dynamic>> sections;
  int syllabusGets = 0;
  final List<List<Map<String, dynamic>>> reorderItems = [];

  ResponseBody _json(Map<String, dynamic> data) => ResponseBody.fromString(
    jsonEncode(data),
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  Map<String, dynamic> _envelope(Object? data) => {
    'success': true,
    'status_code': 200,
    'message': 'ok',
    'data': data,
  };

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path;
    if (path.endsWith('/syllabus/reorder/')) {
      final bytes = <int>[];
      if (requestStream != null) {
        await for (final chunk in requestStream) {
          bytes.addAll(chunk);
        }
      }
      final body = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      reorderItems.add((body['items'] as List).cast<Map<String, dynamic>>());
      return _json(_envelope(null));
    }
    if (path.endsWith('/syllabus/')) {
      syllabusGets++;
      return _json(_envelope(sections));
    }
    if (path.endsWith('/courses/7/')) {
      return _json(_envelope(_course()));
    }
    if (path.endsWith('/course-tags/')) {
      return _json(_envelope(_tagsPage()));
    }
    return _json(_envelope(<Object>[]));
  }
}

Map<String, dynamic> _section(
  int id,
  String title,
  int order, {
  List<Map<String, dynamic>> children = const [],
}) {
  return {
    'id': id,
    'course': 7,
    'parent': null,
    'title': title,
    'type': 'section',
    'sort_order': order,
    'duration': null,
    'is_preview': false,
    'is_active': true,
    'children': children,
    'files': <Object>[],
  };
}

Future<void> _openDialog(WidgetTester tester, _SyllabusAdapter adapter) async {
  FlutterSecureStorage.setMockInitialValues({});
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

  await tester.tap(find.text('open'));
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pump(const Duration(seconds: 1));
}

/// درگ دستی با حرکت پله‌ای تا آستانهٔ pan رد شود
Future<void> _dragBy(WidgetTester tester, Finder handle, Offset total) async {
  final gesture = await tester.startGesture(tester.getCenter(handle));
  addTearDown(gesture.removePointer);
  final steps = 12;
  for (var i = 1; i <= steps; i++) {
    await gesture.moveBy(Offset(total.dx / steps, total.dy / steps));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await gesture.up();
}

void main() {
  testWidgets(
    'درگ جلسه روی جلسهٔ دیگر: ترتیب محلی عوض می‌شود، دیالوگ ریلود نمی‌شود',
    (tester) async {
      final adapter = _SyllabusAdapter([
        _section(1, 'بخش تست', 1, children: [_lesson(2, 1), _lesson(3, 2)]),
      ]);
      await _openDialog(tester, adapter);
      expect(tester.takeException(), isNull);
      expect(adapter.syllabusGets, 1, reason: 'یک بار بارگذاری اولیه');

      // ترتیب اولیه: «جلسه یک» بالای «جلسه دو»
      double y(String t) => tester.getTopLeft(find.text(t)).dy;
      expect(y('جلسه یک'), lessThan(y('جلسه دو')));

      // دستهٔ درگ جلسهٔ اول را پایین می‌کشیم روی جلسهٔ دوم
      await _dragBy(
        tester,
        find.byKey(const ValueKey('lesson-drag-2')),
        const Offset(0, 40),
      );
      await _settle(tester);
      expect(tester.takeException(), isNull);

      // ۱) ترتیب همان‌جا عوض شد
      expect(y('جلسه دو'), lessThan(y('جلسه یک')));

      // ۲) هیچ ریلودی رخ نداد
      expect(
        adapter.syllabusGets,
        1,
        reason: 'بعد از جابه‌جایی GET /syllabus/ تکراری ممنوع',
      );

      // ۳) درخواست reorder درست: idها جابه‌جا، sort_order از ۱، parent بخش
      expect(adapter.reorderItems, hasLength(1));
      final items = adapter.reorderItems.single;
      expect(items.map((i) => i['id']).toList(), [3, 2]);
      expect(items.map((i) => i['sort_order']).toList(), [1, 2]);
      expect(items.every((i) => i['parent_id'] == 1), isTrue);
    },
    timeout: const Timeout(Duration(seconds: 30)),
  );

  testWidgets(
    'درگ دستهٔ بخش در ReorderableListView: بدون ریلود جابه‌جا می‌شود',
    (tester) async {
      final adapter = _SyllabusAdapter([
        _section(10, 'بخش الف', 1),
        _section(11, 'بخش ب', 2),
      ]);
      await _openDialog(tester, adapter);
      expect(tester.takeException(), isNull);
      expect(adapter.syllabusGets, 1);

      double y(String t) => tester.getTopLeft(find.text(t)).dy;
      expect(y('بخش الف'), lessThan(y('بخش ب')));

      // دو دستهٔ درگ: اولی مربوط به بخش الف
      await _dragBy(
        tester,
        find.byIcon(Icons.drag_handle_rounded).first,
        const Offset(0, 120),
      );
      await _settle(tester);
      expect(tester.takeException(), isNull);

      expect(y('بخش ب'), lessThan(y('بخش الف')));
      expect(adapter.syllabusGets, 1, reason: 'ریلود نکردن');
      expect(adapter.reorderItems, hasLength(1));
      final items = adapter.reorderItems.single;
      expect(items.map((i) => i['id']).toList(), [11, 10]);
      // سطح‌بالا: parent_id یا نیست یا null
      expect(items.every((i) => i['parent_id'] == null), isTrue);
    },
    timeout: const Timeout(Duration(seconds: 30)),
  );

  testWidgets('فلش بالا/پایین از درخت دسکتاپ حذف شده است', (tester) async {
    final adapter = _SyllabusAdapter([
      _section(1, 'بخش تست', 1, children: [_lesson(2, 1), _lesson(3, 2)]),
    ]);
    await _openDialog(tester, adapter);
    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.arrow_upward_rounded), findsNothing);
    expect(find.byIcon(Icons.arrow_downward_rounded), findsNothing);
    // هر جلسه دستهٔ درگ خودش را دارد
    expect(find.byKey(const ValueKey('lesson-drag-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('lesson-drag-3')), findsOneWidget);
  }, timeout: const Timeout(Duration(seconds: 30)));
}
