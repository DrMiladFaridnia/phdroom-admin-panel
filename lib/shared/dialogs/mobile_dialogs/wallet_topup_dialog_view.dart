// lib/app/shared/dialogs/mobile_dialogs/wallet_topup_dialog_view.dart
//
// DIALOG 07 (موبایل) — «افزایش موجودی کیف پول»
// Accent: سبز — فقط خود Bottom Sheet.
// Flow واقعی (§15): Select Amount → POST /wallet/topup/ (Order) →
// POST /payments/create/ (درگاه + return_url §74) → درگاه →
// Verify از سرور → فقط WalletProvider refresh می‌شود (§45/#46) → صفحهٔ نتیجه.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_payment_flow.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/commerce/customer_commerce_providers.dart';

const List<int> _topupAmounts = [100000, 250000, 500000, 1000000];

/// هم‌تراز با `MIN_WALLET_TOPUP` بک‌اند.
const int _minTopup = 100;

/// بازکردن شارژ از هر صفحه مشتری؛ true اگر موجودی افزایش یافت.
/// `createOrder`/`targetLabel` برای شارژ سازمانیِ صفحهٔ «کیف‌پول من و سازمان» —
/// همان گفت‌وگو، مقصدِ دیگر (§51: یک مسیر شارژ).
Future<bool?> showWalletTopUpDialog(
  BuildContext context, {
  Future<OrderPaymentResult> Function(int amount)? createOrder,
  String? targetLabel,
}) {
  return showMobileDialog<bool>(
    context,
    WalletTopUpDialogView(createOrder: createOrder, targetLabel: targetLabel),
  );
}

class WalletTopUpDialogView extends StatefulWidget {
  const WalletTopUpDialogView({super.key, this.createOrder, this.targetLabel});

  /// ساخت سفارش شارژ؛ پیش‌فرض = کیف‌پول خودِ کاربر.
  final Future<OrderPaymentResult> Function(int amount)? createOrder;

  /// برچسب مقصد (نام مرکز/منطقه) — فقط متن را عوض می‌کند، نه داده را.
  final String? targetLabel;

  @override
  State<WalletTopUpDialogView> createState() => _WalletTopUpDialogViewState();
}

class _WalletTopUpDialogViewState extends State<WalletTopUpDialogView> {
  final TextEditingController _custom = TextEditingController();

  int _selected = 1;
  bool _submitting = false;
  String _amountError = '';

  @override
  void initState() {
    super.initState();
    _custom.text = _topupAmounts[_selected].toString();
  }

  /// provider فقط وقتی لازم است که سفارش را خودِ دیالوگ می‌سازد: همان
  /// provider مقصد را مشخص می‌کند (کیف‌پول کاربر یا کیف‌پول مرکز/منطقهٔ صفحه).
  WalletProvider? get _target =>
      widget.createOrder == null ? context.read<WalletProvider>() : null;

  /// برچسب مقصد — از بیرون، یا از دامنهٔ سازمانیِ همان provider.
  String? get _label => widget.targetLabel ?? _target?.targetLabel;

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  /// مبلغ سفارشی. علامت منفی حذف نمی‌شود تا `-1000` به `1000` تبدیل نشود.
  ({int? value, String? error}) get _customAmount {
    final raw = _custom.text.trim();
    if (raw.isEmpty) return (value: null, error: null);
    if (raw.contains('-') || raw.contains('−')) {
      return (value: null, error: 'مبلغ نمی‌تواند منفی باشد');
    }
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    final value = int.tryParse(digits);
    if (value == null) return (value: null, error: 'مبلغ نامعتبر است');
    if (value < _minTopup) {
      return (
        value: null,
        error: 'حداقل مبلغ شارژ ${_minTopup.toPersianWithComma} تومان است',
      );
    }
    return (value: value, error: null);
  }

  int get _amount {
    final custom = _customAmount;
    if (custom.error == null && custom.value != null) return custom.value!;
    if (_selected >= 0 && _selected < _topupAmounts.length) {
      return _topupAmounts[_selected];
    }
    return 0;
  }

  void _applyPreset(int index) {
    _custom.text = _topupAmounts[index].toString();
    setState(() {
      _selected = index;
      _amountError = '';
    });
  }

