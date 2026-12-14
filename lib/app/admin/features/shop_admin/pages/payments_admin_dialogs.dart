// lib/app/pages/customer/shop_admin/payments_admin_dialogs.dart
// DIALOGS (SHARED SHELL: KitModal): Payment Details Drawer / Refund Wizard.
// سقف بازپرداخت و مقصدها را بک‌اند تعیین می‌کند (UI محاسبه نمی‌کند — §39/#26).

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/payments_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

/// Drawer جزئیات پرداخت (payloadهای فنی collapsible).
Future<void> showPaymentDetailsDrawer(
  BuildContext context,
  int paymentId, {
  VoidCallback? onChanged,
}) async {
  final service = PaymentsAdminService();
  PaymentModel? p;
  String error = '';
  try {
    p = await service.paymentDetail(paymentId);
  } on CommerceApiException catch (e) {
    error = e.message;
  }
  if (!context.mounted) return;
  if (error.isNotEmpty || p == null) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.isEmpty ? 'پرداخت یافت نشد' : error)),
      );
    }
    return;
  }

  final payment = p;
  var payloadsOpen = false;
  await showAdminDialog<void>(
    context,
    title: 'جزئیات پرداخت',
    subtitle: payment.displayLabel,
    icon: Icons.credit_card_rounded,
    width: 960,
    height: 780,
    body: StatefulBuilder(
      builder: (ctx, setSt) => ListView(
        padding: const EdgeInsets.all(6),
        shrinkWrap: true,
        physics: const ClampingScrollPhysics(),
        children: [
          _paymentSummaryCards(ctx, payment),
          const SizedBox(height: 16),
          _paymentInfoCards(ctx, payment),
          const SizedBox(height: 16),
          _paymentVerifyCard(ctx, payment),
          const SizedBox(height: 16),
          _paymentFulfillmentCard(ctx, payment),
          if (payment.refunds.isNotEmpty) ...[
            const SizedBox(height: 16),
            _paymentRefundsCard(ctx, payment),
          ],
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: TextButton.icon(
              onPressed: () => setSt(() => payloadsOpen = !payloadsOpen),
              icon: Icon(
                payloadsOpen
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
              ),
              label: const Text('مشاهده شناسه‌ها و payloadهای فنی'),
            ),
          ),
          if (payloadsOpen) ...[
            _paymentTechnicalIdsCard(ctx, payment),
            _rawBlock(ctx, 'payload درخواست', payment.requestPayload),
            _rawBlock(ctx, 'payload پاسخ', payment.responsePayload),
            _rawBlock(ctx, 'فراداده', payment.metadata),
          ],
        ],
      ),
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      const Spacer(),
      KitPrimaryButton(
        label: 'ثبت بازگشت وجه',
        onPressed: () {
          final pageCtx = context;
          Navigator.of(pageCtx, rootNavigator: true).pop();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!pageCtx.mounted) return;
            showRefundWizardDialog(
              pageCtx,
              payment: payment,
              onDone: onChanged,
            );
          });
        },
      ),
    ],
  );
}

/// ردیف ۴ کارت خلاصهٔ رنگی (مبلغ / وضعیت / نوع / زمان پرداخت).
Widget _paymentSummaryCards(BuildContext context, PaymentModel p) {
  final palette = context.palette;
  final ok =
      p.status == 'PAID' || p.status == 'SUCCESSFUL' || p.status == 'COMPLETED';
  final failed = p.status == 'FAILED' || p.status == 'REJECTED';
  final tone = failed
      ? palette.error
      : ok
      ? palette.success
      : palette.warning;

  final items = <KitSummaryItem>[
    KitSummaryItem(
      label: 'مبلغ',
      value: CommerceFormat.money(p.amount, withUnit: false),
      icon: Icons.payments_outlined,
      tint: palette.purpleContainer,
      iconBg: palette.purple.withValues(alpha: 0.16),
      iconColor: palette.purple,
      ltr: true,
    ),
    KitSummaryItem(
      label: 'وضعیت',
      value: CommerceStatusBadge.faLabel(p.status),
      icon: failed
          ? Icons.error_outline_rounded
          : ok
          ? Icons.check_circle_outline_rounded
          : Icons.hourglass_top_rounded,
      tint: failed
          ? palette.errorContainer
          : ok
          ? palette.successContainer
          : palette.warningContainer,
      iconBg: tone.withValues(alpha: 0.16),
      iconColor: tone,
      dot: tone,
    ),
    KitSummaryItem(
      label: 'نوع',
      value: p.paymentType == 'WALLET'
          ? 'کیف پول'
          : p.paymentType == 'GATEWAY'
          ? 'درگاه'
          : (p.paymentType.isEmpty ? '—' : p.paymentType),
      icon: Icons.credit_card_outlined,
      tint: palette.infoContainer,
      iconBg: palette.info.withValues(alpha: 0.16),
      iconColor: palette.info,
    ),
    KitSummaryItem(
      label: 'زمان پرداخت',
      value: CommerceFormat.dateTime(p.paidAt),
      icon: Icons.schedule_outlined,
      tint: palette.surfaceContainerHigh,
      iconBg: palette.onSurfaceVariant.withValues(alpha: 0.16),
      iconColor: palette.onSurfaceVariant,
      maxLines: 2,
    ),
  ];

  return LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth >= 680) {
        return Row(
          children: [
            for (int i = 0; i < items.length; i++) ...[
              Expanded(child: KitSummaryCard(item: items[i])),
              if (i < items.length - 1) const SizedBox(width: 14),
            ],
          ],
        );
      }
      final double half = (constraints.maxWidth - 14) / 2;
      return Wrap(
        spacing: 14,
        runSpacing: 14,
        children: [
          for (final item in items)
            SizedBox(
              width: half,
              child: KitSummaryCard(item: item),
            ),
        ],
      );
    },
  );
}

