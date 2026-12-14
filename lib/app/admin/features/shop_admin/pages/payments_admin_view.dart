// lib/app/pages/customer/shop_admin/payments_admin_view.dart
//
// «پرداخت‌ها» — سوار بر Admin UI Kit (مرجع: اخبار + KPI تخفیف‌ها).
// §68: Verify-Retry دستی وجود ندارد (endpoint بک‌اند نیست — Gap)؛ فقط
// مشاهدهٔ Drawer و ویزارد بازگشت‌وجه برای پرداخت موفق.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart' as api;
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/payments_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/payments_admin_dialogs.dart';

// ============================================================
// 📊 دادهٔ پرداخت
// ============================================================

class _Payment {
  const _Payment({
    required this.index,
    required this.payId,
    required this.type,
    required this.typeIcon,
    required this.gateway,
    required this.amount,
    required this.rawStatus,
    required this.date,
    required this.time,
    this.id = 0,
    this.canRefund = false,
  });

  final int index;
  final String payId;
  final String type;
  final IconData typeIcon;
  final String gateway;
  final String amount;
  final String rawStatus;
  final String date;
  final String time;
  final int id;
  final bool canRefund;

  factory _Payment.fromApi(api.PaymentModel p, int index) => _Payment(
    index: index,
    payId: 'PAY-${p.id}',
    type: p.paymentType == 'WALLET' ? 'کیف پول' : 'درگاه',
    typeIcon: p.paymentType == 'WALLET'
        ? Icons.account_balance_wallet_outlined
        : Icons.credit_card_rounded,
    gateway: p.gateway.isEmpty ? '—' : p.gateway,
    amount: CommerceFormat.money(p.amount, withUnit: false),
    rawStatus: p.status,
    date: CommerceFormat.date(p.paidAt ?? p.createdAt),
    time: CommerceFormat.time(p.paidAt ?? p.createdAt),
    id: p.id,
    canRefund: p.status == 'SUCCESSFUL' || p.status == 'PARTIALLY_REFUNDED',
  );
}

// ============================================================
// 🖼 صفحه
// ============================================================

class PaymentsAdminView extends StatefulWidget {
  const PaymentsAdminView({super.key});

  @override
  State<PaymentsAdminView> createState() => _PaymentsAdminViewState();
}

