// test/_wallet_subs_scratch_test.dart — موقت، بعداً حذف می‌شود
//
// هدف: دیدنِ واقعیِ کارت «اشتراک‌های من» در کیف پول (دسکتاپ + موبایل) با
// داده‌ای نزدیک به محیط توسعه (یک اشتراک اصلی + دو افزونه با عنوان بلند)
// تا بی‌قوارگیِ استایل دیده شود. خروجی: دو PNG در همین پوشه.

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/my_wallet_desktop_view/pages/my_wallet_desktop_view.dart';
import 'package:smart_admin_app/shared/my_wallet_view/pages/my_wallet_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/commerce/customer_commerce_providers.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class _FakeAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final p = options.path;
    Object data;
    if (p.endsWith('wallet/transactions/')) {
      data = {
        'results': [
          {
            'id': 1,
            'wallet': 1,
            'amount': '940000',
            'transaction_type': 'CREDIT',
            'category': 'REFUND',
            'status': 'COMPLETED',
            'created_at': '2026-09-12T10:00:00Z',
          },
          {
            'id': 2,
            'wallet': 1,
            'amount': '300000',
            'transaction_type': 'DEBIT',
            'category': 'PURCHASE',
            'status': 'PENDING',
            'created_at': '2026-09-13T10:00:00Z',
          },
        ],
        'count': 2,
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
    } else if (p.endsWith('subscriptions/my/usage/')) {
      data = [
        {
          'subscription_id': 22,
          'plan': 'gold-12',
          'usages': [
            {
              'id': 1,
              'feature': 1,
              'feature_code': 'matchmaking.smart_search',
              'feature_title': 'جستجوی هوشمند',
              'feature_unit': 'request',
              'granted_units': '10',
              'bonus_units': '0',
              'carry_over_units': '0',
              'extra_granted_units': '0',
              'used_units': '0',
              'reserved_units': '0',
              'period_start': '2026-09-01T00:00:00Z',
              'period_end': '2026-12-30T00:00:00Z',
            },
          ],
        },
      ];
    } else if (p.endsWith('subscriptions/my/features/')) {
      data = [
        {
          'code': 'matchmaking.smart_search',
          'title': 'جستجوی هوشمند',
          'feature_type': 'QUOTA',
          'unit': 'جستجو',
          'is_metered': true,
          'unlimited': false,
          'limit': '10',
          'used': '0',
          'reserved': '0',
          'remaining': '10',
          'min_interval_days': 3,
          'next_available_at': null,
        },
        {
          'code': 'matchmaking.match_request',
          'title': 'درخواست معرفی',
          'feature_type': 'QUOTA',
          'unit': 'درخواست',
          'is_metered': true,
          'unlimited': false,
          'limit': '25',
          'used': '4',
          'reserved': '0',
          'remaining': '21',
          'min_interval_days': 0,
          'next_available_at': null,
        },
      ];
    } else if (p.contains('subscription')) {
      data = [
        {
          'id': 22,
          'plan': 5,
          'plan_code': 'gold-12',
          'plan_title': 'پلن طلایی — ۱۲ ماههٔ ویژه',
          'status': 'ACTIVE',
          'starts_at': '2026-03-01T00:00:00Z',
          'ends_at': '2026-12-30T00:00:00Z',
          'remaining_days': 70,
          'price_paid': '4900000',
          'currency': 'IRT',
          'parent_subscription': null,
        },
        {
          'id': 28,
          'plan': 9,
          'plan_code': 'addon-search',
          'plan_title': 'افزونهٔ جستجوی تکمیلی + مقایسهٔ AI',
          'status': 'ACTIVE',
          'starts_at': '2026-08-01T00:00:00Z',
          'ends_at': '2026-11-14T00:00:00Z',
          'remaining_days': 24,
          'price_paid': '1200000',
          'currency': 'IRT',
          'parent_subscription': 22,
        },
        {
          'id': 31,
          'plan': 11,
          'plan_code': 'addon-cases',
          'plan_title': 'افزونهٔ ظرفیت پرونده',
          'status': 'GRACE',
          'starts_at': '2026-05-01T00:00:00Z',
          'ends_at': '2026-10-05T00:00:00Z',
          'remaining_days': 0,
          'price_paid': '600000',
          'currency': 'IRT',
          'parent_subscription': 22,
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

Future<void> _pump(WidgetTester tester, Widget page, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  ApiClient().dio.httpClientAdapter = _FakeAdapter();

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DynamicThemeProvider()),
        ChangeNotifierProvider(create: (_) => WalletProvider()),
        ChangeNotifierProvider(create: (_) => SubscriptionProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
      ],
      child: MaterialApp(home: page),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    FlutterSecureStorage.setMockInitialValues({
      'user_type': 'customer',
      'customer_access_token': 'tok',
    });
    final loader = FontLoader('Vazirmatn');
    loader.addFont(rootBundle.load('fonts/vazirmatn/IRANYekanX-Regular.ttf'));
    await loader.load();
  });

  testWidgets('گلدن دسکتاپ — کارت اشتراک‌های من', (tester) async {
    await _pump(tester, const MyWalletDesktopView(), const Size(1560, 1024));
    final e = tester.takeException();
    // ignore: avoid_print
    print('DESKTOP EXCEPTION: $e');
    await expectLater(
      find.byType(MyWalletDesktopView),
      matchesGoldenFile('_wallet_subs_desktop_golden.png'),
    );
  });

  testWidgets('گلدن موبایل — کارت اشتراک‌های من', (tester) async {
    await _pump(tester, const MyWalletView(), const Size(393, 850));
    final e = tester.takeException();
    // ignore: avoid_print
    print('MOBILE EXCEPTION: $e');
    await expectLater(
      find.byType(MyWalletView),
      matchesGoldenFile('_wallet_subs_mobile_golden.png'),
    );
  });
}
