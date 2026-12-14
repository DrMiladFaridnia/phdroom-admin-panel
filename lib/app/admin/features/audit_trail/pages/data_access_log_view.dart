import 'package:audit_trail/audit_trail.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

class DataAccessLogView extends ConsumerStatefulWidget {
  const DataAccessLogView({super.key});

  @override
  ConsumerState<DataAccessLogView> createState() => _DataAccessLogViewState();
}

class _DataAccessLogViewState extends ConsumerState<DataAccessLogView> {
  bool _loading = true;
  String? _error;
  List<DataAccessLogEntry> _items = const [];
  int _page = 1;
  int _pages = 1;
  int _total = 0;

  final _searchCtrl = TextEditingController();
  String _actor = _all;
  String _access = _all;
  String _dataClass = _all;
  static const _all = 'همه';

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

  Future<void> _load({int page = 1}) async {
    if (!ref.read(canViewDataAccessProvider)) {
      setState(() {
        _loading = false;
        _items = const [];
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _page = page;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final res = await ref.read(auditTrailRepositoryProvider).listDataAccess(
            centerId: center.centerId,
            regionId: center.regionId,
            page: page,
            actorType: _actor == _all ? null : _actor,
            dataClass: _dataClass == _all ? null : _dataClass,
          );
      if (!mounted) return;
      setState(() {
        _items = res.results;
        _total = res.count;
        _pages = res.totalPages < 1 ? 1 : res.totalPages;
        _page = res.currentPage < 1 ? 1 : res.currentPage;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AuditTrailStrings.loadError;
      });
    }
  }

  List<DataAccessLogEntry> get _filtered {
    final q = _searchCtrl.text.trim();
    return _items.where((e) {
      if (_access != _all && e.accessType != _access) return false;
      if (q.isEmpty) return true;
      final hay =
          '${e.module} ${e.entityType} ${AuditTrailStrings.entityTypeFa(e.entityType)} ${e.reasonCode}';
      return hay.contains(q);
    }).toList();
  }

  String _faDate(String raw) {
    final dt = DateTime.tryParse(raw);
    return CommerceFormat.dateTime(dt);
  }

  Future<void> _showDetails(DataAccessLogEntry e) async {
    await showAdminDialog<void>(
      context,
      title: 'جزئیات دسترسی',
      icon: Icons.shield_outlined,
      width: 520,
      height: 420,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _detail('زمان', _faDate(e.createdAt)),
          _detail('عامل', AuditTrailStrings.actorFa(e.actorType)),
          _detail('نوع دسترسی', AuditTrailStrings.accessFa(e.accessType)),
          _detail('طبقه داده', AuditTrailStrings.dataClassFa(e.dataClass)),
          _detail('ماژول', e.module.isEmpty ? '—' : e.module),
          _detail(
            'نوع موجودیت',
            AuditTrailStrings.entityTypeFa(e.entityType),
          ),
          if (e.reasonCode.isNotEmpty) _detail('کد علت', e.reasonCode),
        ],
      ),
      actions: [
        AdminButton(
          label: 'بستن',
          kind: AdminButtonKind.ghost,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
  }

  Widget _detail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: adminCellStyle(color: AdminTokens.muted)),
          ),
          Expanded(child: Text(value, style: adminCellStyle(bold: true))),
        ],
      ),
    );
  }

  CommerceStatusBadge _accessBadge(String access) {
    final key = switch (access) {
      'view' => 'ACTIVE',
      'export' => 'ISSUED',
      'download' => 'PROCESSING',
      'print' => 'SCHEDULED',
      _ => 'PENDING',
    };
    return CommerceStatusBadge(
      status: key,
      label: AuditTrailStrings.accessFa(access),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(canViewDataAccessProvider)) {
      return const Scaffold(
        body: Center(child: Text(AuditTrailStrings.noPermission)),
      );
    }

    final rows = _filtered;
    final views = _items.where((e) => e.accessType == 'view').length;
    final exports = _items
        .where((e) => e.accessType == 'export' || e.accessType == 'download')
        .length;
    final sensitive =
        _items.where((e) => e.dataClass == 'sensitive' || e.dataClass == 'pii').length;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: () => _load(page: _page),
      empty: !_loading && _error == null && rows.isEmpty,
      emptyTitle: AuditTrailStrings.emptyDataAccess,
      emptySubtitle: AuditTrailStrings.emptySubtitle,
      kpis: [
        AdminKpiData(
          label: 'کل رکوردها',
          value: CommerceFormat.qty(_total),
          icon: Icons.fact_check_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'مشاهده',
          value: CommerceFormat.qty(views),
          icon: Icons.visibility_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'خروجی/دانلود',
          value: CommerceFormat.qty(exports),
          icon: Icons.file_download_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'داده حساس',
          value: CommerceFormat.qty(sensitive),
          icon: Icons.lock_outline,
          tone: KpiTone.purple,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          SizedBox(
            width: 150,
            child: AdminDropdown<String>(
              value: _actor,
              items: const [
                (_all, 'همه عامل‌ها'),
                ('staff', 'کارکنان'),
                ('customer', 'مراجع'),
                ('system', 'سامانه'),
              ],
              onChanged: (v) {
                setState(() => _actor = v ?? _all);
                _load();
              },
            ),
          ),
          SizedBox(
            width: 150,
            child: AdminDropdown<String>(
              value: _access,
              items: const [
                (_all, 'همه دسترسی‌ها'),
                ('view', 'مشاهده'),
                ('export', 'خروجی'),
                ('download', 'دانلود'),
                ('print', 'چاپ'),
              ],
              onChanged: (v) => setState(() => _access = v ?? _all),
            ),
          ),
          SizedBox(
            width: 150,
            child: AdminDropdown<String>(
              value: _dataClass,
              items: const [
                (_all, 'همه طبقات'),
                ('admin', 'اداری'),
                ('clinical', 'بالینی'),
                ('sensitive', 'حساس'),
                ('pii', 'هویتی'),
                ('billing', 'مالی'),
              ],
              onChanged: (v) {
                setState(() => _dataClass = v ?? _all);
                _load();
              },
            ),
          ),
          AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی ماژول یا موجودیت…',
            onChanged: (_) => setState(() {}),
            width: 260,
          ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              _searchCtrl.clear();
              setState(() {
                _actor = _all;
                _access = _all;
                _dataClass = _all;
              });
              _load();
            },
          ),
        ],
      ),
      child: AdminTableBox(
        page: _page,
        pages: _pages,
        onPage: (p) => _load(page: p),
        columns: const [
          AdminColumn('زمان', flex: 3),
          AdminColumn('عامل', flex: 2),
          AdminColumn('دسترسی', flex: 2),
          AdminColumn('طبقه داده', flex: 2),
          AdminColumn('موجودیت', flex: 2),
          AdminColumn('ماژول', flex: 2),
          AdminColumn(
            'عملیات',
            flex: 1,
            alignment: AlignmentDirectional.center,
          ),
        ],
        rows: [
          for (final e in rows)
            AdminRowData(
              mobile: [
                AdminMobileField('زمان', _faDate(e.createdAt)),
                AdminMobileField(
                  'عامل',
                  AuditTrailStrings.actorFa(e.actorType),
                ),
                AdminMobileField(
                  'دسترسی',
                  _accessBadge(e.accessType),
                ),
                AdminMobileField(
                  'طبقه',
                  AuditTrailStrings.dataClassFa(e.dataClass),
                ),
                AdminMobileField(
                  'موجودیت',
                  AuditTrailStrings.entityTypeFa(e.entityType),
                ),
              ],
              cells: [
                Text(_faDate(e.createdAt), style: adminCellStyle()),
                Text(
                  AuditTrailStrings.actorFa(e.actorType),
                  style: adminCellStyle(bold: true),
                ),
                _accessBadge(e.accessType),
                Text(
                  AuditTrailStrings.dataClassFa(e.dataClass),
                  style: adminCellStyle(),
                ),
                Text(
                  AuditTrailStrings.entityTypeFa(e.entityType),
                  style: adminCellStyle(),
                ),
                Text(
                  e.module.isEmpty ? '—' : e.module,
                  style: adminCellStyle(),
                ),
                AdminRowActionIcon(
                  icon: Icons.visibility_outlined,
                  tooltip: 'جزئیات',
                  onTap: () => _showDetails(e),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
