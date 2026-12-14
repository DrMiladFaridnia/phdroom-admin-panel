// lib/app/shared/dialogs/mobile_dialogs/smart_search_add_quota_dialog_view.dart
//
// DIALOG 02 — «افزایش سهمیه قابلیت» (Generic — AddFeatureQuotaDialog)
// Smart Search فقط یک instance است (§9). گزینه‌ها = پلن‌های Add-on واقعی بک‌اند
// (GET /subscriptions/plans/?plan_type=ADDON)؛ سفارش از POST /orders/ با
// item_type=ADDON ساخته می‌شود و قیمت/تخفیف از سرور می‌آید (§55).
// نسخه demo (بدون featureKey واقعی) همان گزینه‌های نمونه قبلی را نشان می‌دهد
// تا route تستی Dashboard نشکند (§72).

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/commerce/customer_commerce_providers.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_payment_flow.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_order_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';

class _QuotaOption {
  const _QuotaOption({
    required this.title,
    required this.subtitle,
    required this.price,
    this.planId,
    this.popular = false,
  });

  final String title;
  final String subtitle;
  final String price;
  final int? planId;
  final bool popular;

  factory _QuotaOption.fromPlan(PlanModel p, String unit) {
    final granted = p.items
        .where((i) => i.itemType == 'FEATURE')
        .map((i) => i.valueNumber)
        .nonNulls
        .fold<double>(0, (a, b) => a + b);
    return _QuotaOption(
      title: granted > 0
          ? '${granted.toInt().toPersianWithComma} $unit'
          : p.title,
      subtitle: p.description.isEmpty ? 'افزودنه اشتراک' : p.description,
      price: p.price.toPersianWithComma,
      planId: p.id,
      popular: p.isFeatured,
    );
  }
}

const List<_QuotaOption> _demoOptions = [
  _QuotaOption(
    title: '۱۰ جستجو',
    subtitle: 'مناسب برای استفاده سبک',
    price: '۱۵۰,۰۰۰',
  ),
  _QuotaOption(
    title: '۲۵ جستجو',
    subtitle: 'انتخاب بیشتر کاربران',
    price: '۳۰۰,۰۰۰',
    popular: true,
  ),
  _QuotaOption(
    title: '۵۰ جستجو',
    subtitle: 'مناسب برای کاربران حرفه‌ای',
    price: '۵۰۰,۰۰۰',
  ),
];

/// بازکردن دیالوگ افزایش سهمیه با داده واقعی.
Future<void> showAddFeatureQuotaDialog(
  BuildContext context, {
  required String featureKey,
  required String featureTitle,
  IconData icon = Icons.add_circle_outline_rounded,
  String unit = 'مورد',
}) async {
  await showMobileDialog(
    context,
    AddFeatureQuotaDialog(
      featureKey: featureKey,
      featureTitle: featureTitle,
      icon: icon,
      unit: unit,
    ),
  );
}

class AddFeatureQuotaDialog extends StatefulWidget {
  const AddFeatureQuotaDialog({
    super.key,
    required this.featureKey,
    required this.featureTitle,
    this.icon = Icons.add_circle_outline_rounded,
    this.unit = 'مورد',
  });

  final String featureKey;
  final String featureTitle;
  final IconData icon;
  final String unit;

  @override
  State<AddFeatureQuotaDialog> createState() => _AddFeatureQuotaDialogState();
}

class _AddFeatureQuotaDialogState extends State<AddFeatureQuotaDialog> {
  final CustomerOrderService _orders = CustomerOrderService();

