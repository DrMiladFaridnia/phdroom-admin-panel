// lib/app/pages/customer/shop_admin/order_details_admin_view.dart
//
// SCREEN 03 — «جزئیات سفارش» (دسکتاپ RTL — بدون هدر/سایدبار؛ شل اصلی تأمین می‌کند)
// رزولوشن مرجع: 1536×1024 — ستون راست «خلاصه مالی/وضعیت/عملیات» بخشی از
// محتوای همین صفحه است (سایدبار سیستم نیست).
//
// داده: GET /api/v1/orders/admin/<id>/ — خریدار + آیتم‌ها + پرداخت‌ها +
// بازپرداخت‌ها + تایم‌لاین + can_cancel (OrderDetailModel).
// عملیات: لغو (orders/admin/<id>/cancel/)، بازگشت وجه (Wizard پرداخت‌ها)،
// تلاش مجدد فعال‌سازی (fulfillment/retry). «چاپ فاکتور/ارسال به ایمیل/ویرایش
// خریدار» بک‌اند ندارند — placeholder.

// 🐦 Flutter imports:
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// 📦 Package imports:
import 'package:go_router/go_router.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/orders_admin_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/payments_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/subscription_admin/pages/subscription_admin_kit.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/payments_admin_dialogs.dart';

// ============================================================
// 🖼 صفحه
// ============================================================

class OrderDetailsAdminView extends StatefulWidget {
  const OrderDetailsAdminView({super.key, this.orderId});

  final int? orderId;

  @override
  State<OrderDetailsAdminView> createState() => _OrderDetailsAdminViewState();
}

