// test/wallet_desktop_screen_test.dart
//
// تست صفحه «کیف پول من» دسکتاپ: رندر با داده واقعیِ سرویس (Dio فیک)،
// نمایش موجودی/تراکنش/اشتراک و اعمال فیلتر سمت سرور روی کلیک چیپ.

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/my_wallet_desktop_view/pages/my_wallet_desktop_view.dart';
import 'package:smart_admin_app/shared/my_wallet_responsive_view/pages/my_wallet_responsive_view.dart';
import 'package:smart_admin_app/shared/my_wallet_view/pages/my_wallet_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/commerce/customer_commerce_providers.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class _FakeAdapter implements HttpClientAdapter {
  final List<RequestOptions> calls = [];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add(options);
    final p = options.path;
    Object data;
    if (p.endsWith('wallet/transactions/')) {
      final type = options.queryParameters['type'];
      final rows = type == 'DEBIT'
          ? [
              {
                'id': 2,
                'wallet': 1,
                'amount': '300000',
                'transaction_type': 'DEBIT',
                'category': 'PURCHASE',
                'status': 'COMPLETED',
                'created_at': '2026-09-12T10:00:00Z',
              }
            ]
          : [
              {
                'id': 1,
                'wallet': 1,
                'amount': '940000',
                'transaction_type': 'CREDIT',
                'category': 'REFUND',
                'status': 'COMPLETED',
                'created_at': '2026-09-12T10:00:00Z',
              },
            ];
      data = {
        'results': rows,
        'count': rows.length,
        'total_pages': 1,
        'current_page': 1,
        'has_next': false,
        'has_previous': false,
      };
    } else if (p.endsWith('wallet/')) {
      data = {
        'id': 1,
        'owner_type': 'CUSTOMER',
        'balance': '1140000',
        'blocked_amount': '0',
        'available_balance': '1140000',
        'currency': 'IRT',
        'status': 'ACTIVE',
      };
    } else if (p.contains('subscription')) {
      data = [
        {
          'id': 7,
          'plan': 5,
          'plan_title': 'پلن طلایی',
          'status': 'ACTIVE',
          'ends_at': '2026-09-25T00:00:00Z',
        },
      ];
    } else {
      data = const [];
    }
    return ResponseBody.fromString(
      jsonEncode({
        'success': true,
        'status_code': 200,
        'message': 'ok',
        'data': data,
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

Future<_FakeAdapter> _pumpDesktop(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1560, 1024);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final adapter = _FakeAdapter();
  ApiClient().dio.httpClientAdapter = adapter;

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DynamicThemeProvider()),
        ChangeNotifierProvider(create: (_) => WalletProvider()),
        ChangeNotifierProvider(create: (_) => SubscriptionProvider()),
      ],
      child: const MaterialApp(home: MyWalletDesktopView()),
    ),
  );
  await tester.pumpAndSettle();
  return adapter;
}

void main() {
  setUpAll(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('دسکتاپ کیف‌پول با داده سرور رندر می‌شود', (tester) async {
    await _pumpDesktop(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('آخرین تراکنش‌ها'), findsOneWidget);
    expect(find.text('اشتراک‌های من'), findsOneWidget);
    expect(find.text('پشتیبانی'), findsOneWidget);
    expect(find.text('افزایش اعتبار'), findsOneWidget);
    // موجودی قابل استفاده از سرور (۱٬۱۰٬۰۰۰)
    expect(find.textContaining('۱,۱۴۰,۰۰۰'), findsWidgets);
    // ردیف تراکنش بازپرداخت + اشتراک طلایی
    expect(find.text('بازپرداخت'), findsOneWidget);
    expect(find.text('پلن طلایی'), findsOneWidget);
    expect(find.text('تکمیل‌شده'), findsWidgets);
  });

  testWidgets('چیپ فیلتر، نوع تراکنش را سمت سرور تغییر می‌دهد',
      (tester) async {
    final adapter = await _pumpDesktop(tester);

    await tester.tap(find.text('برداشت'));
    await tester.pumpAndSettle();

    final lastTxCall = adapter.calls
        .lastWhere((c) => c.path.endsWith('wallet/transactions/'));
    expect(lastTxCall.queryParameters['type'], 'DEBIT');
    // لیست با پاسخ فیلترشده جایگزین شده — ردیف خرید دیده می‌شود
    expect(find.text('خرید'), findsOneWidget);
    expect(
      Provider.of<WalletProvider>(
        tester.element(find.byType(MyWalletDesktopView)),
        listen: false,
      ).txFilter,
      'DEBIT',
    );
  });

  for (final (width, expectDesktop) in [(393.0, false), (1560.0, true)]) {
    testWidgets(
        'لینک مشترک در عرض $width → ${expectDesktop ? 'دسکتاپ' : 'موبایل'}',
        (tester) async {
      tester.view.physicalSize = Size(width, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      ApiClient().dio.httpClientAdapter = _FakeAdapter();

      // خطاهای سرریز RenderFlex در صفحات از پیش موجود (زمینهٔ قرمز سوئیت،
      // بدون فونت واقعی تست) ربطی به انتخاب طرح ندارند — فیلتر می‌شوند.
      final original = FlutterError.onError;
      FlutterError.onError = (details) {
        if (details.exception.toString().contains('overflowed')) return;
        original?.call(details);
      };
      addTearDown(() => FlutterError.onError = original);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => DynamicThemeProvider()),
            ChangeNotifierProvider(create: (_) => WalletProvider()),
            ChangeNotifierProvider(create: (_) => SubscriptionProvider()),
            ChangeNotifierProvider(create: (_) => AuthProvider()),
          ],
          child: const MaterialApp(home: MyWalletResponsiveView()),
        ),
      );
      await tester.pumpAndSettle();
      FlutterError.onError = original;

      expect(
        find.byType(MyWalletDesktopView),
        expectDesktop ? findsOneWidget : findsNothing,
      );
      expect(
        find.byType(MyWalletView),
        expectDesktop ? findsNothing : findsOneWidget,
      );
    });
  }
}