  List<_QuotaOption> _options = const [];
  int _selected = 0;
  bool _loading = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (_demo) {
      setState(() => _loading = false);
      return;
    }
    final plans = context.read<PlansProvider>();
    final wallet = context.read<WalletProvider>();
    await Future.wait([
      plans.loadAddonPlans(force: false),
      if (!wallet.state.loaded) wallet.load(),
    ]);
    final usable = plans
        .addonPlansForFeature(widget.featureKey)
        .map((p) => _QuotaOption.fromPlan(p, widget.unit))
        .toList();
    if (!mounted) return;
    setState(() {
      _options = usable;
      _selected = usable.isEmpty
          ? 0
          : (usable.indexWhere((o) => o.popular) >= 0
              ? usable.indexWhere((o) => o.popular)
              : 0);
      _loading = false;
    });
  }

  bool get _demo => widget.featureKey.isEmpty;

  List<_QuotaOption> get _shown =>
      _demo ? _demoOptions : (_options.isEmpty ? const [] : _options);

  /// خرید Add-on از طریق سفارش عمومی — قیمت نهایی از پاسخ سرور (§55).
  Future<void> _purchase() async {
    if (_demo) {
      ToastService().showInfoGlobal('نمونه نمایشی — برای خرید، از اشتراک اقدام کنید');
      return;
    }
    if (_submitting) return; // §47
    final planId = _shown[_selected].planId;
    if (planId == null) return;
    setState(() => _submitting = true);
    try {
      final created = await _orders.create(
        items: [
          OrderItemPayload(itemType: 'ADDON', referenceId: planId),
        ],
        gateway: await _orders.defaultGatewayCode(),
        returnUrl: CommercePaymentFlow.gatewayReturnUrl(),
      );
      if (!mounted) return;
      final result = await CommercePaymentFlow.pay(
        context: context,
        paymentId: created.paymentId,
        paymentUrl: created.paymentUrl,
        title: 'خرید ${widget.featureTitle}',
        amount: created.order.payableAmount,
      );
      if (!mounted) return;
      if (result.isPaid || result.outcome == PayOutcome.pendingReview) {
        final router = GoRouter.of(context);
        final navigator = Navigator.of(context);
        final paidByGateway =
            result.isPaid && created.paymentId != null && created.order.id > 0;
        navigator.maybePop();
        // refresh محدود — فقط providerهای مرتبط (§45)
        await context.read<SubscriptionProvider>().refresh();
        if (paidByGateway) {
          // §74 — پرداخت درگاهی به صفحهٔ نتیجه/رسید می‌رسد.
          router.push(CommercePaymentFlow.receiptRoutePath, extra: {
            'orderId': created.order.id,
            'paymentId': created.paymentId,
            'trackingCode': result.status?.trackingCode ?? '',
          });
          return;
        }
        if (mounted) {
          await showCommerceResultSheet(
            context: context,
            title: result.isPaid ? 'افزوده شد' : 'در حال بررسی',
            message: result.isPaid
                ? '${widget.featureTitle} به اشتراک شما اضافه شد.'
                : result.message,
            pending: !result.isPaid,
          );
        }
      } else if (result.outcome == PayOutcome.failed) {
        if (mounted) {
          await showCommerceResultSheet(
            context: context,
            title: 'پرداخت ناموفق',
            message: 'پرداخت انجام نشد. می‌توانید دوباره تلاش کنید.',
            failed: true,
            primaryLabel: 'تلاش مجدد',
            secondaryLabel: 'بازگشت',
          );
        }
      }
    } on CommerceApiException catch (e) {
      if (mounted) {
        ToastService().showErrorGlobal(e.message);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = _shown;
    final selectedPrice =
        options.isEmpty ? '' : options[_selected.clamp(0, options.length - 1)].price;
    final walletBalanceText = _demo
        ? '۴۵۰,۰۰۰'
        : context.watch<WalletProvider>().availableBalance.toPersianWithComma;
    return MobileDialogSheet(
      headerIcon: widget.icon,
      title: 'افزایش ${widget.featureTitle}',
      subtitle: 'سهمیه فعلی شما رو افزایش بده.',
      children: [
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 36),
            child: Center(
              child: SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 3),
              ),
            ),
          )
        else if (options.isEmpty)
          const MDialogAlert(
            text: 'در حال حاضر افزوده‌ای برای این قابلیت موجود نیست.',
          )
        else
          for (var i = 0; i < options.length; i++) ...[
            _QuotaOptionCard(
              option: options[i],
              selected: _selected == i,
              onTap: () => setState(() => _selected = i),
            ),
            if (i != options.length - 1) const SizedBox(height: 14),
          ],
        const SizedBox(height: MDialogs.sectionGap),
        _PaymentSummary(
          walletBalance: walletBalanceText,
          finalAmount: selectedPrice.isEmpty ? '—' : selectedPrice,
        ),
        const SizedBox(height: MDialogs.blockGap + 2),
        const MDialogSecurityNote(
          icon: Icons.lock_outline_rounded,
          text: 'پرداخت امن و مطمئن با رمزنگاری بانکی',
        ),
        const SizedBox(height: MDialogs.innerGap + 4),
        MDialogPrimaryButton(
          label: _submitting ? 'در حال ثبت سفارش…' : 'ادامه خرید',
          icon: Icons.shopping_bag_rounded,
          onPressed: _submitting || options.isEmpty ? null : _purchase,
        ),
      ],
    );
  }
}


