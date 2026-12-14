// lib/app/pages/customer/orders_admin/wallet_transactions_admin_view.dart
//
// «تراکنش‌های کیف پول» — فقط‌خواندنی (§21)؛ سوار بر Admin UI Kit.
// هیچ اکشن ویرایش/حذفی وجود ندارد؛ دید = drawer جزئیات تراکنش.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/wallet_labels.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart' as api;
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/wallet_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/finance/pages/wallet_admin_dialogs.dart';

// ============================================================
// 📊 دادهٔ تراکنش
// ============================================================

enum TxnKind { deposit, withdraw }

class _Txn {
  const _Txn({
    required this.index,
    required this.code,
    required this.walletLabel,
    required this.kind,
    required this.category,
    required this.amount,
    required this.before,
    required this.after,
    required this.reference,
    required this.rawStatus,
    required this.date,
    required this.time,
    this.id = 0,
    this.typeLabel = '',
    this.transactionType = '',
    this.raw,
  });

  final int index;
  final String code;
  final String walletLabel;
  final TxnKind kind;
  final String category;
  final String typeLabel;
  final String transactionType;
  final int amount;
  final String before;
  final String after;
  final String reference;
  final String rawStatus;
  final String date;
  final String time;
  final int id;
  final api.WalletTxModel? raw;

  bool get isDeposit => kind == TxnKind.deposit;

  // HOLD مثبت است (مسدودسازی بلوکه‌ها را زیاد می‌کند، نه موجودی را).
  bool get isPositive =>
      transactionType == 'CREDIT' || transactionType == 'RELEASE';
  String get sign => isPositive ? '+' : '-';

  factory _Txn.fromApi(api.WalletTxModel t, int index) => _Txn(
    index: index,
    code: 'W-TX-${t.id}',
    walletLabel: 'کیف پول #${t.wallet}',
    kind: t.transactionType == 'CREDIT' ? TxnKind.deposit : TxnKind.withdraw,
    category: walletCategoryLabel(t.category),
    typeLabel: walletTypeLabel(t.transactionType),
    transactionType: t.transactionType,
    amount: t.amount,
    before: CommerceFormat.money(t.balanceBefore),
    after: CommerceFormat.money(t.balanceAfter),
    reference: t.referenceType.isEmpty
        ? '—'
        : '${t.referenceType} ${t.referenceId ?? ''}',
    rawStatus: t.status,
    date: CommerceFormat.date(t.createdAt),
    time: CommerceFormat.time(t.createdAt),
    id: t.id,
    raw: t,
  );
}

// ============================================================
// 🖼 صفحه
// ============================================================

class WalletTransactionsAdminView extends StatefulWidget {
  const WalletTransactionsAdminView({super.key});

  @override
  State<WalletTransactionsAdminView> createState() =>
      _WalletTransactionsAdminViewState();
}

