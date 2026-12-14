// lib/app/pages/commerce_ops/commerce_operations_view.dart
//
// «مرکز عملیات کامرس» — صف Exceptionها (نه داشبورد آماری) سوار بر Admin UI Kit.
// §66/#31: Retry فقط برای مورد retryable؛ Resolve فعلاً محلی است چون
// بک‌اند endpoint resolve ندارد (commerce/services/ops.py unrouted — Gap).

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/orders_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

enum _IssueKind {
  fulfillmentFailed('FULFILLMENT_FAILED', 'تحویل ناموفق', Icons.inventory_2_outlined),
  latePayment('LATE_PAYMENT_AFTER_ORDER_EXPIRY', 'پرداخت دیررس', Icons.schedule_send_outlined),
  paymentVerify('PAYMENT_VERIFY_FAILED', 'تأیید پرداخت ناموفق', Icons.verified_user_outlined),
  refundFail('REFUND_FAILED', 'بازگشت وجه ناموفق', Icons.undo_rounded),
  walletMismatch('WALLET_LEDGER_MISMATCH', 'ناسازگاری دفتر کیف‌پول', Icons.account_balance_wallet_outlined),
  usageMismatch('SUBSCRIPTION_USAGE_MISMATCH', 'ناسازگاری سهمیه', Icons.query_stats_rounded),
  rewardFail('REWARD_GRANT_FAILED', 'اهدای پاداش ناموفق', Icons.card_giftcard_rounded);

  const _IssueKind(this.code, this.label, this.icon);

  final String code;
  final String label;
  final IconData icon;
}

class _OpsIssue {
  const _OpsIssue({
    required this.kind,
    required this.refLabel,
    required this.orderId,
    required this.created,
    required this.status,
    required this.retryable,
    required this.detail,
  });

  final _IssueKind kind;
  final String refLabel;
  final int? orderId;
  final String created;
  final String status;
  final bool retryable;
  final String detail;
}

class CommerceOperationsView extends StatefulWidget {
  const CommerceOperationsView({super.key});

  @override
  State<CommerceOperationsView> createState() => _CommerceOperationsViewState();
}

class _CommerceOperationsViewState extends State<CommerceOperationsView> {
  final OrdersAdminService _service = OrdersAdminService();
  final TextEditingController _searchCtrl = TextEditingController();

  bool _loading = true;
  String _error = '';
  List<_OpsIssue> _issues = const [];
  List<_OpsIssue> _dismissed = const [];

  _IssueKind? _kindFilter;

