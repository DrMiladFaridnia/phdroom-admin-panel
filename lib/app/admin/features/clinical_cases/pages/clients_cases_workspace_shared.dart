// Shared controller for desktop + mobile «مراجعان و پرونده‌ها» workspace.

import 'package:clinical_cases/clinical_cases.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:service_sessions/service_sessions.dart';

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/profiles/pages/profiles_admin_dialogs.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/assessments/assessments_providers.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/care_plan/care_plan_providers.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/documents_consent/documents_consent_providers.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/referral_supervision/referral_supervision_providers.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/sessions_notes/sessions_notes_providers.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/timeline/timeline_providers.dart';

enum ClientWorkspaceFilter { all, activeCases, today }

mixin ClientsCasesWorkspaceController<W extends ConsumerStatefulWidget>
    on ConsumerState<W> {
  bool loading = true;
  String? error;
  List<ClientSummary> clients = const [];
  List<ClinicalCaseData> cases = const [];
  Set<int> todayClientIds = const {};
  final searchCtrl = TextEditingController();
  ClientWorkspaceFilter filter = ClientWorkspaceFilter.all;

  int? selectedClientId;
  int? selectedCaseId;
  bool openingCase = false;

  void bindWorkspace({int? initialClientId, int? initialCaseId}) {
    selectedClientId = initialClientId;
    selectedCaseId = initialCaseId;
    WidgetsBinding.instance.addPostFrameCallback((_) => load());
  }

  void disposeWorkspace() {
    searchCtrl.dispose();
  }

  (int, int) scope() {
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    return (center.centerId, center.regionId);
  }

  String todayIso() {
    final n = DateTime.now();
    final m = n.month.toString().padLeft(2, '0');
    final d = n.day.toString().padLeft(2, '0');
    return '${n.year}-$m-$d';
  }

  Future<void> load() async {
    if (!ref.read(canViewClientsProvider) &&
        !ref.read(canViewClinicalCasesProvider)) {
      setState(() {
        loading = false;
        error = null;
        clients = const [];
        cases = const [];
      });
      return;
    }
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final (centerId, regionId) = scope();
      var nextClients = <ClientSummary>[];
      var nextCases = <ClinicalCaseData>[];
      var todayIds = <int>{};

      if (ref.read(canViewClientsProvider)) {
        nextClients = await ref.read(profilesRepositoryProvider).listClients(
              centerId: centerId,
              regionId: regionId,
            );
      }
      if (ref.read(canViewClinicalCasesProvider)) {
        nextCases = await ref.read(clinicalCasesRepositoryProvider).listCases(
              centerId: centerId,
              regionId: regionId,
            );
      }
      try {
        if (ref.read(canViewServiceSessionsProvider)) {
          final sessions =
              await ref.read(serviceSessionsRepositoryProvider).listSessions(
                    centerId: centerId,
                    regionId: regionId,
                    date: todayIso(),
                  );
          for (final s in sessions) {
            final cid = s.clientId;
            if (cid != null && cid > 0) todayIds.add(cid);
          }
        }
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        clients = nextClients;
        cases = nextCases;
        todayClientIds = todayIds;
        loading = false;
      });
      await ensureSelection();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = 'بارگذاری مراجعان و پرونده‌ها ناموفق بود';
      });
    }
  }

  int _caseStatusRank(String status) {
    switch (status) {
      case 'open':
        return 0;
      case 'on_hold':
        return 1;
      case 'transferred':
        return 2;
      case 'closed':
        return 3;
      default:
        return 4;
    }
  }

  /// Prefer open → on_hold → transferred → closed for the rail chip / detail.
  ClinicalCaseData? caseForClient(int clientId) {
    ClinicalCaseData? best;
    for (final c in cases) {
      if (c.primaryClientId != clientId) continue;
      if (best == null ||
          _caseStatusRank(c.status) < _caseStatusRank(best.status)) {
        best = c;
      }
    }
    return best;
  }

  ClinicalCaseData? nonClosedCaseForClient(int clientId) {
    final row = caseForClient(clientId);
    if (row == null || row.isClosed) return null;
    return row;
  }

  Future<void> ensureSelection() async {
    if (selectedCaseId != null) {
      ClinicalCaseData? found;
      for (final c in cases) {
        if (c.id == selectedCaseId) {
          found = c;
          break;
        }
      }
      if (found != null) {
        setState(() => selectedClientId = found!.primaryClientId);
        return;
      }
    }
    if (selectedClientId != null) {
      await selectClient(selectedClientId!);
      return;
    }
    // Desktop auto-selects first; mobile stays on list until user taps.
    if (autoSelectFirstOnLoad && visibleClients.isNotEmpty) {
      await selectClient(visibleClients.first.clientId);
    }
  }

  /// Desktop selects first row; mobile waits for explicit tap.
  bool get autoSelectFirstOnLoad => false;

  /// Call after filter changes when a selected client may have disappeared.
  void ensureVisibleSelection() {
    final visible = visibleClients;
    if (visible.isEmpty) {
      setState(() {
        selectedClientId = null;
        selectedCaseId = null;
      });
      return;
    }
    final stillVisible = visible.any((c) => c.clientId == selectedClientId);
    if (!stillVisible && autoSelectFirstOnLoad) {
      selectClient(visible.first.clientId);
    }
  }

  List<ClientSummary> get visibleClients {
    final q = searchCtrl.text.trim();
    final activeClientIds = <int>{
      for (final c in cases)
        if (c.isActive) c.primaryClientId,
    };
    return clients.where((c) {
      if (c.status == 'archived') return false;
      switch (filter) {
        case ClientWorkspaceFilter.all:
          break;
        case ClientWorkspaceFilter.activeCases:
          if (!activeClientIds.contains(c.clientId)) return false;
        case ClientWorkspaceFilter.today:
          if (!todayClientIds.contains(c.clientId)) return false;
      }
      if (q.isEmpty) return true;
      return c.fullName.contains(q) ||
          c.phone.contains(q) ||
          c.nationalId.contains(q);
    }).toList();
  }

  int get activeCaseCount => cases.where((c) => c.isActive).length;

  Future<void> selectClient(int clientId) async {
    if (openingCase) return;
    final existing = caseForClient(clientId);
    setState(() {
      selectedClientId = clientId;
      selectedCaseId = existing?.id;
      openingCase = false;
    });
  }

  Future<void> createCaseForClient(int clientId) async {
    if (openingCase) return;
    if (!ref.read(canManageClinicalCasesProvider)) return;

    // If a non-closed case already exists locally, open it — never duplicate.
    final existing = nonClosedCaseForClient(clientId);
    if (existing != null) {
      setState(() {
        selectedClientId = clientId;
        selectedCaseId = existing.id;
      });
      return;
    }

    final busy = ValueNotifier(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'ایجاد پرونده',
      subtitle: 'برای این مراجع یک پرونده بالینی باز شود؟',
      icon: Icons.folder_open_outlined,
      width: 460,
      height: 280,
      body: Text(
        'پرونده در همین فضای کار ساخته می‌شود و بلافاصله در فهرست دیده می‌شود.',
        style: AdminText.ts(13, FontWeight.w500, AdminTokens.ink),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'ایجاد پرونده',
          icon: Icons.check_rounded,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    busy.dispose();
    if (ok != true || !mounted) return;
    setState(() {
      selectedClientId = clientId;
      openingCase = true;
    });
    try {
      final (centerId, regionId) = scope();
      final created =
          await ref.read(clinicalCasesRepositoryProvider).openFromClient(
                clientId,
                centerId: centerId,
                regionId: regionId,
              );
      if (!mounted) return;
      setState(() {
        cases = [created, ...cases.where((c) => c.id != created.id)];
        selectedClientId = created.primaryClientId > 0
            ? created.primaryClientId
            : clientId;
        selectedCaseId = created.id;
        openingCase = false;
      });
      // Refresh detail panes tied to this case on revisit / tab switches.
      ref.invalidate(caseTimelineProvider);
      ref.invalidate(sessionsNotesProvider);
      ref.invalidate(caseDocsConsentProvider);
      ref.invalidate(caseCarePlansProvider);
      ref.invalidate(caseReferralSupervisionProvider);
      ref.invalidate(caseAssessmentAssignmentsProvider);
      // Soft re-fetch so leaving/returning the menu cannot drift from server.
      // Ignore failures — local merge already updated the rail chip.
      try {
        final refreshed =
            await ref.read(clinicalCasesRepositoryProvider).listCases(
                  centerId: centerId,
                  regionId: regionId,
                );
        if (mounted) setState(() => cases = refreshed);
      } catch (_) {}
    } catch (_) {
      if (!mounted) return;
      setState(() => openingCase = false);
      ToastService().showError(context, 'ایجاد پرونده ناموفق بود');
    }
  }

  void mergeCase(ClinicalCaseData row) {
    setState(() {
      cases = [row, ...cases.where((c) => c.id != row.id)];
      selectedClientId = row.primaryClientId;
      selectedCaseId = row.id;
    });
  }

  Future<void> createClient() async {
    if (!ref.read(canManageClientsProvider)) return;
    final ok = await showCreateClientDialog(context);
    if (ok == true && mounted) await load();
  }

  void onOpenCase(int caseId) {
    ClinicalCaseData? row;
    for (final c in cases) {
      if (c.id == caseId) {
        row = c;
        break;
      }
    }
    setState(() {
      selectedCaseId = caseId;
      if (row != null) selectedClientId = row.primaryClientId;
    });
  }

  String caseStatusText(ClinicalCaseData? row) {
    if (row == null) return 'بدون پرونده';
    if (row.statusLabel.trim().isNotEmpty) return row.statusLabel.trim();
    switch (row.status) {
      case 'open':
        return 'باز';
      case 'on_hold':
        return 'تعلیق';
      case 'transferred':
        return 'منتقل‌شده';
      case 'closed':
        return 'بسته';
      default:
        return row.isActive ? 'فعال' : 'پرونده';
    }
  }

  void clearMobileDetail() {
    setState(() {
      selectedCaseId = null;
      selectedClientId = null;
    });
  }
}
