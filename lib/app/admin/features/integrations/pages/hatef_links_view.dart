import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:integrations/integrations.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

String _hatefJalali(String? iso) {
  final dt = DateTime.tryParse(iso ?? '');
  if (dt == null) return '—';
  return CommerceFormat.dateTime(dt.toLocal());
}

(Color, Color) _hatefStatusColors(String status) {
  switch (status) {
    case 'active':
      return (AdminTokens.greenPale, AdminTokens.green);
    case 'pending':
      return (AdminTokens.orangePale, AdminTokens.orange);
    case 'revoked':
      return (AdminTokens.redPale, AdminTokens.red);
    default:
      return (AdminTokens.border, AdminTokens.muted);
  }
}

String _scopeLabel(String scope) {
  switch (scope) {
    case 'profile':
      return 'پروفایل';
    case 'appointments':
      return 'نوبت‌ها';
    case 'messages':
      return 'پیام‌ها';
    case 'assessments':
      return 'ارزیابی‌ها';
    default:
      return scope.isEmpty ? '—' : scope;
  }
}

class _HatefStatusPill extends StatelessWidget {
  const _HatefStatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final colors = _hatefStatusColors(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.$1,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        IntegrationsStrings.statusLabel(status),
        style: AdminText.ts(AdminText.caption, FontWeight.w600, colors.$2),
      ),
    );
  }
}

class HatefLinksView extends ConsumerStatefulWidget {
  const HatefLinksView({super.key});

  @override
  ConsumerState<HatefLinksView> createState() => _HatefLinksViewState();
}

class _HatefLinksViewState extends ConsumerState<HatefLinksView> {
  static const _all = 'همه';

  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  List<PartnerLinkData> _rows = const [];
  final _searchCtrl = TextEditingController();
  String _statusFilter = _all;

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

  (int, int)? _scopeOrNull() {
    if (!mounted) return null;
    final c = p.Provider.of<CenterProvider>(context, listen: false);
    return (c.centerId, c.regionId);
  }

