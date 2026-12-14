// test/subscription_page_widths_test.dart
//
// همان پاسخ واقعی سرور (یک پلن با آیتم FEATURE/TEST و value_boolean، price رشته‌ای)
// در چند عرض مرورگر — صفحه نباید در هیچ عرضی به «infinite height» بخورد.

import 'dart:convert';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/features/subscription/presentation/subscription_design.dart';
import 'package:smart_admin_app/app/features/subscription/presentation/widgets/subscription_comparison_section.dart';
import 'package:smart_admin_app/app/features/subscription/subscription_page.dart';
import 'package:smart_admin_app/shared/_host/app/providers/commerce/customer_commerce_providers.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

// کپیِ دقیق بدنه‌ای که سرور 192.168.1.203:8095 برای /plans/ برگرداند.
const _serverPlan = {
  'id': 78,
  'code': 'test',
  'title': 'پلن کاربر ماژول اصلی',
  'description': 'test',
  'plan_type': 'SUBSCRIPTION',
  'audience_type': 'CUSTOMER',
  'duration_value': 1,
  'duration_unit': 'DAY',
  'price': '50000',
  'original_price': '50000',
  'currency': 'IRT',
  'trial_days': 0,
  'grace_days': 0,
  'renewable': true,
  'auto_renew_allowed': false,
  'upgrade_allowed': true,
  'upgrade_rank': 1,
  'purchase_limit': null,
  'is_public': true,
  'is_featured': false,
  'is_active': true,
  'center_id': 2,
  'region_id': null,
  'sort_order': 0,
  'items': [
    {
      'id': 237,
      'item_type': 'FEATURE',
      'feature_key': 'matchmaking.smart_search',
      'value_number': '1.00',
      'is_unlimited': false,
    },
    {
      'id': 238,
      'item_type': 'FEATURE',
      'feature_key': 'matchmaking.profile_photo',
      'value_boolean': true,
      'is_unlimited': false,
    },
    {
      'id': 239,
      'item_type': 'TEST',
      'feature_key': '',
      'resource_type': 'test',
      'resource_id': 1,
    },
  ],
  'is_sold': false,
};

