import 'package:accounting/accounting.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/accounting/pages/accounting_format.dart';

class InvoicesView extends ConsumerStatefulWidget {
  const InvoicesView({super.key});

  @override
  ConsumerState<InvoicesView> createState() => _InvoicesViewState();
}

class _InvoicesViewState extends ConsumerState<InvoicesView> {
  bool _loading = true;
  String? _error;
  List<InvoiceData> _rows = const [];
  final _searchCtrl = TextEditingController();
  String _status = 'همه';
  String _party = 'همه';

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
      final rows = await ref.read(accountingRepositoryProvider).listInvoices(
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
        _error = 'خطا در دریافت فاکتورها';
      });
    }
  }

  String _number(InvoiceData row) {
    final number = row.number.trim();
    return number.isEmpty ? '—' : number;
  }

  List<InvoiceData> get _filtered {
    final q = _searchCtrl.text.trim();
    return _rows.where((row) {
      if (_status != 'همه' && row.status != _status) return false;
      if (_party != 'همه' && accountingPartyFa(row.partyType) != _party) {
        return false;
      }
      if (q.isEmpty) return true;
      final hay = [
        _number(row),
        accountingPartyFa(row.partyType),
        accountingStatusFa(row.status),
        accountingMoney(row.amount),
      ].join(' ');
      return hay.contains(q);
    }).toList();
  }

  Future<void> _details(InvoiceData row) async {
    await showAdminDialog<void>(
      context,
      title: _number(row) == '—' ? 'جزئیات فاکتور' : 'فاکتور ${_number(row)}',
      subtitle: accountingPartyFa(row.partyType),
      icon: Icons.description_outlined,
      width: 500,
      height: 380,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AccountingDetailRows(
              rows: [
                ('شماره', _number(row)),
                ('طرف حساب', accountingPartyFa(row.partyType)),
                ('مبلغ', accountingMoney(row.amount)),
              ],
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: accountingStatusBadge(row.status),
            ),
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

  Future<void> _issue(InvoiceData row) async {
    final who = accountingPartyFa(row.partyType);
    final named = _number(row) == '—'
        ? 'این فاکتور برای $who'
        : 'فاکتور «${_number(row)}» برای $who';
    final result = await showAdminConfirm(
      context,
      title: 'صدور فاکتور',
      message: '$named به مبلغ ${accountingMoney(row.amount)} صادر شود؟',
      confirmLabel: AccountingStrings.issue,
      icon: Icons.send_outlined,
    );
    if (!result.confirmed || !mounted) return;
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(accountingRepositoryProvider).issueInvoice(
            row.id,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'فاکتور صادر شد');
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'صدور فاکتور ناموفق بود');
    }
  }

  Future<void> _void(InvoiceData row) async {
    final named = _number(row) == '—' ? 'این فاکتور' : 'فاکتور «${_number(row)}»';
    final result = await showAdminConfirm(
      context,
      title: 'ابطال فاکتور',
      message: '$named باطل شود؟ این کار قابل بازگشت از همین فهرست نیست.',
      confirmLabel: AccountingStrings.voidInvoice,
      danger: true,
      icon: Icons.block,
    );
    if (!result.confirmed || !mounted) return;
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(accountingRepositoryProvider).voidInvoice(
            row.id,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'فاکتور باطل شد');
      await _load();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'ابطال فاکتور ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(canViewAccountingProvider)) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهده حسابداری را ندارید.')),
      );
    }

    final canManage = ref.watch(canManageAccountingProvider);
    final rows = _filtered;
    final drafts = _rows.where((e) => e.isDraft).length;
    final issued = _rows.where((e) => e.isIssued).length;
    final voided = _rows.where((e) => e.isVoid).length;
    final noData = _rows.isEmpty;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && rows.isEmpty,
      emptyTitle: noData ? AccountingStrings.emptyTitle : 'موردی یافت نشد',
      emptySubtitle: noData
          ? AccountingStrings.emptySubtitle
          : 'عبارت جستجو یا فیلتر را تغییر دهید',
      kpis: [
        AdminKpiData(
          label: 'کل فاکتورها',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.description_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'پیش‌نویس',
          value: CommerceFormat.qty(drafts),
          icon: Icons.edit_note_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'صادر شده',
          value: CommerceFormat.qty(issued),
          icon: Icons.verified_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'باطل',
          value: CommerceFormat.qty(voided),
          icon: Icons.block,
          tone: KpiTone.red,
        ),
      ],
      filter: AdminFilterBar(
        narrow: true,
        children: [
          AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی شماره یا طرف حساب…',
            onChanged: (_) => setState(() {}),
            width: 240,
          ),
          SizedBox(
            width: 160,
            child: AdminDropdown<String>(
              value: _party,
              items: const [
                ('همه', 'همه طرف‌ها'),
                ('متخصص', 'متخصص'),
                ('سازمان', 'سازمان'),
                ('مراجع', 'مراجع'),
                ('مرکز', 'مرکز'),
              ],
              onChanged: (v) => setState(() => _party = v ?? 'همه'),
            ),
          ),
          SizedBox(
            width: 160,
            child: AdminDropdown<String>(
              value: _status,
              items: const [
                ('همه', 'همه وضعیت‌ها'),
                ('draft', 'پیش‌نویس'),
                ('issued', 'صادر شده'),
                ('void', 'باطل'),
              ],
              onChanged: (v) => setState(() => _status = v ?? 'همه'),
            ),
          ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              _searchCtrl.clear();
              setState(() {
                _status = 'همه';
                _party = 'همه';
              });
            },
          ),
        ],
      ),
      child: AdminTableBox(
        columns: const [
          AdminColumn('شماره', flex: 2),
          AdminColumn('طرف حساب', flex: 2),
          AdminColumn('مبلغ', flex: 2),
          AdminColumn('وضعیت', flex: 2),
          AdminColumn(
            'عملیات',
            flex: 2,
            alignment: AlignmentDirectional.center,
          ),
        ],
        rows: [
          for (final row in rows)
            AdminRowData(
              onTap: () => _details(row),
              mobile: [
                AdminMobileField('شماره', _number(row)),
                AdminMobileField('طرف حساب', accountingPartyFa(row.partyType)),
                AdminMobileField('مبلغ', accountingMoney(row.amount)),
                AdminMobileField('وضعیت', accountingStatusBadge(row.status)),
              ],
              cells: [
                Text(_number(row), style: adminCellStyle(bold: true)),
                Text(
                  accountingPartyFa(row.partyType),
                  style: adminCellStyle(),
                ),
                Text(accountingMoney(row.amount), style: adminCellStyle()),
                accountingStatusBadge(row.status),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: Icons.visibility_outlined,
                      tooltip: 'جزئیات',
                      onTap: () => _details(row),
                    ),
                    if (canManage && row.isDraft)
                      AdminRowActionIcon(
                        icon: Icons.send_outlined,
                        tooltip: AccountingStrings.issue,
                        onTap: () => _issue(row),
                      ),
                    if (canManage && row.isIssued)
                      AdminRowActionIcon(
                        icon: Icons.block,
                        tooltip: AccountingStrings.voidInvoice,
                        isDelete: true,
                        onTap: () => _void(row),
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