/// نسخه demo پروژه (route تست Dashboard) — بدون featureKey واقعی.
class SmartSearchAddQuotaDialogView extends StatelessWidget {
  const SmartSearchAddQuotaDialogView({super.key});

  @override
  Widget build(BuildContext context) {
    return const AddFeatureQuotaDialog(
      featureKey: '',
      featureTitle: 'جستجوی هوشمند',
      icon: Icons.search_rounded,
      unit: 'جستجو',
    );
  }
}

// ============================================================
// کارت گزینه خرید
// ============================================================

class _QuotaOptionCard extends StatelessWidget {
  const _QuotaOptionCard({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final _QuotaOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 132,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    Color.alphaBlend(
                      mAccent(context).withValues(alpha: 0.07),
                      Colors.white,
                    ),
                    Color.alphaBlend(
                      mAccent(context).withValues(alpha: 0.02),
                      Colors.white,
                    ),
                  ],
                )
              : null,
          color: selected ? null : Colors.white,
          borderRadius: BorderRadius.circular(MDialogs.cardRadius),
          border: Border.all(
            color: selected ? mAccent(context) : MDialogs.border,
            width: selected ? 2 : 1,
          ),
          boxShadow: selected ? null : MDialogs.softShadow,
        ),
        child: Row(
          children: [
            // ── Radio (سمت راست) ──
            _Radio(selected: selected),
            const SizedBox(width: 14),
            // ── عنوان + زیرعنوان ──
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          option.title,
                          style: MDialogs.text(
                            22,
                            FontWeight.w800,
                            MDialogs.ink,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (option.popular) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          child: MDialogPill(
                            text: 'محبوب',
                            icon: Icons.star_rounded,
                            background: mAccent(context),
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    option.subtitle,
                    style: MDialogs.text(
                      MDialogs.labelSize,
                      FontWeight.w400,
                      MDialogs.inkMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            // ── جداکننده عمودی + قیمت ──
            Container(
              width: 1,
              height: 46,
              color: MDialogs.borderSoft,
            ),
            SizedBox(
              width: 96,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    option.price,
                    style: MDialogs.text(
                      20,
                      FontWeight.w800,
                      selected ? mAccent(context) : MDialogs.ink,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'تومان',
                    style: MDialogs.text(
                      MDialogs.microSize,
                      FontWeight.w500,
                      MDialogs.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(
          color: selected ? mAccent(context) : MDialogs.radioIdle,
          width: 2,
        ),
      ),
      child: selected
          ? Center(
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: mAccent(context),
                ),
              ),
            )
          : null,
    );
  }
}

// ============================================================
// خلاصه پرداخت
// ============================================================

class _PaymentSummary extends StatelessWidget {
  const _PaymentSummary({required this.walletBalance, required this.finalAmount});

  final String walletBalance;
  final String finalAmount;

  @override
  Widget build(BuildContext context) {
    return MDialogCard(
      borderColor: MDialogs.border,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        children: [
          _SummaryRow(
            icon: Icons.account_balance_wallet_rounded,
            iconBg: MDialogs.closeBg,
            iconColor: MDialogs.secondary,
            label: 'موجودی کیف پول',
            amount: walletBalance,
          ),
          const Divider(height: 1, color: MDialogs.hairline),
          _SummaryRow(
            icon: Icons.credit_card_rounded,
            iconBg: MDialogs.lightBlue,
            iconColor: mAccent(context),
            label: 'مبلغ نهایی',
            amount: finalAmount,
            amountColor: mAccent(context),
            strong: true,
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.amount,
    this.amountColor = MDialogs.ink,
    this.strong = false,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String amount;
  final Color amountColor;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: MDialogs.text(
                MDialogs.bodySize,
                strong ? FontWeight.w700 : FontWeight.w500,
                strong ? MDialogs.ink : MDialogs.inkMuted,
              ),
            ),
          ),
          Flexible(
            child: Text(
              amount,
              style: MDialogs.text(
                strong ? 21 : 16,
                FontWeight.w800,
                amountColor,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            'تومان',
            style: MDialogs.text(
              MDialogs.microSize,
              FontWeight.w500,
              strong ? amountColor : MDialogs.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}