const _serverSub = {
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
  const _Adapter(this.withSubscription, {this.planCount = 1});
  final bool withSubscription;
  final int planCount;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.path;
    final Object data = path.contains('subscriptions/plans/')
        ? {
            'count': planCount,
            'results': [
              for (var i = 0; i < planCount; i++)
                if (i == 0)
                  _serverPlan
                else
                  <String, Object?>{
                    ..._serverPlan,
                    'id': 78 + i,
                    'title': 'پلن دوم',
                  },
            ],
            'total_pages': 1,
            'current_page': 1,
          }
        : path.contains('subscriptions/my/')
        ? (withSubscription ? [_serverSub] : <Object>[])
        : const <Object>[];
    return ResponseBody.fromString(
      jsonEncode({'success': true, 'data': data}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

/// عرض کارت پلن در عرض پنجره: یک‌سوم ستون محتوا (لبه ۱۶ از هر سو)
/// منظر دو فاصله، در بازهٔ [220, 360].
double _cardWidthFor(double viewportWidth) =>
    ((viewportWidth - 32 - 2 * SubSizes.planGap) / SubSizes.plansPerRow)
        .clamp(SubSizes.minPlanCardWidth, SubSizes.maxPlanCardWidth)
        .toDouble();

/// کارت‌های پلن = همان SizedBoxها با عرض محاسبه‌شده.
Finder _planCards(double viewportWidth) {
  final w = _cardWidthFor(viewportWidth);
  return find.byWidgetPredicate((x) => x is SizedBox && x.width == w);
}

Future<void> _open(
  WidgetTester tester,
  double width,
  bool withSub, {
  int planCount = 1,
}) async {
  ApiClient().dio.httpClientAdapter = _Adapter(withSub, planCount: planCount);
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DynamicThemeProvider()),
        ChangeNotifierProvider(create: (_) => SubscriptionProvider()),
        ChangeNotifierProvider(create: (_) => PlansProvider()),
        ChangeNotifierProvider(create: (_) => CenterProvider()),
      ],
      child: MaterialApp(home: Scaffold(body: const SubscriptionPage())),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  for (final width in const [390.0, 719.0, 720.0, 900.0, 1100.0, 1440.0]) {
    for (final withSub in const [true, false]) {
      testWidgets('width=$width withSubscription=$withSub renders', (
        tester,
      ) async {
        await _open(tester, width, withSub);
        expect(tester.takeException(), isNull);
        expect(find.text('پلن کاربر ماژول اصلی'), findsWidgets);
      });
    }
  }

  // جدول مقایسه دیگر دکمهٔ باز/بسته ندارد — همیشه زیر کارت‌هاست.
  for (final width in const [390.0, 900.0, 1000.0, 1440.0]) {
    testWidgets('comparison table is always visible at $width', (tester) async {
      await _open(tester, width, true);
      await tester.ensureVisible(find.text('مقایسه امکانات پلن‌ها'));
      await tester.pumpAndSettle();
      expect(find.byType(SubscriptionComparisonSection), findsOneWidget);
      expect(find.text('جستجوی هوشمند'), findsOneWidget);
      // چیپ قدیمی «مقایسه پلن‌ها» رفته است.
      expect(find.text('مقایسه پلن‌ها'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  // سه پلن: هر سه در یک ردیف جا می‌شوند و ردیف مرکزچین است.
  testWidgets('three plans fit in one centered row', (tester) async {
    await _open(tester, 1440, false, planCount: 3);
    final cards = _planCards(1440);
    expect(cards, findsNWidgets(3));
    final rects = [for (var i = 0; i < 3; i++) tester.getRect(cards.at(i))];
    expect(rects[0].top, rects[1].top);
    expect(rects[1].top, rects[2].top);
    final rowLeft = rects.map((r) => r.left).reduce(math.min);
    final rowRight = rects.map((r) => r.right).reduce(math.max);
    expect(rowRight - rowLeft, lessThanOrEqualTo(1440 - 32));
    expect((rowLeft + rowRight) / 2, closeTo(720, 1));
  });

  // تک‌پلن: همان عرض یک‌سوم را دارد و از وسط می‌ایستد، نه از لبهٔ چپ.
  testWidgets('a lone plan card stands centered', (tester) async {
    await _open(tester, 1000, true);
    final cards = _planCards(1000);
    expect(cards, findsOneWidget);
    final r = tester.getRect(cards);
    expect(r.center.dx, closeTo(500, 1));
    expect(r.width, lessThan(1000 - 32));
  });

  // لبهٔ چپ/راست ۱۶ در دسکتاپ (قاعدهٔ صفحات ادمین/role_list):
  // صفحه دیگر در ستون مرکزچین کوچک نمی‌شود.
  for (final width in const [1100.0, 1440.0]) {
    testWidgets('width=$width keeps a 16px edge, not a centered column', (
      tester,
    ) async {
      await _open(tester, width, true);
      expect(
        tester.getRect(find.text('انتخاب اشتراک')).right,
        closeTo(width - 16, 1),
      );
      // سرصفحهٔ «اشتراک من» و پنل راهنما حذف شده‌اند؛ اولین بخش، اشتراک‌هاست.
      expect(find.text('اشتراک من'), findsNothing);
      expect(find.text('راهنمای اشتراک'), findsNothing);
      expect(
        tester.getRect(find.text('اشتراک‌های من')).top,
        lessThan(tester.getRect(find.text('انتخاب اشتراک')).top),
      );
    });
  }

  // پنجره پهن ولی ستون تنگ (مثل داخل شل با سایدبار): چیدمان باید
  // از عرض ستون تصمیم بگیرد، نه عرض پنجره.
  testWidgets('narrow content column inside a wide window stacks vertically', (
    tester,
  ) async {
    ApiClient().dio.httpClientAdapter = const _Adapter(
      true,
    ); // دو پلن ندارد، ولی ترتیب ستونی سنجیده می‌شود
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => DynamicThemeProvider()),
          ChangeNotifierProvider(create: (_) => SubscriptionProvider()),
          ChangeNotifierProvider(create: (_) => PlansProvider()),
          ChangeNotifierProvider(create: (_) => CenterProvider()),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(width: 620, child: const SubscriptionPage()),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // کارت اشتراک در طرح فشرده: «اعتبار باقی‌مانده» زیر تاریخ پایان است.
    final expiry = tester.getRect(find.textContaining('پایان:'));
    final progress = tester.getRect(find.text('اعتبار باقی‌مانده اشتراک'));
    expect(progress.top, greaterThan(expiry.bottom));
  });
}
