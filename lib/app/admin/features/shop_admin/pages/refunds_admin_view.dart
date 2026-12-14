// lib/app/pages/customer/shop_admin/refunds_admin_view.dart
//
// «بازگشت وجه» — سوار بر Admin UI Kit. تب‌های وضعیت + جدول؛ اکشن مشاهده =
// Drawer پرداخت مرجع. Retry/تصمیم بازگشت در بک‌اند endpoint ندارد (Gap §69).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart' as api;
import 'package:smart_admin_app/shared/_host/app/providers/billing_host.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/payments_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/billing_payment_rules_dialogs.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/payments_admin_dialogs.dart';

enum RefundStatus { pending, processing, successful, failed, rejected }

class _Refund {
  const _Refund({
    required this.refundId,
    required this.orderId,
    required this.paymentId,
    required this.amount,
    required this.destination,
    required this.reason,
    required this.status,
    required this.rawStatus,
    required this.date,
    required this.time,
    this.id = 0,
    this.paymentDbId = 0,
  });

  final String refundId;
  final String orderId;
  final String paymentId;
  final String amount;
  final String destination;
  final String reason;
  final RefundStatus status;
  final String rawStatus;
  final String date;
  final String time;
  final int id;
  final int paymentDbId;

  factory _Refund.fromApi(api.RefundModel r, int index) => _Refund(
        refundId: 'RFD-${r.id}',
        orderId: r.orderNumber.isEmpty ? '#${r.order}' : r.orderNumber,
        paymentId: 'PAY-${r.payment}',
        amount: CommerceFormat.money(r.amount, withUnit: false),
        destination: r.destination == 'GATEWAY' ? 'درگاه' : 'کیف پول',
        reason: r.reason.isEmpty ? '—' : r.reason,
        status: switch (r.status) {
          'PENDING' => RefundStatus.pending,
          'APPROVED' || 'PROCESSING' => RefundStatus.processing,
          'SUCCESSFUL' => RefundStatus.successful,
          'FAILED' => RefundStatus.failed,
          _ => RefundStatus.rejected,
        },
        rawStatus: r.status,
        date: CommerceFormat.date(r.requestedAt),
        time: CommerceFormat.time(r.requestedAt),
        id: r.id,
        paymentDbId: r.payment,
      );
}

const Map<RefundStatus, String> _statusLabels = {
  RefundStatus.pending: 'در انتظار بررسی',
  RefundStatus.processing: 'در حال پردازش',
  RefundStatus.successful: 'موفق',
  RefundStatus.failed: 'ناموفق',
  RefundStatus.rejected: 'رد شده',
};

class RefundsAdminView extends ConsumerStatefulWidget {
  const RefundsAdminView({super.key});

  @override
  ConsumerState<RefundsAdminView> createState() => _RefundsAdminViewState();
}

