// test/subscription_feature_interval_test.dart
//
// فاز ۷f — فاصلهٔ مصرف («هر N روز یک بار») روی خودِ قابلیت تعریف می‌شود
// (min_interval_days) و دیالوگ جزئیات سهمیه باید دو چیز را از هم جدا کند:
// گام ثابتِ قابلیت و شمارش معکوسِ زندهٔ next_available_at.
// خریدنِ سهمیهٔ بیشتر فاصله را کوتاه نمی‌کند؛ پس هر دو فقط نمایشی‌اند.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/smart_search_quota_details_dialog_view.dart';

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

Future<void> _pump(WidgetTester tester, Widget dialog) async {
  tester.view.physicalSize = const Size(430, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final errors = <Object>[];
  final previous = FlutterError.onError;
  FlutterError.onError = (details) => errors.add(details.exception);
  try {
    await tester.pumpWidget(
      MaterialApp(debugShowCheckedModeBanner: false, home: dialog),
    );
    await tester.pump();
  } finally {
    FlutterError.onError = previous;
  }
  expect(errors, isEmpty, reason: errors.join('\n'));
}

FeatureCatalogItem _catalog({int intervalDays = 0, DateTime? nextAvailableAt}) =>
    FeatureCatalogItem(
      code: 'matchmaking.smart_search',
      title: 'جستجوی هوشمند',
      limit: 30,
      used: 8,
      remaining: 22,
      minIntervalDays: intervalDays,
      nextAvailableAt: nextAvailableAt,
    );

void main() {
  setUpAll(_loadVazirmatn);

  testWidgets('قابلیتِ فاصله‌دار، خانهٔ «فاصلهٔ مصرف» را با گام پر می‌کند',
      (tester) async {
    await _pump(
      tester,
      SubscriptionFeatureUsageDialog.forFeature(
        title: 'جستجوی هوشمند',
        catalog: _catalog(intervalDays: 3),
      ),
    );
    expect(find.text('فاصلهٔ مصرف'), findsOneWidget);
    expect(find.text('هر ۳ روز یک بار'), findsOneWidget);
    // خارج از فاصله: هیچ شمارش معکوسی نیست.
    expect(find.textContaining('آزاد می‌شود'), findsNothing);
  });

  testWidgets('قابلیت بدون فاصله، خانهٔ سوم را اصلاً نمی‌سازد', (tester) async {
    await _pump(
      tester,
      SubscriptionFeatureUsageDialog.forFeature(
        title: 'جستجوی هوشمند',
        catalog: _catalog(),
      ),
    );
    expect(find.text('فاصلهٔ مصرف'), findsNothing);
    expect(find.text('دوره اعتبار'), findsOneWidget);
    expect(find.text('بازنشانی بعدی'), findsOneWidget);
  });

  testWidgets('در دورهٔ انتظار، شمارش معکوسِ مصرف بعدی نمایش داده می‌شود',
      (tester) async {
    await _pump(
      tester,
      SubscriptionFeatureUsageDialog.forFeature(
        title: 'جستجوی هوشمند',
        catalog: _catalog(
          intervalDays: 3,
          nextAvailableAt: DateTime.now().add(const Duration(days: 2, hours: 1)),
        ),
      ),
    );
    expect(find.text('فاصلهٔ مصرف'), findsOneWidget);
    expect(find.textContaining('۲ روز آزاد'), findsOneWidget);
  });

  testWidgets('سهمیهٔ تمام‌شده فاصله را جابه‌جا نمی‌کند: گام از مصرف جداست',
      (tester) async {
    await _pump(
      tester,
      SubscriptionFeatureUsageDialog.forFeature(
        title: 'جستجوی هوشمند',
        catalog: _catalog(intervalDays: 15),
        usage: const UsageModel(
          id: 1,
          featureKey: 'matchmaking.smart_search',
          totalGranted: 20,
          used: 20,
          remaining: 0,
        ),
      ),
    );
    expect(find.text('هر ۱۵ روز یک بار'), findsOneWidget);
    expect(find.textContaining('آزاد می‌شود'), findsNothing);
  });
}