  Future<void> _load({bool soft = false}) async {
    if (!ref.read(canManageIntegrationsProvider)) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        _error = null;
        _rows = const [];
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      if (!soft || _rows.isEmpty) {
        _loading = true;
      } else {
        _refreshing = true;
      }
      _error = null;
    });
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      final rows =
          await ref.read(integrationsRepositoryProvider).listCenterLinks(
                centerId: scope.$1,
                regionId: scope.$2,
              );
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
        _refreshing = false;
      });
    } catch (e) {
      if (!mounted) return;
      final msg = e is DioException
          ? e.friendlyMessage.trim()
          : e.toString().trim();
      setState(() {
        _loading = false;
        _refreshing = false;
        _error = msg.isNotEmpty ? msg : 'خطا در دریافت وضعیت پیوند';
      });
    }
  }

  List<PartnerLinkData> get _filtered {
    final q = _searchCtrl.text.trim();
    return _rows.where((r) {
      if (_statusFilter != _all && r.status != _statusFilter) return false;
      if (q.isEmpty) return true;
      final scopes = r.scopes.map(_scopeLabel).join(' ');
      final hay = [
        r.customerRef ?? 'حساب متصل',
        IntegrationsStrings.statusLabel(r.status),
        scopes,
      ].join(' ');
      return hay.contains(q);
    }).toList();
  }

  String _accountLabel(PartnerLinkData row, int index) {
    final ref = row.customerRef?.trim();
    if (ref != null && ref.isNotEmpty && !RegExp(r'^c-\d+$').hasMatch(ref)) {
      return ref;
    }
    return 'حساب متصل ${CommerceFormat.qty(index + 1)}';
  }

  String _scopesText(PartnerLinkData row) {
    if (row.scopes.isEmpty) return 'بدون دامنه';
    return row.scopes.map(_scopeLabel).join('، ');
  }

  Future<void> _openManage(PartnerLinkData row, int index) async {
    await showAdminDialog<void>(
      context,
      title: 'مدیریت پیوند جانا',
      subtitle: _accountLabel(row, index),
      icon: Icons.link_outlined,
      width: 520,
      height: 360,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'وضعیت: ${IntegrationsStrings.statusLabel(row.status)}',
            style: adminCellStyle(bold: true),
          ),
          const SizedBox(height: 8),
          Text('دامنه‌ها: ${_scopesText(row)}', style: adminCellStyle()),
          const SizedBox(height: 8),
          Text(
            'تاریخ ایجاد: ${_hatefJalali(row.createdAt)}',
            style: adminCellStyle(),
          ),
          if (row.revokedAt != null) ...[
            const SizedBox(height: 8),
            Text(
              'تاریخ لغو: ${_hatefJalali(row.revokedAt)}',
              style: adminCellStyle(),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            'همگام‌سازی از این پنل بدون رضایت جدید انجام نمی‌شود و اتصال جانا را قطع نمی‌کند.',
            style: adminCellStyle(),
          ),
        ],
      ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        if (row.isActive) ...[
          const SizedBox(width: 10),
          AdminPrimaryButton(
            busy: ValueNotifier(false),
            label: 'همگام‌سازی امن',
            icon: Icons.sync_outlined,
            onPressed: () async {
              Navigator.of(context, rootNavigator: true).pop();
              await _sync(row);
            },
          ),
        ],
      ],
    );
  }

  Future<void> _sync(PartnerLinkData row) async {
    try {
      final scope = _scopeOrNull();
      if (scope == null) return;
      final key =
          'hatef-sync-${row.id}-${DateTime.now().millisecondsSinceEpoch}';
      await ref.read(integrationsRepositoryProvider).syncHatef(
            centerId: scope.$1,
            regionId: scope.$2,
            idempotencyKey: key,
            linkId: row.id,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'همگام‌سازی ثبت شد');
      await _load(soft: true);
    } catch (e) {
      if (!mounted) return;
      final msg = e is DioException
          ? e.friendlyMessage.trim()
          : e.toString().trim();
      ToastService().showError(
        context,
        msg.isNotEmpty ? msg : 'همگام‌سازی ناموفق بود',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManage = ref.watch(canManageIntegrationsProvider);
    if (!canManage) {
      return const Scaffold(
        body: Center(child: Text('مجوز مدیریت اتصال شرکا را ندارید.')),
      );
    }

    final active = _rows.where((r) => r.isActive).length;
    final pending = _rows.where((r) => r.status == 'pending').length;
    final revoked = _rows.where((r) => r.isRevoked).length;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: false,
      kpis: [
        AdminKpiData(
          label: 'کل پیوندها',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.link_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: IntegrationsStrings.statusActive,
          value: CommerceFormat.qty(active),
          icon: Icons.verified_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: IntegrationsStrings.statusPending,
          value: CommerceFormat.qty(pending),
          icon: Icons.hourglass_empty_rounded,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: IntegrationsStrings.statusRevoked,
          value: CommerceFormat.qty(revoked),
          icon: Icons.link_off_outlined,
          tone: KpiTone.pink,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          SizedBox(
            width: 160,
            child: AdminDropdown<String>(
              value: _statusFilter,
              items: const [
                (_all, 'همه وضعیت‌ها'),
                ('active', IntegrationsStrings.statusActive),
                ('pending', IntegrationsStrings.statusPending),
                ('revoked', IntegrationsStrings.statusRevoked),
              ],
              onChanged: (v) => setState(() => _statusFilter = v ?? _all),
            ),
          ),
          Expanded(
            child: AdminSearchField(
              controller: _searchCtrl,
              hint: 'جستجوی حساب یا دامنه…',
              onChanged: (_) => setState(() {}),
            ),
          ),
          if (_refreshing)
            const Padding(
              padding: EdgeInsetsDirectional.only(end: 4),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              _statusFilter = _all;
              if (_searchCtrl.text.isNotEmpty) _searchCtrl.clear();
              _load(soft: true);
            },
          ),
        ],
      ),
      child: _table(),
    );
  }

  Widget _table() {
    final rows = _filtered;
    if (rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          _rows.isEmpty
              ? IntegrationsStrings.emptySubtitle
              : 'نتیجه‌ای با این فیلتر یافت نشد.',
          style: adminCellStyle(),
        ),
      );
    }
    return AdminTableBox(
      columns: const [
        AdminColumn('حساب', flex: 2),
        AdminColumn('وضعیت اتصال', flex: 2),
        AdminColumn('دامنه‌ها', flex: 3),
        AdminColumn('تاریخ', flex: 2),
        AdminColumn('عملیات', flex: 1, alignment: AlignmentDirectional.center),
      ],
      rows: [
        for (var i = 0; i < rows.length; i++)
          AdminRowData(
            mobile: [
              AdminMobileField('حساب', _accountLabel(rows[i], i)),
              AdminMobileField(
                'وضعیت',
                _HatefStatusPill(status: rows[i].status),
              ),
              AdminMobileField('دامنه‌ها', _scopesText(rows[i])),
              AdminMobileField(
                'تاریخ',
                _hatefJalali(rows[i].createdAt),
              ),
            ],
            cells: [
              Text(_accountLabel(rows[i], i), style: adminCellStyle(bold: true)),
              _HatefStatusPill(status: rows[i].status),
              Text(_scopesText(rows[i]), style: adminCellStyle()),
              Text(_hatefJalali(rows[i].createdAt), style: adminCellStyle()),
              AdminRowActionIcon(
                icon: Icons.manage_accounts_outlined,
                tooltip: 'مدیریت',
                onTap: () => _openManage(rows[i], i),
              ),
            ],
          ),
      ],
    );
  }
}
