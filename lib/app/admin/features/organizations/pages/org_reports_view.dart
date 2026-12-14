import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:organizations/organizations.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

class OrgReportsView extends ConsumerStatefulWidget {
  const OrgReportsView({super.key, this.organizationId});

  final int? organizationId;

  @override
  ConsumerState<OrgReportsView> createState() => _OrgReportsViewState();
}

class _OrgReportsViewState extends ConsumerState<OrgReportsView> {
  bool _loading = true;
  String? _error;
  List<OrgAggregateReportData> _rows = const [];
  List<OrganizationData> _orgs = const [];
  int? _orgId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  String _faDate(String raw) => CommerceFormat.date(DateTime.tryParse(raw));

  String _faDateTime(String raw) =>
      CommerceFormat.dateTime(DateTime.tryParse(raw));

  OrgAggregateReportData? get _latest {
    if (_rows.isEmpty) return null;
    var best = _rows.first;
    var bestAt = DateTime.tryParse(best.generatedAt);
    for (final row in _rows.skip(1)) {
      final at = DateTime.tryParse(row.generatedAt);
      if (bestAt == null || (at != null && at.isAfter(bestAt))) {
        best = row;
        bestAt = at;
      }
    }
    return best;
  }

  Future<void> _bootstrap() async {
    if (!ref.read(canViewOrgAggregateProvider)) {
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
      final rows = await repo.listReports(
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
        _error = 'خطا در دریافت گزارش تجمیعی';
      });
    }
  }

  Future<void> _generate() async {
    final orgId = _orgId;
    if (orgId == null) return;
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(organizationsRepositoryProvider).generateReport(
            orgId,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'گزارش تولید شد');
      await _bootstrap();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'خطا در تولید گزارش');
    }
  }

  @override
  Widget build(BuildContext context) {
    final canView = ref.watch(canViewOrgAggregateProvider);
    if (!canView) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهده گزارش تجمیعی را ندارید.')),
      );
    }
    final latest = _latest;
    final members = latest?.membersCount ?? 0;
    final quota = latest?.quotaUnits ?? 0;
    final remaining = latest?.remainingUnits ?? 0;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _bootstrap,
      empty: !_loading && _error == null && _rows.isEmpty,
      emptyTitle: OrganizationsStrings.emptyTitle,
      emptySubtitle: 'هنوز گزارش تجمیعی تولید نشده است',
      kpis: [
        AdminKpiData(
          label: 'گزارش‌ها',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.analytics_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: OrganizationsStrings.members,
          value: CommerceFormat.qty(members),
          icon: Icons.groups_outlined,
          tone: KpiTone.green,
          note: 'آخرین دوره',
        ),
        AdminKpiData(
          label: OrganizationsStrings.quota,
          value: CommerceFormat.qty(quota),
          icon: Icons.inventory_outlined,
          tone: KpiTone.purple,
          note: 'آخرین دوره',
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
          AdminButton(
            label: 'تولید گزارش',
            icon: Icons.play_arrow_rounded,
            onPressed: _orgId == null ? null : _generate,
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
        columns: const [
          AdminColumn('بازه', flex: 3),
          AdminColumn('اعضا', flex: 2),
          AdminColumn('فعال', flex: 2),
          AdminColumn('سهمیه', flex: 2),
          AdminColumn('مصرف', flex: 2),
          AdminColumn('باقی', flex: 2),
          AdminColumn('تولید', flex: 2),
        ],
        rows: [
          for (final r in _rows)
            AdminRowData(
              mobile: [
                AdminMobileField(
                  'بازه',
                  '${_faDate(r.periodStart)} تا ${_faDate(r.periodEnd)}',
                ),
                AdminMobileField('اعضا', CommerceFormat.qty(r.membersCount)),
                AdminMobileField(
                  'باقی سهمیه',
                  CommerceFormat.qty(r.remainingUnits),
                ),
              ],
              cells: [
                Text(
                  '${_faDate(r.periodStart)} — ${_faDate(r.periodEnd)}',
                  style: adminCellStyle(bold: true),
                ),
                Text(CommerceFormat.qty(r.membersCount), style: adminCellStyle()),
                Text(
                  CommerceFormat.qty(r.activeMembersCount),
                  style: adminCellStyle(),
                ),
                Text(CommerceFormat.qty(r.quotaUnits), style: adminCellStyle()),
                Text(
                  CommerceFormat.qty(r.consumedUnits),
                  style: adminCellStyle(),
                ),
                Text(
                  CommerceFormat.qty(r.remainingUnits),
                  style: adminCellStyle(),
                ),
                Text(_faDateTime(r.generatedAt), style: adminCellStyle()),
              ],
            ),
        ],
      ),
    );
  }
}
