// Admin · supervised cases — KPI + table (no raw reason_code / bare IDs).

import 'package:clinical_cases/clinical_cases.dart';
import 'package:clinical_supervision/clinical_supervision.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/form_builder/pages/form_builder_field_widgets.dart';

class SupervisedCasesView extends ConsumerStatefulWidget {
  const SupervisedCasesView({super.key});

  @override
  ConsumerState<SupervisedCasesView> createState() =>
      _SupervisedCasesViewState();
}

class _SupervisedCasesViewState extends ConsumerState<SupervisedCasesView> {
  bool _loading = true;
  String? _error;
  List<int> _caseIds = const [];
  List<ClinicalCaseData> _cases = const [];
  List<ClientSummary> _clients = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  (int, int) _scope() {
    final c = p.Provider.of<CenterProvider>(context, listen: false);
    return (c.centerId, c.regionId);
  }

  String _clientName(int clientId) {
    for (final c in _clients) {
      if (c.clientId == clientId) return c.fullName;
    }
    return 'مراجع';
  }

  String _statusFa(String s) {
    switch (s) {
      case 'open':
        return 'باز';
      case 'closed':
        return 'بسته';
      case 'on_hold':
        return 'معلق';
      default:
        return s;
    }
  }

  ClinicalCaseData? _caseOf(int id) {
    for (final c in _cases) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<void> _load() async {
    if (!ref.read(canViewSupervisionProvider)) {
      setState(() {
        _loading = false;
        _caseIds = const [];
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final (centerId, regionId) = _scope();
      final ids =
          await ref.read(clinicalSupervisionRepositoryProvider).supervisedCaseIds(
                centerId: centerId,
                regionId: regionId,
                reasonCode: 'supervision',
              );
      var cases = <ClinicalCaseData>[];
      try {
        if (ref.read(canViewClinicalCasesProvider)) {
          cases = await ref.read(clinicalCasesRepositoryProvider).listCases(
                centerId: centerId,
                regionId: regionId,
              );
        }
      } catch (_) {
        cases = const [];
      }
      var clients = <ClientSummary>[];
      try {
        if (ref.read(canViewClientsProvider)) {
          clients = await ref.read(profilesRepositoryProvider).listClients(
                centerId: centerId,
                regionId: regionId,
              );
        }
      } catch (_) {
        clients = const [];
      }
      if (!mounted) return;
      setState(() {
        _caseIds = ids;
        _cases = cases;
        _clients = clients;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      // Missing assignment/ACL often surfaces as 403 — show calm empty, not a crash.
      setState(() {
        _loading = false;
        _error = null;
        _caseIds = const [];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final canView = ref.watch(canViewSupervisionProvider);
    if (!canView) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهده نظارت را ندارید.')),
      );
    }

    final tableRows = <AdminRowData>[];
    for (final id in _caseIds) {
      final row = _caseOf(id);
      final code = row?.code ?? 'پرونده تحت نظارت';
      final name = row == null ? '—' : _clientName(row.primaryClientId);
      final status = row == null ? '—' : _statusFa(row.status);
      final opened =
          row == null ? '—' : formBuilderJalaliDate(row.openedAt);
      tableRows.add(
        AdminRowData(
          onTap: () => context.go('/clinical-cases/$id'),
          mobile: [
            AdminMobileField('کد', code),
            AdminMobileField('مراجع', name),
            AdminMobileField('وضعیت', status),
          ],
          cells: [
            Text(code, style: adminCellStyle(bold: true)),
            Text(name, style: adminCellStyle()),
            Text(
              status,
              textAlign: TextAlign.center,
              style: adminCellStyle(),
            ),
            Text(opened, style: adminCellStyle()),
            AdminRowActionIcon(
              icon: Icons.chevron_left,
              tooltip: 'مشاهده پرونده',
              onTap: () => context.go('/clinical-cases/$id'),
            ),
          ],
        ),
      );
    }

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && _caseIds.isEmpty,
      emptyTitle: ClinicalSupervisionStrings.emptyTitle,
      emptySubtitle: ClinicalSupervisionStrings.emptySubtitle,
      kpis: [
        AdminKpiData(
          label: ClinicalSupervisionStrings.casesTitle,
          value: CommerceFormat.qty(_caseIds.length),
          icon: Icons.visibility_outlined,
          tone: KpiTone.blue,
        ),
      ],
      child: AdminTableBox(
        minRowWidth: 800,
        page: 1,
        pages: 1,
        rangeText: _caseIds.isEmpty
            ? '—'
            : '۱–${CommerceFormat.qty(_caseIds.length)} از ${CommerceFormat.qty(_caseIds.length)}',
        onPage: (_) {},
        columns: const [
          AdminColumn('کد پرونده', flex: 2),
          AdminColumn('مراجع', flex: 3),
          AdminColumn('وضعیت', flex: 1, alignment: AlignmentDirectional.center),
          AdminColumn('تاریخ باز شدن', flex: 2),
          AdminColumn('عملیات', flex: 1, alignment: AlignmentDirectional.center),
        ],
        rows: tableRows,
      ),
    );
  }
}
