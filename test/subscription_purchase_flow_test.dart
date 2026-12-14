// test/subscription_purchase_flow_test.dart
//
// خرید اشتراک از داخل شل (ShellRoute → Navigator داخلی).
// رگرسیون: «پرداخت آنلاین» باید شیت را ببندد، نه خودِ صفحه را — pop با
// context صفحه، Navigator شل را می‌ترکاند و صفحه سفید می‌شد.
// مقصد نهایی هم مثل چک‌اوت صفحهٔ رسید پرداخت است.

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/features/subscription/subscription_page.dart';
import 'package:smart_admin_app/shared/_host/app/providers/commerce/customer_commerce_providers.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

const _plan = {
  'id': 78,
  'code': 'test',
  'title': 'پلن کاربر ماژول اصلی',
  'plan_type': 'SUBSCRIPTION',
  'audience_type': 'CUSTOMER',
  'duration_value': 1,
  'duration_unit': 'DAY',
  'price': 50000,
  'upgrade_rank': 1,
  'upgrade_allowed': true,
  'is_active': true,
  'items': [
    {
      'item_type': 'FEATURE',
      'feature_key': 'matchmaking.smart_search',
      'value_number': '1.00',
    },
  ],
  'is_sold': false,
};

const _sub = {
  'id': 12,
  'plan': 78,
  'plan_code': 'test',
  'plan_title': 'پلن کاربر ماژول اصلی',
  'status': 'ACTIVE',
  'starts_at': '2026-10-01T10:00:00Z',
  'ends_at': '2026-10-08T10:00:00Z',
  'remaining_days': 2,
  'auto_renew': false,
  'price_paid': 50000,
};

class _Adapter implements HttpClientAdapter {
  _Adapter({this.withSub = false});

  /// فقط تست تمدید به اشتراک فعال نیاز دارد؛ بقیه خرید پلن تازه‌اند.
  final bool withSub;

  @override
  void close({bool force = false}) {}

  final paths = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.path;
    paths.add('${options.method} $path');
    Object data;
    if (path.contains('subscriptions/plans/')) {
      data = {
        'count': 1,
        'results': [_plan],
        'total_pages': 1,
        'current_page': 1,
      };
    } else if (path.endsWith('subscriptions/purchase/')) {
      // سرور درگاه را لازم می‌کند: payment_id دارد، URL را نه (تست بدون
      // url_launcher؛ کاربر خودِ شیت «پرداخت را انجام دادم» را می‌زند).
      data = {
        'order_id': 555,
        'order_number': 'ORD-555',
        'status': 'PENDING',
        'payable_amount': 50000,
        'payment_required': true,
        'payment_id': 91,
        'payment_url': '',
      };
    } else if (path.contains('payments/91/status/')) {
      data = const {
        'id': 91,
        'order_id': 555,
        'status': 'SUCCESSFUL',
        'amount': 50000,
        'tracking_code': 'TRK-1',
      };
    } else if (path.endsWith('subscriptions/12/renew/')) {
      data = _sub;
    } else if (path.contains('subscriptions/my/features/') ||
        path.contains('subscriptions/my/usage/')) {
      data = const <Object>[];
    } else if (path.contains('subscriptions/my/')) {
      data = withSub ? [_sub] : const <Object>[];
    } else {
      data = const <Object>{};
    }
    return ResponseBody.fromString(
      jsonEncode({'success': true, 'status_code': 200, 'data': data}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

class _ReceiptSpy extends StatelessWidget {
  const _ReceiptSpy();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('رسید-تست')));
}

/// همان شکل تولیدی: صفحهٔ اشتراک داخل ShellRoute (پس روی Navigatorِ
/// داخلی شل) و رسید پرداخت خواهرِ ریشه.
Future<_Adapter> _open(
  WidgetTester tester, {
  double width = 390,
  bool withSub = false,
}) async {
  final adapter = _Adapter(withSub: withSub);
  ApiClient().dio.httpClientAdapter = adapter;
  tester.view.physicalSize = Size(width, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: '/customer-dashboard/subscriptions',
    routes: [
      ShellRoute(
        pageBuilder: (context, state, child) =>
            NoTransitionPage(child: Scaffold(body: child)),
        routes: [
          GoRoute(
            path: '/customer-dashboard/subscriptions',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: SubscriptionPage()),
          ),
        ],
      ),
      GoRoute(
        path: '/customer-dashboard/purchase-receipt-mobile',
        builder: (context, state) => const _ReceiptSpy(),
      ),
    ],
  );
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DynamicThemeProvider()),
        ChangeNotifierProvider(create: (_) => SubscriptionProvider()),
        ChangeNotifierProvider(create: (_) => PlansProvider()),
        ChangeNotifierProvider(create: (_) => CenterProvider()),
        ChangeNotifierProvider(create: (_) => WalletProvider()),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.text('پلن کاربر ماژول اصلی'), findsWidgets);
  return adapter;
}

