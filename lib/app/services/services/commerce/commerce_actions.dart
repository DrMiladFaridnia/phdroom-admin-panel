// lib/app/services/services/commerce/commerce_actions.dart
// اکشن‌های مشترک مشتری Commerce (خرید پلن / ارتقا) — یک‌جا پیاده‌سازی،
// همه‌ی صفحات با Context صدا می‌زنند (§12/#13/#49).
// قیمت/تخفیف/نتیجه پرداخت هیچ‌جا محاسبه نمی‌شود؛ همه از سرور (§55).

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/commerce/customer_commerce_providers.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_payment_flow.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_subscription_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';

abstract final class CommerceActions {
  CommerceActions._();

  /// خرید پلن با تأیید در همین Context (Bottom Sheet) → پرداخت → refresh محدود.
  static Future<void> purchasePlan(
    BuildContext context,
    PlanModel plan,
  ) async {
    final wallet = context.read<WalletProvider>();
    if (!wallet.state.loaded) wallet.load();

    // pop با rootNavigator: شیت روی ریشه باز می‌شود ولی context این caller
    // می‌تواند زیر Navigator داخلی شل‌روت باشد؛ pop معمولی صفحه را می‌بندد.
    final choice = await showMobileDialog<String>(
      context,
      MobileDialogSheet(
        headerIcon: Icons.workspace_premium_rounded,
        title: 'خرید «${plan.title}»',
        subtitle:
            'مبلغ: ${plan.price.toPersianWithComma} تومان • ${plan.durationValue.toPersian} ${_durationUnit(plan.durationUnit)}ه',
        children: [
          const SizedBox(height: 8),
          if (wallet.availableBalance >= plan.price)
            MDialogPrimaryButton(
              label: 'پرداخت با کیف پول',
              icon: Icons.account_balance_wallet_rounded,
              onPressed: () =>
                  Navigator.of(context, rootNavigator: true).pop('wallet'),
            )
          else if (wallet.availableBalance > 0)
            const MDialogAlert(
              text: 'موجودی کیف‌پول کافی نیست؛ مبلغ باقی‌مانده با درگاه پرداخت می‌شود.',
            ),
          const SizedBox(height: 10),
          MDialogPrimaryButton(
            label: 'پرداخت آنلاین',
            icon: Icons.credit_card_rounded,
            onPressed: () =>
                Navigator.of(context, rootNavigator: true).pop('gateway'),
          ),
          const SizedBox(height: 10),
          const MDialogSecondaryButton(label: 'انصراف'),
          const SizedBox(height: 8),
          const MDialogSecurityNote(
            text: 'قیمت و تخفیف‌ها توسط سرور محاسبه می‌شود.',
          ),
        ],
      ),
    );
    if (choice == null || !context.mounted) return;
    await _runPurchase(context, plan.id, useWallet: choice == 'wallet');
  }

  static Future<void> _runPurchase(
    BuildContext context,
    int planId, {
    required bool useWallet,
  }) async {
    final service = CustomerSubscriptionService();
    final subProvider = context.read<SubscriptionProvider>();
    final plansProvider = context.read<PlansProvider>();
    final walletProvider = context.read<WalletProvider>();
    int? centerId;
    try {
      final auth = context.read<AuthProvider>();
      if ((auth.userType == 'customer') && auth.customerCenterId > 0) {
        centerId = auth.customerCenterId;
      }
    } catch (_) {}
    try {
      final res = await service.purchase(
        planId: planId,
        useWallet: useWallet,
        centerId: centerId,
        returnUrl: CommercePaymentFlow.gatewayReturnUrl(),
      );
      if (!context.mounted) return;
      final needsGateway = res.paymentRequired ||
          res.paymentId != null ||
          res.paymentUrl.isNotEmpty;
      var tracking = '';
      if (needsGateway) {
        final pay = await CommercePaymentFlow.pay(
          context: context,
          paymentId: res.paymentId,
          paymentUrl: res.paymentUrl,
          title: 'خرید اشتراک',
          amount: res.payableAmount,
        );
        if (!context.mounted) return;
        if (pay.outcome == PayOutcome.cancelled ||
            pay.outcome == PayOutcome.failed) {
          await showCommerceResultSheet(
            context: context,
            title: 'پرداخت ناموفق',
            message: pay.outcome == PayOutcome.cancelled
                ? 'پرداخت تکمیل نشد؛ سفارش در «سفارش‌های من» قابل پرداخت است.'
                : 'پرداخت انجام نشد.',
            failed: pay.outcome == PayOutcome.failed,
          );
          return;
        }
        tracking = pay.status?.trackingCode ?? '';
      }
      await subProvider.refresh();
      await plansProvider.load(force: true);
      await walletProvider.refresh();
      if (!context.mounted) return;
      if (needsGateway && res.orderId != null) {
        // §74/#9 — پرداخت درگاهی به رسید می‌رسد، نه یک پیام متنی.
        GoRouter.of(context).push(CommercePaymentFlow.receiptRoutePath, extra: {
          'orderId': res.orderId,
          'paymentId': res.paymentId,
          'trackingCode': tracking,
        });
        return;
      }
      // باگ ۳۰ — بدون درگاه فقط وقتی سفارش واقعاً PAID است موفقیت بده
      final status = res.status.toUpperCase();
      if (status == 'PENDING' ||
          status == 'AWAITING_PAYMENT' ||
          status == 'AWAITING') {
        await showCommerceResultSheet(
          context: context,
          title: 'سفارش ثبت شد',
          message:
              'سفارش ساخته شد ولی اشتراک هنوز فعال نشده است. از «سفارش‌های من» وضعیت را بررسی کنید.',
          failed: true,
        );
        return;
      }
      await showCommerceResultSheet(
        context: context,
        title: 'اشتراک فعال شد',
        message: 'اشتراک شما با موفقیت فعال شد.',
      );
    } on CommerceApiException catch (e) {
      ToastService().showErrorGlobal(e.message);
    }
  }

  static String _durationUnit(String unit) => switch (unit) {
        'DAY' => 'روز',
        'WEEK' => 'هفته',
        'YEAR' => 'سال',
        _ => 'ماه',
      };
}