class _RefundsAdminViewState extends ConsumerState<RefundsAdminView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs =
      TabController(length: RefundStatus.values.length, vsync: this)
        ..addListener(() {
          if (_tabs.indexIsChanging) {
            setState(() => _page = 1);
            _load();
          }
        });
  List<_Refund> _refunds = const [];
  int _page = 1;
  int _pages = 1;
  int _total = 0;
  bool _loading = true;
  String _error = '';
  Map<RefundStatus, int> _counts = const {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  static String _statusCode(RefundStatus s) => switch (s) {
        RefundStatus.pending => 'PENDING',
        RefundStatus.processing => 'PROCESSING',
        RefundStatus.successful => 'SUCCESSFUL',
        RefundStatus.failed => 'FAILED',
        RefundStatus.rejected => 'REJECTED',
      };

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final res = await PaymentsAdminService().listRefunds(
        page: _page,
        status: _statusCode(RefundStatus.values[_tabs.index]),
      );
      if (!mounted) return;
      setState(() {
        _refunds = [
          for (var i = 0; i < res.results.length; i++)
            _Refund.fromApi(res.results[i], i + 1),
        ];
        _pages = res.totalPages;
        _total = res.count;
        _loading = false;
      });
      _loadCounts();
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.statusCode == 403
            ? 'دسترسی این بخش برای نقش شما فعال نیست.'
            : e.message;
      });
    }
  }

  Future<void> _loadCounts() async {
    try {
      final svc = PaymentsAdminService();
      final results = await Future.wait(RefundStatus.values.map(
          (s) => svc.listRefunds(page: 1, status: _statusCode(s))));
      if (!mounted) return;
      setState(() => _counts = {
            for (var i = 0; i < results.length; i++)
              RefundStatus.values[i]: results[i].count,
          });
    } catch (_) {
      // شمارنده‌ها اختیاری‌اند.
    }
  }

  String _rangeLabel() {
    if (_total == 0) return 'مواردی در این وضعیت نیست';
    final from = (_page - 1) * 20 + 1;
    final to = (_page * 20) > _total ? _total : _page * 20;
    return 'نمایش ${CommerceFormat.qty(from)} تا ${CommerceFormat.qty(to)} '
        'از ${CommerceFormat.qty(_total)} مورد';
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _syncBillingScope() {
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    syncBillingTenantFromCenter(
      centerId: center.centerId,
      regionId: center.regionId,
    );
  }

  Future<void> _billingRefund() async {
    _syncBillingScope();
    final ok = await showBillingOrderRefundDialog(context);
    if (ok == true && mounted) await _load();
  }

  Future<void> _billingSettleCancel() async {
    _syncBillingScope();
    final ok = await showBillingSettleCancelDialog(context);
    if (ok == true && mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _refunds.isEmpty,
      emptyTitle: 'موردی در این وضعیت وجود ندارد',
      emptySubtitle: 'تب دیگری را انتخاب کنید',
      // تب‌ها در اسلات filter می‌مانند تا در حالت خالی هم قابل تغییر باشند
      filter: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminFilterBar(
            narrow: false,
            children: [
              AdminButton(
                label: 'استرداد سفارش خدمات',
                icon: Icons.undo_rounded,
                kind: AdminButtonKind.ghost,
                onPressed: _billingRefund,
              ),
              AdminButton(
                label: 'تسویه جریمه لغو',
                icon: Icons.gavel_outlined,
                kind: AdminButtonKind.ghost,
                onPressed: _billingSettleCancel,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            decoration: AdminTokens.box(),
            child: TabBar(
              controller: _tabs,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              dividerColor: Colors.transparent,
              labelColor: AdminTokens.blue,
              unselectedLabelColor: AdminTokens.muted,
              indicatorColor: AdminTokens.blue,
              indicatorWeight: 2.6,
              labelStyle: AdminText.ts(
                AdminText.field,
                FontWeight.w700,
                AdminTokens.ink,
              ),
              unselectedLabelStyle: AdminText.ts(
                AdminText.field,
                FontWeight.w600,
                AdminTokens.ink,
              ),
              tabs: [
                for (final s in RefundStatus.values)
                  Tab(
                    height: 46,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        '${_statusLabels[s]} '
                        '(${_counts[s] == null ? '—' : CommerceFormat.qty(_counts[s]!)})',
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      child: AdminTableBox(
        minRowWidth: 1100,
        page: _page,
        pages: _pages,
        rangeText: _rangeLabel(),
        onPage: (p) {
          setState(() => _page = p);
          _load();
        },
        columns: const [
          AdminColumn('شناسه بازگشت', flex: 2),
          AdminColumn('سفارش', flex: 2),
          AdminColumn('پرداخت', flex: 2),
          AdminColumn('مبلغ (تومان)', flex: 2,
                    alignment: AlignmentDirectional.centerEnd),
                AdminColumn('مقصد', flex: 1,
                    alignment: AlignmentDirectional.center),
                AdminColumn('دلیل', flex: 3),
                AdminColumn('وضعیت', flex: 2,
                    alignment: AlignmentDirectional.center),
                AdminColumn('تاریخ', flex: 2),
                AdminColumn('عملیات', flex: 1,
                    alignment: AlignmentDirectional.center),
              ],
              rows: [
                for (final r in _refunds)
                  AdminRowData(
                    onTap: () => showPaymentDetailsDrawer(context, r.paymentDbId,
                        onChanged: _load),
                    mobile: [
                      AdminMobileField('بازگشت', AdminLtrText(r.refundId,
                          style: adminCellStyle(bold: true, color: AdminTokens.blue))),
                      AdminMobileField('وضعیت', CommerceStatusBadge(status: r.rawStatus)),
                      AdminMobileField('سفارش', AdminLtrText(r.orderId, style: adminCellStyle())),
                      AdminMobileField('مبلغ', r.amount),
                      AdminMobileField('مقصد', r.destination),
                      AdminMobileField('تاریخ', '${r.date} - ${r.time}'),
                    ],
                    cells: [
                      AdminLtrText(r.refundId,
                          style: adminCellStyle(bold: true, color: AdminTokens.blue)),
                      AdminLtrText(r.orderId, style: adminCellStyle()),
                      AdminLtrText(r.paymentId, style: adminCellStyle()),
                      Text(r.amount, style: adminCellStyle(bold: true)),
                      Text(r.destination, style: adminCellStyle()),
                      Text(r.reason,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: adminCellStyle()),
                      CommerceStatusBadge(status: r.rawStatus),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.date, style: adminCellStyle()),
                          Text(r.time, style: adminSoftCellStyle()),
                        ],
                      ),
                      AdminRowActionIcon(
                        icon: Icons.visibility_outlined,
                        tooltip: 'جزئیات پرداخت',
                        onTap: () => showPaymentDetailsDrawer(context, r.paymentDbId,
                            onChanged: _load),
                      ),
                    ],
                  ),
              ],
            ),
    );
  }
}
