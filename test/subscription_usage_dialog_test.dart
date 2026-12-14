// test/subscription_usage_dialog_test.dart
//
// ورودی مشترک «جزئیات استفادهٔ اشتراک / افزونه»:
//   • چند مورد فعال (اصلی + افزونه) → اول شیت انتخاب «مصرف اشتراک و افزونه‌ها»
//   • یک اشتراک با چند قابلیت → شیت «جزئیات استفاده — پلن…»
//   • افزونهٔ تک‌قابلیت → مستقیم همان دیالوگ جزئیات سهمیه (DIALOG 03)
//   • بدون اشتراک فعال → هیچ دیالوگی باز نمی‌شود
// مقادیر باید خام از سرور (usage group) بیایند، نه محاسبهٔ فرانت (§55).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/subscription_usage_details_dialog.dart';
import 'package:smart_admin_app/shared/_host/app/providers/commerce/customer_commerce_providers.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_subscription_service.dart';
import 'package:provider/provider.dart';

const _primary = SubscriptionModel(
  id: 10,
  plan: 2,
  planTitle: 'پلن نقره',
  status: 'ACTIVE',
  remainingDays: 70,
);

const _addon = SubscriptionModel(
  id: 11,
  plan: 5,
  planTitle: 'افزونه جستجوی تکمیلی',
  status: 'ACTIVE',
  remainingDays: 40,
  parentSubscription: 10,
);

const _features = [
  FeatureCatalogItem(
    code: 'matchmaking.smart_search',
    title: 'جستجوی هوشمند',
    featureType: 'QUOTA',
    unit: 'جستجو',
    isMetered: true,
    limit: 30,
    remaining: 18,
    minIntervalDays: 3,
  ),
  FeatureCatalogItem(
    code: 'matchmaking.match_request',
    title: 'درخواست معرفی',
    featureType: 'QUOTA',
    unit: 'درخواست',
    isMetered: true,
    limit: 50,
    remaining: 45,
  ),
  FeatureCatalogItem(
    code: 'matchmaking.ai_compare',
    title: 'مقایسه AI',
    featureType: 'QUOTA',
    unit: 'مورد',
    isMetered: true,
    limit: 10,
    remaining: 8,
  ),
];

/// گروه مصرف اشتراک اصلی — سه قابلیت شمارشی
const _primaryGroup = SubscriptionUsageGroupModel(
  subscriptionId: 10,
  plan: 2,
  usages: [
    UsageModel(
      id: 1,
      featureKey: 'matchmaking.smart_search',
      featureTitle: 'جستجوی هوشمند',
      featureUnit: 'جستجو',
      granted: 30,
      used: 12,
      totalGranted: 30,
      remaining: 18,
    ),
    UsageModel(
      id: 2,
      featureKey: 'matchmaking.match_request',
      featureTitle: 'درخواست معرفی',
      featureUnit: 'درخواست',
      granted: 50,
      used: 5,
      totalGranted: 50,
      remaining: 45,
    ),
    UsageModel(
      id: 3,
      featureKey: 'matchmaking.ai_compare',
      featureTitle: 'مقایسه AI',
      featureUnit: 'مورد',
      granted: 10,
      used: 2,
      totalGranted: 10,
      remaining: 8,
    ),
  ],
);

/// گروه مصرف افزونه — فقط یک قابلیت → دیالوگ مستقیم باز می‌شود
const _addonGroup = SubscriptionUsageGroupModel(
  subscriptionId: 11,
  plan: 5,
  usages: [
    UsageModel(
      id: 4,
      featureKey: 'matchmaking.smart_search',
      featureTitle: 'جستجوی هوشمند',
      featureUnit: 'جستجو',
      granted: 20,
      used: 4,
      bonus: 5,
      totalGranted: 25,
      remaining: 21,
    ),
  ],
);

/// سرویس فیک: همان فیکسچرها را از «شبکه» برمی‌گرداند تا دیالوگ مسیر واقعی
/// load() (read → state.loaded) را طی کند، بدون هیچ درخواست شبکه.
class _FakeService extends CustomerSubscriptionService {
  _FakeService(this.subs, this.groups);

  final List<SubscriptionModel> subs;
  final List<SubscriptionUsageGroupModel> groups;

  @override
  Future<List<SubscriptionModel>> mySubscriptions() async => subs;

  @override
  Future<List<FeatureCatalogItem>> myFeatures() async => _features;

  @override
  Future<List<SubscriptionUsageGroupModel>> myUsage() async => groups;
}