/// دو کارت اطلاعات کنار هم (راست: اطلاعات اصلی | چپ: سفارش و خریدار).
Widget _paymentInfoCards(BuildContext context, PaymentModel p) {
  final title = p.orderTitle.trim();
  final name = p.customerName.trim();
  final number = p.orderNumber.trim();
  final main = KitSectionCard(
    icon: Icons.description_outlined,
    title: 'اطلاعات اصلی',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitDetailRow(
          label: 'نوع',
          value: KitValueText(
            p.paymentType == 'WALLET'
                ? 'کیف پول'
                : p.paymentType == 'GATEWAY'
                ? 'درگاه'
                : (p.paymentType.isEmpty ? '—' : p.paymentType),
          ),
        ),
        KitDetailRow(
          label: 'درگاه',
          value: KitValueText(p.gateway.isEmpty ? '—' : p.gateway),
        ),
        KitDetailRow(
          label: 'وضعیت',
          value: CommerceStatusBadge(status: p.status),
        ),
        KitDetailRow(
          label: 'مبلغ',
          value: KitValueText(CommerceFormat.money(p.amount), ltr: true),
          last: true,
        ),
      ],
    ),
  );
  final orderCard = KitSectionCard(
    icon: Icons.shopping_bag_outlined,
    title: 'سفارش و خریدار',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitDetailRow(
          label: 'عنوان سفارش',
          value: KitValueText(title.isEmpty ? '—' : title, maxLines: 2),
        ),
        KitDetailRow(
          label: 'خریدار',
          value: KitValueText(name.isEmpty ? '—' : name, maxLines: 2),
        ),
        KitDetailRow(
          label: 'شماره سفارش',
          value: KitValueText(number.isEmpty ? '—' : number, ltr: true),
          last: true,
        ),
      ],
    ),
  );

  return LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth >= 760) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: main),
            const SizedBox(width: 16),
            Expanded(child: orderCard),
          ],
        );
      }
      return Column(children: [main, const SizedBox(height: 16), orderCard]);
    },
  );
}

/// شناسه‌های فنی — فقط داخل بخش جمع‌شوندهٔ فنی.
Widget _paymentTechnicalIdsCard(BuildContext context, PaymentModel p) {
  return KitSectionCard(
    icon: Icons.fingerprint_outlined,
    title: 'شناسه‌های فنی',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitDetailRow(
          label: 'شناسه تراکنش',
          value: KitValueText(
            p.transactionId.isEmpty ? '—' : p.transactionId,
            ltr: true,
            maxLines: 2,
          ),
        ),
        KitDetailRow(
          label: 'شناسه درگاه',
          value: KitValueText(
            p.gatewayTransactionId.isEmpty ? '—' : p.gatewayTransactionId,
            ltr: true,
            maxLines: 2,
          ),
        ),
        KitDetailRow(
          label: 'کد رهگیری',
          value: KitValueText(
            p.trackingCode.isEmpty ? '—' : p.trackingCode,
            ltr: true,
            maxLines: 2,
          ),
          last: true,
        ),
      ],
    ),
  );
}