  String get _query => _searchCtrl.text;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  /// §20/#66: صف از شکست‌های واقعی بک‌اند ساخته می‌شود؛ آیتم‌های retryable
  /// فقط همان‌هایی‌اند که Backend فلگ retryable داده است.
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final failures = await _service.fulfillmentFailures();
      final rows = <_OpsIssue>[];
      for (final o in failures) {
        final late = o.opsKind == 'late_payment';
        rows.add(_OpsIssue(
          kind: late ? _IssueKind.latePayment : _IssueKind.fulfillmentFailed,
          refLabel: o.orderNumber,
          orderId: o.id,
          created: CommerceFormat.dateTime(o.createdAt),
          status: o.status,
          retryable: !late && o.retryable,
          detail: o.fulfillmentError,
        ));
      }
      if (!mounted) return;
      setState(() {
        _issues = rows;
        _loading = false;
      });
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.statusCode == 403
            ? 'دسترسی این بخش برای نقش شما فعال نیست.'
            : e.message;
        _loading = false;
      });
    }
  }

  List<_OpsIssue> get _visible {
    return _issues
        .where((i) => !_dismissed.any((d) => d == i))
        .where((i) {
      if (_kindFilter != null && i.kind != _kindFilter) return false;
      if (_query.isNotEmpty &&
          !i.refLabel.toLowerCase().contains(_query.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<void> _retry(_OpsIssue issue) async {
    final id = issue.orderId;
    if (id == null) return;
    final r = await showAdminConfirm(
      context,
      title: 'تلاش مجدد',
      message: 'عملیات «${issue.refLabel}» دوباره اجرا شود؟ (Idempotent)',
      confirmLabel: 'انجام retry',
      icon: Icons.refresh_rounded,
    );
    if (!r.confirmed) return;
    try {
      await _service.retryFulfillment(id);
      if (!mounted) return;
      CommerceErrorHandler.showSuccess(context, 'تلاش مجدد انجام شد');
      await _load();
    } on CommerceApiException catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
    }
  }

  void _inspect(_OpsIssue issue) {
    showAdminDialog<void>(
      context,
      title: 'بررسی مورد',
      subtitle: '${issue.kind.label} — ${issue.refLabel}',
      icon: issue.kind.icon,
      width: 960,
      height: 780,
      body: ListView(
        padding: const EdgeInsets.all(6),
        shrinkWrap: true,
        physics: const ClampingScrollPhysics(),
        children: [
          _buildOpsSummaryCards(context, issue),
          const SizedBox(height: 16),
          _buildOpsInfoCards(context, issue),
        ],
      ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
  }

  /// ردیف ۴ کارت خلاصهٔ رنگی (نوع / وضعیت / قابلیت Retry / زمان).
  Widget _buildOpsSummaryCards(BuildContext context, _OpsIssue issue) {
    final palette = context.palette;
    final isRetryable = issue.retryable;

    final items = <KitSummaryItem>[
      KitSummaryItem(
        label: 'نوع',
        value: issue.kind.label,
        icon: issue.kind.icon,
        tint: palette.infoContainer,
        iconBg: palette.info.withValues(alpha: 0.16),
        iconColor: palette.info,
      ),
      KitSummaryItem(
        label: 'وضعیت',
        value: CommerceStatusBadge.faLabel(issue.status),
        icon: isRetryable
            ? Icons.refresh_rounded
            : Icons.error_outline_rounded,
        tint: isRetryable
            ? palette.warningContainer
            : palette.errorContainer,
        iconBg: (isRetryable ? palette.warning : palette.error)
            .withValues(alpha: 0.16),
        iconColor: isRetryable ? palette.warning : palette.error,
        dot: isRetryable ? palette.warning : palette.error,
      ),
      KitSummaryItem(
        label: 'قابلیت Retry',
        value: isRetryable ? 'بله' : 'خیر',
        icon: isRetryable
            ? Icons.check_circle_outline_rounded
            : Icons.block_rounded,
        tint: isRetryable
            ? palette.successContainer
            : palette.surfaceContainerHigh,
        iconBg: (isRetryable ? palette.success : palette.onSurfaceVariant)
            .withValues(alpha: 0.16),
        iconColor:
            isRetryable ? palette.success : palette.onSurfaceVariant,
      ),
      KitSummaryItem(
        label: 'زمان',
        value: issue.created,
        icon: Icons.schedule_outlined,
        tint: palette.purpleContainer,
        iconBg: palette.purple.withValues(alpha: 0.16),
        iconColor: palette.purple,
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
              SizedBox(width: half, child: KitSummaryCard(item: item)),
          ],
        );
      },
    );
  }

  /// دو کارت اطلاعات کنار هم (راست: اطلاعات اصلی | چپ: جزئیات خطا).
  Widget _buildOpsInfoCards(BuildContext context, _OpsIssue issue) {
    final main = KitSectionCard(
      icon: Icons.description_outlined,
      title: 'اطلاعات اصلی',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitDetailRow(
            label: 'نوع',
            value: KitValueText(issue.kind.label),
          ),
          KitDetailRow(
            label: 'مرجع',
            value: KitValueText(issue.refLabel, ltr: true),
          ),
          KitDetailRow(
            label: 'وضعیت',
            value: CommerceStatusBadge(status: issue.status),
          ),
          KitDetailRow(
            label: 'زمان',
            value: KitValueText(issue.created),
          ),
          KitDetailRow(
            label: 'retryable',
            value: KitValueText(issue.retryable ? 'بله' : 'خیر'),
            last: true,
          ),
        ],
      ),
    );
    final supp = KitSectionCard(
      icon: Icons.error_outline_rounded,
      title: 'جزئیات خطا',
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: SelectableText(
          issue.detail.isEmpty ? 'بدون جزئیات' : issue.detail,
          style: AdminText.ts(
            12.5,
            FontWeight.w500,
            AdminTokens.ink,
            height: 1.7,
          ),
        ),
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
              Expanded(child: supp),
            ],
          );
        }
        return Column(
          children: [
            main,
            const SizedBox(height: 16),
            supp,
          ],
        );
      },
    );
  }

  // NOTE (§30/#64): بک‌اند endpoint «resolve» ندارد؛ این اقدام فقط مورد را
  // از صف همین نشست برمی‌دارد و موفقیت دائمی جعل نمی‌کند.
  Future<void> _resolve(_OpsIssue issue) async {
    final r = await showAdminConfirm(
      context,
      title: 'علامت‌گذاری به‌عنوان بررسی‌شده',
      message:
          'این مورد از صف همین نشست حذف شود؟ (ثبت دائمی منوط به افزودن '
          'endpoint بک‌اند است)',
      confirmLabel: 'حذف از صف',
      requireReason: true,
      reasonLabel: 'یادداشت',
      icon: Icons.check_circle_outline_rounded,
    );
    if (!r.confirmed) return;
    if (!mounted) return;
    setState(() => _dismissed = [..._dismissed, issue]);
  }

  @override
  Widget build(BuildContext context) {
    final rows = _visible;
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && rows.isEmpty,
      emptyTitle: 'مورد شکستی وجود ندارد — سیستم سالم است',
      emptySubtitle: 'فیلترها را تغییر دهید یا رفرش کنید',
      kpis: [
        AdminKpiData(
          label: 'مورد فعال در صف',
          value: CommerceFormat.qty(rows.length),
          icon: Icons.support_agent_rounded,
          tone: KpiTone.red,
        ),
        AdminKpiData(
          label: 'قابل Retry',
          value: CommerceFormat.qty(
              rows.where((i) => i.retryable).length),
          icon: Icons.refresh_rounded,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'تحویل ناموفق',
          value: CommerceFormat.qty(rows
              .where((i) => i.kind == _IssueKind.fulfillmentFailed)
              .length),
          icon: Icons.inventory_2_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'پرداخت دیررس',
          value: CommerceFormat.qty(rows
              .where((i) => i.kind == _IssueKind.latePayment)
              .length),
          icon: Icons.schedule_send_outlined,
          tone: KpiTone.blue,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final kind = SizedBox(
            width: 210,
            child: AdminDropdown<_IssueKind?>(
              value: _kindFilter,
              items: [
                (null, 'همه انواع مورد'),
                for (final k in _IssueKind.values) (k, k.label),
              ],
              onChanged: (v) => setState(() => _kindFilter = v),
            ),
          );
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی شماره سفارش/مرجع...',
            onChanged: (_) => setState(() {}),
            width: narrow ? 280 : null,
          );
          final refresh = AdminButton(
            label: 'رفرش',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _load,
          );
          return AdminFilterBar(
            narrow: narrow,
            children:
                narrow ? [kind, search, refresh] : [kind, Expanded(child: search), refresh],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 900,
        columns: const [
          AdminColumn('مورد', flex: 3),
          AdminColumn('مرجع', flex: 2),
          AdminColumn('زمان', flex: 2),
          AdminColumn('وضعیت', flex: 2,
              alignment: AlignmentDirectional.center),
          AdminColumn('Retry', flex: 1, alignment: AlignmentDirectional.center),
          AdminColumn('عملیات', flex: 3, alignment: AlignmentDirectional.center),
        ],
        rows: [
          for (final issue in rows)
            AdminRowData(
              onTap: () => _inspect(issue),
              mobile: [
                AdminMobileField('مورد', issue.kind.label),
                AdminMobileField('وضعیت', CommerceStatusBadge(status: issue.status)),
                AdminMobileField('مرجع', AdminLtrText(issue.refLabel, style: adminCellStyle())),
                AdminMobileField('زمان', issue.created),
                AdminMobileField('retryable', issue.retryable ? 'بله' : 'خیر'),
              ],
              cells: [
                Row(
                  children: [
                    Icon(issue.kind.icon, size: 17, color: AdminTokens.red),
                    const SizedBox(width: 8),
                    Flexible(
                        child: Text(issue.kind.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: adminCellStyle(bold: true))),
                  ],
                ),
                AdminLtrText(issue.refLabel, style: adminCellStyle()),
                Text(issue.created, style: adminCellStyle()),
                CommerceStatusBadge(status: issue.status),
                Text(issue.retryable ? 'بله' : '—',
                    style: adminCellStyle(
                        color: issue.retryable
                            ? AdminTokens.green
                            : AdminTokens.muted)),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: IconsaxPlusLinear.search_normal_1,
                      tooltip: 'بررسی',
                      onTap: () => _inspect(issue),
                    ),
                    const SizedBox(width: 5),
                    // §66: Retry فقط با تأیید بک‌اند (retryable)
                    AdminRowActionIcon(
                      icon: IconsaxPlusLinear.refresh,
                      tooltip: 'تلاش مجدد',
                      enabled: issue.retryable,
                      onTap: issue.retryable ? () => _retry(issue) : null,
                    ),
                    const SizedBox(width: 5),
                    AdminRowActionIcon(
                      icon: IconsaxPlusLinear.tick_square,
                      tooltip: 'علامت‌گذاری به‌عنوان بررسی‌شده',
                      onTap: () => _resolve(issue),
                    ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}
