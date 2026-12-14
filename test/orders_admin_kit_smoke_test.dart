// test/orders_admin_kit_smoke_test.dart
//
// Smoke test: the orders admin page rewritten on admin_ui_kit must render its
// AdminPage shell, KPI cards, filter bar and table box (with real-shaped API
// rows via a fake Dio adapter) at desktop 1536x1024 — no overflow, no crash.

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:smart_admin_app/app/admin/features/orders_admin/pages/orders_admin_view.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

class _FakeAdapter implements HttpClientAdapter {
  final List<Map<String, dynamic>> rows;
  final int count;
  final int totalPages;
  _FakeAdapter(this.rows, {this.count = 45, this.totalPages = 3});

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? c,
  ) async {
    return ResponseBody.fromString(
      jsonEncode({
        'results': rows,
        'count': count,
        'total_pages': totalPages,
        'current_page': 1,
        'has_next': totalPages > 1,
        'has_previous': false,
      }),
      200,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );
  }
}

Map<String, dynamic> _order(int id, String no, String buyer, {String status = 'PAID'}) =>
    {
      'id': id,
      'order_number': no,
      'status': status,
      'subtotal': '3190000',
      'discount_amount': '290000',
      'wallet_amount': '0',
      'tax_amount': '0',
      'fee_amount': '0',
      'total_amount': '3190000',
      'payable_amount': '2900000',
      'paid_amount': status == 'PAID' ? '2900000' : '0',
      'refunded_amount': '0',
      'currency': 'IRT',
      'created_at': '2026-09-10T10:00:00Z',
      'buyer': {'type': 'CUSTOMER', 'id': 5288, 'name': buyer},
      'items': [
        {'id': 1, 'item_type': 'SUBSCRIPTION', 'title': 'پلن حرفه‌ای', 'quantity': 1, 'final_price': '2900000'},
      ],
    };

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  testWidgets('orders page renders AdminPage shell + KPIs + rows (1536x1024)',
      (tester) async {
    tester.view.physicalSize = const Size(1536, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    ApiClient().dio.httpClientAdapter = _FakeAdapter([
      _order(1, 'DEMO-ORD-0001', 'سارا محمدی'),
      _order(2, 'DEMO-ORD-0002', 'مهدی رضایی', status: 'AWAITING_PAYMENT'),
    ]);

    final router = GoRouter(
      initialLocation: '/orders/admin',
      routes: [
        GoRoute(
          path: '/orders/admin',
          builder: (_, __) => const OrdersAdminView(),
        ),
        GoRoute(
          path: '/orders/admin/detail',
          builder: (_, __) => const Scaffold(body: Text('detail-page')),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    // سربرگ صفحه از کیت — عنوان داخل صفحه نیست (تاپ‌بار شل) و جدول هم
    // تایتل داخلی ندارد؛ فقط ستون‌ها/ردیف‌ها.
    expect(find.byType(AdminPage), findsOneWidget);
    expect(find.text('لیست سفارش‌ها'), findsNothing);
    expect(find.text('شماره سفارش'), findsOneWidget);

    // کارت‌های KPI (سبک تخفیف‌ها)
    expect(find.byType(AdminKpiCard), findsNWidgets(4));
    expect(find.text('کل سفارش‌ها'), findsOneWidget);

    // دادهٔ واقعی از API
    expect(find.text('DEMO-ORD-0001'), findsOneWidget);
    expect(find.text('سارا محمدی'), findsOneWidget);
    expect(find.text('مهدی رضایی'), findsOneWidget);

    // باکس جدول + پیجینیشن سبک اخبار (متن نمایش در خودش)
    expect(find.byType(AdminTableBox), findsOneWidget);
    expect(find.textContaining('نمایش'), findsWidgets);

    expect(tester.takeException(), isNull);
  });

  testWidgets('orders page switches to mobile cards on android size',
      (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    ApiClient().dio.httpClientAdapter = _FakeAdapter([
      _order(1, 'DEMO-ORD-0001', 'سارا محمدی'),
      _order(2, 'DEMO-ORD-0002', 'مهدی رضایی', status: 'AWAITING_PAYMENT'),
    ]);

    final router = GoRouter(
      initialLocation: '/orders/admin',
      routes: [
        GoRoute(
          path: '/orders/admin',
          builder: (_, __) => const OrdersAdminView(),
        ),
        GoRoute(
          path: '/orders/admin/detail',
          builder: (_, __) => const Scaffold(body: Text('detail-page')),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    // کارت‌های موبایل: ردیف جدول نیست؛ سرستون‌ها نمایش داده نمی‌شوند
    expect(find.text('شماره سفارش'), findsNothing);
    expect(find.text('DEMO-ORD-0001'), findsOneWidget);
    expect(find.text('DEMO-ORD-0002'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('orders table navigates to details on row tap',
      (tester) async {
    tester.view.physicalSize = const Size(1536, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    ApiClient().dio.httpClientAdapter = _FakeAdapter([
      _order(1, 'DEMO-ORD-0001', 'سارا محمدی'),
    ]);

    final router = GoRouter(
      initialLocation: '/orders/admin',
      routes: [
        GoRoute(
          path: '/orders/admin',
          builder: (_, __) => const OrdersAdminView(),
        ),
        GoRoute(
          path: '/orders/admin/detail',
          builder: (c, s) => Scaffold(
            body: Text('detail-${s.extra}', textDirection: TextDirection.ltr),
          ),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('DEMO-ORD-0001'));
    await tester.pumpAndSettle();

    expect(find.text('detail-1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
