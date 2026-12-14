// Admin · Unified Clinical Case Workspace (Taban)
// Persian labels + Jalali dates — never show raw IDs or JSON to users.
// Tab bodies live under workspace/ and stay inside this page.

import 'package:clinical_cases/clinical_cases.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_ops_permissions.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/assessments/assessments_tab.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/care_plan/care_plan_tab.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/workspace/case_workspace_header.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/documents_consent/documents_consent_tab.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/referral_supervision/referral_supervision_tab.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/sessions_notes/sessions_notes_tab.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/timeline/timeline_tab.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/workspace/workspace_widgets.dart';

class ClinicalCaseDetailView extends ConsumerStatefulWidget {
  const ClinicalCaseDetailView({
    super.key,
    required this.caseId,
    this.embedded = false,
    this.onCaseUpdated,
    this.onOpenCase,
  });

  final int caseId;
  final bool embedded;
  final ValueChanged<ClinicalCaseData>? onCaseUpdated;
  final ValueChanged<int>? onOpenCase;

  @override
  ConsumerState<ClinicalCaseDetailView> createState() =>
      _ClinicalCaseDetailViewState();
}

class _ClinicalCaseDetailViewState extends ConsumerState<ClinicalCaseDetailView> {
  bool _loading = true;
  String? _error;
  ClinicalCaseData? _case;
  String _clientName = 'مراجع';
  ClinicalCaseOpsTabId _tab = ClinicalCaseOpsTabId.timeline;