class _OrderDetailsAdminViewState extends State<OrderDetailsAdminView> {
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
    final id = widget.orderId;
    if (id == null) {
      setState(() {
        _loading = false;
        _error = 'شناسه سفارش مشخص نشده است.';
      });
      return;
    }
    try {
      final data = await _service.orderDetail(id);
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

  void _copy(String text, [String label = 'کپی شد']) {
    if (text.isEmpty) return;
    Clipboard.setData(ClipboardData(text: text));
    CommerceErrorHandler.showSuccess(context, label);
  }

  // ------------------------------------------------------------
  // عملیات
  // ------------------------------------------------------------

  /// پرداخت‌های قابل بازپرداخت: (ردیف، باقی‌مانده) — سقف را بکاند تعیین می‌کند.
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
    if (id == null) return;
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
    if (id == null) return;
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
    return Scaffold(
      backgroundColor: context.scaffoldBackground,
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _data == null
            ? _buildErrorState(context)
            : _buildContent(context, _data!),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline_rounded, size: 42, color: context.error),
          const SizedBox(height: 12),
          Text(
            _error.isEmpty ? 'سفارش یافت نشد' : _error,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton(onPressed: _load, child: const Text('تلاش مجدد')),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: () => context.go('/revenue/admin'),
                child: const Text('بازگشت به لیست'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, OrderDetailModel d) {
    final narrow = MediaQuery.sizeOf(context).width < 900;
    final buyerAndItems = <Widget>[
      _buildBuyerInfoCard(context, d),
      const SizedBox(height: 14),
      _buildOrderItemsCard(context, d),
      const SizedBox(height: 14),
      _buildPaymentsCard(context, d),
      const SizedBox(height: 14),
      _buildRefundCard(context, d),
    ];
    final side = <Widget>[
      _buildFinancialSummaryCard(context, d),
      const SizedBox(height: 14),
      _buildStatusTimelineCard(context, d),
      const SizedBox(height: 14),
      _buildOrderActionsCard(context, d),
    ];
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(narrow ? 16 : 30, 26, narrow ? 16 : 30, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildPageHeader(context),
          const SizedBox(height: 14),
          _buildHeroCard(context, d),
          const SizedBox(height: 14),
          if (narrow) ...[
            // موبایل: خریدار اول، بعد مالی/عملیات — بدون Row فشرده
            ...buyerAndItems,
            const SizedBox(height: 14),
            ...side,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 28,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: side,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  flex: 72,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: buyerAndItems,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // 1) هدر + Breadcrumb + بازگشت
  // ------------------------------------------------------------

  Widget _buildPageHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            color: context.primary50,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            Icons.receipt_long_outlined,
            size: 25,
            color: context.primary500,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'جزئیات سفارش',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontSize: DialogKit.titleSize,
                  fontWeight: FontWeight.w800,
                  color: context.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    'سفارش‌ها',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: context.onSurfaceVariant,
                    ),
                  ),
                  Icon(
                    Icons.arrow_back_ios_rounded,
                    size: 11,
                    color: context.onSurfaceVariant,
                  ),
                  Text(
                    'جزئیات سفارش',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.primary700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        SizedBox(
          height: 42,
          child: OutlinedButton.icon(
            onPressed: () => context.go('/revenue/admin'),
            icon: const Icon(
              Icons.arrow_forward_rounded,
              size: 18,
              color: null,
            ),
            label: const Text('بازگشت به لیست سفارش‌ها'),
            iconAlignment: IconAlignment.end,
            style: OutlinedButton.styleFrom(
              foregroundColor: context.primary700,
              backgroundColor: context.primary50,
              side: BorderSide(color: context.primary200),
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
      ],
    );
  }

  // ------------------------------------------------------------
  // 2) کارت Hero — چهار سگمنت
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

  Widget _buildHeroCard(BuildContext context, OrderDetailModel d) {
    final order = d.order;
    final buyer = d.buyerDetail;
    final name = '${buyer['name'] ?? '—'}';
    final look =
        _statusLook[order.status] ?? ('blue', Icons.info_outline_rounded);
    final tint = moduleTint(context, look.$1);
    final statusWhen = order.paidAt ?? order.createdAt;

    return SaCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      child: SizedBox(
        height: 84,
        child: Row(
          children: [
            // سگمنت ۱ — تاریخ ثبت
            Expanded(
              flex: 22,
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: context.primary50,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      Icons.calendar_month_outlined,
                      size: 21,
                      color: context.primary500,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'تاریخ ثبت سفارش',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                fontSize: 11.5,
                                color: context.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          CommerceFormat.date(order.createdAt),
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: context.onSurface,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const _HeroDivider(),
            // سگمنت ۲ — مشتری
            Expanded(
              flex: 27,
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: context.pinkContainer,
                      border: Border.all(
                        color: context.pink.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      name.isEmpty ? '—' : name.substring(0, 1),
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: context.pink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: context.onSurface,
                                    ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _buyerTypeFa('${buyer['type'] ?? ''}'),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    fontSize: 11,
                                    color: context.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            _HeroLtrChip('${buyer['code'] ?? '—'}'),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.phone_outlined,
                              size: 12,
                              color: context.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            _LtrText('${buyer['phone'] ?? ''}', small: true),
                            const SizedBox(width: 4),
                            _CopyIcon(
                              size: 12,
                              onTap: () =>
                                  _copy('${buyer['phone']}', 'شماره کپی شد'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const _HeroDivider(),
            // سگمنت ۳ — وضعیت
            Expanded(
              flex: 25,
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 6),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: tint.bg.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Row(
                  children: [
                    Icon(look.$2, size: 26, color: tint.color),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            CommerceStatusBadge.faLabel(order.status),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: tint.color,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            order.paidAt != null
                                ? 'در تاریخ ${CommerceFormat.dateTime(order.paidAt)}'
                                : 'در تاریخ ${CommerceFormat.dateTime(statusWhen)}',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  fontSize: 10.5,
                                  color: context.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const _HeroDivider(),
            // سگمنت ۴ — شماره سفارش
            Expanded(
              flex: 26,
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: context.successContainer,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      Icons.shopping_bag_outlined,
                      size: 21,
                      color: context.success,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'شماره سفارش',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                fontSize: 11.5,
                                color: context.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Flexible(
                              child: _LtrText(order.orderNumber, bold: true),
                            ),
                            const SizedBox(width: 6),
                            _CopyIcon(
                              size: 14,
                              onTap: () => _copy(
                                order.orderNumber,
                                'شماره سفارش کپی شد',
                              ),
                            ),
                          ],
                        ),
                      ],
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

  static String _buyerTypeFa(String type) => switch (type) {
    'CUSTOMER' => 'مشتری',
    'USER' => 'کاربر',
    'CENTER' => 'مرکز',
    _ => '—',
  };

  // ------------------------------------------------------------
  // 3) ستون اصلی — اطلاعات خریدار
  // ------------------------------------------------------------

  Widget _buildBuyerInfoCard(BuildContext context, OrderDetailModel d) {
    final b = d.buyerDetail;
    final joined = DateTime.tryParse('${b['joined_at'] ?? ''}');
    return SaCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.shopping_bag_outlined,
                size: 20,
                color: context.primary500,
              ),
              const SizedBox(width: 8),
              Text(
                'اطلاعات خریدار',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: DialogKit.fieldLabelSize,
                ),
              ),
              const Spacer(),
              // بک‌اند ویرایش خریدار از این صفحه وجود ندارد — placeholder.
              const SaSecondaryButton(
                label: 'ویرایش',
                icon: Icons.edit_outlined,
                width: 100,
                height: 36,
                fontSize: 12,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _InfoCell(
                label: 'نام و نام خانوادگی',
                value: '${b['name'] ?? '—'}',
              ),
              _InfoCell(
                label: 'کد کاربری',
                value: '${b['code'] ?? '—'}',
                ltr: true,
              ),
              _InfoCell(
                label: 'موبایل',
                value: '${b['phone'] ?? '—'}',
                ltr: true,
              ),
              _InfoCell(
                label: 'ایمیل',
                value: '${b['email'] ?? '—'}',
                ltr: true,
              ),
            ],
          ),
          const Divider(height: 1),
          Row(
            children: [
              _InfoCell(
                label: 'نوع کاربر',
                value: _buyerTypeFa('${b['type'] ?? ''}'),
              ),
              _InfoCell(
                label: 'مرکز',
                value:
                    '${b['center']?.toString().isNotEmpty == true ? b['center'] : '—'}',
              ),
              _InfoCell(
                label: 'تاریخ عضویت',
                value: CommerceFormat.date(joined),
              ),
              _InfoCell(
                label: 'موسسه',
                value:
                    '${b['region']?.toString().isNotEmpty == true ? b['region'] : '—'}',
              ),
            ],
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // 4) ستون اصلی — آیتم‌های سفارش
  // ------------------------------------------------------------

  static (IconData, String) _itemLook(String itemType) => switch (itemType) {
    'COURSE' => (Icons.school_rounded, 'purple'),
    'TEST' => (Icons.assignment_turned_in_outlined, 'green'),
    'SUBSCRIPTION' => (Icons.workspace_premium_outlined, 'orange'),
    'ADDON' => (Icons.extension_rounded, 'purple'),
    'WALLET_TOPUP' => (Icons.account_balance_wallet_rounded, 'blue'),
    'SERVICE' => (Icons.support_agent_rounded, 'blue'),
    _ => (Icons.shopping_bag_outlined, 'gray'),
  };

  Widget _buildOrderItemsCard(BuildContext context, OrderDetailModel d) {
    final theme = Theme.of(context);
    final headerStyle = theme.textTheme.bodySmall?.copyWith(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: context.onSurface,
    );
    final cellStyle = theme.textTheme.bodySmall?.copyWith(
      fontSize: 12.5,
      color: context.onSurface,
    );
    final items = d.order.items;

    return SaCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.receipt_long_outlined,
                size: 20,
                color: context.primary500,
              ),
              const SizedBox(width: 8),
              Text(
                'آیتم‌های سفارش',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: DialogKit.fieldLabelSize,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (items.isEmpty) _emptyRow(context, 'این سفارش آیتمی ندارد'),
          if (items.isNotEmpty)
            LayoutBuilder(
              builder: (context, c) => _lazyTable(
                context,
                constraints: c,
                headerStyle: headerStyle,
                minWidth: 980,
                headers: const [
                  '#',
                  'نوع',
                  'عنوان',
                  'تعداد',
                  'قیمت واحد (تومان)',
                  'تخفیف (تومان)',
                  'قیمت نهایی (تومان)',
                ],
                count: items.length,
                cells: (i) => [
                  Text(DialogKit.fa(i + 1), style: cellStyle),
                  Text(items[i].typeLabel, style: cellStyle),
                  Row(
                    children: [
                      SaModuleIcon(
                        icon: _itemLook(items[i].itemType).$1,
                        tone: _itemLook(items[i].itemType).$2,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          items[i].title.isEmpty ? '—' : items[i].title,
                          overflow: TextOverflow.ellipsis,
                          style: cellStyle?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(DialogKit.fa(items[i].quantity), style: cellStyle),
                  Text(
                    CommerceFormat.money(items[i].unitPrice, withUnit: false),
                    style: cellStyle,
                  ),
                  SaBadge(
                    label: items[i].discountAmount > 0
                        ? CommerceFormat.money(
                            items[i].discountAmount,
                            withUnit: false,
                          )
                        : '۰',
                    color: items[i].discountAmount > 0
                        ? context.pink
                        : context.onSurfaceVariant,
                    bg: items[i].discountAmount > 0
                        ? context.pinkContainer
                        : context.surfaceContainerHigh,
                  ),
                  Text(
                    CommerceFormat.money(items[i].finalPrice, withUnit: false),
                    style: cellStyle?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _emptyRow(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Center(
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontSize: 12.5,
            color: context.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  /// جدول افقی با ردیف‌های builder تا لیست بلند یکجا layout نشود.
  Widget _lazyTable(
    BuildContext context, {
    required BoxConstraints constraints,
    required TextStyle? headerStyle,
    required List<String> headers,
    required int count,
    required List<Widget> Function(int index) cells,
    double minWidth = 860,
    void Function(int index)? onTap,
  }) {
    const rowH = 44.0;
    final width =
        constraints.maxWidth < minWidth ? minWidth : constraints.maxWidth;
    final bodyH = count == 0 ? 0.0 : (count * rowH).clamp(rowH, 360.0);
    Widget slot(Widget child) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: child,
          ),
        );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: width,
        child: Column(
          children: [
            ColoredBox(
              color: context.infoContainer,
              child: SizedBox(
                height: 42,
                child: Row(
                  children: [
                    for (final h in headers)
                      slot(Text(h, style: headerStyle)),
                  ],
                ),
              ),
            ),
            SizedBox(
              height: bodyH,
              child: ListView.builder(
                itemExtent: rowH,
                itemCount: count,
                addAutomaticKeepAlives: false,
                addRepaintBoundaries: true,
                itemBuilder: (context, i) {
                  final row = DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: context.outlineVariant),
                      ),
                    ),
                    child: Row(
                      children: [for (final w in cells(i)) slot(w)],
                    ),
                  );
                  if (onTap == null) return row;
                  return InkWell(onTap: () => onTap(i), child: row);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // 5) ستون اصلی — پرداخت‌ها
  // ------------------------------------------------------------

  Widget _buildPaymentsCard(BuildContext context, OrderDetailModel d) {
    final theme = Theme.of(context);
    final headerStyle = theme.textTheme.bodySmall?.copyWith(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: context.onSurface,
    );
    final cellStyle = theme.textTheme.bodySmall?.copyWith(
      fontSize: 12.5,
      color: context.onSurface,
    );
    final payments = d.payments;

    return SaCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.credit_card_outlined,
                size: 20,
                color: context.primary500,
              ),
              const SizedBox(width: 8),
              Text(
                'پرداخت‌ها',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: DialogKit.fieldLabelSize,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (payments.isEmpty)
            _emptyRow(context, 'هنوز پرداختی برای این سفارش ثبت نشده است'),
          if (payments.isNotEmpty)
            LayoutBuilder(
              builder: (context, c) => _lazyTable(
                context,
                constraints: c,
                headerStyle: headerStyle,
                minWidth: 980,
                headers: const [
                  '#',
                  'نوع پرداخت',
                  'درگاه / کیف پول',
                  'مبلغ (تومان)',
                  'وضعیت',
                  'کد پیگیری',
                  'تاریخ',
                ],
                count: payments.length,
                onTap: (i) => showPaymentDetailsDrawer(
                  context,
                  payments[i].id,
                  onChanged: _load,
                ),
                cells: (i) => [
                  Text(DialogKit.fa(i + 1), style: cellStyle),
                  Text(
                    payments[i].paymentType == 'WALLET'
                        ? 'کیف پول'
                        : 'پرداخت آنلاین',
                    style: cellStyle,
                  ),
                  Row(
                    children: [
                      SaModuleIcon(
                        icon: payments[i].paymentType == 'WALLET'
                            ? Icons.account_balance_wallet_rounded
                            : Icons.credit_card_rounded,
                        tone: payments[i].paymentType == 'WALLET'
                            ? 'blue'
                            : 'purple',
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          payments[i].paymentType == 'WALLET'
                              ? 'کیف پول کاربر'
                              : (payments[i].gateway.isEmpty
                                    ? 'درگاه'
                                    : 'درگاه ${payments[i].gateway}'),
                          overflow: TextOverflow.ellipsis,
                          style: cellStyle,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    CommerceFormat.money(payments[i].amount, withUnit: false),
                    style: cellStyle?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  CommerceStatusBadge(status: payments[i].status),
                  Text(
                    payments[i].trackingCode.isNotEmpty
                        ? payments[i].trackingCode
                        : (payments[i].gatewayTransactionId.isNotEmpty
                              ? payments[i].gatewayTransactionId
                              : '—'),
                    overflow: TextOverflow.ellipsis,
                    style: cellStyle,
                  ),
                  Text(
                    CommerceFormat.dateTime(
                      payments[i].paidAt ?? payments[i].createdAt,
                    ),
                    style: cellStyle,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // 6) ستون اصلی — بازگشت وجه
  // ------------------------------------------------------------

  Widget _buildRefundCard(BuildContext context, OrderDetailModel d) {
    final theme = Theme.of(context);
    final headerStyle = theme.textTheme.bodySmall?.copyWith(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: context.onSurface,
    );
    final cellStyle = theme.textTheme.bodySmall?.copyWith(
      fontSize: 12.5,
      color: context.onSurface,
    );
    final refunds = d.refunds;

    return SaCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.sync_alt_rounded, size: 20, color: context.error),
              const SizedBox(width: 8),
              Text(
                'بازگشت وجه',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: DialogKit.fieldLabelSize,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (refunds.isEmpty)
            Text(
              'هیچ بازگشت وجهی برای این سفارش ثبت نشده است.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 12.5,
                color: context.onSurfaceVariant,
              ),
            ),
          if (refunds.isNotEmpty)
            LayoutBuilder(
              builder: (context, c) => _lazyTable(
                context,
                constraints: c,
                headerStyle: headerStyle,
                minWidth: 820,
                headers: const [
                  '#',
                  'مبلغ (تومان)',
                  'مقصد',
                  'وضعیت',
                  'دلیل',
                  'تاریخ',
                ],
                count: refunds.length,
                cells: (i) => [
                  Text(DialogKit.fa(i + 1), style: cellStyle),
                  Text(
                    CommerceFormat.money(refunds[i].amount, withUnit: false),
                    style: cellStyle?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    refunds[i].destination == 'WALLET' ? 'کیف پول' : 'درگاه',
                    style: cellStyle,
                  ),
                  CommerceStatusBadge(status: refunds[i].status),
                  Text(
                    refunds[i].reason.isEmpty ? '—' : refunds[i].reason,
                    overflow: TextOverflow.ellipsis,
                    style: cellStyle,
                  ),
                  Text(
                    CommerceFormat.dateTime(
                      refunds[i].completedAt ?? refunds[i].requestedAt,
                    ),
                    style: cellStyle,
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Center(
            child: SizedBox(
              height: 40,
              child: TextButton.icon(
                onPressed: _onRefund,
                icon: const Icon(Icons.undo_rounded, size: 17),
                label: const Text('ثبت بازگشت وجه'),
                iconAlignment: IconAlignment.start,
                style: TextButton.styleFrom(
                  foregroundColor: context.error,
                  backgroundColor: context.errorContainer.withValues(
                    alpha: 0.55,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(7),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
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
  // 7) ستون راست — خلاصه مالی سفارش
  // ------------------------------------------------------------

  Widget _buildFinancialSummaryCard(BuildContext context, OrderDetailModel d) {
    final o = d.order;
    return SaCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                size: 20,
                color: context.primary500,
              ),
              const SizedBox(width: 8),
              Text(
                'خلاصه مالی سفارش',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: DialogKit.fieldLabelSize,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _FinanceRow(
            label: 'جمع مبلغ آیتم‌ها',
            value: CommerceFormat.money(o.subtotal),
          ),
          if (o.discountAmount > 0)
            _FinanceRow(
              label: 'تخفیف کل',
              value:
                  '${CommerceFormat.money(o.discountAmount, withUnit: false)}- تومان',
              valueColor: context.success,
            ),
          if (o.walletAmount > 0)
            _FinanceRow(
              label: 'استفاده از کیف پول',
              value:
                  '${CommerceFormat.money(o.walletAmount, withUnit: false)}- تومان',
              valueColor: context.success,
            ),
          if (o.taxAmount > 0)
            _FinanceRow(
              label: 'مالیات',
              value: CommerceFormat.money(o.taxAmount),
            ),
          if (o.feeAmount > 0)
            _FinanceRow(
              label: 'کارمزد پرداخت',
              value: CommerceFormat.money(o.feeAmount),
            ),
          const SizedBox(height: 10),
          _FinanceHighlight(
            label: 'مبلغ قابل پرداخت',
            value: CommerceFormat.money(o.payableAmount),
            bg: context.infoContainer,
            color: context.primary700,
          ),
          const SizedBox(height: 8),
          _FinanceHighlight(
            label: 'مبلغ پرداخت شده',
            value: CommerceFormat.money(o.paidAmount),
            bg: context.successContainer,
            color: context.success,
          ),
          const SizedBox(height: 8),
          _FinanceHighlight(
            label: 'مبلغ بازگشت داده شده',
            value: CommerceFormat.money(o.refundedAmount),
            bg: context.errorContainer.withValues(alpha: 0.55),
            color: context.error,
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // 8) ستون راست — تایم‌لاین وضعیت سفارش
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
    final steps = d.timeline;
    return SaCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.schedule_outlined,
                size: 20,
                color: context.primary500,
              ),
              const SizedBox(width: 8),
              Text(
                'وضعیت سفارش',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: DialogKit.fieldLabelSize,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (steps.isEmpty) _emptyRow(context, 'رویدادی ثبت نشده است'),
          for (var i = 0; i < steps.length; i++)
            _TimelineEvent(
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
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: context.errorContainer.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(7),
              ),
              child: Text(
                d.order.fulfillmentError,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: context.error,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // 9) ستون راست — عملیات سفارش
  // ------------------------------------------------------------

  Widget _buildOrderActionsCard(BuildContext context, OrderDetailModel d) {
    return SaCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.settings_outlined,
                size: 20,
                color: context.primary500,
              ),
              const SizedBox(width: 8),
              Text(
                'عملیات سفارش',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: DialogKit.fieldLabelSize,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _SoftAction(
                  label: 'بازگشت وجه',
                  icon: Icons.undo_rounded,
                  bg: context.errorContainer.withValues(alpha: 0.55),
                  fg: context.error,
                  onTap: _onRefund,
                ),
              ),
              const SizedBox(width: 8),
              // «ارسال به ایمیل» و «چاپ فاکتور» بک‌اند ندارند — placeholder.
              Expanded(
                child: _SoftAction(
                  label: 'ارسال به ایمیل',
                  icon: Icons.mail_outline_rounded,
                  bg: context.infoContainer,
                  fg: context.primary700,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SoftAction(
                  label: 'چاپ فاکتور',
                  icon: Icons.print_outlined,
                  bg: context.infoContainer,
                  fg: context.primary700,
                ),
              ),
            ],
          ),
          if (d.order.retryable) ...[
            const SizedBox(height: 10),
            Builder(
              builder: (context) {
                final w = moduleTint(context, 'orange');
                return _SoftAction(
                  label: 'تلاش مجدد فعال‌سازی',
                  icon: Icons.refresh_rounded,
                  bg: w.bg,
                  fg: w.color,
                  onTap: _onRetryFulfillment,
                );
              },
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
                foregroundColor: context.error,
                side: BorderSide(color: context.error.withValues(alpha: 0.5)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          else ...[
            Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'لغو سفارش (غیرمجاز)',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: context.onSurfaceVariant.withValues(alpha: 0.7),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'فقط در صورت مجاز بودن',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 10.5,
                color: context.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// 🧩 قطعات کمکی
// ============================================================

class _HeroDivider extends StatelessWidget {
  const _HeroDivider();

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 60, color: context.outlineVariant);
  }
}

class _HeroLtrChip extends StatelessWidget {
  const _HeroLtrChip(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: context.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Text(
          text.isEmpty ? '—' : text,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: context.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _CopyIcon extends StatelessWidget {
  const _CopyIcon({this.size = 14, this.onTap});

  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Icon(
          Icons.copy_all_outlined,
          size: size,
          color: context.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _InfoCell extends StatelessWidget {
  const _InfoCell({required this.label, required this.value, this.ltr = false});

  final String label;
  final String value;
  final bool ltr;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 11,
                color: context.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 3),
            ltr
                ? _LtrText(value, bold: true)
                : Text(
                    value,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: context.onSurface,
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

class _FinanceRow extends StatelessWidget {
  const _FinanceRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 12,
                color: context.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: valueColor ?? context.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _FinanceHighlight extends StatelessWidget {
  const _FinanceHighlight({
    required this.label,
    required this.value,
    required this.bg,
    required this.color,
  });

  final String label;
  final String value;
  final Color bg;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineEvent extends StatelessWidget {
  const _TimelineEvent({
    required this.tone,
    required this.icon,
    required this.title,
    required this.desc,
    required this.when,
    this.last = false,
  });

  final String tone;
  final IconData icon;
  final String title;
  final String desc;
  final String when;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final tint = moduleTint(context, tone);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 26,
            child: Column(
              children: [
                Container(
                  width: 20,
                  height: 20,
                  margin: const EdgeInsets.only(top: 2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: tint.color,
                  ),
                  child: Icon(icon, size: 12, color: Colors.white),
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.only(top: 4),
                      color: context.outlineVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 2 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: context.onSurface,
                    ),
                  ),
                  if (desc.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      desc,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color: context.onSurfaceVariant,
                      ),
                    ),
                  ],
                  if (when.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      when,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 10.5,
                        color: context.onSurfaceVariant,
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
}

class _SoftAction extends StatelessWidget {
  const _SoftAction({
    required this.label,
    required this.icon,
    required this.bg,
    required this.fg,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final Color bg;
  final Color fg;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        height: 58,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: fg),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 🔤 متن انگلیسی LTR
// ============================================================

class _LtrText extends StatelessWidget {
  const _LtrText(this.data, {this.bold = false, this.small = false});

  final String data;
  final bool bold;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text(
        data.isEmpty ? '—' : data,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          fontSize: small ? 11.5 : 13,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
          color: bold ? context.primary700 : context.onSurface,
        ),
      ),
    );
  }
}
