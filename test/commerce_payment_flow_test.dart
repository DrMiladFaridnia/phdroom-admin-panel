// test/commerce_payment_flow_test.dart
//
// دیالوگ پرداخت Commerce — دو علت قفل‌شدن صفحهٔ Checkout:
// 1) سرور URL درگاه برنمی‌گرداند و polling هرگز شروع نمی‌شد (اسپینر بی‌پایان).
// 2) MobileDialogSheet با subtitle تهی می‌ترکید و کل دیالوگ ErrorWidget می‌شد.

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_payment_flow.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.statuses);

  /// پاسخ‌های وضعیت پرداخت — به‌ترتیب صدا زده شدن polling.
  final List<String> statuses;
  final List<RequestOptions> calls = [];

  int _statusCalls = 0;

  String get _status =>
      statuses[(_statusCalls - 1).clamp(0, statuses.length - 1)];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add(options);
    if (options.path.endsWith('/status/')) _statusCalls++;
    return ResponseBody.fromString(
      jsonEncode({
        'success': true,
        'status_code': 200,
        'message': 'ok',
        'data': {
          'payment_id': 77,
          'order_id': 55,
          'status': _status,
          'amount': '500000',
        },
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

/// همان مسیر واقعی «پرداخت» بدون URL درگاه — نتیجه در [box] می‌نشیند.
Future<void> _openPayFlow(WidgetTester tester, _FakeAdapter adapter) async {
  ApiClient().dio.httpClientAdapter = adapter;
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => TextButton(
        onPressed: () async {
          _box.value = await CommercePaymentFlow.pay(
            context: context,
            paymentId: 77,
            paymentUrl: '',
            pollInterval: const Duration(milliseconds: 20),
            maxPolls: 2,
          );
        },
        child: const Text('pay'),
      ),
    ),
  ));
  await tester.tap(find.text('pay'));
  await tester.pump(); // باز شدن sheet
  await tester.pump(const Duration(milliseconds: 1)); // postFrame → _openGateway
  // subtitle تهی (بدون مبلغ) نباید ساختِ دیالوگ را بشکند.
  expect(find.text('پرداخت را انجام دادم'), findsOneWidget,
      reason: 'خود دیالوگ پرداخت باید رندر شده باشد');
}

final _box = _Box();

class _Box {
  PayFlowResult? value;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    _box.value = null;
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('URL درگاه خالی: polling شروع می‌شود و پرداخت موفق شناخته می‌شود',
      (tester) async {
    final adapter = _FakeAdapter(['SUCCESSFUL']);
    await _openPayFlow(tester, adapter);

    await tester.pump(const Duration(milliseconds: 25)); // اولین timer
    await tester.pump(); // پاسخ dio → pop
    await tester.pump(const Duration(milliseconds: 500)); // بسته شدن sheet

    expect(
      adapter.calls.where((c) => c.path.endsWith('payments/77/status/')),
      isNotEmpty,
      reason: 'بدون URL هم باید وضعیت از سرور پرسیده شود',
    );
    expect(_box.value?.outcome, PayOutcome.success);
    expect(_box.value?.status?.status, 'SUCCESSFUL');
    expect(tester.takeException(), isNull);
  });

  testWidgets('URL درگاه خالی: پرداخت ناموفق هم صفحه را نگه نمی‌دارد',
      (tester) async {
    final adapter = _FakeAdapter(['FAILED']);
    await _openPayFlow(tester, adapter);

    await tester.pump(const Duration(milliseconds: 25));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(_box.value?.outcome, PayOutcome.failed);
    expect(tester.takeException(), isNull);
  });

  testWidgets('پرداخت بی‌نتیجه پس از سقف polling به «در حال بررسی» می‌رسد',
      (tester) async {
    final adapter = _FakeAdapter(['PENDING']);
    await _openPayFlow(tester, adapter);

    // ۲ poll و سپس fallback نهایی (maxPolls = 2)
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 25));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 500));

    expect(_box.value?.outcome, PayOutcome.pendingReview);
    expect(find.text('پرداخت را انجام دادم'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
