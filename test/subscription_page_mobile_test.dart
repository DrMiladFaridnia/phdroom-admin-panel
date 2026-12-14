// test/subscription_page_mobile_test.dart
//
// صفحه «اشتراک من» (چیدمان Counseling، رنگ Acnoo) روی مسیر قبلی
// /customer-dashboard/subscriptions. دو چیز سنجیده می‌شود:
//  ۱) اتصال واقعی: GET /subscriptions/my/ و /subscriptions/plans/
//     — هر اشتراک یک کارت، هر پلن یک کارت.
//  ۲) ریسپانسیو: در عرض موبایل (۳۹۰) ستونی و بدون سرریز،
//     در عرض دسکتاپ (۱۲۸۰) کارت‌ها کنار هم.

import 'dart:convert';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/features/subscription/presentation/subscription_design.dart';
import 'package:smart_admin_app/app/features/subscription/subscription_page.dart';
import 'package:smart_admin_app/shared/_host/app/providers/commerce/customer_commerce_providers.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

final _subs = [
  {
    'id': 7,
    'plan': 2,
    'plan_code': 'SILVER',
    'plan_title': 'اشتراک نقره‌ای',
    'status': 'ACTIVE',
    'starts_at': '2026-09-01T10:00:00Z',
    'ends_at': '2026-12-01T10:00:00Z',
    'remaining_days': 42,
    'auto_renew': true,
    'price_paid': 900000,
  },
  {
    'id': 8,
    'plan': 3,
    'plan_code': 'ADDON-GOLD',
    'plan_title': 'بسته تکمیلی طلایی',
    'status': 'EXPIRED',
    'starts_at': '2026-05-01T10:00:00Z',
    'ends_at': '2026-06-01T10:00:00Z',
    'remaining_days': 0,
    'parent_subscription': 7,
  },
];

