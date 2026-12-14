import 'package:accounting/accounting.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/accounting/pages/accounting_format.dart';

class TrialBalanceView extends ConsumerStatefulWidget {
  const TrialBalanceView({super.key});

  @override
  ConsumerState<TrialBalanceView> createState() => _TrialBalanceViewState();
}

class _TrialBalanceViewState extends ConsumerState<TrialBalanceView> {
  bool _loading = true;
  String? _error;
  List<TrialBalanceRow> _rows = const [];
  final _searchCtrl = TextEditingController();
  String _side = 'همه';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!ref.read(canViewAccountingProvider)) {
      setState(() {
        _loading = false;
        _error = null;
        _rows = const [];
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final rows = await ref.read(accountingRepositoryProvider).trialBalance(
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت تراز آزمایشی';
      });
    }
  }

  num _sum(String Function(TrialBalanceRow row) pick) => _rows.fold<num>(
        0,
        (sum, row) => sum + accountingAmount(pick(row)),
      );

  bool _matchSide(TrialBalanceRow row) {
    if (_side == 'همه') return true;
    final debit = accountingAmount(row.debit);
    final credit = accountingAmount(row.credit);
    return switch (_side) {
      'بدهکار' => debit > credit,
      'بستانکار' => credit > debit,
      'صفر' => debit == credit,
      _ => true,
    };
  }

  List<TrialBalanceRow> get _filtered {
    final q = _searchCtrl.text.trim();
    return _rows.where((row) {
      if (!_matchSide(row)) return false;
      if (q.isEmpty) return true;
      final name = row.accountName.trim().isEmpty ? '—' : row.accountName;
      return name.contains(q) ||
          row.accountCode.contains(q) ||
          accountingAccountCodeFa(row.accountCode).contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(canViewAccountingProvider)) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهده حسابداری را ندارید.')),
      );
    }

    final rows = _filtered;
    final debit = _sum((row) => row.debit);
    final credit = _sum((row) => row.credit);
    final gap = (debit - credit).abs();
    final noData = _rows.isEmpty;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && rows.isEmpty,
      emptyTitle: noData ? AccountingStrings.emptyTitle : 'موردی یافت نشد',
      emptySubtitle: noData
          ? AccountingStrings.emptySubtitle
          : 'عبارت جستجو یا فیلتر مانده را تغییر دهید',
      kpis: [
        AdminKpiData(
          label: 'حساب‌ها',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.account_balance_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'جمع بدهکار',
          value: CommerceFormat.money(debit),
          icon: Icons.south_west,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'جمع بستانکار',
          value: CommerceFormat.money(credit),
          icon: Icons.north_east,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'اختلاف',
          value: CommerceFormat.money(gap),
          note: gap == 0 ? 'متعادل' : 'نامتعادل',
          icon: Icons.balance_outlined,
          tone: gap == 0 ? KpiTone.teal : KpiTone.red,
        ),
      ],
      filter: AdminFilterBar(
        narrow: true,
        children: [
          AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی نام یا کد حساب…',
            onChanged: (_) => setState(() {}),
            width: 280,
          ),
          SizedBox(
            width: 170,
            child: AdminDropdown<String>(
              value: _side,
              items: const [
                ('همه', 'همه مانده‌ها'),
                ('بدهکار', 'مانده بدهکار'),
                ('بستانکار', 'مانده بستانکار'),
                ('صفر', 'مانده صفر'),
              ],
              onChanged: (v) => setState(() => _side = v ?? 'همه'),
            ),
          ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              _searchCtrl.clear();
              setState(() => _side = 'همه');
            },
          ),
        ],
      ),
      child: AdminTableBox(
        columns: const [
          AdminColumn('حساب', flex: 4),
          AdminColumn('کد', flex: 2),
          AdminColumn('بدهکار', flex: 2),
          AdminColumn('بستانکار', flex: 2),
          AdminColumn('مانده', flex: 2),
        ],
        rows: [
          for (final row in rows)
            AdminRowData(
              mobile: [
                AdminMobileField(
                  'حساب',
                  row.accountName.trim().isEmpty ? '—' : row.accountName,
                ),
                AdminMobileField(
                  'کد',
                  row.accountCode.trim().isEmpty ? '—' : row.accountCode,
                ),
                AdminMobileField('بدهکار', accountingMoney(row.debit)),
                AdminMobileField('بستانکار', accountingMoney(row.credit)),
                AdminMobileField('مانده', accountingMoney(row.balance)),
              ],
              cells: [
                Text(
                  row.accountName.trim().isEmpty ? '—' : row.accountName,
                  style: adminCellStyle(bold: true),
                ),
                AdminLtrText(
                  row.accountCode.trim().isEmpty ? '—' : row.accountCode,
                  style: adminCellStyle(),
                ),
                Text(accountingMoney(row.debit), style: adminCellStyle()),
                Text(accountingMoney(row.credit), style: adminCellStyle()),
                Text(accountingMoney(row.balance), style: adminCellStyle()),
              ],
            ),
        ],
      ),
    );
  }
}