SubscriptionProvider _provider({
  required List<SubscriptionModel> subs,
  required List<SubscriptionUsageGroupModel> groups,
}) =>
    SubscriptionProvider.forTest(
      service: _FakeService(subs, groups),
      subscriptions: subs,
      usageGroups: groups,
      features: _features,
    );

Future<void> _open(
  WidgetTester tester,
  SubscriptionProvider provider, {
  SubscriptionModel? subscription,
}) async {
  tester.view.physicalSize = const Size(1440, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ChangeNotifierProvider<SubscriptionProvider>.value(
      value: provider,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => showSubscriptionUsageDetailsDialog(
                  context,
                  subscription: subscription,
                ),
                child: const Text('جزئیات استفاده'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('چند مورد فعال → شیت انتخاب اشتراک/افزونه', (tester) async {
    await _open(
      tester,
      _provider(
        subs: const [_primary, _addon],
        groups: const [_primaryGroup, _addonGroup],
      ),
    );

    await tester.tap(find.text('جزئیات استفاده'));
    await tester.pumpAndSettle();

    expect(find.text('مصرف اشتراک و افزونه‌ها'), findsOneWidget);
    // هر دو مورد فعال با نوعشان فهرست می‌شوند
    expect(find.text('پلن نقره'), findsWidgets);
    expect(find.text('افزونه جستجوی تکمیلی'), findsOneWidget);
    expect(find.textContaining('اشتراک اصلی'), findsOneWidget);
    expect(find.textContaining('افزونه •'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // انتخاب افزونه → دیالوگ جزئیات سهمیهٔ همان افزونه (یک قابلیت → مستقیم)
    await tester.tap(find.text('افزونه جستجوی تکمیلی'));
    await tester.pumpAndSettle();

    expect(find.text('سهمیه پایه'), findsOneWidget);
    expect(find.text('مصرف'), findsOneWidget);
    // اعداد خام سرور: granted=۲۰ / used=۴ / total=۲۵ / remaining=۲۱
    expect(find.text('۲۰'), findsWidgets);
    expect(find.textContaining('۴ از ۲۵ جستجو'), findsOneWidget);
    expect(find.text('۲۱'), findsWidgets);
  });

  testWidgets('اشتراک با چند قابلیت → شیت انتخاب قابلیت، بعد دیالوگ سهمیه', (
    tester,
  ) async {
    await _open(
      tester,
      _provider(
        subs: const [_primary, _addon],
        groups: const [_primaryGroup, _addonGroup],
      ),
      subscription: _primary,
    );

    await tester.tap(find.text('جزئیات استفاده'));
    await tester.pumpAndSettle();

    expect(find.text('جزئیات استفاده — پلن نقره'), findsOneWidget);
    expect(find.text('جستجوی هوشمند'), findsOneWidget);
    expect(find.text('درخواست معرفی'), findsOneWidget);
    // باقی‌مانده/کل از سرور، با واحد فارسی (نه count/boolean خام)
    expect(find.textContaining('۱۸ از ۳۰ جستجو'), findsOneWidget);
    expect(find.textContaining('۳ قابلیت قابل‌نمایش دارد'), findsOneWidget);
    expect(find.textContaining('boolean'), findsNothing);
    expect(find.textContaining('count'), findsNothing);

    await tester.tap(find.text('جستجوی هوشمند'));
    await tester.pumpAndSettle();

    expect(find.text('سهمیه پایه'), findsOneWidget);
    expect(find.text('افزایش سهمیه'), findsOneWidget);
    expect(find.text('فاصلهٔ مصرف'), findsOneWidget); // min_interval_days=۳
    expect(tester.takeException(), isNull);
  });

  testWidgets('افزونهٔ تک‌قابلیت → بدون شیت میانی، مستقیم جزئیات', (
    tester,
  ) async {
    await _open(
      tester,
      _provider(
        subs: const [_primary, _addon],
        groups: const [_primaryGroup, _addonGroup],
      ),
      subscription: _addon,
    );

    await tester.tap(find.text('جزئیات استفاده'));
    await tester.pumpAndSettle();

    expect(find.text('مصرف اشتراک و افزونه‌ها'), findsNothing);
    expect(find.text('سهمیه پایه'), findsOneWidget);
    expect(find.text('هدیه'), findsOneWidget); // bonus=۵
    expect(tester.takeException(), isNull);
  });

  testWidgets('اشتراک بدون رکورد مصرف → دیالوگ سهمیه باز نمی‌شود', (
    tester,
  ) async {
    await _open(
      tester,
      _provider(subs: const [_primary, _addon], groups: const [_primaryGroup]),
      subscription: _addon,
    );

    await tester.tap(find.text('جزئیات استفاده'));
    await tester.pumpAndSettle();

    expect(find.text('سهمیه پایه'), findsNothing);
    expect(find.text('مصرف اشتراک و افزونه‌ها'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('هیچ اشتراک فعالی نیست → فقط پیام، بدون شیت', (tester) async {
    await _open(tester, _provider(subs: const [], groups: const []));

    await tester.tap(find.text('جزئیات استفاده'));
    await tester.pumpAndSettle();

    expect(find.text('مصرف اشتراک و افزونه‌ها'), findsNothing);
    expect(find.text('سهمیه پایه'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'برچسب فارسی قابلیت‌ها — هیچ کلید خام انگلیسی نمایش داده نمی‌شود',
    (tester) async {
      await _open(
        tester,
        _provider(
          subs: const [_primary, _addon],
          groups: const [_primaryGroup, _addonGroup],
        ),
        subscription: _primary,
      );
      await tester.tap(find.text('جزئیات استفاده'));
      await tester.pumpAndSettle();

      expect(find.textContaining('matchmaking'), findsNothing);
      expect(find.textContaining('smart_search'), findsNothing);
    },
  );

  testWidgets(
    'واحد فنی سرور (count/boolean) به فارسی تبدیل می‌شود — ACCESS فقط «فعال»',
    (tester) async {
      const englishFeatures = [
        FeatureCatalogItem(
          code: 'matchmaking.full_profile_view',
          title: 'مشاهده پروفایل کامل نتیجه',
          featureType: 'ACCESS',
          unit: 'boolean',
          isMetered: false,
        ),
        FeatureCatalogItem(
          code: 'matchmaking.smart_search',
          title: 'جستجوی هوشمند',
          featureType: 'QUOTA',
          unit: 'count',
          isMetered: true,
          limit: 10,
          remaining: 10,
        ),
        FeatureCatalogItem(
          code: 'matchmaking.match_request',
          title: 'درخواست معرفی',
          featureType: 'QUOTA',
          unit: 'count',
          isMetered: true,
          limit: 4,
          remaining: 4,
        ),
      ];
      const englishGroup = SubscriptionUsageGroupModel(
        subscriptionId: 10,
        plan: 2,
        usages: [
          UsageModel(
            id: 1,
            featureKey: 'matchmaking.full_profile_view',
            featureTitle: 'مشاهده پروفایل کامل نتیجه',
            featureUnit: 'boolean',
            granted: 0,
            used: 0,
            totalGranted: 0,
            remaining: 0,
          ),
          UsageModel(
            id: 2,
            featureKey: 'matchmaking.smart_search',
            featureTitle: 'جستجوی هوشمند',
            featureUnit: 'count',
            granted: 10,
            used: 0,
            totalGranted: 10,
            remaining: 10,
          ),
          UsageModel(
            id: 3,
            featureKey: 'matchmaking.match_request',
            featureTitle: 'درخواست معرفی',
            featureUnit: 'count',
            granted: 4,
            used: 0,
            totalGranted: 4,
            remaining: 4,
          ),
        ],
      );

      final provider = SubscriptionProvider.forTest(
        service: _FakeService(const [_primary], const [englishGroup]),
        subscriptions: const [_primary],
        usageGroups: const [englishGroup],
        features: englishFeatures,
      );

      await _open(tester, provider, subscription: _primary);
      await tester.tap(find.text('جزئیات استفاده'));
      await tester.pumpAndSettle();

      expect(find.textContaining('boolean'), findsNothing);
      expect(find.textContaining('count'), findsNothing);
      expect(find.text('فعال'), findsOneWidget);
      expect(find.textContaining('۱۰ از ۱۰ جستجو'), findsOneWidget);
      expect(find.textContaining('۴ از ۴ درخواست'), findsOneWidget);

      await tester.tap(find.text('مشاهده پروفایل کامل نتیجه'));
      await tester.pumpAndSettle();

      expect(find.text('وضعیت دسترسی'), findsOneWidget);
      expect(find.text('فعال'), findsWidgets);
      expect(find.text('افزایش سهمیه'), findsNothing);
      expect(find.textContaining('boolean'), findsNothing);
    },
  );
}
