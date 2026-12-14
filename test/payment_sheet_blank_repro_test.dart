// شیت جزئیات پرداخت / ثبت بازگشت وجه در بیلد خروجی بدنه را خاکستری
// نشان می‌داد. Spacer فوتر دسکتاپ داخل Column موبایل می‌ماند و در ریلیز
// جعبهٔ خطای Flutter (۰xF0C0C0C0 روی سفید = #C4C4C4) جای فرم را می‌گیرد.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/payments_admin_dialogs.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';

PaymentModel _walletTopup() => const PaymentModel(
  id: 41,
  order: 7,
  orderNumber: 'ORD-20261119-4105F1',
  orderTitle: 'شارژ کیف پول',
  paymentType: 'GATEWAY',
  gateway: 'zarinpal',
  amount: 250000,
  status: 'PAID',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> open(
    WidgetTester tester, {
    required Size size,
    required Future<void> Function(BuildContext) show,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => show(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('موبایل: ویزارد بازگشت وجه فرم را نشان می‌دهد و Spacer ندارد', (
    tester,
  ) async {
    await open(
      tester,
      size: const Size(390, 844),
      show: (context) => showRefundWizardDialog(
        context,
        payment: _walletTopup(),
      ),
    );

    expect(find.text('ثبت بازگشت وجه'), findsWidgets);
    expect(find.text('مبلغ بازگشت'), findsOneWidget);
    expect(find.textContaining('شارژ کیف پول'), findsWidgets);
    expect(find.byType(Spacer), findsNothing);
    expect(find.byType(ErrorWidget), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('موبایل: جزئیات با Spacer در اکشن‌ها بدنه را خالی نمی‌کند', (
    tester,
  ) async {
    await open(
      tester,
      size: const Size(390, 844),
      show: (context) => showAdminDialog<void>(
        context,
        title: 'جزئیات پرداخت',
        subtitle: 'سفارش ORD-20261119-4105F1',
        icon: Icons.credit_card_rounded,
        body: const Text('شناسه تراکنش TX-9981'),
        actions: [
          KitSecondaryButton(label: 'بستن', onPressed: () {}),
          const Spacer(),
          KitPrimaryButton(label: 'ثبت بازگشت وجه', onPressed: () {}),
        ],
      ),
    );

    expect(find.text('شناسه تراکنش TX-9981'), findsOneWidget);
    expect(find.text('بستن'), findsOneWidget);
    expect(find.text('ثبت بازگشت وجه'), findsWidgets);
    expect(find.byType(Spacer), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('دسکتاپ: Spacer فوتر برای فاصلهٔ دکمه‌ها می‌ماند', (
    tester,
  ) async {
    await open(
      tester,
      size: const Size(1440, 900),
      show: (context) => showAdminDialog<void>(
        context,
        title: 'جزئیات پرداخت',
        subtitle: 'سفارش ORD-20261119-4105F1',
        body: const Text('شناسه تراکنش TX-9981'),
        actions: [
          KitSecondaryButton(label: 'بستن', onPressed: () {}),
          const Spacer(),
          KitPrimaryButton(label: 'ثبت بازگشت وجه', onPressed: () {}),
        ],
      ),
    );

    expect(find.text('شناسه تراکنش TX-9981'), findsOneWidget);
    expect(find.byType(Spacer), findsOneWidget);
    final closeDy = tester.getTopLeft(find.text('بستن')).dy;
    final refundDy = tester.getTopLeft(find.text('ثبت بازگشت وجه')).dy;
    expect((closeDy - refundDy).abs(), lessThan(24));
    expect(tester.takeException(), isNull);
  });
}