  List<CasePartyData> _parties = const [];
  int? _selectedPartyId;
  final _partiesKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void didUpdateWidget(covariant ClinicalCaseDetailView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.caseId != widget.caseId) {
      _load();
    }
  }

  (int, int) _scope() {
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    return (center.centerId, center.regionId);
  }

  String _partyDisplayName(CasePartyData party) {
    if (party.clientName.trim().isNotEmpty) return party.clientName.trim();
    if (party.managedPersonName.trim().isNotEmpty) {
      return party.managedPersonName.trim();
    }
    if (party.roleLabel.trim().isNotEmpty) return party.roleLabel.trim();
    return 'عضو پرونده';
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final (centerId, regionId) = _scope();
      final row = await ref.read(clinicalCasesRepositoryProvider).getCase(
            widget.caseId,
            centerId: centerId,
            regionId: regionId,
          );
      var name = row.clientName.trim().isEmpty ? 'مراجع' : row.clientName.trim();
      try {
        if (ref.read(canViewClientsProvider)) {
          final clients = await ref.read(profilesRepositoryProvider).listClients(
                centerId: centerId,
                regionId: regionId,
              );
          for (final c in clients) {
            if (c.clientId == row.primaryClientId &&
                c.fullName.trim().isNotEmpty) {
              name = c.fullName.trim();
              break;
            }
          }
        }
      } catch (_) {}

      List<CasePartyData> parties = const [];
      try {
        parties = await ref.read(clinicalCasesRepositoryProvider).listParties(
              widget.caseId,
              centerId: centerId,
              regionId: regionId,
              reasonCode: clinicalCaseFixedReason,
            );
        parties = parties.where((party) => party.isActive).toList();
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _case = row;
        _clientName = name;
        _parties = parties;
        _selectedPartyId ??= parties.isNotEmpty ? parties.first.id : null;
        _loading = false;
      });
      widget.onCaseUpdated?.call(row);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'دسترسی یا دریافت پرونده ناموفق بود';
      });
    }
  }

  void _applyUpdated(ClinicalCaseData row) {
    setState(() => _case = row);
    widget.onCaseUpdated?.call(row);
  }

  Future<void> _selectParty(CasePartyData party) async {
    setState(() => _selectedPartyId = party.id);
    final ctx = _partiesKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    }
    final clientId = party.clientId;
    if (clientId == null ||
        clientId == 0 ||
        clientId == _case?.primaryClientId) {
      return;
    }
    try {
      final (centerId, regionId) = _scope();
      final rows = await ref.read(clinicalCasesRepositoryProvider).listCases(
            centerId: centerId,
            regionId: regionId,
            clientId: clientId,
          );
      if (!mounted) return;
      if (rows.isEmpty) return;
      final target = rows.first;
      if (widget.onOpenCase != null) {
        widget.onOpenCase!(target.id);
      } else if (!widget.embedded) {
        // Prefer unified workspace route; /clinical-cases/* is MenuGuard-blocked.
        context.go('/profiles/clients?caseId=${target.id}');
      }
    } catch (_) {}
  }

  ClinicalCaseOpsTabId? _resolvedTab(List<ClinicalCaseOpsTabSpec> visible) {
    if (visible.isEmpty) return null;
    if (visible.any((tab) => tab.id == _tab)) return _tab;
    return visible.first.id;
  }

  Widget _buildTabStrip(List<ClinicalCaseOpsTabSpec> visible) {
    if (visible.isEmpty) {
      return tabEmpty(
        icon: Icons.lock_outline_rounded,
        title: 'دسترسی ندارید',
        subtitle: 'برای هیچ‌کدام از بخش‌های پرونده مجوزی ندارید.',
      );
    }
    final selected = _resolvedTab(visible);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          for (final tab in visible) ...[
            WorkspaceTab(
              label: tab.label,
              icon: tab.icon,
              selected: selected == tab.id,
              onTap: () => setState(() => _tab = tab.id),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  Widget _buildTab(ClinicalCaseOpsTabId tab, ClinicalCaseData row) {
    final label = row.code.trim().isEmpty ? _clientName : '${row.code} · $_clientName';
    return switch (tab) {
      ClinicalCaseOpsTabId.timeline => TimelineTab(caseId: row.id),
      ClinicalCaseOpsTabId.notes => SessionsNotesTab(
          caseId: row.id,
          clientId: row.primaryClientId,
        ),
      ClinicalCaseOpsTabId.assessments => AssessmentsTab(caseId: row.id),
      ClinicalCaseOpsTabId.carePlans => CarePlanTab(
          caseId: row.id,
          caseLabel: label,
        ),
      ClinicalCaseOpsTabId.docsConsent => DocumentsConsentTab(
          caseId: row.id,
          customerId: row.customerId,
          onConsentSigned: _load,
        ),
      ClinicalCaseOpsTabId.referralSupervision => ReferralSupervisionTab(
          caseId: row.id,
          caseLabel: label,
        ),
    };
  }

  Widget _caseBody(ClinicalCaseData row) {
    final visible = visibleClinicalCaseOpsTabs(ref);
    final selected = _resolvedTab(visible);
    return ListView(
      padding: widget.embedded
          ? const EdgeInsets.fromLTRB(14, 12, 14, 20)
          : const EdgeInsets.fromLTRB(4, 0, 4, 16),
      children: [
        CaseWorkspaceHeader(
          row: row,
          clientName: _clientName,
          parties: _parties,
          selectedPartyId: _selectedPartyId,
          embedded: widget.embedded,
          partiesKey: _partiesKey,
          onSelectParty: (party) {
            _selectParty(party);
          },
          onUpdated: _applyUpdated,
          onReload: _load,
          partyName: _partyDisplayName,
        ),
        const SizedBox(height: 14),
        _buildTabStrip(visible),
        const SizedBox(height: 14),
        if (selected != null) _buildTab(selected, row),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final row = _case;
    if (widget.embedded) {
      if (_loading) {
        return const Center(child: CircularProgressIndicator());
      }
      if (_error != null) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, style: adminSoftCellStyle()),
              const SizedBox(height: 8),
              AdminButton(
                label: 'تلاش دوباره',
                kind: AdminButtonKind.ghost,
                onPressed: _load,
              ),
            ],
          ),
        );
      }
      if (row == null) {
        return Center(
          child: Text('پرونده یافت نشد', style: adminSoftCellStyle()),
        );
      }
      return _caseBody(row);
    }
    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && row == null,
      emptyTitle: 'پرونده یافت نشد',
      emptySubtitle: '',
      kpis: [
        AdminKpiData(
          label: ClinicalCasesStrings.detailTitle,
          value: row?.code ?? '—',
          icon: Icons.description_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'وضعیت',
          value: row == null ? '—' : clinicalCaseStatusFa(row.status),
          icon: Icons.info_outline,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'اعضا',
          value: '${_parties.length}',
          icon: Icons.people_outline,
          tone: KpiTone.orange,
        ),
      ],
      child: row == null ? const SizedBox.shrink() : _caseBody(row),
    );
  }
}
