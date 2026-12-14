import 'package:accounting/accounting.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/accounting/pages/accounting_format.dart';

class LedgerView extends ConsumerStatefulWidget {
  const LedgerView({super.key});

  @override
  ConsumerState<LedgerView> createState() => _LedgerViewState();
}

class _LedgerViewState extends ConsumerState<LedgerView> {
  bool _loading = true;
  String? _error;
  List<JournalEntryData> _entries = const [];
  List<AccountData> _accounts = const [];
  final _searchCtrl = TextEditingController();
  String _source = 'همه';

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
        _entries = const [];
        _accounts = const [];
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final repo = ref.read(accountingRepositoryProvider);
      final accounts = await repo.listAccounts(
        centerId: center.centerId,
        regionId: center.regionId,
      );
      final entries = await repo.listEntries(
        centerId: center.centerId,
        regionId: center.regionId,
      );
      if (!mounted) return;
      setState(() {
        _accounts = accounts;
        _entries = entries;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت دفتر کل';
      });
    }
  }

  String _accountName(String code) {
    for (final account in _accounts) {
      if (account.code == code && account.name.trim().isNotEmpty) {
        return account.name.trim();
      }
    }
    return accountingAccountCodeFa(code);
  }

  String _title(JournalEntryData entry) {
    final memo = accountingSafeText(entry.memo);
    if (memo != null) return memo;
    return 'سند ${accountingSourceFa(entry.sourceType)}';
  }

  String _linesSummary(JournalEntryData entry) {
    if (entry.lines.isEmpty) return 'بدون خط';
    final take = entry.lines.length > 2 ? 2 : entry.lines.length;
    final parts = <String>[];
    for (var i = 0; i < take; i++) {
      final line = entry.lines[i];
      final debit = accountingAmount(line.debit);
      final side = debit > 0
          ? 'بدهکار ${accountingMoney(line.debit)}'
          : 'بستانکار ${accountingMoney(line.credit)}';
      final note = accountingSafeText(line.description);
      final name = _accountName(line.accountCode);
      parts.add(note == null ? '$name · $side' : '$name · $note · $side');
    }
    final extra = entry.lines.length - take;
    if (extra > 0) {
      parts.add('${CommerceFormat.qty(extra)} خط دیگر');
    }
    return parts.join(' · ');
  }

  List<String> get _sourceOptions {
    final set = <String>{};
    for (final entry in _entries) {
      if (entry.sourceType.trim().isNotEmpty) set.add(entry.sourceType);
    }
    final list = set.toList()
      ..sort(
        (a, b) => accountingSourceFa(a).compareTo(accountingSourceFa(b)),
      );
    return list;
  }

  String get _effectiveSource {
    if (_source == 'همه') return 'همه';
    if (_entries.any((e) => e.sourceType == _source)) return _source;
    return 'همه';
  }

  List<JournalEntryData> get _filtered {
    final q = _searchCtrl.text.trim();
    final source = _effectiveSource;
    return _entries.where((entry) {
      if (source != 'همه' && entry.sourceType != source) return false;
      if (q.isEmpty) return true;
      final hay = [
        _title(entry),
        accountingSourceFa(entry.sourceType),
        _linesSummary(entry),
        accountingDateTime(entry.issuedAt),
      ].join(' ');
      return hay.contains(q);
    }).toList();
  }

  Future<void> _details(JournalEntryData entry) async {
    await showAdminDialog<void>(
      context,
      title: _title(entry),
      subtitle:
          '${accountingSourceFa(entry.sourceType)} · ${accountingDateTime(entry.issuedAt)}',
      icon: Icons.receipt_long_outlined,
      width: 620,
      height: 600,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AccountingDetailRows(
              rows: [
                ('شرح', _title(entry)),
                ('نوع منبع', accountingSourceFa(entry.sourceType)),
                ('تاریخ', accountingDateTime(entry.issuedAt)),
              ],
            ),
            const SizedBox(height: 4),
            Text('خطوط سند', style: AdminText.header),
            const SizedBox(height: 8),
            if (entry.lines.isEmpty)
              Text('بدون خط', style: adminCellStyle())
            else
              for (final line in entry.lines) _lineCard(line),
          ],
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
  }

  Widget _lineCard(JournalLineData line) {
    final note = accountingSafeText(line.description);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(_accountName(line.accountCode), style: adminCellStyle(bold: true)),
          const SizedBox(height: 4),
          Text(
            'بدهکار ${accountingMoney(line.debit)} · بستانکار ${accountingMoney(line.credit)}',
            style: adminCellStyle(),
          ),
          if (note != null) ...[
            const SizedBox(height: 4),
            Text(note, style: adminSoftCellStyle()),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(canViewAccountingProvider)) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهده حسابداری را ندارید.')),
      );
    }

    final rows = _filtered;
    final lineCount = _entries.fold<int>(0, (sum, e) => sum + e.lines.length);
    final sourceCount = _entries
        .map((e) => accountingSourceFa(e.sourceType))
        .toSet()
        .length;
    final sourceValue = _effectiveSource;
    final noData = _entries.isEmpty;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && rows.isEmpty,
      emptyTitle: noData ? AccountingStrings.emptyTitle : 'موردی یافت نشد',
      emptySubtitle: noData
          ? AccountingStrings.emptySubtitle
          : 'عبارت جستجو یا نوع منبع را تغییر دهید',
      kpis: [
        AdminKpiData(
          label: AccountingStrings.accounts,
          value: CommerceFormat.qty(_accounts.length),
          icon: Icons.account_balance_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: AccountingStrings.entries,
          value: CommerceFormat.qty(_entries.length),
          icon: Icons.receipt_long_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'خطوط سند',
          value: CommerceFormat.qty(lineCount),
          icon: Icons.format_list_bulleted,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'انواع منبع',
          value: CommerceFormat.qty(sourceCount),
          icon: Icons.account_tree_outlined,
          tone: KpiTone.purple,
        ),
      ],
      filter: AdminFilterBar(
        narrow: true,
        children: [
          AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی شرح، منبع یا حساب…',
            onChanged: (_) => setState(() {}),
            width: 280,
          ),
          SizedBox(
            width: 180,
            child: AdminDropdown<String>(
              value: sourceValue,
              items: [
                ('همه', 'همه انواع منبع'),
                for (final raw in _sourceOptions)
                  (raw, accountingSourceFa(raw)),
              ],
              onChanged: (v) => setState(() => _source = v ?? 'همه'),
            ),
          ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              _searchCtrl.clear();
              setState(() => _source = 'همه');
            },
          ),
        ],
      ),
      child: AdminTableBox(
        columns: const [
          AdminColumn('شرح', flex: 3),
          AdminColumn('نوع منبع', flex: 2),
          AdminColumn('تاریخ', flex: 2),
          AdminColumn('خلاصه خطوط', flex: 4),
          AdminColumn(
            'عملیات',
            flex: 1,
            alignment: AlignmentDirectional.center,
          ),
        ],
        rows: [
          for (final entry in rows)
            AdminRowData(
              onTap: () => _details(entry),
              mobile: [
                AdminMobileField('شرح', _title(entry)),
                AdminMobileField(
                  'نوع منبع',
                  accountingSourceFa(entry.sourceType),
                ),
                AdminMobileField('تاریخ', accountingDateTime(entry.issuedAt)),
                AdminMobileField('خلاصه خطوط', _linesSummary(entry)),
              ],
              cells: [
                Text(_title(entry), style: adminCellStyle(bold: true)),
                Text(
                  accountingSourceFa(entry.sourceType),
                  style: adminCellStyle(),
                ),
                Text(
                  accountingDateTime(entry.issuedAt),
                  style: adminCellStyle(),
                ),
                Text(_linesSummary(entry), style: adminCellStyle()),
                AdminRowActionIcon(
                  icon: Icons.visibility_outlined,
                  tooltip: 'جزئیات',
                  onTap: () => _details(entry),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
