import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:organizations/organizations.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

class OrgContractsView extends ConsumerStatefulWidget {
  const OrgContractsView({super.key, this.organizationId});

  final int? organizationId;

  @override
  ConsumerState<OrgContractsView> createState() => _OrgContractsViewState();
}

class _OrgContractsViewState extends ConsumerState<OrgContractsView> {
  bool _loading = true;
  String? _error;
  List<OrgContractData> _rows = const [];
  List<OrganizationData> _orgs = const [];
  int? _orgId;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _faDate(String raw) =>
      CommerceFormat.date(DateTime.tryParse(raw));

  Future<void> _bootstrap() async {
    if (!ref.read(canViewOrgAggregateProvider) &&
        !ref.read(canManageOrganizationsProvider)) {
      setState(() {
        _loading = false;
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
      final repo = ref.read(organizationsRepositoryProvider);
      final orgs = await repo.listOrganizations(
        centerId: center.centerId,
        regionId: center.regionId,
      );
      var orgId = widget.organizationId ?? _orgId;
      orgId ??= orgs.isEmpty ? null : orgs.first.id;
      if (orgId == null) {
        if (!mounted) return;
        setState(() {
          _orgs = orgs;
          _orgId = null;
          _rows = const [];
          _loading = false;
        });
        return;
      }
      final rows = await repo.listContracts(
        orgId,
        centerId: center.centerId,
        regionId: center.regionId,
      );
      if (!mounted) return;
      setState(() {
        _orgs = orgs;
        _orgId = orgId;
        _rows = rows;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت قراردادها';
      });
    }
  }

  List<OrgContractData> get _filtered {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return _rows;
    return _rows.where((c) => c.title.contains(q)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final canView = ref.watch(canViewOrgAggregateProvider) ||
        ref.watch(canManageOrganizationsProvider);
    if (!canView) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهده قرارداد سازمان را ندارید.')),
      );
    }
    final rows = _filtered;
    final quota = _rows.fold<int>(0, (s, e) => s + e.quotaUnits);
    final consumed = _rows.fold<int>(0, (s, e) => s + e.consumedUnits);
    final remaining = _rows.fold<int>(0, (s, e) => s + e.remainingUnits);

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _bootstrap,
      empty: !_loading && _error == null && rows.isEmpty,
      emptyTitle: OrganizationsStrings.emptyTitle,
      emptySubtitle: 'قراردادی برای سازمان انتخاب‌شده ثبت نشده است',
      kpis: [
        AdminKpiData(
          label: 'قراردادها',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.description_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: OrganizationsStrings.quota,
          value: CommerceFormat.qty(quota),
          icon: Icons.inventory_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: OrganizationsStrings.consumed,
          value: CommerceFormat.qty(consumed),
          icon: Icons.local_fire_department_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: OrganizationsStrings.remaining,
          value: CommerceFormat.qty(remaining),
          icon: Icons.inventory_2_outlined,
          tone: KpiTone.orange,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          if (_orgs.isNotEmpty)
            SizedBox(
              width: 220,
              child: AdminDropdown<int>(
                value: _orgId ?? _orgs.first.id,
                items: [
                  for (final o in _orgs) (o.id, o.name),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  setState(() => _orgId = v);
                  _bootstrap();
                },
              ),
            ),
          AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی عنوان قرارداد…',
            onChanged: (_) => setState(() {}),
            width: 240,
          ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _bootstrap,
          ),
        ],
      ),
      child: AdminTableBox(
        minRowWidth: 1080,
        columns: const [
          AdminColumn('عنوان', flex: 3),
          AdminColumn('سهمیه', flex: 2),
          AdminColumn('مصرف', flex: 2),
          AdminColumn('باقیمانده', flex: 2),
          AdminColumn('شروع', flex: 2),
          AdminColumn('پایان', flex: 2),
          AdminColumn('وضعیت', flex: 2),
        ],
        rows: [
          for (final c in rows)
            AdminRowData(
              mobile: [
                AdminMobileField(
                  'عنوان',
                  c.title.isEmpty ? 'قرارداد' : c.title,
                ),
                AdminMobileField('سهمیه', CommerceFormat.qty(c.quotaUnits)),
                AdminMobileField('مصرف', CommerceFormat.qty(c.consumedUnits)),
                AdminMobileField(
                  'باقیمانده',
                  CommerceFormat.qty(c.remainingUnits),
                ),
                AdminMobileField(
                  'بازه',
                  '${_faDate(c.startsAt)} تا ${_faDate(c.endsAt)}',
                ),
                AdminMobileField('وضعیت', c.isActive ? 'فعال' : 'غیرفعال'),
              ],
              cells: [
                Text(
                  c.title.isEmpty ? 'قرارداد' : c.title,
                  style: adminCellStyle(bold: true),
                ),
                Text(CommerceFormat.qty(c.quotaUnits), style: adminCellStyle()),
                Text(
                  CommerceFormat.qty(c.consumedUnits),
                  style: adminCellStyle(),
                ),
                Text(
                  CommerceFormat.qty(c.remainingUnits),
                  style: adminCellStyle(),
                ),
                Text(_faDate(c.startsAt), style: adminCellStyle()),
                Text(_faDate(c.endsAt), style: adminCellStyle()),
                CommerceStatusBadge(
                  status: c.isActive ? 'ACTIVE' : 'INACTIVE',
                  label: c.isActive ? 'فعال' : 'غیرفعال',
                ),
              ],
            ),
        ],
      ),
    );
  }
}
