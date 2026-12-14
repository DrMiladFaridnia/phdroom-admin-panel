// test/commerce_admin_kit_regression_test.dart
//
// رگرسیون‌های گزارش‌شده:
//  1) قابلیت‌ها: صفحه باید در عرض دسکتاپ بدون خطای layout رندر شود
//     (سرچ بدون Expanded = «Cannot hit test a render box...»)
//  2) مرکز عملیات: باید داده را واقعاً لود کند (initState گم‌شده =
//     «همیشه در حال لود»)، نه اینکه بی‌نهایت اسپینر بدهد
//  3) بازگشت وجه: در تب خالی، نوار تب‌ها باید قابل‌دسترسی و تعویض بماند

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/app/admin/features/commerce_ops/pages/commerce_operations_view.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/refunds_admin_view.dart';
import 'package:smart_admin_app/app/admin/features/subscription_admin/pages/subscription_features_view.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

class _FakeAdapter implements HttpClientAdapter {
  /// path -> body سازنده
  final Map<String, Object Function()> routes;
  final calls = <String>[];
  _FakeAdapter(this.routes);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? c,
  ) async {
    calls.add(o.path);
    for (final entry in routes.entries) {
      if (o.path.contains(entry.key)) {
        return ResponseBody.fromString(
          jsonEncode(entry.value()),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      }
    }
    return ResponseBody.fromString(
      jsonEncode({'results': [], 'count': 0, 'total_pages': 1, 'current_page': 1}),
      200,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );
  }
}

void _useDesktop(WidgetTester tester) {
  tester.view.physicalSize = const Size(1536, 1024);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('features page lays out and renders API rows at desktop width',
      (tester) async {
    _useDesktop(tester);
    final adapter = _FakeAdapter({
      'admin/features/': () => {
            'success': true,
              'status_code': 200,
              'message': 'ok',
              'data': [
                {
                  'id': 1,
                  'code': 'DEMO_X',
                  'title': 'قابلیت نمونه',
                  'module_code': 'matchmaking',
                  'full_key': 'matchmaking.demo_x',
                  'feature_type': 'QUOTA',
                  'unit': 'count',
                  'scope_type': 'CUSTOMER',
                  'default_reset_type': 'MONTHLY',
                  'is_metered': true,
                  'supports_addon': true,
                    'is_active': true,
                  },
                ],
      },
    });
    ApiClient().dio.httpClientAdapter = adapter;

    await tester.pumpWidget(
        const MaterialApp(home: SubscriptionFeaturesView()));
    await tester.pumpAndSettle();

    expect(find.byType(AdminPage), findsOneWidget);
    expect(find.text('قابلیت نمونه'), findsOneWidget);
    // سرچ باید در Row عریض محدود باشد: اگر unbounded بود این خطا می‌داد
    expect(tester.takeException(), isNull);
  });

  testWidgets('operations queue actually loads (not stuck on spinner)',
      (tester) async {
    _useDesktop(tester);
    final adapter = _FakeAdapter({
      'ops/fulfillment-failures/': () => {
            'results': [
              {
                'id': 4,
                'order_number': 'DEMO-ORD-0004',
                'status': 'PAID',
                'subtotal': '490000',
                'payable_amount': '490000',
                'paid_amount': '490000',
                'refunded_amount': '0',
                'created_at': '2026-09-10T10:00:00Z',
                'items': [],
                'ops_kind': 'fulfillment_failed',
                'retryable': true,
                'fulfillment_error': 'DEMO: خطای تحویل',
              },
            ],
            'count': 1,
            'total_pages': 1,
            'current_page': 1,
          },
    });
    ApiClient().dio.httpClientAdapter = adapter;

    await tester.pumpWidget(const MaterialApp(home: CommerceOperationsView()));
    await tester.pumpAndSettle();

    expect(find.text('DEMO-ORD-0004'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(adapter.calls.any((c) => c.contains('fulfillment-failures')),
        isTrue,
        reason: 'صفحه باید در initState درخواست بزند');
  });

  testWidgets('refunds keeps tab bar usable when a tab is empty',
      (tester) async {
    _useDesktop(tester);
    // همه تب‌ها خالی (به‌جز شمارنده‌ها) -> تب فعال خالی است ولی باید
    // بتوان به تب دیگری زد.
    ApiClient().dio.httpClientAdapter = _FakeAdapter({
      'refunds/admin/': () => {
            'results': [],
            'count': 0,
            'total_pages': 1,
            'current_page': 1,
          },
    });

    await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: RefundsAdminView())));
    await tester.pumpAndSettle();

    // نوار تب حتی در حالت خالی دیده می‌شود
    expect(find.textContaining('در حال پردازش'), findsWidgets);
    expect(find.textContaining('موفق'), findsWidgets);

    // حالت خالی هم نمایش داده می‌شود
    expect(find.text('موردی در این وضعیت وجود ندارد'), findsOneWidget);

    // تغییر تب کار می‌کند
    await tester.tap(find.textContaining('ناموفق').first);
    await tester.pumpAndSettle();
    expect(find.text('موردی در این وضعیت وجود ندارد'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
