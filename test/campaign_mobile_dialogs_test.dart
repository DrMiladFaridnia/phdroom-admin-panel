// test/campaign_mobile_dialogs_test.dart
//
// تست دودِ هفت دیالوگ موبایلِ کمپین/کیف‌پول در ۴۳۰×۹۳۲
// با فونت واقعی IRANYekanX/Vazirmatn — بدون overflow، بدون خطا.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/campaign_wheel_dialog_view.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/discount_terms_dialog_view.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/purchase_chance_dialog_view.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/transaction_details_dialog_view.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/wallet_topup_dialog_view.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/wheel_result_lost_dialog_view.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/wheel_result_won_dialog_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/commerce/customer_commerce_providers.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

Future<void> _loadVazirmatn() async {
  final loader = FontLoader('Vazirmatn');
  const files = [
    'IRANYekanX-Thin.ttf',
    'IRANYekanX-UltraLight.ttf',
    'IRANYekanX-Light.ttf',
    'IRANYekanX-Regular.ttf',
    'IRANYekanX-Medium.ttf',
    'IRANYekanX-DemiBold.ttf',
    'IRANYekanX-Bold.ttf',
    'IRANYekanX-ExtraBold.ttf',
    'IRANYekanX-Black.ttf',
    'IRANYekanX-Heavy.ttf',
    'IRANYekanX-ExtraBlack.ttf',
  ];
  for (final f in files) {
    loader.addFont(rootBundle.load('fonts/vazirmatn/$f'));
  }
  await loader.load();
}

void main() {
  const size = Size(430, 932);

  setUpAll(_loadVazirmatn);

  Future<void> pumpDialog(
    WidgetTester tester,
    Widget dialog, {
    List<SingleChildWidget> providers = const [],
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final errors = <Object>[];
    final previous = FlutterError.onError;
    FlutterError.onError = (details) => errors.add(details.exception);
    try {
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: providers.isEmpty
              ? dialog
              : MultiProvider(providers: providers, child: dialog),
        ),
      );
      await tester.pump();
    } finally {
      FlutterError.onError = previous;
    }
    expect(errors, isEmpty, reason: errors.join('\n'));
  }

  testWidgets('DIALOG 01 — گردونه شانس', (tester) async {
    await pumpDialog(tester, const CampaignWheelDialogView());
    expect(find.text('گردونه شانس'), findsOneWidget);
    expect(find.text('چرخاندن گردونه'), findsOneWidget);
    expect(find.text('کمپین ویژه'), findsOneWidget);
  });

  testWidgets('DIALOG 02 — نتیجه ناموفق', (tester) async {
    await pumpDialog(tester, const WheelResultLostDialogView());
    expect(find.text('این بار جایزه‌ای برنده نشدی'), findsOneWidget);
    expect(find.text('تلاش دوباره'), findsOneWidget);
    expect(find.text('این بار نشد'), findsOneWidget);
  });

  testWidgets('DIALOG 03 — نتیجه موفق', (tester) async {
    await pumpDialog(tester, const WheelResultWonDialogView());
    expect(find.text('تبریک!'), findsOneWidget);
    expect(find.text('100,000'), findsOneWidget);
    expect(find.text('مشاهده کیف پول'), findsOneWidget);
  });

  testWidgets('DIALOG 04 — کمپین خرید و شانس', (tester) async {
    await pumpDialog(tester, const PurchaseChanceDialogView());
    expect(find.text('کمپین خرید و شانس'), findsOneWidget);
    expect(find.text('۵ روز و ۸ ساعت'), findsOneWidget);
    expect(find.text('جزئیات بیشتر'), findsOneWidget);
  });

  testWidgets('DIALOG 05 — شرایط تخفیف', (tester) async {
    await pumpDialog(tester, const DiscountTermsDialogView());
    expect(find.text('شرایط تخفیف'), findsOneWidget);
    expect(find.text('START20'), findsOneWidget);
    expect(find.text('استفاده از تخفیف'), findsOneWidget);
  });

  testWidgets('DIALOG 06 — جزئیات تراکنش (داده سرور)', (tester) async {
    const tx = WalletTxModel(
      id: 55,
      wallet: 8,
      transactionType: 'CREDIT',
      category: 'TOPUP',
      amount: 100000,
      balanceBefore: 0,
      balanceAfter: 100000,
      referenceType: 'ORDER',
      referenceId: 4321,
      status: 'COMPLETED',
    );
    await pumpDialog(tester, const TransactionDetailsDialogView(tx: tx));
    expect(find.text('جزئیات تراکنش'), findsOneWidget);
    // برچسب فارسی از نقشه مرکزی + ارجاع واقعی سرور
    expect(find.textContaining('شارژ کیف پول'), findsWidgets);
    expect(find.textContaining('ORDER-4321'), findsOneWidget);
    expect(find.text('#4321'), findsOneWidget);
    expect(find.textContaining('۱۰۰,۰۰۰'), findsWidgets);
  });

  testWidgets('DIALOG 06 — بدون داده سرور مقدار ساختگی نشان نمی‌دهد',
      (tester) async {
    await pumpDialog(tester, const TransactionDetailsDialogView());
    expect(find.text('RF-982451773'), findsNothing);
    expect(find.text('ORD-10482'), findsNothing);
    expect(find.text('—'), findsWidgets);
  });

  testWidgets('DIALOG 07 — افزایش موجودی', (tester) async {
    await pumpDialog(
      tester,
      const WalletTopUpDialogView(),
      providers: [ChangeNotifierProvider(create: (_) => WalletProvider())],
    );
    expect(find.text('افزایش موجودی'), findsOneWidget);
    expect(find.text('درگاه بانکی'), findsOneWidget);
    expect(find.text('پرداخت'), findsOneWidget);
  });
}
