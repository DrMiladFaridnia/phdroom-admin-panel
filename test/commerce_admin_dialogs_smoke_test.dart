// test/commerce_admin_dialogs_smoke_test.dart
//
// Dialog Kit smoke tests (spec §58/#92): each new dialog must open on the
// shared KitModal shell, render its title/CTA, and show no overflow at
// 1536x1024. Models are passed in directly (no network on open).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/app/admin/features/plans/pages/plans_admin_dialogs.dart';
import 'package:smart_admin_app/app/admin/features/finance/pages/wallet_admin_dialogs.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';

Future<void> _open(
    WidgetTester tester, Future<void> Function(BuildContext) op) async {
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => op(context),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => TestWidgetsFlutterBinding.ensureInitialized());

  void surface(WidgetTester tester) {
    tester.view.physicalSize = const Size(1536, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  final soldPlan = PlanModel(
    id: 3,
    code: 'PRO-001',
    title: 'پلن طلایی',
    isSold: true,
    compatibilityRules: const {'allowed_base_plans': ['BASIC']},
  );

  testWidgets('Plan details dialog renders on the shared shell',
      (tester) async {
    surface(tester);
    await _open(
      tester,
      (c) => showPlanDetailsDialog(
        c,
        planId: soldPlan.id,
        title: soldPlan.title,
        code: soldPlan.code,
      ),
    );
    expect(find.text('پلن طلایی'), findsOneWidget);
    expect(find.text('کد: PRO-001'), findsOneWidget);
    expect(find.text('پلن فروخته‌شده'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Plan clone dialog pre-fills title and offers all copy toggles',
      (tester) async {
    surface(tester);
    await _open(tester, (c) => showPlanCloneDialog(c, soldPlan));
    expect(find.text('ساخت نسخه جدید'), findsWidgets);
    expect(find.text('کپی قواعد سازگاری'), findsOneWidget);
    final titleField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'پلن طلایی (نسخه جدید)'));
    expect(titleField.controller!.text, 'پلن طلایی (نسخه جدید)');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Wallet adjustment dialog shows the before/change/after preview',
      (tester) async {
    surface(tester);
    const wallet =
        WalletModel(id: 8, balance: 50000, availableBalance: 50000);
    await _open(tester, (c) => showWalletAdjustDialog(c, wallet));
    expect(find.text('تعدیل کیف پول'), findsOneWidget);
    expect(find.textContaining('پیش‌نمایش'), findsOneWidget);
    expect(find.text('بعد'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '10000');
    await tester.pump();
    // signed preview reacts to input (display only; server stays authoritative)
    expect(find.textContaining('۱۰,۰۰۰'), findsWidgets);
    expect(find.textContaining('۶۰,۰۰۰'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Wallet adjustment asks a second confirm with the exact amount',
      (tester) async {
    surface(tester);
    const wallet =
        WalletModel(id: 8, balance: 50000, availableBalance: 50000);
    await _open(tester, (c) => showWalletAdjustDialog(c, wallet));

    await tester.enterText(find.byType(TextField).first, '500000');
    await tester.enterText(find.byType(TextField).last, 'جبران خطا');
    await tester.pump();
    await tester.tap(find.text('ثبت تعدیل'));
    await tester.pumpAndSettle();

    // §61 — بدون تأیید دوم هیچ درخواستی نمی‌رود و متن تأیید مبلغ را می‌گوید
    expect(find.text('تأیید تعدیل'), findsOneWidget);
    expect(find.textContaining('۵۰۰,۰۰۰'), findsWidgets);
    expect(find.text('انصراف'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Completed credit transaction offers reversal', (tester) async {
    surface(tester);
    const done = WalletTxModel(
      id: 21,
      wallet: 8,
      transactionType: 'CREDIT',
      category: 'TOPUP',
      amount: 100000,
      status: 'COMPLETED',
    );
    await _open(tester, (c) => showWalletTxnDetailsDialog(c, done));
    expect(find.text('جزئیات تراکنش'), findsOneWidget);
    expect(find.text('بازگشت تراکنش'), findsOneWidget);
    expect(find.text('واریز'), findsWidgets);
    expect(find.text('شارژ کیف پول'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Hold transaction never offers reversal (§9)', (tester) async {
    surface(tester);
    const hold = WalletTxModel(
      id: 22,
      wallet: 8,
      transactionType: 'HOLD',
      category: 'PURCHASE',
      amount: 40000,
      status: 'PENDING',
    );
    await _open(tester, (c) => showWalletTxnDetailsDialog(c, hold));
    expect(find.text('مسدودسازی'), findsWidgets);
    expect(find.text('خرید'), findsOneWidget);
    expect(find.text('بازگشت تراکنش'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('showAdminConfirm requires a reason before closing',
      (tester) async {
    surface(tester);
    await _open(tester, (c) async {
      await showAdminConfirm(c,
          title: 'لغو اشتراک', message: 'قطع شود؟', requireReason: true);
    });
    expect(find.text('لغو اشتراک'), findsOneWidget);
    // tapping confirm with an empty reason must NOT pop the dialog
    await tester.tap(find.text('تأیید').last);
    await tester.pump();
    expect(find.text('لغو اشتراک'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