final _plans = [
  {
    'id': 1,
    'code': 'BRONZE',
    'title': 'برنزی',
    'description': 'برای شروع',
    'plan_type': 'SUBSCRIPTION',
    'audience_type': 'CUSTOMER',
    'duration_value': 1,
    'duration_unit': 'MONTH',
    'price': 400000,
    'upgrade_rank': 1,
    'upgrade_allowed': true,
    'is_active': true,
    'is_featured': false,
    'items': [
      {
        'item_type': 'FEATURE',
        'feature_key': 'matchmaking.smart_search',
        'value_number': 10,
      },
    ],
  },
  {
    'id': 2,
    'code': 'SILVER',
    'title': 'نقره‌ای',
    'plan_type': 'SUBSCRIPTION',
    'audience_type': 'CUSTOMER',
    'duration_value': 3,
    'duration_unit': 'MONTH',
    'price': 900000,
    'upgrade_rank': 2,
    'upgrade_allowed': true,
    'is_active': true,
    'is_featured': true,
    'items': [
      {
        'item_type': 'FEATURE',
        'feature_key': 'matchmaking.smart_search',
        'is_unlimited': true,
      },
      {
        'item_type': 'FEATURE',
        'feature_key': 'matchmaking.match_request',
        'value_number': 5,
      },
    ],
  },
  {
    'id': 4,
    'code': 'GOLD',
    'title': 'طلایی',
    'plan_type': 'SUBSCRIPTION',
    'audience_type': 'CUSTOMER',
    'duration_value': 1,
    'duration_unit': 'YEAR',
    'price': 3000000,
    'upgrade_rank': 3,
    'upgrade_allowed': true,
    'is_active': true,
    'items': [
      {
        'item_type': 'FEATURE',
        'feature_key': 'matchmaking.ai_compare',
        'is_unlimited': true,
      },
    ],
  },
];

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter({this.subs = const [], this.plans = const []});

  final List<Object> subs;
  final List<Object> plans;
  final paths = <String>[];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.path;
    paths.add('${options.uri}');
    Object data;
    if (path.contains('subscriptions/plans/')) {
      data = {
        'count': plans.length,
        'results': plans,
        'total_pages': 1,
        'current_page': 1,
      };
    } else if (path.contains('subscriptions/my/features/')) {
      data = const <Object>[];
    } else if (path.contains('subscriptions/my/usage/')) {
      data = const <Object>[];
    } else if (path.contains('subscriptions/my/')) {
      data = subs;
    } else {
      data = const <Object>[];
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

_FakeAdapter _serve({List<Object>? subs, List<Object>? plans}) {
  final adapter = _FakeAdapter(subs: subs ?? _subs, plans: plans ?? _plans);
  ApiClient().dio.httpClientAdapter = adapter;
  return adapter;
}

Future<void> _open(WidgetTester tester, {required double width}) async {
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

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    _serve();
  });

  testWidgets('mobile reads my subscriptions and the plan catalog', (
    tester,
  ) async {
    final adapter = _serve();
    await _open(tester, width: 390);
    expect(adapter.paths.any((p) => p.contains('subscriptions/my/')), isTrue);
    final plansCall = adapter.paths.firstWhere(
      (p) => p.contains('subscriptions/plans/'),
    );
    expect(plansCall, contains('audience=CUSTOMER'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('mobile: one status card per subscription, with Persian status', (
    tester,
  ) async {
    await _open(tester, width: 390);
    expect(find.text('اشتراک نقره‌ای'), findsOneWidget);
    expect(find.text('فعال'), findsOneWidget);
    expect(find.text('منقضی'), findsOneWidget);
    expect(find.text('۴۲ روز باقی‌مانده'), findsOneWidget);
    // کارت انقضا دکمه تمدید ندارد
    expect(find.text('تمدید'), findsOneWidget);
  });

  testWidgets('mobile: plan cards stack in one column', (tester) async {
    await _open(tester, width: 390);
    // عنوان پلن هم در کارت و هم در سرستون جدول مقایسه می‌آید → first کارت است.
    final bronz = tester.getRect(find.text('برنزی').first);
    final silver = tester.getRect(find.text('نقره‌ای').first);
    final gold = tester.getRect(find.text('طلایی').first);
    expect(silver.top, greaterThan(bronz.bottom));
    expect(gold.top, greaterThan(silver.bottom));
    expect(find.text('محبوب‌ترین'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mobile: CTA follows the active subscription', (tester) async {
    await _open(tester, width: 390);
    // نقره‌ای همان پلن فعلی است؛ برنزی پایین‌تر و قفل؛ طلایی بالاتر → ارتقا.
    expect(find.text('اشتراک فعلی'), findsOneWidget);
    expect(find.text('غیرقابل انتخاب'), findsOneWidget);
    expect(find.text('ارتقا'), findsNWidgets(2));
  });

  testWidgets('without an active subscription every plan is purchasable', (
    tester,
  ) async {
    _serve(subs: const []);
    await _open(tester, width: 390);
    expect(find.text('انتخاب برنزی'), findsOneWidget);
    expect(find.text('انتخاب نقره‌ای'), findsOneWidget);
    expect(find.text('انتخاب طلایی'), findsOneWidget);
    // باکس بالای صفحه دیگر نیست — نه سرصفحهٔ بخش، نه باکس خالی.
    expect(find.text('اشتراک‌های من'), findsNothing);
    expect(find.text('هنوز اشتراکی ندارید'), findsNothing);
  });

  // «اشتراک فعالی ندارم» یعنی حتی اگر تاریخچهٔ منقضی هم باشد باکس نمی‌آید.
  testWidgets('expired-only history hides the subscriptions box', (
    tester,
  ) async {
    _serve(subs: [_subs[1]]); // همان «بسته تکمیلی طلایی» با status EXPIRED
    await _open(tester, width: 390);
    expect(find.text('اشتراک‌های من'), findsNothing);
    expect(find.text('بسته تکمیلی طلایی'), findsNothing);
    expect(find.text('انتخاب طلایی'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop: three plan cards share one centered row', (
    tester,
  ) async {
    await _open(tester, width: 1280);
    // قاعدهٔ تازه: عرض کارت یک‌سوم ستون است، در سقف ۳۶۰؛ پس هر سه جا می‌شوند
    // و چون ردیف مرکزچین است، حاشیهٔ چپ و راست برابر می‌ماند.
    final cards = find.byWidgetPredicate(
      (w) => w is SizedBox && w.width == SubSizes.maxPlanCardWidth,
    );
    expect(cards, findsNWidgets(3));
    final rects = [for (var i = 0; i < 3; i++) tester.getRect(cards.at(i))];
    expect(rects[0].top, rects[1].top);
    expect(rects[1].top, rects[2].top);
    final rowLeft = rects.map((r) => r.left).reduce(math.min);
    final rowRight = rects.map((r) => r.right).reduce(math.max);
    expect(rowRight - rowLeft, lessThanOrEqualTo(1280 - 32));
    expect((rowLeft + rowRight) / 2, closeTo(640, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('page title header and guide panel are gone', (tester) async {
    await _open(tester, width: 390);
    expect(find.text('اشتراک من'), findsNothing);
    expect(find.text('مدیریت و ارتقای اشتراک'), findsNothing);
    expect(find.text('راهنمای اشتراک'), findsNothing);
    // اولین بخش صفحه، خودِ اشتراک‌های کاربر است.
    expect(find.text('اشتراک‌های من'), findsOneWidget);
    expect(
      tester.getRect(find.text('اشتراک‌های من')).top,
      lessThan(tester.getRect(find.text('انتخاب اشتراک')).top),
    );
  });

  testWidgets('comparison table is built from the plan feature keys', (
    tester,
  ) async {
    // بدون هیچ دکمه‌ای: جدول همیشه باز است.
    await _open(tester, width: 390);
    await tester.ensureVisible(find.text('مقایسه امکانات پلن‌ها'));
    await tester.pumpAndSettle();
    expect(find.text('مقایسه پلن‌ها'), findsNothing);
    expect(find.text('جستجوی هوشمند'), findsOneWidget);
    expect(find.text('درخواست معرفی'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty catalog shows the honest empty state', (tester) async {
    _serve(subs: const [], plans: const []);
    await _open(tester, width: 390);
    // باکس اشتراک‌ها بدون اشتراک فعال اصلاً ساخته نمی‌شود.
    expect(find.text('هنوز اشتراکی ندارید'), findsNothing);
    expect(find.text('اشتراک‌های من'), findsNothing);
    expect(find.text('پلن فعالی موجود نیست'), findsOneWidget);
  });
}