class _WalletTransactionsAdminViewState
    extends State<WalletTransactionsAdminView> {
  List<_Txn> _txns = const [];
  int _page = 1;
  int _pages = 1;
  int _total = 0;
  bool _loading = true;
  String _error = '';
  Map<String, int> _counts = const {};

  String _fType = 'همه';
  String _fCategory = 'همه';
  String _fStatus = 'همه';

  // جستجوی سروری روی q (توضیح/مالک) — debounce تا هر کلید درخواست نزند.
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;

  // گزینه‌های فیلتر از همان نقشهٔ مرکزی برچسب‌ها — بدون منبع دوم (§66/#20).
  static final Map<String, String> _typeCodes = {
    for (final k in ['CREDIT', 'DEBIT', 'HOLD', 'RELEASE'])
      walletTypeLabels[k]!: k,
  };
  static final Map<String, String> _categoryCodes = {
    for (final e in walletCategoryLabels.entries) e.value: e.key,
  };
  static final Map<String, String> _statusCodes = {
    for (final k in ['COMPLETED', 'PENDING', 'FAILED', 'REVERSED'])
      walletTxStatusLabel(k): k,
  };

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
      final res = await WalletAdminService().listTransactions(
        page: _page,
        type: _typeCodes[_fType],
        category: _categoryCodes[_fCategory],
        status: _statusCodes[_fStatus],
        q: _searchCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _txns = [
          for (var i = 0; i < res.results.length; i++)
            _Txn.fromApi(res.results[i], i + 1),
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
      // یک درخواست aggregate به‌جای چند شمارش (§74/#131).
      final s = await WalletAdminService().transactionsSummary();
      if (!mounted) return;
      final byStatus = Map<String, dynamic>.from(s['by_status'] as Map? ?? {});
      final byType = Map<String, dynamic>.from(s['by_type'] as Map? ?? {});
      setState(
        () => _counts = {
          'CREDIT': _int(byType['CREDIT']),
          'DEBIT': _int(byType['DEBIT']),
          'FAILED': _int(byStatus['FAILED']),
        },
      );
    } catch (_) {
      // شمارنده‌ها اختیاری‌اند.
    }
  }

  static int _int(dynamic v) =>
      v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0;

  void _onFilterChanged() {
    setState(() => _page = 1);
    _load();
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _onFilterChanged);
  }

  void _clearFilters() {
    _searchCtrl.clear();
    _fType = 'همه';
    _fCategory = 'همه';
    _fStatus = 'همه';
    _onFilterChanged();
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
      empty: !_loading && _error.isEmpty && _txns.isEmpty,
      emptyTitle: 'تراکنشی یافت نشد',
      emptySubtitle: 'فیلترها یا عبارت جستجو را تغییر دهید',
      kpis: [
        AdminKpiData(
          label: 'کل تراکنش‌ها',
          value: CommerceFormat.qty(_total),
          icon: Icons.swap_horiz_rounded,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'واریزها',
          value: _counts['CREDIT'] == null
              ? '—'
              : CommerceFormat.qty(_counts['CREDIT']!),
          icon: Icons.north_east_rounded,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'برداشت‌ها',
          value: _counts['DEBIT'] == null
              ? '—'
              : CommerceFormat.qty(_counts['DEBIT']!),
          icon: Icons.south_west_rounded,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'ناموفق',
          value: _counts['FAILED'] == null
              ? '—'
              : CommerceFormat.qty(_counts['FAILED']!),
          icon: Icons.error_outline_rounded,
          tone: KpiTone.orange,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          Widget dd(double w, Widget child) => SizedBox(width: w, child: child);
          final type = dd(
            130,
            AdminDropdown<String>(
              value: _fType,
              items: [
                const ('همه', 'همه انواع'),
                ..._typeCodes.entries.map((e) => (e.key, e.key)),
              ],
              onChanged: (v) {
                _fType = v ?? 'همه';
                _onFilterChanged();
              },
            ),
          );
          final category = dd(
            160,
            AdminDropdown<String>(
              value: _fCategory,
              items: [
                const ('همه', 'همه دسته‌ها'),
                ..._categoryCodes.keys.map((k) => (k, k)),
              ],
              onChanged: (v) {
                _fCategory = v ?? 'همه';
                _onFilterChanged();
              },
            ),
          );
          final status = dd(
            140,
            AdminDropdown<String>(
              value: _fStatus,
              items: [
                const ('همه', 'همه وضعیت‌ها'),
                ..._statusCodes.entries.map((e) => (e.key, e.key)),
              ],
              onChanged: (v) {
                _fStatus = v ?? 'همه';
                _onFilterChanged();
              },
            ),
          );
          final clear = AdminButton(
            label: 'پاک کردن',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _clearFilters,
          );
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی توضیح یا مالک تراکنش...',
            onChanged: _onSearchChanged,
            onSubmitted: (_) => _onFilterChanged(),
            width: narrow ? 260 : null,
          );
          return AdminFilterBar(
            narrow: narrow,
            children: narrow
                ? [search, type, category, status, clear]
                : [type, category, status, Expanded(child: search), clear],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 1150,
        page: _page,
        pages: _pages,
        rangeText: _rangeLabel(),
        onPage: (p) {
          setState(() => _page = p);
          _load();
        },
        columns: const [
          AdminColumn('شناسه تراکنش', flex: 2),
          AdminColumn('نوع', flex: 1, alignment: AlignmentDirectional.center),
          AdminColumn('دسته‌بندی', flex: 2),
          AdminColumn(
            'مبلغ (تومان)',
            flex: 2,
            alignment: AlignmentDirectional.centerEnd,
          ),
          AdminColumn(
            'موجودی قبل',
            flex: 2,
            alignment: AlignmentDirectional.centerEnd,
          ),
          AdminColumn(
            'موجودی بعد',
            flex: 2,
            alignment: AlignmentDirectional.centerEnd,
          ),
          AdminColumn('تاریخ', flex: 2),
          AdminColumn(
            'عملیات',
            flex: 1,
            alignment: AlignmentDirectional.center,
          ),
        ],
        rows: [
          for (final t in _txns)
            AdminRowData(
              dense: true,
              onTap: t.raw == null
                  ? null
                  : () => showWalletTxnDetailsDialog(
                      context,
                      t.raw!,
                      onChanged: _load,
                    ),
              mobile: [
                // نوع و دسته در سطرهای سرِ کارت؛ مبلغ/موجودی‌ها در نوارِ
                // سه‌ستونه و تاریخ داخل پنلِ «بازکردن اطلاعات».
                AdminMobileField(
                  'شناسه',
                  AdminLtrText(t.code, style: adminCellStyle(bold: true)),
                ),
                AdminMobileField('نوع', t.typeLabel),
                AdminMobileField('دسته', t.category),
                AdminMobileField(
                  'مبلغ',
                  '${t.sign}${CommerceFormat.money(t.amount)}',
                ),
                AdminMobileField('موجودی قبل', t.before),
                AdminMobileField('موجودی بعد', t.after),
                AdminMobileField('تاریخ', '${t.date} - ${t.time}'),
              ],
              cells: [
                AdminLtrText(
                  t.code,
                  style: adminCellStyle(bold: true, color: AdminTokens.blue),
                ),
                Text(
                  t.typeLabel,
                  style: adminCellStyle(
                    bold: true,
                    color: t.isPositive ? AdminTokens.green : AdminTokens.red,
                  ),
                ),
                Text(t.category, style: adminCellStyle()),
                Text(
                  '${t.sign}${CommerceFormat.money(t.amount)}',
                  style: adminCellStyle(
                    bold: true,
                    color: t.isPositive ? AdminTokens.green : AdminTokens.red,
                  ),
                ),
                Text(t.before, style: adminCellStyle()),
                Text(t.after, style: adminCellStyle()),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.date, style: adminCellStyle()),
                    Text(t.time, style: adminSoftCellStyle()),
                  ],
                ),
                AdminRowActionIcon(
                  icon: IconsaxPlusLinear.eye,
                  tooltip: 'جزئیات تراکنش',
                  enabled: t.raw != null,
                  onTap: t.raw == null
                      ? null
                      : () => showWalletTxnDetailsDialog(
                          context,
                          t.raw!,
                          onChanged: _load,
                        ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
