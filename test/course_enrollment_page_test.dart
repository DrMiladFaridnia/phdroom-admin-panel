// test/course_enrollment_page_test.dart
//
// صفحهٔ ادمین «ثبت‌نام‌ها» روی Admin UI Kit + بک‌اند واقعی LMS:
// رندر ردیف‌ها با نام کاربر/دوره/پیشرفت، باز شدن Drawer جزئیات با تاچ ردیف
// و نبودِ خطای layout در عرض دسکتاپ.

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/app/admin/features/course/pages/enrollment_management_desktop_view.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

/// Finder را به داخل KitModal محدود می‌کند تا متن‌های جدول لیست
/// (که در پس‌زمینه همچنان دیده می‌شوند) با assertions دیالوگ تداخل نکنند.
Finder inDialog(Finder finder) => find.descendant(
      of: find.byType(KitModal),
      matching: finder,
    );

class _FakeAdapter implements HttpClientAdapter {
  final List<Map<String, dynamic>> rows;

  /// پاسخ اختصاصی برای GET enrollments/{id}/ — پیش‌فرض: همان ردیف
  /// لیست اما بدون فیلدهای نام کاربر/عنوان (آینهٔ EnrollmentDetailSerializer).
  final Map<String, dynamic>? Function(int id)? detailFor;

  _FakeAdapter(this.rows, {this.detailFor});

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? c,
  ) async {
    // detail endpoint: /course/enrollments/{id}/
    final detailMatch = RegExp(r'enrollments/(\d+)/?\??').firstMatch(o.path);
    if (detailMatch != null && !o.path.contains('status=')) {
      final id = int.parse(detailMatch.group(1)!);
      final payload = detailFor != null ? detailFor!(id) : null;
      if (payload != null) {
        return ResponseBody.fromString(
          jsonEncode(payload),
          200,
          headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
        );
      }
    }
    final filtered = o.path.contains('status=')
        ? rows
            .where((r) =>
                o.path.split('status=').last.startsWith(r['status'].toString()))
            .toList()
        : rows;
    return ResponseBody.fromString(
      jsonEncode({
        'results': filtered,
        'count': filtered.length,
        'total_pages': 1,
        'current_page': 1,
        'has_next': false,
        'has_previous': false,
      }),
      200,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );
  }
}

Map<String, dynamic> _row(
  int id,
  String user,
  String course,
  String status, {
  int total = 10,
  int done = 4,
  double pct = 40,
}) =>
    {
      'id': id,
      'user': id + 100,
      'username': user,
      'full_name': 'کاربر $user',
      'course': id + 50,
      'course_title': course,
      'course_slug': 'c-$id',
      'status': status,
      'enrolled_at': '2026-09-01T10:00:00Z',
      'completed_at': null,
      'expires_at': null,
      'progress': {
        'total_items': total,
        'completed_items': done,
        'progress_percent': '$pct',
      },
    };

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('enrollments page renders users, courses and progress',
      (tester) async {
    tester.view.physicalSize = const Size(1536, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    ApiClient().dio.httpClientAdapter = _FakeAdapter([
      _row(1, 'sara', 'دوره پایتون', 'active'),
      _row(2, 'reza', 'دوره SQL', 'completed', done: 10, pct: 100),
    ]);

    await tester.pumpWidget(
        const MaterialApp(home: EnrollmentManagementDesktopView()));
    await tester.pumpAndSettle();

    expect(find.byType(AdminPage), findsOneWidget);
    expect(find.text('کاربر sara'), findsWidgets);
    expect(find.text('دوره پایتون'), findsWidgets);
    expect(find.text('دوره SQL'), findsWidgets);
    expect(find.textContaining('4 / 10'), findsWidgets);
    expect(find.textContaining('۱۰۰٪'), findsWidgets);
    expect(find.text('در حال یادگیری'), findsWidgets);
    expect(find.text('تکمیل‌شده'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('row tap opens the details dialog', (tester) async {
    tester.view.physicalSize = const Size(1536, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    ApiClient().dio.httpClientAdapter = _FakeAdapter([
      _row(1, 'sara', 'دوره پایتون', 'active'),
    ]);

    await tester.pumpWidget(
        const MaterialApp(home: EnrollmentManagementDesktopView()));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(AdminRowActionIcon).last);
    await tester.pumpAndSettle();

    expect(find.text('ثبت‌نام'), findsWidgets); // برچسب ردیف دیالوگ
    expect(find.textContaining('(sara)'), findsOneWidget);
    expect(find.text('دوره پایتون'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'details dialog merges backend detail with row and shows full info',
      (tester) async {
    tester.view.physicalSize = const Size(1536, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // detail واقعی EnrollmentDetailSerializer: بدون username/full_name/
    // course_title، ولی با order_item و تاریخ دقیق.
    ApiClient().dio.httpClientAdapter = _FakeAdapter(
      [
        _row(1, 'sara', 'دوره پایتون', 'completed', done: 10, pct: 100),
      ],
      detailFor: (id) => {
        'id': id,
        'user': 101,
        'course': 51,
        'order_item': 77,
        'status': 'completed',
        'enrolled_at': '2026-09-01T10:00:00Z',
        'started_at': '2026-09-02T09:00:00Z',
        'completed_at': '2026-09-20T18:30:00Z',
        'expires_at': null,
        'created_at': '2026-09-01T10:00:00Z',
        'updated_at': '2026-09-20T18:30:00Z',
        'progress': {
          'total_items': 10,
          'completed_items': 10,
          'progress_percent': '100.0',
        },
      },
    );

    await tester.pumpWidget(
        const MaterialApp(home: EnrollmentManagementDesktopView()));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(AdminRowActionIcon).last);
    await tester.pumpAndSettle();

    // fallback از ردیف لیست — نام کاربر و عنوان دوره نباید گم شوند.
    expect(inDialog(find.textContaining('کاربر sara (sara)')), findsOneWidget);
    expect(inDialog(find.text('دوره پایتون')), findsNWidgets(2));
    // مقادیر دقیق جزئیات سرور.
    expect(inDialog(find.textContaining('#۷۷')), findsOneWidget);
    expect(inDialog(find.text('دسترسی و گواهینامه')), findsOneWidget);
    expect(
        inDialog(find.textContaining('گواهینامه قابل صدور')), findsOneWidget);
    // چهار کارت خلاصه.
    expect(inDialog(find.text('وضعیت')), findsNWidgets(2));
    expect(inDialog(find.text('پیشرفت دوره')), findsOneWidget);
    expect(inDialog(find.text('شناسه ثبت‌نام')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'details dialog still opens when the detail endpoint fails',
      (tester) async {
    tester.view.physicalSize = const Size(1536, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    ApiClient().dio.httpClientAdapter = _FakeAdapter(
      [_row(1, 'sara', 'دوره پایتون', 'active')],
      detailFor: (id) => null, // شبیه‌سازی شکست/خالی بودن جزئیات
    );

    await tester.pumpWidget(
        const MaterialApp(home: EnrollmentManagementDesktopView()));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(AdminRowActionIcon).last);
    await tester.pumpAndSettle();

    // حتی بدون جزئیات کامل، دیالوگ اطلاعات ردیف را نشان می‌دهد.
    expect(find.textContaining('(sara)'), findsOneWidget);
    expect(find.text('دوره پایتون'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