/// کارت Callback و Verify (تمام عرض).
Widget _paymentVerifyCard(BuildContext context, PaymentModel p) {
  return KitSectionCard(
    icon: Icons.verified_user_outlined,
    title: 'بازگشت و تأیید',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitDetailRow(
          label: 'زمان تأیید',
          value: KitValueText(
            CommerceFormat.dateTime(p.verifiedAt),
            maxLines: 2,
          ),
        ),
        KitDetailRow(
          label: 'کد خطا',
          value: KitValueText(
            p.failureCode.isEmpty ? '—' : p.failureCode,
            ltr: true,
          ),
        ),
        KitDetailRow(
          label: 'علت خطا',
          value: KitValueText(
            p.failureReason.isEmpty ? '—' : p.failureReason,
            maxLines: 3,
          ),
          last: true,
        ),
      ],
    ),
  );
}

/// کارت Fulfillment (تمام عرض).
Widget _paymentFulfillmentCard(BuildContext context, PaymentModel p) {
  return KitSectionCard(
    icon: Icons.inventory_2_outlined,
    title: 'تحویل',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitDetailRow(
          label: 'وضعیت تحویل',
          value: KitValueText(
            p.fulfillmentStatus.isEmpty
                ? '—'
                : CommerceStatusBadge.faLabel(p.fulfillmentStatus),
          ),
          last: true,
        ),
      ],
    ),
  );
}

/// کارت بازپرداخت‌ها (تمام عرض) — یک ردیف به ازای هر بازپرداخت.
Widget _paymentRefundsCard(BuildContext context, PaymentModel p) {
  return KitSectionCard(
    icon: Icons.undo_rounded,
    title: 'بازپرداخت‌ها',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < p.refunds.length; i++)
          KitDetailRow(
            label: '#${p.refunds[i].id}',
            value: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                KitValueText(
                  CommerceFormat.money(p.refunds[i].amount, withUnit: false),
                  ltr: true,
                ),
                const SizedBox(width: 8),
                CommerceStatusBadge(status: p.refunds[i].status),
              ],
            ),
            last: i == p.refunds.length - 1,
          ),
      ],
    ),
  );
}