class _PaymentsAdminViewState extends State<PaymentsAdminView> {
  List<_Payment> _payments = const [];
  List<api.PaymentModel> _rawPayments = const [];
  int _page = 1;
  int _pages = 1;
  int _total = 0;
  bool _loading = true;
  String _error = '';
  Map<String, int> _counts = const {};

  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;
  String _fStatus = 'همه';
  String _fType = 'همه';
  static const _statusCodes = {
    'موفق': 'SUCCESSFUL',
    'در انتظار': 'PENDING',
    'ناموفق': 'FAILED',
  };
  static const _typeCodes = {'درگاه': 'GATEWAY', 'کیف پول': 'WALLET'};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final res = await PaymentsAdminService().listPayments(
        page: _page,
        status: _statusCodes[_fStatus],
        type: _typeCodes[_fType],
        q: _searchCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _rawPayments = res.results;
        _payments = [
          for (var i = 0; i < res.results.length; i++)
            _Payment.fromApi(res.results[i], i + 1),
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
        _error = e.message;
      });
    }
  }

  Future<void> _loadCounts() async {
    try {
      final svc = PaymentsAdminService();
      final results = await Future.wait(
        _statusCodes.values.map(
          (code) => svc.listPayments(page: 1, status: code),
        ),
      );
      if (!mounted) return;
      setState(
        () => _counts = {
          for (var i = 0; i < results.length; i++)
            _statusCodes.keys.elementAt(i): results[i].count,
        },
      );
    } catch (_) {
      // شمارنده‌ها اختیاری‌اند.
    }
  }

  void _applyFilters() {
    setState(() => _page = 1);
    _load();
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _applyFilters);
  }

  void _clearFilters() {
    setState(() {
      _searchCtrl.clear();
      _fStatus = 'همه';
      _fType = 'همه';
      _page = 1;
    });
    _load();
  }

  api.PaymentModel? _rawOf(_Payment p) {
    for (final x in _rawPayments) {
      if (x.id == p.id) return x;
    }
    return null;
  }

  Future<void> _openDrawer(_Payment p) =>
      showPaymentDetailsDrawer(context, p.id, onChanged: _load);

  Future<void> _openRefund(_Payment p) async {
    final raw = _rawOf(p);
    if (raw == null) return;
    await showRefundWizardDialog(context, payment: raw, onDone: _load);
  }

  String _rangeLabel() {
    if (_total == 0) return 'مواردی یافت نشد';
    final from = (_page - 1) * 20 + 1;
    final to = (_page * 20) > _total ? _total : _page * 20;
    return 'نمایش ${CommerceFormat.qty(from)} تا ${CommerceFormat.qty(to)} '
        'از ${CommerceFormat.qty(_total)} مورد';
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _payments.isEmpty,
      emptyTitle: 'پرداختی یافت نشد',
      emptySubtitle: 'فیلترها را تغییر دهید',
      kpis: [
        AdminKpiData(
          label: 'کل پرداخت‌ها',
          value: CommerceFormat.qty(_total),
          icon: Icons.swap_horiz_rounded,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'پرداخت موفق',
          value: _counts['موفق'] == null
              ? '—'
              : CommerceFormat.qty(_counts['موفق']!),
          icon: Icons.check_circle_outline_rounded,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'در انتظار پرداخت',
          value: _counts['در انتظار'] == null
              ? '—'
              : CommerceFormat.qty(_counts['در انتظار']!),
          icon: Icons.schedule_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'پرداخت ناموفق',
          value: _counts['ناموفق'] == null
              ? '—'
              : CommerceFormat.qty(_counts['ناموفق']!),
          icon: Icons.close_rounded,
          tone: KpiTone.orange,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final status = SizedBox(
            width: 160,
            child: AdminDropdown<String>(
              value: _fStatus,
              items: const [
                ('همه', 'همه وضعیت‌ها'),
                ('موفق', 'موفق'),
                ('در انتظار', 'در انتظار'),
                ('ناموفق', 'ناموفق'),
              ],
              onChanged: (v) {
                _fStatus = v ?? 'همه';
                _applyFilters();
              },
            ),
          );
          final type = SizedBox(
            width: 140,
            child: AdminDropdown<String>(
              value: _fType,
              items: const [
                ('همه', 'همه انواع'),
                ('درگاه', 'درگاه'),
                ('کیف پول', 'کیف پول'),
              ],
              onChanged: (v) {
                _fType = v ?? 'همه';
                _applyFilters();
              },
            ),
          );
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجو بر اساس شناسه پرداخت ...',
            onChanged: _onSearchChanged,
            onSubmitted: (_) => _applyFilters(),
            width: narrow ? 280 : null,
          );
          final clear = AdminButton(
            label: 'پاک کردن',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _clearFilters,
          );
          return AdminFilterBar(
            narrow: narrow,
            children: narrow
                ? [status, type, search, clear]
                : [status, type, Expanded(child: search), clear],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 1280,
        page: _page,
        pages: _pages,
        rangeText: _rangeLabel(),
        onPage: (p) {
          setState(() => _page = p);
          _load();
        },
        columns: const [
          AdminColumn('شناسه پرداخت', flex: 2),
          AdminColumn('نوع', flex: 2),
          AdminColumn('درگاه', flex: 2),
          AdminColumn(
            'مبلغ (تومان)',
            flex: 2,
            alignment: AlignmentDirectional.centerEnd,
          ),
          AdminColumn('وضعیت', flex: 1, alignment: AlignmentDirectional.center),
          AdminColumn('تاریخ', flex: 2),
          AdminColumn(
            'عملیات',
            flex: 2,
            alignment: AlignmentDirectional.center,
          ),
        ],
        rows: [
          for (final p in _payments)
            AdminRowData(
              onTap: () => _openDrawer(p),
              mobile: [
                AdminMobileField(
                  'پرداخت',
                  AdminLtrText(
                    p.payId,
                    style: adminCellStyle(bold: true, color: AdminTokens.blue),
                  ),
                ),
                AdminMobileField(
                  'وضعیت',
                  CommerceStatusBadge(status: p.rawStatus),
                ),
                AdminMobileField(
                  'مبلغ',
                  CommerceFormat.money(
                    int.tryParse(p.amount.replaceAll(',', '')) ?? 0,
                  ),
                ),
                AdminMobileField('نوع', '${p.type} • ${p.gateway}'),
                AdminMobileField('تاریخ', '${p.date} - ${p.time}'),
              ],
              cells: [
                AdminLtrText(
                  p.payId,
                  style: adminCellStyle(bold: true, color: AdminTokens.blue),
                ),
                Row(
                  children: [
                    Icon(p.typeIcon, size: 15, color: context.onSurfaceVariant),
                    const SizedBox(width: 6),
                    Flexible(child: Text(p.type, style: adminCellStyle())),
                  ],
                ),
                AdminLtrText(p.gateway, style: adminCellStyle()),
                Text(p.amount, style: adminCellStyle(bold: true)),
                CommerceStatusBadge(status: p.rawStatus),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.date, style: adminCellStyle()),
                    Text(p.time, style: adminSoftCellStyle()),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: IconsaxPlusLinear.eye,
                      tooltip: 'جزئیات پرداخت',
                      onTap: () => _openDrawer(p),
                    ),
                    const SizedBox(width: 6),
                    // §69: بازگشت‌وجه فقط برای پرداخت موفق/برگشت‌جزئی
                    AdminRowActionIcon(
                      icon: IconsaxPlusLinear.undo,
                      tooltip: 'ثبت بازگشت وجه',
                      isDelete: true,
                      enabled: p.canRefund,
                      onTap: p.canRefund ? () => _openRefund(p) : null,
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