/// CTA کارت پلن → شیت خرید → «پرداخت آنلاین» → شیت انتظار درگاه.
///
/// پمپ‌ها کوتاه و شمارش‌شده‌اند (نه pumpAndSettle): شیت انتظار یک
/// CircularProgress بی‌پایان + تایمر polling ۳ ثانیه‌ای دارد؛
/// pumpAndSettle زمان را جلو می‌برد و پرداخت خودکار «موفق» می‌شود.
Future<void> _settleSheet(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

Future<void> _openPurchaseSheet(WidgetTester tester) async {
  final cta = find.text('انتخاب پلن کاربر ماژول اصلی');
  await tester.ensureVisible(cta);
  await tester.pumpAndSettle();
  await tester.tap(cta);
  await _settleSheet(tester);
  expect(find.text('خرید «پلن کاربر ماژول اصلی»'), findsOneWidget);
}

Future<void> _toGatewaySheet(WidgetTester tester) async {
  await _openPurchaseSheet(tester);
  await tester.tap(find.text('پرداخت آنلاین'));
  await _settleSheet(tester);
}

Future<void> _loadVazirmatn() async {
  final loader = FontLoader('Vazirmatn');
  for (final f in const [
    'IRANYekanX-Regular.ttf',
    'IRANYekanX-Medium.ttf',
    'IRANYekanX-Bold.ttf',
  ]) {
    loader.addFont(rootBundle.load('fonts/vazirmatn/$f'));
  }
  await loader.load();
}

void main() {
  setUpAll(_loadVazirmatn);
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('پرداخت آنلاین شیت را می‌بندد و صفحه باقی می‌ماند', (
    tester,
  ) async {
    final adapter = await _open(tester);
    await _toGatewaySheet(tester);

    // باگ: صفحهٔ شل pop می‌شد → محتوای سفید.
    expect(find.byType(SubscriptionPage), findsOneWidget);
    expect(find.text('خرید اشتراک'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(
      adapter.paths.any((p) => p.contains('subscriptions/purchase/')),
      isTrue,
    );
  });

  testWidgets('انصراف از درگاه: شیت ناموفق روی همان صفحه', (tester) async {
    await _open(tester);
    await _toGatewaySheet(tester);
    await tester.tap(find.text('بازگشت'));
    await tester.pumpAndSettle();

    expect(find.text('پرداخت ناموفق'), findsOneWidget);
    expect(find.byType(SubscriptionPage), findsOneWidget);
    await tester.tap(find.text('باشه'));
    await tester.pumpAndSettle();
    expect(find.text('پرداخت ناموفق'), findsNothing);
    expect(find.byType(SubscriptionPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('پرداخت موفق مثل چک‌اوت به رسید می‌رود', (tester) async {
    final adapter = await _open(tester);
    await _toGatewaySheet(tester);
    await tester.tap(find.text('پرداخت را انجام دادم'));
    await tester.pumpAndSettle();

    expect(find.text('رسید-تست'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(adapter.paths.any((p) => p.contains('payments/91/status/')), isTrue);
  });

  testWidgets('انصراف از خرید: شیت بسته می‌شود و صفحه می‌ماند', (tester) async {
    await _open(tester);
    await _openPurchaseSheet(tester);

    await tester.tap(find.text('انصراف'));
    await tester.pumpAndSettle();
    expect(find.text('خرید «پلن کاربر ماژول اصلی»'), findsNothing);
    expect(find.byType(SubscriptionPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // دسکتاپ (≥۱۱۰۰) همان شیت را با showDialog باز می‌کند، نه bottom sheet —
  // مسیر pop آن جدا است و باید جدا هم سنجیده شود.
  for (final width in const [1440.0, 760.0]) {
    testWidgets('width=$width: پرداخت آنلاین و انصراف صفحه را نمی‌بندند', (
      tester,
    ) async {
      await _open(tester, width: width);
      await _openPurchaseSheet(tester);
      await tester.tap(find.text('انصراف'));
      await tester.pumpAndSettle();
      expect(find.text('خرید «پلن کاربر ماژول اصلی»'), findsNothing);
      expect(find.byType(SubscriptionPage), findsOneWidget);

      await _openPurchaseSheet(tester);
      await tester.tap(find.text('پرداخت آنلاین'));
      await _settleSheet(tester);
      expect(find.byType(SubscriptionPage), findsOneWidget);
      expect(find.text('خرید اشتراک'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('width=$width: انصراف از تمدید صفحه را نمی‌بندد', (
      tester,
    ) async {
      await _open(tester, width: width, withSub: true);
      final renew = find.text('تمدید');
      await tester.ensureVisible(renew);
      await tester.pumpAndSettle();
      await tester.tap(renew);
      await _settleSheet(tester);
      expect(find.text('تمدید اشتراک'), findsOneWidget);

      await tester.tap(find.text('انصراف'));
      await tester.pumpAndSettle();
      expect(find.text('تمدید اشتراک'), findsNothing);
      expect(find.byType(SubscriptionPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('تمدید: شیت تأیید و شیت نتیجه صفحه را نمی‌بندند', (tester) async {
    final adapter = await _open(tester, withSub: true);
    final renew = find.text('تمدید');
    await tester.ensureVisible(renew);
    await tester.pumpAndSettle();
    await tester.tap(renew);
    await _settleSheet(tester);
    expect(find.text('تمدید اشتراک'), findsOneWidget);

    await tester.tap(find.text('تأیید و تمدید'));
    await tester.pumpAndSettle();
    expect(find.text('تمدید شد'), findsOneWidget);
    expect(find.byType(SubscriptionPage), findsOneWidget);
    expect(
      adapter.paths.any((p) => p.contains('subscriptions/12/renew/')),
      isTrue,
    );

    await tester.tap(find.text('باشه'));
    await tester.pumpAndSettle();
    expect(find.byType(SubscriptionPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
