// test/mobile_dialogs_smoke_test.dart
//
// تست دودِ سه دیالوگ موبایل: رندر در ابعاد 430×932 با فونت واقعی
// Vazirmatn — هیچ overflow یا خطای layout مجاز نیست.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/smart_search_add_quota_dialog_view.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/smart_search_quota_details_dialog_view.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/upgrade_subscription_dialog_view.dart';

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

  Future<void> pumpDialog(WidgetTester tester, Widget dialog) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final errors = <Object>[];
    final previousHandler = FlutterError.onError;
    FlutterError.onError = (details) => errors.add(details.exception);
    try {
      await tester.pumpWidget(
        MaterialApp(debugShowCheckedModeBanner: false, home: dialog),
      );
      await tester.pump();
    } finally {
      FlutterError.onError = previousHandler;
    }
    expect(errors, isEmpty, reason: errors.join('\n'));
  }

  testWidgets('DIALOG 01 — ارتقای اشتراک', (tester) async {
    await pumpDialog(tester, const UpgradeSubscriptionDialogView());
    expect(find.text('ارتقای اشتراک'), findsAtLeastNWidgets(1));
    expect(find.text('پرداخت و ارتقا'), findsOneWidget);
    expect(find.text('بررسی و مقایسه'), findsOneWidget);
  });

  testWidgets('DIALOG 02 — افزایش جستجوی هوشمند', (tester) async {
    await pumpDialog(tester, const SmartSearchAddQuotaDialogView());
    expect(find.text('افزایش جستجوی هوشمند'), findsOneWidget);
    expect(find.text('ادامه خرید'), findsOneWidget);
    expect(find.text('محبوب'), findsOneWidget);
  });

  testWidgets('DIALOG 03 — جزئیات سهمیه', (tester) async {
    await pumpDialog(tester, const SmartSearchQuotaDetailsDialogView());
    expect(find.text('جستجوی هوشمند'), findsOneWidget);
    expect(find.text('افزایش سهمیه'), findsOneWidget);
    expect(find.text('مشاهده تاریخچه استفاده'), findsOneWidget);
  });
}