  void _onCustomChanged(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    final value = int.tryParse(digits);
    final idx = value == null ? -1 : _topupAmounts.indexOf(value);
    setState(() {
      _selected = idx;
      _amountError = _customAmount.error ?? '';
    });
  }

  Future<void> _submit() async {
    if (_submitting) return; // §47
    final custom = _customAmount;
    if (custom.error != null) {
      setState(() => _amountError = custom.error!);
      return;
    }
    final amount = _amount;
    if (amount < _minTopup) {
      setState(() {
        _submitting = false;
        _amountError =
            'حداقل مبلغ شارژ ${_minTopup.toPersianWithComma} تومان است';
      });
      return;
    }
    setState(() => _amountError = '');
    setState(() => _submitting = true);
    try {
      final create = widget.createOrder;
      final provider = _target;
      final label = _label;
      final res = create != null
          ? await create(amount)
          : await provider!.topup(
              amount: amount,
              returnUrl: CommercePaymentFlow.gatewayReturnUrl(),
            );
      if (!mounted) return;
      final needsPay =
          res.paymentRequired ||
          res.paymentId != null ||
          res.paymentUrl.isNotEmpty;
      var outcome = PayOutcome.success;
      var tracking = '';
      if (needsPay) {
        final pay = await CommercePaymentFlow.pay(
          context: context,
          paymentId: res.paymentId,
          paymentUrl: res.paymentUrl,
          title: label == null ? 'افزایش موجودی' : 'شارژ $label',
          amount: res.payableAmount,
        );
        outcome = pay.outcome;
        tracking = pay.status?.trackingCode ?? '';
        if (outcome == PayOutcome.failed || outcome == PayOutcome.cancelled) {
          if (mounted) {
            setState(() => _submitting = false);
            await showCommerceResultSheet(
              context: context,
              title: 'پرداخت ناموفق',
              message: outcome == PayOutcome.cancelled
                  ? 'پرداخت تکمیل نشد.'
                  : 'مبلغ به کیف‌پول اضافه نشد. می‌توانید از سفارش‌های باز پرداخت کنید.',
              failed: outcome == PayOutcome.failed,
            );
          }
          return;
        }
      }
      if (!mounted) return;
      // فقط provider مرتبط refresh می‌شود — balance از سرور (§46).
      if (create == null) await provider!.refresh();
      if (!mounted) return;
      final router = GoRouter.of(context);
      final navigator = Navigator.of(context);
      // شارژ سازمانی: موجودی کیف‌پولِ کاربر تغییر نکرده، پس رسیدِ شارژِ
      // مشتری جایی ندارد — همان صفحهٔ مقصد عدد تازه را نشان می‌دهد.
      final org = create != null || label != null;
      final paid = outcome == PayOutcome.success && !org;
      navigator.pop(true);
      if (paid) {
        // §74 — شارژ هم مثل خرید به صفحهٔ نتیجه/رسید پرداخت می‌رسد.
        router.push(
          CommercePaymentFlow.receiptRoutePath,
          extra: {
            'orderId': res.orderId,
            'paymentId': res.paymentId,
            'trackingCode': tracking,
          },
        );
        return;
      }
      final pending = outcome == PayOutcome.pendingReview;
      await showCommerceResultSheet(
        context: context,
        title: pending ? 'در حال بررسی' : 'شارژ موفق',
        message: pending
            ? 'پرداخت شما دریافت شده و پس از تأیید به موجودی اضافه می‌شود.'
            : '${amount.toPersianWithComma} تومان به موجودی '
                  '${label == null ? 'کیف‌پول' : '«$label»'} اضافه شد.'
                  '${tracking.isEmpty ? '' : '\nکد پیگیری: $tracking'}',
        pending: pending,
      );
    } on CommerceApiException catch (e) {
      if (mounted) {
        setState(() => _submitting = false);
        await showCommerceResultSheet(
          context: context,
          title: 'خطا',
          message: CommerceErrorHandler.messageFor(e),
          failed: true,
        );
      }
    } catch (_) {
      // هر خطای غیرمنتظره — دکمه قفل نماند (§47)
      if (mounted) {
        setState(() => _submitting = false);
        await showCommerceResultSheet(
          context: context,
          title: 'خطا',
          message: 'خطایی رخ داد. لطفاً دوباره تلاش کنید.',
          failed: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MobileDialogSheet(
      headerIcon: Icons.account_balance_wallet_rounded,
      title: 'افزایش موجودی',
      subtitle: _label == null
          ? 'با افزایش موجودی، پرداخت‌ها را سریع‌تر و آسان‌تر انجام دهید.'
          : 'موجودی «$_label» پس از پرداخت درگاه افزایش می‌یابد.',
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── 2. مبالغ سریع ──
            SizedBox(
              height: 64,
              child: Row(
                children: [
                  for (var i = 0; i < _topupAmounts.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: _AmountOption(
                        amount: _topupAmounts[i].toPersianWithComma,
                        selected: _selected == i,
                        onTap: () => _applyPreset(i),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            // ── 3. مبلغ دلخواه ──
            Text(
              'مبلغ دلخواه',
              style: MDialogs.text(15, FontWeight.w700, MDialogs.navy),
            ),
            const SizedBox(height: 8),
            Container(
              height: 62,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MDialogs.border, width: 1.5),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.edit_outlined,
                    size: 20,
                    color: MDialogs.muted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _custom,
                      keyboardType: TextInputType.number,
                      onChanged: _onCustomChanged,
                      style: MDialogs.sectionTitle,
                      decoration: const InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: '۰',
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: MDialogs.iconGray,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      'تومان',
                      style: MDialogs.text(
                        13.5,
                        FontWeight.w700,
                        MDialogs.secondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_amountError.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                _amountError,
                style: MDialogs.text(12.5, FontWeight.w600, MDialogs.red),
              ),
            ],
            const SizedBox(height: 18),
            // ── 4. روش پرداخت ──
            Text(
              'روش پرداخت',
              style: MDialogs.text(15, FontWeight.w700, MDialogs.navy),
            ),
            const SizedBox(height: 8),
            Container(
              height: 80,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: mAccentSoft(context),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: mAccent(context), width: 2),
              ),
              child: Row(
                children: [
                  MDialogIconSquare(
                    icon: Icons.credit_card_rounded,
                    background: Colors.white,
                    color: mAccent(context),
                    size: 44,
                    iconSize: 23,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'درگاه بانکی',
                          style: MDialogs.text(
                            16,
                            FontWeight.w800,
                            MDialogs.navy,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'پرداخت امن از طریق درگاه',
                          style: MDialogs.text(
                            12.5,
                            FontWeight.w400,
                            MDialogs.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Radio انتخاب‌شده — سمت چپ
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: mAccent(context), width: 2),
                    ),
                    child: Center(
                      child: SizedBox(
                        width: 14,
                        height: 14,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: mAccent(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            // ── 5. مبلغ نهایی ──
            Container(
              height: 70,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: mAccentSoft(context),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Row(
                children: [
                  Text(
                    'مبلغ نهایی',
                    style: MDialogs.text(
                      15,
                      FontWeight.w600,
                      MDialogs.secondary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _amount.toPersianWithComma,
                    style: MDialogs.text(
                      MDialogs.totalSize,
                      FontWeight.w900,
                      mAccent(context),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'تومان',
                    style: MDialogs.text(14, FontWeight.w600, mAccent(context)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            // ── 6. CTA ──
            MDialogPrimaryButton(
              label: _submitting ? 'در حال ثبت سفارش…' : 'پرداخت',
              icon: Icons.lock_rounded,
              onPressed: _submitting ||
                      _amount < _minTopup ||
                      _customAmount.error != null
                  ? null
                  : _submit,
            ),
          ],
        ),
      ],
    );
  }
}

class _AmountOption extends StatelessWidget {
  const _AmountOption({
    required this.amount,
    required this.selected,
    required this.onTap,
  });

  final String amount;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? mAccentSoft(context) : MDialogs.fieldBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? mAccent(context) : MDialogs.border,
            width: selected ? 2 : 1.2,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              amount,
              style: MDialogs.text(
                15,
                FontWeight.w800,
                selected ? mAccent(context) : MDialogs.navy,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