/// §59–§63 — شبیه‌سازی نتیجه پرداخت درگاه آزمایشی (فقط Dev/Staging؛
/// سرور برای درگاه غیر «test» یا محیط غیرمجاز خطا می‌دهد).
/// همهٔ سناریوها از مسیر واقعی callback/verify می‌روند.
Future<void> showTestSimulateDialog(
  BuildContext context, {
  required PaymentModel payment,
  VoidCallback? onDone,
}) async {
  const results = <String, String>{
    'success': 'پرداخت موفق',
    'failed': 'پرداخت ناموفق',
    'cancelled': 'لغو توسط کاربر',
    'verify_fail': 'خطا در Verify',
    'resend_callback': 'ارسال مجدد Callback (idempotency)',
  };
  var result = 'success';
  var amountMismatch = false;
  var fulfillmentFail = false;
  var refundFailure = false;
  final busy = ValueNotifier<bool>(false);
  var error = '';
  // actions بیرون از StatefulBuilder ساخته می‌شوند — setState را از body می‌گیریم.
  void Function(VoidCallback)? setStRef;

  await showAdminDialog<void>(
    context,
    title: 'شبیه‌سازی نتیجه پرداخت',
    subtitle: 'پرداخت #${DialogKit.fa(payment.id)} — درگاه آزمایشی',
    icon: Icons.science_outlined,
    width: 560,
    height: 560,
    body: StatefulBuilder(
      builder: (ctx, setSt) {
        setStRef = setSt;
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const KitFieldLabel('نتیجهٔ شبیه‌سازی‌شده'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  for (final e in results.entries)
                    ChoiceChip(
                      label: Text(e.value),
                      selected: result == e.key,
                      onSelected: (_) => setSt(() {
                        result = e.key;
                        error = '';
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              const KitFieldLabel('سناریوهای پیشرفته (با نتیجهٔ موفق)'),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('مبلغ مغایر در Callback'),
                subtitle: const Text('تست PAYMENT_AMOUNT_MISMATCH'),
                value: amountMismatch,
                onChanged: (v) => setSt(() => amountMismatch = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('خطای Fulfillment'),
                subtitle: const Text('پرداخت موفق ولی تحویل ناموفق'),
                value: fulfillmentFail,
                onChanged: (v) => setSt(() => fulfillmentFail = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('شبیه‌سازی خطای Refund'),
                subtitle: const Text(
                  'بازگشت وجه بعدی روی این پرداخت شکست بخورد',
                ),
                value: refundFailure,
                onChanged: (v) => setSt(() => refundFailure = v),
              ),
              const SizedBox(height: 8),
              const KitNotice(
                title: 'امضاها سمت سرور ساخته می‌شود',
                message:
                    'این پنل هیچ وضعیتی را مستقیم جعل نمی‌کند؛ درخواست از مسیر '
                    'واقعی Verify/Callback عبور می‌کند.',
              ),
              if (error.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    error,
                    style: const TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 12,
                      color: DialogKit.required,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'اجرای شبیه‌سازی',
        onPressed: () async {
          busy.value = true;
          final service = PaymentsAdminService();
          try {
            await service.simulateTestResult(
              paymentId: payment.id,
              result: result,
              amountMismatch: amountMismatch,
              fulfillmentFail: fulfillmentFail,
              simulateRefundFailure: refundFailure,
            );
            if (context.mounted) {
              Navigator.of(context, rootNavigator: true).pop();
              CommerceErrorHandler.showSuccess(
                context,
                'شبیه‌سازی از مسیر واقعی اجرا شد',
              );
            }
            onDone?.call();
          } on CommerceApiException catch (e) {
            busy.value = false;
            setStRef?.call(() => error = e.message);
          }
        },
      ),
    ],
  );
  busy.dispose();
}

/// Wizard بازگشت وجه: مبلغ ← مقصد ← دلیل ← تأیید.
Future<void> showRefundWizardDialog(
  BuildContext context, {
  required PaymentModel payment,
  VoidCallback? onDone,
}) async {
  final service = PaymentsAdminService();
  final maxRefundable = service.refundableAmount(payment);
  final formKey = GlobalKey<_RefundWizardFormState>();
  final busy = ValueNotifier<bool>(false);
  final step = ValueNotifier<int>(0);

  await showAdminDialog<void>(
    context,
    title: 'ثبت بازگشت وجه',
    subtitle:
        '${payment.displayLabel} — حداکثر ${CommerceFormat.money(maxRefundable)}',
    icon: Icons.undo_rounded,
    width: 560,
    height: 520,
    expandSheet: true,
    body: _RefundWizardForm(
      key: formKey,
      payment: payment,
      service: service,
      maxRefundable: maxRefundable,
      busy: busy,
      step: step,
      onDone: onDone,
    ),
    actions: [
      ValueListenableBuilder<int>(
        valueListenable: step,
        builder: (ctx, s, _) => s > 0
            ? KitSecondaryButton(
                label: 'قبل',
                width: 90,
                onPressed: () => formKey.currentState?.back(),
              )
            : const SizedBox.shrink(),
      ),
      const Spacer(),
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      const SizedBox(width: 10),
      ValueListenableBuilder<int>(
        valueListenable: step,
        builder: (ctx, s, _) => AdminPrimaryButton(
          busy: busy,
          label: s == 3 ? 'ثبت بازگشت وجه' : 'بعدی',
          trailingIcon: s != 3,
          onPressed: () => formKey.currentState?.submit(),
        ),
      ),
    ],
  );
}

class _RefundWizardForm extends StatefulWidget {
  const _RefundWizardForm({
    super.key,
    required this.payment,
    required this.service,
    required this.maxRefundable,
    required this.busy,
    required this.step,
    this.onDone,
  });

  final PaymentModel payment;
  final PaymentsAdminService service;
  final int maxRefundable;
  final ValueNotifier<bool> busy;
  final ValueNotifier<int> step;
  final VoidCallback? onDone;

  @override
  State<_RefundWizardForm> createState() => _RefundWizardFormState();
}

class _RefundWizardFormState extends State<_RefundWizardForm> {
  late final TextEditingController _amount;
  late final TextEditingController _reason;
  late String _destination;
  String _err = '';

  @override
  void initState() {
    super.initState();
    _destination = widget.payment.paymentType == 'GATEWAY'
        ? 'GATEWAY'
        : 'WALLET';
    _amount = TextEditingController(text: '${widget.maxRefundable}');
    _reason = TextEditingController();
  }

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  void back() {
    setState(() {
      widget.step.value = widget.step.value - 1;
      _err = '';
    });
  }

  Future<void> submit() async {
    final step = widget.step.value;
    if (step == 0) {
      final v = int.tryParse(_amount.text.trim().replaceAll(',', '')) ?? 0;
      if (v <= 0) {
        setState(() => _err = 'مبلغ نامعتبر است');
        return;
      }
      if (v > widget.maxRefundable) {
        setState(() => _err = 'مبلغ از سقف قابل بازپرداخت بیشتر است');
        return;
      }
      setState(() => _err = '');
    }
    if (step == 2 && _reason.text.trim().isEmpty) {
      setState(() => _err = 'دلیل الزامی است');
      return;
    }
    if (step < 3) {
      setState(() {
        widget.step.value = step + 1;
        _err = '';
      });
      return;
    }
    widget.busy.value = true;
    setState(() => _err = '');
    try {
      await widget.service.createRefund(
        paymentId: widget.payment.id,
        amount: int.parse(_amount.text.trim().replaceAll(',', '')),
        destination: _destination,
        reason: _reason.text.trim(),
      );
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      widget.onDone?.call();
      if (mounted) {
        CommerceErrorHandler.showSuccess(context, 'بازگشت وجه ثبت شد');
      }
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      setState(() => _err = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StepDots(
            step: widget.step.value,
            labels: const ['مبلغ', 'مقصد', 'دلیل', 'تأیید'],
          ),
          const SizedBox(height: 18),
          switch (widget.step.value) {
            0 => _amountStep(context, _amount, widget.maxRefundable),
            1 => _destStep(
              destination: _destination,
              payment: widget.payment,
              onChanged: (v) => setState(() => _destination = v),
            ),
            2 => _reasonStep(context, _reason),
            _ => _reviewStep(
              amount: _amount.text,
              destination: _destination,
              reason: _reason.text,
              payment: widget.payment,
              maxRefundable: widget.maxRefundable,
            ),
          },
          if (_err.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _err,
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12,
                  color: DialogKit.required,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

Widget _amountStep(BuildContext context, TextEditingController ctrl, int max) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      KitTextField(
        controller: ctrl,
        label: 'مبلغ بازگشت',
        icon: Icons.attach_money,
        required: true,
        keyboardType: TextInputType.number,
        hint: 'حداکثر ${DialogKit.fa(max)}',
      ),
      const SizedBox(height: 12),
      KitNotice(
        title: 'سقف قابل بازپرداخت',
        message: '${CommerceFormat.money(max)} — بک‌اند تعیین می‌کند',
      ),
    ],
  );
}

Widget _destStep({
  required String destination,
  required PaymentModel payment,
  required ValueChanged<String> onChanged,
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const KitFieldLabel('مقصد بازگشت'),
      const SizedBox(height: 8),
      Wrap(
        spacing: 10,
        children: [
          for (final opt in const ['GATEWAY', 'WALLET'])
            ChoiceChip(
              label: Text(opt == 'GATEWAY' ? 'درگاه پرداخت' : 'کیف پول'),
              selected: destination == opt,
              onSelected: (_) => onChanged(opt),
            ),
        ],
      ),
      const SizedBox(height: 14),
      KitNotice(
        title: 'پیش‌فرض',
        message: 'بازگشت به منبع همان پرداخت (اولویت: همان درگاه پرداخت)',
      ),
    ],
  );
}

Widget _reasonStep(BuildContext context, TextEditingController ctrl) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      KitTextField(
        controller: ctrl,
        label: 'دلیل',
        icon: Icons.notes_rounded,
        required: true,
        maxLines: 3,
        hint: 'این دلیل در ممیزی ثبت می‌شود',
      ),
    ],
  );
}

Widget _reviewStep({
  required String amount,
  required String destination,
  required String reason,
  required PaymentModel payment,
  required int maxRefundable,
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _kv0Row('سفارش', payment.displayLabel),
      _kv0Row(
        'مبلغ درخواستی',
        CommerceFormat.money(int.tryParse(amount.replaceAll(',', '')) ?? 0),
      ),
      _kv0Row('سقف', CommerceFormat.money(maxRefundable)),
      _kv0Row(
        'مقصد',
        destination == 'GATEWAY' ? 'درگاه پرداخت' : 'کیف پول',
      ),
      _kv0Row('دلیل', reason.isEmpty ? '—' : reason),
    ],
  );
}

Widget _kv0Row(String k, String v) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 3),
  child: Row(
    children: [
      SizedBox(
        width: 130,
        child: Text(
          k,
          style: const TextStyle(fontFamily: DialogKit.font, fontSize: 12),
        ),
      ),
      Expanded(
        child: Text(
          v,
          style: const TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ],
  ),
);

Widget _rawBlock(
  BuildContext context,
  String title,
  Map<String, dynamic> data,
) {
  return Container(
    margin: const EdgeInsets.symmetric(vertical: 6),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: context.palette.surfaceContainerLow,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            data.isEmpty ? '{}' : data.toString(),
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 11,
              height: 1.5,
            ),
          ),
        ),
      ],
    ),
  );
}

class _StepDots extends StatelessWidget {
  const _StepDots({required this.step, required this.labels});

  final int step;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 3,
              decoration: BoxDecoration(
                color: i <= step
                    ? context.palette.primary500
                    : context.palette.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
