// test/subscription_gate_dialog_test.dart
//
// گیت مشترک اشتراک باید چهار حالت را از هم تشخیص دهد: قفل (مسیر خرید اشتراک)،
// سهمیهٔ تمام‌شده (مسیر افزایش سهمیه)، فاصلهٔ «هر N روز» (فقط شمارش معکوس —
// خریدن، فاصله را کوتاه نمی‌کند) و «خودِ آزمون را بخر» (TEST_PURCHASE_REQUIRED).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/subscription_gate_dialog_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/commerce/customer_commerce_providers.dart';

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

  late Future<bool> gate;

  Future<void> openGate(
    WidgetTester tester, {
    required String code,
    DateTime? nextAvailableAt,
    String? messageOverride,
    bool allowPurchaseCta = true,
  }) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: ChangeNotifierProvider<SubscriptionProvider>(
          create: (_) => SubscriptionProvider(),
          child: Builder(
            builder: (c) {
              ctx = c;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    gate = showSubscriptionGateDialog(
      ctx,
      errorCode: code,
      featureKey: 'matchmaking.smart_search',
      featureTitle: 'جستجوی هوشمند',
      messageOverride: messageOverride,
      nextAvailableAt: nextAvailableAt,
      allowPurchaseCta: allowPurchaseCta,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('cooldown: شمارش معکوس دارد و هیچ CTA خریدی ندارد',
      (tester) async {
    await openGate(
      tester,
      code: 'SUBSCRIPTION_COOLDOWN',
      nextAvailableAt:
          DateTime.now().add(const Duration(days: 2, hours: 5, minutes: 30)),
    );

    expect(find.text('زمان مصرف بعدی هنوز نرسیده است'), findsOneWidget);
    expect(find.textContaining('۲ روز و ۵ ساعت'), findsOneWidget);
    expect(find.text('افزایش سهمیه'), findsNothing);
    expect(find.text('مشاهده پلن‌ها'), findsNothing);
    expect(find.textContaining('فاصلهٔ زمانی کوتاه‌تر نمی‌شود'), findsOneWidget);

    await tester.tap(find.text('فهمیدم'));
    await tester.pumpAndSettle();
    expect(await gate, isFalse);
  });

  testWidgets('quota: CTA افزایش سهمیه، نه خرید اشتراک', (tester) async {
    await openGate(tester, code: 'SUBSCRIPTION_QUOTA_EXCEEDED');
    expect(find.text('سهمیه شما به پایان رسیده'), findsOneWidget);
    expect(find.text('افزایش سهمیه'), findsOneWidget);
    expect(find.text('مشاهده پلن‌ها'), findsNothing);
  });

  testWidgets('سوییچ قفل‌شده: CTA پلن‌ها', (tester) async {
    await openGate(tester, code: 'PROFILE_PHOTO_NOT_GRANTED');
    expect(find.text('این قابلیت در اشتراک فعلی شما فعال نیست'), findsOneWidget);
    expect(find.text('مشاهده پلن‌ها'), findsOneWidget);
    expect(find.text('افزایش سهمیه'), findsNothing);
  });

  testWidgets('خرید آزمون: CTA خرید همین آزمون، نه پلن و نه سهمیه',
      (tester) async {
    await openGate(
      tester,
      code: 'TEST_PURCHASE_REQUIRED',
      messageOverride: 'برای شرکت در این آزمون ابتدا آن را خریداری کنید.',
    );

    expect(find.text('این آزمون را نخریده‌اید'), findsOneWidget);
    expect(find.text('خرید این آزمون'), findsOneWidget);
    expect(find.text('مشاهده پلن‌ها'), findsNothing);
    expect(find.text('افزایش سهمیه'), findsNothing);

    await tester.tap(find.text('خرید این آزمون'));
    await tester.pumpAndSettle();
    expect(await gate, isTrue);
  });

  testWidgets('اشتراک منقضی: پیام انقضا، نه خطای عمومی', (tester) async {
    await openGate(tester, code: 'SUBSCRIPTION_EXPIRED');
    expect(find.textContaining('منقضی'), findsOneWidget);
    expect(find.text('مشاهده پلن‌ها'), findsOneWidget);
  });

  testWidgets('بدون زمانِ سرور: فقط پیام پیش‌فرض فاصله', (tester) async {
    await openGate(tester, code: 'SUBSCRIPTION_COOLDOWN');
    expect(find.textContaining('فاصلهٔ مجاز'), findsOneWidget);
    expect(find.text('فهمیدم'), findsOneWidget);
  });

  testWidgets('نمای کارکنان: هیچ CTA خریدی نیست، فقط یادداشت اشتراک مرکز',
      (tester) async {
    await openGate(
      tester,
      code: 'PROFILE_PHOTO_NOT_GRANTED',
      allowPurchaseCta: false,
    );

    expect(find.text('مشاهده پلن‌ها'), findsNothing);
    expect(find.text('افزایش سهمیه'), findsNothing);
    expect(
      find.textContaining('فقط با اشتراک فعال مرکز یا مؤسسه در دسترس است'),
      findsOneWidget,
    );

    await tester.tap(find.text('فهمیدم'));
    await tester.pumpAndSettle();
    expect(await gate, isFalse);
  });

  testWidgets('فاصله: شمارش معکوس بر پیام سرور مقدم است', (tester) async {
    await openGate(
      tester,
      code: 'SUBSCRIPTION_COOLDOWN',
      messageOverride: 'پیام سرور بدون زمان باقیمانده',
      nextAvailableAt:
          DateTime.now().add(const Duration(hours: 3, minutes: 30)),
    );

    expect(find.textContaining('زمان باقیمانده: ۳ ساعت'), findsOneWidget);
    expect(find.textContaining('پیام سرور'), findsNothing);
  });
}
