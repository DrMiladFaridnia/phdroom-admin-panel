// lib/app/pages/customer/orders_admin/order_details_admin_dialog.dart
//
// «جزئیات سفارش» — دیالوگ روی Shell مشترک (KitModal) با استایل دیالوگ جزئیات
// پلن‌ها. با کلیک روی ردیف سفارش از صفحهٔ «سفارش‌ها» باز می‌شود؛ دیگر صفحهٔ
// جداگانه‌ای نیست.
//
// داده: GET /api/v1/orders/admin/<id>/ — خریدار + آیتم‌ها + پرداخت‌ها +
// بازپرداخت‌ها + تایم‌لاین + can_cancel (OrderDetailModel).
// عملیات: لغو (orders/admin/<id>/cancel/)، بازگشت وجه (Wizard پرداخت‌ها)،
// تلاش مجدد فعال‌سازی (fulfillment/retry).

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/orders_admin_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/payments_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/payments_admin_dialogs.dart';

/// بازکردن جزئیات سفارش — Modal بزرگ روی Shell مشترک.
Future<void> showOrderDetailsDialog(
  BuildContext context, {
  required int orderId,
  String orderNumber = '',
  String orderTitle = '',
}) {
  final title = orderTitle.trim().isNotEmpty
      ? orderTitle.trim()
      : (orderNumber.trim().isEmpty ? 'جزئیات سفارش' : orderNumber.trim());
  return showAdminDialog<void>(
    context,
    title: title,
    subtitle: 'جزئیات سفارش، پرداخت‌ها و بازگشت وجه',
    icon: Icons.receipt_long_outlined,
    width: 1280,
    height: 900,
    expandSheet: true,
    body: _OrderDetailsBody(orderId: orderId),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

class _OrderDetailsBody extends StatefulWidget {
  const _OrderDetailsBody({required this.orderId});

  final int orderId;

  @override
  State<_OrderDetailsBody> createState() => _OrderDetailsBodyState();
}

class _OrderDetailsBodyState extends State<_OrderDetailsBody> {
  final OrdersAdminService _service = OrdersAdminService();

  OrderDetailModel? _data;
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final data = await _service.orderDetail(widget.orderId);
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e is CommerceApiException ? e.message : 'خطای ارتباط با سرور';
      });
    }
  }

  // ------------------------------------------------------------
  // عملیات
  // ------------------------------------------------------------

  List<(PaymentModel, int)> _refundablePayments(OrderDetailModel d) {
    const settled = {'SUCCESSFUL', 'PARTIALLY_REFUNDED', 'REFUNDED'};
    final out = <(PaymentModel, int)>[];
    for (final p in d.payments) {
      if (!settled.contains(p.status)) continue;
      final back = d.refunds
          .where(
            (r) =>
                r.payment == p.id &&
                r.status != 'FAILED' &&
                r.status != 'REJECTED',
          )
          .fold<int>(0, (s, r) => s + r.amount);
      final left = p.amount - back;
      if (left > 0) out.add((p, left));
    }
    return out;
  }

  Future<void> _onRefund() async {
    final d = _data;
    if (d == null) return;
    final options = _refundablePayments(d);
    if (options.isEmpty) {
      _toast(context, 'پرداخت موفق قابل بازپرداختی وجود ندارد');
      return;
    }
    int paymentId = options.first.$1.id;
    if (options.length > 1) {
      final picked = await showDialog<int>(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('انتخاب پرداخت برای بازگشت وجه'),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (p, left) in options)
                    ListTile(
                      leading: Icon(
                        p.paymentType == 'WALLET'
                            ? Icons.account_balance_wallet_rounded
                            : Icons.credit_card_rounded,
                      ),
                      title: Text(
                        'پرداخت #${DialogKit.fa(p.id)} — ${CommerceStatusBadge.faLabel(p.status)}',
                      ),
                      subtitle: Text(
                        '${CommerceFormat.money(left)} قابل بازگشت',
                      ),
                      onTap: () => Navigator.of(ctx).pop(p.id),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('انصراف'),
              ),
            ],
          ),
        ),
      );
      if (picked == null) return;
      paymentId = picked;
    }
    if (!mounted) return;
    PaymentModel full;
    try {
      full = await PaymentsAdminService().paymentDetail(paymentId);
    } catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
      return;
    }
    if (!mounted) return;
    await showRefundWizardDialog(context, payment: full, onDone: _load);
  }

  Future<void> _onCancel() async {
    final id = widget.orderId;
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('لغو سفارش'),
          content: SizedBox(
            width: 380,
            child: TextField(
              controller: reason,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'دلیل لغو (اختیاری)',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: context.error),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('بله، لغو شود'),
            ),
          ],
        ),
      ),
    );
    final text = reason.text.trim();
    reason.dispose();
    if (ok != true || !mounted) return;
    try {
      await _service.cancel(id, reason: text.isEmpty ? null : text);
      if (!mounted) return;
      CommerceErrorHandler.showSuccess(context, 'سفارش لغو شد');
      await _load();
    } catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
    }
  }

  Future<void> _onRetryFulfillment() async {
    final id = widget.orderId;
    try {
      await _service.retryFulfillment(id);
      if (!mounted) return;
      CommerceErrorHandler.showSuccess(context, 'تلاش مجدد فعال‌سازی ثبت شد');
      await _load();
    } catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
    }
  }

  static void _toast(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ------------------------------------------------------------
  // build
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return CommerceFeedbackBody(
      loading: _loading,
      error: _error,
      onRetry: _load,
      child: _data == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
              physics: const ClampingScrollPhysics(),
              children: [
                // خریدار اول — خواست کاربر؛ KPIهای تنگ موبایل پایین‌تر
                _buildBuyerInfoCard(context, _data!),
                const SizedBox(height: 14),
                _summaryCards(context, _data!),
                const SizedBox(height: 14),
                _buildFinancialSummaryCard(context, _data!),
                const SizedBox(height: 14),
                _buildOrderItemsCard(context, _data!),
                const SizedBox(height: 14),
                _buildPaymentsCard(context, _data!),
                const SizedBox(height: 14),
                _buildRefundCard(context, _data!),
                const SizedBox(height: 14),
                _buildStatusTimelineCard(context, _data!),
                // دکمهٔ بازگشت وجه داخل کارت «بازگشت وجه» هست؛ بخش
                // «عملیات سفارش» (ایمیل/فاکتور/لغو تکراری) حذف شد.
              ],
            ),
    );
  }

  // ------------------------------------------------------------
  // ۱) کارت‌های خلاصه (KPI) — مثل دیالوگ جزئیات پلن
  // ------------------------------------------------------------

  static const _statusLook = {
    'PAID': ('green', Icons.check_circle_rounded),
    'AWAITING_PAYMENT': ('orange', Icons.hourglass_empty_rounded),
    'PENDING': ('orange', Icons.hourglass_empty_rounded),
    'CANCELLED': ('gray', Icons.block_rounded),
    'EXPIRED': ('gray', Icons.timer_off_outlined),
    'PARTIALLY_REFUNDED': ('purple', Icons.restart_alt_rounded),
    'REFUNDED': ('purple', Icons.undo_rounded),
  };

  Widget _summaryCards(BuildContext context, OrderDetailModel d) {
    final palette = context.palette;
    final o = d.order;
    final look = _statusLook[o.status] ?? ('blue', Icons.info_outline_rounded);
    final statusFa = CommerceStatusBadge.faLabel(o.status);
    final statusTint = look.$1 == 'green'
        ? palette.successContainer
        : look.$1 == 'orange'
        ? palette.orangeContainer
        : look.$1 == 'purple'
        ? palette.purpleContainer
        : look.$1 == 'gray'
        ? palette.surfaceContainerHigh
        : palette.infoContainer;
    final statusColor = look.$1 == 'green'
        ? palette.success
        : look.$1 == 'orange'
        ? palette.orange
        : look.$1 == 'purple'
        ? palette.purple
        : look.$1 == 'gray'
        ? palette.onSurfaceVariant
        : palette.info;

    final items = <KitSummaryItem>[
      KitSummaryItem(
        label: 'وضعیت',
        value: statusFa,
        icon: look.$2,
        tint: statusTint,
        iconBg: statusColor.withValues(alpha: 0.16),
        iconColor: statusColor,
        dot: statusColor,
      ),
      KitSummaryItem(
        label: 'جمع مبلغ آیتم‌ها',
        value: CommerceFormat.money(o.subtotal),
        icon: Icons.receipt_long_outlined,
        tint: palette.infoContainer,
        iconBg: palette.info.withValues(alpha: 0.16),
        iconColor: palette.info,
      ),
      KitSummaryItem(
        label: 'مبلغ قابل پرداخت',
        value: CommerceFormat.money(o.payableAmount),
        icon: Icons.account_balance_wallet_outlined,
        tint: palette.primaryContainer,
        iconBg: palette.primary500.withValues(alpha: 0.14),
        iconColor: palette.primary500,
      ),
      KitSummaryItem(
        label: 'مبلغ پرداخت شده',
        value: CommerceFormat.money(o.paidAmount),
        icon: Icons.check_circle_outline_rounded,
        tint: palette.successContainer,
        iconBg: palette.success.withValues(alpha: 0.16),
        iconColor: palette.success,
      ),
      KitSummaryItem(
        label: 'بازگشت داده شده',
        value: CommerceFormat.money(o.refundedAmount),
        icon: Icons.undo_rounded,
        tint: palette.errorContainer.withValues(alpha: 0.6),
        iconBg: palette.error.withValues(alpha: 0.16),
        iconColor: palette.error,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        if (w >= 700) {
          return Row(
            children: [
              for (int i = 0; i < items.length; i++) ...[
                Expanded(child: KitSummaryCard(item: items[i])),
                if (i < items.length - 1) const SizedBox(width: 12),
              ],
            ],
          );
        }
        // موبایل: یک ستون تا کارت‌ها توهم نروند (Wrap دونه‌ای قبلی خراب بود)
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (int i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              KitSummaryCard(item: items[i]),
            ],
          ],
        );
      },
    );
  }

  // ------------------------------------------------------------
  // ۲) خلاصه مالی سفارش
  // ------------------------------------------------------------

  Widget _buildFinancialSummaryCard(BuildContext context, OrderDetailModel d) {
    final palette = context.palette;
    final o = d.order;
    return KitSectionCard(
      icon: Icons.account_balance_wallet_outlined,
      title: 'خلاصه مالی سفارش',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KitDetailRow(
              label: 'جمع مبلغ آیتم‌ها',
              value: KitValueText(CommerceFormat.money(o.subtotal)),
            ),
            if (o.discountAmount > 0)
              KitDetailRow(
                label: 'تخفیف کل',
                value: KitValueText(
                  '${CommerceFormat.money(o.discountAmount, withUnit: false)}- تومان',
                ),
              ),
            if (o.walletAmount > 0)
              KitDetailRow(
                label: 'استفاده از کیف پول',
                value: KitValueText(
                  '${CommerceFormat.money(o.walletAmount, withUnit: false)}- تومان',
                ),
              ),
            if (o.taxAmount > 0)
              KitDetailRow(
                label: 'مالیات',
                value: KitValueText(CommerceFormat.money(o.taxAmount)),
              ),
            if (o.feeAmount > 0)
              KitDetailRow(
                label: 'کارمزد پرداخت',
                value: KitValueText(CommerceFormat.money(o.feeAmount)),
              ),
            const SizedBox(height: 8),
            _financeHighlight(
              context,
              label: 'مبلغ قابل پرداخت',
              value: CommerceFormat.money(o.payableAmount),
              bg: palette.infoContainer,
              color: palette.primary700,
            ),
            const SizedBox(height: 8),
            _financeHighlight(
              context,
              label: 'مبلغ پرداخت شده',
              value: CommerceFormat.money(o.paidAmount),
              bg: palette.successContainer,
              color: palette.success,
            ),
            const SizedBox(height: 8),
            _financeHighlight(
              context,
              label: 'مبلغ بازگشت داده شده',
              value: CommerceFormat.money(o.refundedAmount),
              bg: palette.errorContainer.withValues(alpha: 0.55),
              color: palette.error,
            ),
          ],
        ),
      ),
    );
  }

  Widget _financeHighlight(
    BuildContext context, {
    required String label,
    required String value,
    required Color bg,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // ۳) اطلاعات خریدار
  // ------------------------------------------------------------

  static String _buyerTypeFa(String type) => switch (type) {
    'CUSTOMER' => 'مشتری',
    'USER' => 'کاربر',
    'CENTER' => 'مرکز',
    _ => '—',
  };

  Widget _buildBuyerInfoCard(BuildContext context, OrderDetailModel d) {
    final b = d.buyerDetail;
    final joined = DateTime.tryParse('${b['joined_at'] ?? ''}');
    return KitSectionCard(
      icon: Icons.shopping_bag_outlined,
      title: 'اطلاعات خریدار',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitDetailRow(
            label: 'نام و نام خانوادگی',
            value: KitValueText('${b['name'] ?? '—'}', maxLines: 2),
          ),
          KitDetailRow(
            label: 'کد کاربری',
            value: KitValueText('${b['code'] ?? '—'}', ltr: true),
          ),
          KitDetailRow(
            label: 'موبایل',
            value: KitValueText('${b['phone'] ?? '—'}', ltr: true),
          ),
          KitDetailRow(
            label: 'ایمیل',
            value: KitValueText('${b['email'] ?? '—'}', ltr: true),
          ),
          KitDetailRow(
            label: 'نوع کاربر',
            value: KitValueText(_buyerTypeFa('${b['type'] ?? ''}')),
          ),
          KitDetailRow(
            label: 'مرکز',
            value: KitValueText(
              '${b['center']?.toString().isNotEmpty == true ? b['center'] : '—'}',
            ),
          ),
          KitDetailRow(
            label: 'موسسه',
            value: KitValueText(
              '${b['region']?.toString().isNotEmpty == true ? b['region'] : '—'}',
            ),
          ),
          KitDetailRow(
            label: 'تاریخ عضویت',
            value: KitValueText(CommerceFormat.date(joined)),
            last: true,
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // ۴) آیتم‌های سفارش — جدول سبک ادمین
  // ------------------------------------------------------------

  Widget _buildOrderItemsCard(BuildContext context, OrderDetailModel d) {
    final palette = context.palette;
    final items = d.order.items;
    return KitSectionCard(
      icon: Icons.receipt_long_outlined,
      title: 'آیتم‌های سفارش',
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: items.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: Text(
                  'این سفارش آیتمی ندارد',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 13.5,
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ),
            )
          : _AdminTable(
              columns: const [
                _TableCol('#', 40),
                _TableCol('نوع', 110),
                _TableCol('عنوان', 300),
                _TableCol('تعداد', 70),
                _TableCol('قیمت واحد (تومان)', 130, end: true),
                _TableCol('تخفیف (تومان)', 120, end: true),
                _TableCol('قیمت نهایی (تومان)', 130, end: true),
              ],
              rows: [
                for (var i = 0; i < items.length; i++)
                  [
                    _t(DialogKit.fa(i + 1)),
                    _t(items[i].typeLabel, weight: FontWeight.w600),
                    _itemCell(items[i]),
                    _t(DialogKit.fa(items[i].quantity)),
                    _t(
                      CommerceFormat.money(items[i].unitPrice, withUnit: false),
                    ),
                    _t(
                      items[i].discountAmount > 0
                          ? CommerceFormat.money(
                              items[i].discountAmount,
                              withUnit: false,
                            )
                          : '۰',
                    ),
                    _t(
                      CommerceFormat.money(
                        items[i].finalPrice,
                        withUnit: false,
                      ),
                      weight: FontWeight.w800,
                    ),
                  ],
              ],
            ),
    );
  }

  Widget _itemCell(OrderItemModel item) {
    final (icon, tone) = _itemLook(item.itemType);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _moduleIcon(icon, tone),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            item.title.isEmpty ? '—' : item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: context.palette.onSurface,
            ),
          ),
        ),
      ],
    );
  }

  static (IconData, String) _itemLook(String itemType) => switch (itemType) {
    'COURSE' => (Icons.school_rounded, 'purple'),
    'TEST' => (Icons.assignment_turned_in_outlined, 'green'),
    'SUBSCRIPTION' => (Icons.workspace_premium_outlined, 'orange'),
    'ADDON' => (Icons.extension_rounded, 'purple'),
    'WALLET_TOPUP' => (Icons.account_balance_wallet_rounded, 'blue'),
    'SERVICE' => (Icons.support_agent_rounded, 'blue'),
    _ => (Icons.shopping_bag_outlined, 'gray'),
  };

  // ------------------------------------------------------------
  // ۵) پرداخت‌ها — جدول سبک ادمین
  // ------------------------------------------------------------

  Widget _buildPaymentsCard(BuildContext context, OrderDetailModel d) {
    final palette = context.palette;
    final payments = d.payments;
    return KitSectionCard(
      icon: Icons.credit_card_outlined,
      title: 'پرداخت‌ها',
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: payments.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: Text(
                  'هنوز پرداختی برای این سفارش ثبت نشده است',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 13.5,
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ),
            )
          : _AdminTable(
              columns: const [
                _TableCol('#', 40),
                _TableCol('نوع پرداخت', 120),
                _TableCol('درگاه / کیف پول', 170),
                _TableCol('مبلغ (تومان)', 140, end: true),
                _TableCol('وضعیت', 120, center: true),
                _TableCol('کد پیگیری', 150),
                _TableCol('تاریخ', 150),
              ],
              rows: [
                for (var i = 0; i < payments.length; i++)
                  [
                    _t(DialogKit.fa(i + 1)),
                    _t(
                      payments[i].paymentType == 'WALLET'
                          ? 'کیف پول'
                          : 'پرداخت آنلاین',
                    ),
                    _t(
                      payments[i].paymentType == 'WALLET'
                          ? 'کیف پول کاربر'
                          : (payments[i].gateway.isEmpty
                                ? 'درگاه'
                                : 'درگاه ${payments[i].gateway}'),
                    ),
                    _t(
                      CommerceFormat.money(payments[i].amount, withUnit: false),
                      weight: FontWeight.w700,
                    ),
                    _badge(CommerceStatusBadge(status: payments[i].status)),
                    _t(
                      payments[i].trackingCode.isNotEmpty
                          ? payments[i].trackingCode
                          : (payments[i].gatewayTransactionId.isNotEmpty
                                ? payments[i].gatewayTransactionId
                                : '—'),
                    ),
                    _t(
                      CommerceFormat.dateTime(
                        payments[i].paidAt ?? payments[i].createdAt,
                      ),
                    ),
                  ],
              ],
            ),
    );
  }

  // ------------------------------------------------------------
  // ۶) بازگشت وجه — جدول سبک ادمین
  // ------------------------------------------------------------

  Widget _buildRefundCard(BuildContext context, OrderDetailModel d) {
    final palette = context.palette;
    final refunds = d.refunds;
    return KitSectionCard(
      icon: Icons.sync_alt_rounded,
      title: 'بازگشت وجه',
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (refunds.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: Text(
                  'هیچ بازگشت وجهی برای این سفارش ثبت نشده است.',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 13.5,
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            _AdminTable(
              columns: const [
                _TableCol('#', 40),
                _TableCol('مبلغ (تومان)', 140, end: true),
                _TableCol('مقصد', 100),
                _TableCol('وضعیت', 120, center: true),
                _TableCol('دلیل', 200),
                _TableCol('تاریخ', 150),
              ],
              rows: [
                for (var i = 0; i < refunds.length; i++)
                  [
                    _t(DialogKit.fa(i + 1)),
                    _t(
                      CommerceFormat.money(refunds[i].amount, withUnit: false),
                      weight: FontWeight.w700,
                    ),
                    _t(
                      refunds[i].destination == 'WALLET' ? 'کیف پول' : 'درگاه',
                    ),
                    _badge(CommerceStatusBadge(status: refunds[i].status)),
                    _t(refunds[i].reason.isEmpty ? '—' : refunds[i].reason),
                    _t(
                      CommerceFormat.dateTime(
                        refunds[i].completedAt ?? refunds[i].requestedAt,
                      ),
                    ),
                  ],
              ],
            ),
          const SizedBox(height: 12),
          Center(
            child: SizedBox(
              height: 42,
              child: TextButton.icon(
                onPressed: _onRefund,
                icon: const Icon(Icons.undo_rounded, size: 17),
                label: const Text('ثبت بازگشت وجه'),
                iconAlignment: IconAlignment.start,
                style: TextButton.styleFrom(
                  foregroundColor: palette.error,
                  backgroundColor: palette.errorContainer.withValues(
                    alpha: 0.55,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(7),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  textStyle: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // ۷) تایم‌لاین وضعیت سفارش
  // ------------------------------------------------------------

  static (String, IconData, String) _timelineLook(String label) =>
      switch (label) {
        'پرداخت' => (
          'blue',
          Icons.credit_card_rounded,
          'پرداخت با موفقیت انجام شد',
        ),
        'تکمیل و فعال‌سازی' => (
          'purple',
          Icons.bolt_rounded,
          'خدمات سفارش برای خریدار فعال شد',
        ),
        'بازگشت وجه' => ('red', Icons.undo_rounded, 'بازگشت وجه انجام شد'),
        'خطا در فعال‌سازی' => (
          'red',
          Icons.error_outline_rounded,
          'فعال‌سازی ناموفق بود — قابل تلاش مجدد',
        ),
        'لغو سفارش' => ('gray', Icons.block_rounded, 'سفارش لغو شد'),
        _ => ('green', Icons.check_rounded, 'سفارش توسط خریدار ثبت شد'),
      };

  Widget _buildStatusTimelineCard(BuildContext context, OrderDetailModel d) {
    final palette = context.palette;
    final steps = d.timeline;
    return KitSectionCard(
      icon: Icons.schedule_outlined,
      title: 'وضعیت سفارش',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (steps.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Center(
                  child: Text(
                    'رویدادی ثبت نشده است',
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 13.5,
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            for (var i = 0; i < steps.length; i++)
              _timelineEvent(
                context,
                tone: _timelineLook(steps[i].label).$1,
                icon: _timelineLook(steps[i].label).$2,
                title: steps[i].label,
                desc: _timelineLook(steps[i].label).$3,
                when: steps[i].at == null
                    ? ''
                    : CommerceFormat.dateTime(steps[i].at),
                last: i == steps.length - 1,
              ),
            if (d.order.fulfillmentError.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: palette.errorContainer.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  d.order.fulfillmentError,
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 13,
                    color: palette.error,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _timelineEvent(
    BuildContext context, {
    required String tone,
    required IconData icon,
    required String title,
    required String desc,
    required String when,
    required bool last,
  }) {
    final palette = context.palette;
    final color = _toneColor(palette, tone);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  margin: const EdgeInsets.only(top: 2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color,
                  ),
                  child: Icon(icon, size: 13, color: Colors.white),
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.only(top: 4),
                      color: palette.outlineVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 2 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: DialogKit.optionTitleSize,
                      fontWeight: FontWeight.w800,
                      color: palette.onSurface,
                    ),
                  ),
                  if (desc.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      desc,
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: DialogKit.optionDescSize,
                        fontWeight: FontWeight.w500,
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                  if (when.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      when,
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 12,
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _toneColor(dynamic palette, String tone) => switch (tone) {
    'green' => palette.success,
    'blue' => palette.info,
    'purple' => palette.purple,
    'red' => palette.error,
    _ => palette.onSurfaceVariant,
  };

  // ------------------------------------------------------------
  // ۸) عملیات سفارش
  // ------------------------------------------------------------

  Widget _buildOrderActionsCard(BuildContext context, OrderDetailModel d) {
    final palette = context.palette;
    final narrow = MediaQuery.sizeOf(context).width < 700;
    final actions = <Widget>[
      _softAction(
        context,
        label: 'بازگشت وجه',
        icon: Icons.undo_rounded,
        bg: palette.errorContainer.withValues(alpha: 0.55),
        fg: palette.error,
        onTap: _onRefund,
      ),
      _softAction(
        context,
        label: 'ارسال به ایمیل',
        icon: Icons.mail_outline_rounded,
        bg: palette.infoContainer,
        fg: palette.primary700,
      ),
      _softAction(
        context,
        label: 'فاکتور',
        icon: Icons.print_outlined,
        bg: palette.infoContainer,
        fg: palette.primary700,
      ),
    ];
    return KitSectionCard(
      icon: Icons.settings_outlined,
      title: 'عملیات سفارش',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (narrow)
              Column(
                children: [
                  for (int i = 0; i < actions.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    actions[i],
                  ],
                ],
              )
            else
              Row(
                children: [
                  for (int i = 0; i < actions.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(child: actions[i]),
                  ],
                ],
              ),
            if (d.order.retryable) ...[
              const SizedBox(height: 10),
              _softAction(
                context,
                label: 'تلاش مجدد فعال‌سازی',
                icon: Icons.refresh_rounded,
                bg: palette.orangeContainer,
                fg: palette.orange,
                onTap: _onRetryFulfillment,
              ),
            ],
            const SizedBox(height: 10),
            if (d.canCancel)
              OutlinedButton.icon(
                onPressed: _onCancel,
                icon: const Icon(Icons.close_rounded, size: 18),
                label: const Text('لغو سفارش'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  foregroundColor: palette.error,
                  side: BorderSide(
                    color: palette.error.withValues(alpha: 0.5),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  textStyle: const TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              )
            else
              Container(
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: palette.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'لغو سفارش (غیرمجاز)',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: palette.onSurfaceVariant.withValues(alpha: 0.7),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _softAction(
    BuildContext context, {
    required String label,
    required IconData icon,
    required Color bg,
    required Color fg,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        height: 60,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 19, color: fg),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // کمکی‌های سلول/جدول
  // ------------------------------------------------------------

  Widget _t(String v, {FontWeight weight = FontWeight.w500, Color? color}) {
    return Text(
      v,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontFamily: DialogKit.font,
        fontSize: 13.5,
        fontWeight: weight,
        color: color ?? context.palette.onSurface,
      ),
    );
  }

  Widget _badge(Widget badge) => badge;

  Widget _moduleIcon(IconData icon, String tone) {
    final palette = context.palette;
    final color = _toneColor(palette, tone);
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: 17, color: color),
    );
  }
}

// ============================================================
// 🧩 جدول سبک ادمین — عرض ثابت + اسکرول افقی (مثل جدول پلن)
// ============================================================

class _TableCol {
  const _TableCol(
    this.title,
    this.width, {
    this.end = false,
    this.center = false,
  });
  final String title;
  final double width;
  final bool end;
  final bool center;
}

class _AdminTable extends StatelessWidget {
  const _AdminTable({required this.columns, required this.rows});

  final List<_TableCol> columns;
  final List<List<Widget>> rows;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final totalWidth = columns.fold<double>(0, (a, c) => a + c.width);

    Widget cell(int i, Widget child) {
      final col = columns[i];
      return SizedBox(
        width: col.width,
        height: 46,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Align(
            alignment: col.center
                ? Alignment.center
                : (col.end
                      ? AlignmentDirectional.centerEnd
                      : AlignmentDirectional.centerStart),
            child: child,
          ),
        ),
      );
    }

    return KitCard(
      clip: true,
      padding: EdgeInsets.zero,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: totalWidth,
          child: Column(
            children: [
              Container(
                height: 44,
                color: palette.tableHeaderBackground,
                child: Row(
                  children: [
                    for (int i = 0; i < columns.length; i++)
                      cell(
                        i,
                        Text(
                          columns[i].title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: palette.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              for (int r = 0; r < rows.length; r++)
                Container(
                  decoration: BoxDecoration(
                    border: r == 0
                        ? null
                        : Border(
                            top: BorderSide(
                              color: palette.outlineVariant.withValues(
                                alpha: 0.6,
                              ),
                            ),
                          ),
                  ),
                  child: Row(
                    children: [
                      for (int i = 0; i < columns.length; i++)
                        cell(
                          i,
                          i < rows[r].length ? rows[r][i] : const SizedBox(),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
