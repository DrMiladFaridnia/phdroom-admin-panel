// ویزارد «رزرو دستی چند جلسه» — سه گام: مراجع/خدمت → مشاور/زمان‌ها → مرور و ثبت.
// گام ۱ می‌تواند به‌جای انتخاب اسلات، یک «درخواست برنامه‌ریزی» ذخیره کند.

import 'dart:async';

import 'package:access_actions/access_actions.dart';
import 'package:booking/booking.dart';
import 'package:care_plans/care_plans.dart';
import 'package:centers/centers.dart';
import 'package:clinical_cases/clinical_cases.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:providers/providers.dart';
import 'package:resources/resources.dart';
import 'package:scheduling/scheduling.dart';
import 'package:service_catalog/service_catalog.dart';
import 'package:service_sessions/service_sessions.dart';
import 'package:waitlist/waitlist.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/resource_assignment_row.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/center_desk_dashboard_view.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/planning_models.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_models.dart';

/// ترتیب روزهای شبکه از شنبه (مطابق studioWeekStart).
const _planningWeekdayLabels = <String>[
  'شنبه',
  'یکشنبه',
  'دوشنبه',
  'سه‌شنبه',
  'چهارشنبه',
  'پنجشنبه',
  'جمعه',
];

String _dioText(Object error, String fallback) {
  if (error is DioException) {
    final msg = error.friendlyMessage.trim();
    if (msg.isNotEmpty) return msg;
  }
  final text = error.toString().trim();
  return text.isEmpty ? fallback : text;
}

void _popDialog(BuildContext ctx, [bool ok = false]) {
  Navigator.of(ctx, rootNavigator: true).pop(ok);
}

const _deliveryModeChoices = <AdminChoice>[
  AdminChoice(
    label: 'حضوری',
    icon: Icons.meeting_room_outlined,
    description: 'در اتاق مرکز',
  ),
  AdminChoice(
    label: 'آنلاین',
    icon: Icons.videocam_outlined,
    description: 'جلسه مجازی',
  ),
];

const _stepTitles = <String>[
  'مراجع و خدمت',
  'مشاور و زمان‌ها',
  'مرور و ثبت',
];

/// باز کردن ویزارد رزرو دستی چندجلسه‌ای.
Future<bool> showPlanningWizardDialog({
  required BuildContext context,
  required WidgetRef ref,
  required List<ClientSummary> clients,
  required List<ProviderSummary> providers,
  required List<ServiceData> services,
  required List<BranchData> branches,
  required List<ResourceData> rooms,
  required List<WaitlistEntryData> waitlist,
  CalendarFeedData feed = CalendarFeedData.empty,
  int? branchId,
  DateTime? weekAnchor,
}) async {
  final canBook = ref.readCanAction(BookingActions.manage);
  final canSaveRequest = ref.readCanAction(SchedulingActions.planRun);
  if (!canBook && !canSaveRequest) return false;

  final canViewSlots = ref.readCanAction(SchedulingActions.view) ||
      ref.readCanAction(SchedulingActions.manage);

  final step = ValueNotifier<int>(0);
  final busy = ValueNotifier<bool>(false);
  final wizardKey = GlobalKey<_PlanningWizardBodyState>();
  final anyCreated = ValueNotifier<bool>(false);

  try {
    final ok = await showAdminDialog<bool>(
      context,
      title: 'رزرو دستی چند جلسه',
      subtitle: 'ثبت چند جلسه با انتخاب اسلات آزاد یا ذخیره درخواست برنامه‌ریزی',
      icon: Icons.event_note_rounded,
      width: 920,
      height: 760,
      onClose: () {
        Navigator.of(context, rootNavigator: true).pop(anyCreated.value);
      },
      body: _PlanningWizardBody(
        key: wizardKey,
        ref: ref,
        step: step,
        busy: busy,
        anyCreated: anyCreated,
        canViewSlots: canViewSlots,
        canSaveRequest: canSaveRequest,
        canBook: canBook,
        clients: clients,
        providers: providers,
        services: services,
        branches: branches,
        rooms: rooms,
        waitlist: waitlist,
        feed: feed,
        initialBranchId: branchId,
        weekAnchor: weekAnchor ?? DateTime.now(),
      ),
      actions: [
        ValueListenableBuilder<int>(
          valueListenable: step,
          builder: (ctx, s, _) => _PlanningWizardActions(
            step: s,
            busy: busy,
            canSaveRequest: canSaveRequest,
            canBook: canBook,
            onCancel: () => _popDialog(ctx, anyCreated.value),
            onBack: () {
              if (s > 0) step.value = s - 1;
            },
            onNext: () => wizardKey.currentState?.goNext(),
            onSubmit: () => wizardKey.currentState?.submitAll(),
            onSaveRequest: () => wizardKey.currentState?.savePlanningRequest(),
          ),
        ),
      ],
    );
    return ok == true;
  } finally {
    step.dispose();
    busy.dispose();
    anyCreated.dispose();
  }
}

class _PlanningWizardActions extends StatelessWidget {
  const _PlanningWizardActions({
    required this.step,
    required this.busy,
    required this.canSaveRequest,
    required this.canBook,
    required this.onCancel,
    required this.onBack,
    required this.onNext,
    required this.onSubmit,
    required this.onSaveRequest,
  });

  final int step;
  final ValueNotifier<bool> busy;
  final bool canSaveRequest;
  final bool canBook;
  final VoidCallback onCancel;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onSubmit;
  final VoidCallback onSaveRequest;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (step == 0)
          KitSecondaryButton(label: 'انصراف', onPressed: onCancel)
        else
          KitSecondaryButton(label: 'مرحله قبل', onPressed: onBack),
        if (step == 0 && canSaveRequest) ...[
          const SizedBox(width: 10),
          KitSecondaryButton(
            label: 'ثبت درخواست برنامه‌ریزی',
            width: 190,
            onPressed: onSaveRequest,
          ),
        ],
        const SizedBox(width: 10),
        if (step < 2)
          AdminPrimaryButton(
            busy: busy,
            label: 'مرحله بعد',
            icon: Icons.arrow_back_rounded,
            enabled: canBook || step > 0,
            onPressed: onNext,
          )
        else
          AdminPrimaryButton(
            busy: busy,
            label: 'ثبت همه جلسات',
            icon: Icons.check_rounded,
            enabled: canBook,
            onPressed: onSubmit,
          ),
      ],
    );
  }
}

class _PlanningWizardBody extends StatefulWidget {
  const _PlanningWizardBody({
    super.key,
    required this.ref,
    required this.step,
    required this.busy,
    required this.anyCreated,
    required this.canViewSlots,
    required this.canSaveRequest,
    required this.canBook,
    required this.clients,
    required this.providers,
    required this.services,
    required this.branches,
    required this.rooms,
    required this.waitlist,
    required this.feed,
    required this.initialBranchId,
    required this.weekAnchor,
  });

  final WidgetRef ref;
  final ValueNotifier<int> step;
  final ValueNotifier<bool> busy;
  final ValueNotifier<bool> anyCreated;
  final bool canViewSlots;
  final bool canSaveRequest;
  final bool canBook;
  final List<ClientSummary> clients;
  final List<ProviderSummary> providers;
  final List<ServiceData> services;
  final List<BranchData> branches;
  final List<ResourceData> rooms;
  final List<WaitlistEntryData> waitlist;
  final CalendarFeedData feed;
  final int? initialBranchId;
  final DateTime weekAnchor;

  @override
  State<_PlanningWizardBody> createState() => _PlanningWizardBodyState();
}

class _PlanningWizardBodyState extends State<_PlanningWizardBody> {
  static const _none = 0;

  // گام ۱
  int _clientId = _none;
  int? _waitlistId;
  int _caseId = _none;
  int _serviceId = _none;
  String _mode = 'in_person';
  int? _branchId;
  int _roomId = _none;
  ResourceAssignmentState _assignment = const ResourceAssignmentState();
  int _requestCount = 1;

  List<ClinicalCaseData> _cases = const [];
  List<CarePlan> _carePlans = const [];
  bool _casesBusy = false;

  // گام ۲
  int _providerId = _none;
  DateTime _weekStart = studioWeekStart(DateTime.now());
  int _repeatCount = 1;
  final Set<String> _selectedKeys = {};
  Set<String> _freeKeys = {};
  List<DateTime> _freeStarts = const [];
  List<PlanningGridCell> _cells = const [];
  List<PlanningOccurrence> _occurrences = const [];
  bool _slotsBusy = false;
  String? _slotsError;
  Set<int> _providerServiceIds = {};

  // گام ۳
  List<PlanningCreateResult> _results = const [];
  String? _formError;

  @override
  void initState() {
    super.initState();
    _branchId = widget.initialBranchId;
    _weekStart = studioWeekStart(widget.weekAnchor);
    widget.step.addListener(_onStepChanged);
  }

  @override
  void dispose() {
    widget.step.removeListener(_onStepChanged);
    super.dispose();
  }

  void _onStepChanged() {
    if (widget.step.value == 1) {
      unawaited(_ensureProviderLinks());
      unawaited(_reloadSlots());
    } else if (widget.step.value == 2) {
      _rebuildOccurrences();
    }
    setState(() {});
  }

  CenterProvider get _scope =>
      p.Provider.of<CenterProvider>(context, listen: false);

  bool get _manageAllCounselors {
    final auth = p.Provider.of<AuthProvider>(context, listen: false);
    if (auth.user?.isSuperuser == true) return true;
    return resolveDeskPersona(auth.roles) != DeskPersona.counselor;
  }

  ProviderSummary? _selfProvider(List<ProviderSummary> rows) {
    final auth = p.Provider.of<AuthProvider>(context, listen: false);
    final uid = auth.user?.id;
    final name = auth.user?.fullName?.trim() ?? '';
    if (uid != null && uid > 0) {
      for (final row in rows) {
        if (row.userProfileId == uid) return row;
      }
    }
    if (name.isNotEmpty) {
      for (final row in rows) {
        if (row.fullName.trim() == name) return row;
      }
    }
    return null;
  }

  List<ProviderSummary> get _eligibleProviders {
    var rows = widget.providers;
    final branch = _branchId;
    if (branch != null && branch > 0) {
      rows = rows.where((p) => p.branchIds.contains(branch)).toList();
    }
    if (_serviceId > 0 && _providerServiceIds.isNotEmpty) {
      // فیلتر نهایی بعد از بارگذاری لینک‌ها در _ensureProviderLinks
    }
    if (!_manageAllCounselors) {
      final self = _selfProvider(rows);
      return self == null ? const [] : [self];
    }
    return rows;
  }

  List<ProviderSummary> get _providersForService {
    final base = _eligibleProviders;
    if (_serviceId <= 0 || _providerServiceIds.isEmpty) return base;
    return base.where((p) => _providerServiceIds.contains(p.id)).toList();
  }

  int get _durationMinutes {
    for (final s in widget.services) {
      if (s.id == _serviceId && s.durationMinutes > 0) return s.durationMinutes;
    }
    return 50;
  }

  ServiceData? get _service {
    for (final s in widget.services) {
      if (s.id == _serviceId) return s;
    }
    return null;
  }

  void _refreshAssignment({bool keepManual = false}) {
    if (_mode != 'in_person' || _serviceId <= 0) {
      setState(() {
        _assignment = const ResourceAssignmentState();
        if (!keepManual) _roomId = _none;
      });
      return;
    }
    final service = _service;
    final poolIds = serviceRequiredPoolIds(service);
    if (service?.needsResourceCompletion == true || poolIds.isEmpty) {
      setState(() {
        _assignment = const ResourceAssignmentState(
          reason:
              'این خدمت گروه‌های منابع الزامی ندارد؛ ابتدا خدمت را تکمیل کنید',
        );
        _roomId = _none;
      });
      return;
    }
    final members = membersOfPools(
      all: widget.rooms,
      poolIds: poolIds,
      branchId: _branchId,
    );
    if (members.isEmpty) {
      setState(() {
        _assignment = const ResourceAssignmentState(
          reason: 'عضو فعالی از گروه منابع الزامی در این شعبه یافت نشد',
        );
        _roomId = _none;
      });
      return;
    }
    final options = <(int, String)>[
      for (final r in members) (r.id, resourceSafeLabel(r, fallback: 'اتاق')),
    ];
    final prefer = keepManual && _roomId > 0 ? _roomId : null;
    ResourceData? pick;
    if (prefer != null) {
      for (final r in members) {
        if (r.id == prefer) {
          pick = r;
          break;
        }
      }
    }
    pick ??= members.first;
    setState(() {
      _roomId = pick!.id;
      _assignment = ResourceAssignmentState(
        resolvedId: pick.id,
        resolvedLabel: resourceSafeLabel(pick, fallback: 'اتاق'),
        freeOptions: options,
        manualOverride: prefer == pick.id,
        capacity: pick.capacity > 0 ? pick.capacity : null,
      );
    });
  }

  Future<void> goNext() async {
    _formError = null;
    if (widget.step.value == 0) {
      if (!widget.canBook) {
        setState(() => _formError = 'برای انتخاب اسلات به مجوز نوبت‌دهی نیاز است');
        return;
      }
      if (_clientId <= 0 || _serviceId <= 0) {
        setState(() => _formError = 'مراجع و خدمت لازم است');
        return;
      }
      if (_mode == 'in_person' && !_assignment.isReady) {
        setState(
          () => _formError =
              _assignment.reason ?? 'منبع از گروه الزامی قابل تخصیص نیست',
        );
        return;
      }
      widget.step.value = 1;
      return;
    }
    if (widget.step.value == 1) {
      if (_providerId <= 0) {
        setState(() => _formError = 'مشاور را انتخاب کنید');
        return;
      }
      if (_selectedKeys.isEmpty) {
        setState(() => _formError = 'دست‌کم یک زمان آزاد انتخاب کنید');
        return;
      }
      _rebuildOccurrences();
      widget.step.value = 2;
    }
  }

  Future<void> savePlanningRequest() async {
    if (widget.busy.value) return;
    if (!widget.canSaveRequest) {
      setState(() => _formError = 'مجوز ثبت درخواست برنامه‌ریزی را ندارید');
      return;
    }
    if (_clientId <= 0 || _serviceId <= 0) {
      setState(() => _formError = 'مراجع و خدمت لازم است');
      return;
    }
    widget.busy.value = true;
    setState(() => _formError = null);
    try {
      final scope = _scope;
      await widget.ref.read(schedulingRepositoryProvider).createPlanningRequest(
            {
              'client_id': _clientId,
              'service_id': _serviceId,
              'mode': _mode,
              'count': _requestCount,
              if (_branchId != null && _branchId! > 0) 'branch_id': _branchId,
              if (_providerId > 0) 'preferred_provider_id': _providerId,
              'source': 'reception',
              'note': _waitlistId != null ? 'از لیست انتظار #$_waitlistId' : '',
            },
            centerId: scope.centerId,
            regionId: scope.regionId,
          );
      widget.anyCreated.value = true;
      if (!mounted) return;
      ToastService().showSuccess(context, 'درخواست برنامه‌ریزی ثبت شد');
      _popDialog(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _formError = _dioText(e, 'ثبت درخواست ناموفق بود'));
    } finally {
      widget.busy.value = false;
    }
  }

  Future<void> submitAll() async {
    if (widget.busy.value) return;
    final pending = _occurrences
        .where(
          (o) => !_results.any((r) => r.index == o.index && r.ok),
        )
        .toList();
    if (pending.isEmpty) {
      _popDialog(context, _results.any((r) => r.ok));
      return;
    }
    widget.busy.value = true;
    setState(() => _formError = null);
    final scope = _scope;
    final created = <PlanningCreateResult>[..._results.where((r) => r.ok)];
    try {
      for (final row in pending) {
        if (row.hasConflict) {
          created.add(
            PlanningCreateResult(
              index: row.index,
              start: row.start,
              error: row.conflicts.map(planningConflictLabel).join(' · '),
            ),
          );
          continue;
        }
        try {
          final session =
              await widget.ref.read(serviceSessionsRepositoryProvider).createDirect(
                    clientId: _clientId,
                    providerId: _providerId,
                    serviceId: _serviceId,
                    startAtIso: row.start.toUtc().toIso8601String(),
                    mode: _mode,
                    caseId: _caseId > 0 ? _caseId : null,
                    centerId: scope.centerId,
                    regionId: scope.regionId,
                  );
          if (_mode == 'in_person' && _roomId > 0) {
            await widget.ref.read(serviceSessionsRepositoryProvider).reschedule(
                  session.id,
                  endAtIso: row.end.toUtc().toIso8601String(),
                  resourceId: _roomId,
                  centerId: scope.centerId,
                  regionId: scope.regionId,
                );
          } else {
            final endIso = row.end.toUtc().toIso8601String();
            await widget.ref.read(serviceSessionsRepositoryProvider).reschedule(
                  session.id,
                  endAtIso: endIso,
                  centerId: scope.centerId,
                  regionId: scope.regionId,
                );
          }
          created.add(
            PlanningCreateResult(
              index: row.index,
              start: row.start,
              sessionId: session.id,
            ),
          );
        } catch (e) {
          created.add(
            PlanningCreateResult(
              index: row.index,
              start: row.start,
              error: _dioText(e, 'ثبت جلسه ناموفق بود'),
            ),
          );
        }
      }
      created.sort((a, b) => a.index.compareTo(b.index));
      if (created.any((r) => r.ok)) {
        widget.anyCreated.value = true;
      }
      setState(() => _results = created);
      final allOk = created.isNotEmpty && created.every((r) => r.ok);
      if (allOk && mounted) {
        _popDialog(context, true);
      }
    } finally {
      widget.busy.value = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _retryFailed() async {
    setState(() {
      _results = _results.where((r) => r.ok).toList();
    });
    await submitAll();
  }

  Future<void> _loadCases(int clientId) async {
    if (clientId <= 0) {
      setState(() {
        _cases = const [];
        _carePlans = const [];
        _caseId = _none;
      });
      return;
    }
    setState(() => _casesBusy = true);
    try {
      final scope = _scope;
      final rows = await widget.ref.read(clinicalCasesRepositoryProvider).listCases(
            centerId: scope.centerId,
            regionId: scope.regionId,
            clientId: clientId,
            activeOnly: true,
          );
      if (!mounted) return;
      setState(() {
        _cases = rows;
        _casesBusy = false;
        if (_caseId > 0 && !rows.any((c) => c.id == _caseId)) {
          _caseId = _none;
          _carePlans = const [];
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cases = const [];
        _casesBusy = false;
      });
    }
  }

  Future<void> _loadCarePlans(int caseId) async {
    if (caseId <= 0) {
      setState(() => _carePlans = const []);
      return;
    }
    try {
      final scope = _scope;
      final rows = await widget.ref.read(carePlansRepositoryProvider).listPlans(
            centerId: scope.centerId,
            regionId: scope.regionId,
            caseId: caseId,
          );
      if (!mounted) return;
      setState(() => _carePlans = rows);
    } catch (_) {
      if (!mounted) return;
      setState(() => _carePlans = const []);
    }
  }

  Future<void> _ensureProviderLinks() async {
    if (_serviceId <= 0) return;
    final scope = _scope;
    final ids = <int>{};
    final roster = _eligibleProviders;
    for (final pvd in roster) {
      try {
        final links = await widget.ref
            .read(providerServicesRepositoryProvider)
            .listServices(
              pvd.id,
              centerId: scope.centerId,
              regionId: scope.regionId,
            );
        if (links.any((l) => l.serviceId == _serviceId && l.isActive)) {
          ids.add(pvd.id);
        }
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _providerServiceIds = ids;
      if (_providerId > 0 && !ids.contains(_providerId)) {
        _providerId = _none;
      }
      if (!_manageAllCounselors) {
        final self = _selfProvider(_providersForService);
        if (self != null) _providerId = self.id;
      } else if (_providerId <= 0 && _providersForService.length == 1) {
        _providerId = _providersForService.first.id;
      }
    });
  }

  Future<void> _reloadSlots() async {
    if (!widget.canViewSlots) {
      setState(() {
        _slotsError = 'مشاهدهٔ اسلات آزاد نیاز به مجوز زمان‌بندی دارد';
        _cells = const [];
      });
      return;
    }
    if (_providerId <= 0 || _serviceId <= 0) {
      setState(() {
        _cells = const [];
        _freeKeys = {};
        _freeStarts = const [];
      });
      return;
    }
    setState(() {
      _slotsBusy = true;
      _slotsError = null;
    });
    try {
      final scope = _scope;
      final from = _weekStart;
      final to = _weekStart
          .add(const Duration(days: 6, hours: 23, minutes: 59));
      final query = <String, dynamic>{
        'owner_type': 'provider',
        'owner_id': _providerId,
        'service_duration': _durationMinutes,
        'from': from.toIso8601String(),
        'to': to.toIso8601String(),
      };
      if (_mode == 'in_person' && _roomId > 0) {
        query['resource_id'] = _roomId;
      }
      final slots =
          await widget.ref.read(schedulingRepositoryProvider).listFreeSlots(
                centerId: scope.centerId,
                regionId: scope.regionId,
                query: query,
              );
      if (!mounted) return;
      final parsed = <({DateTime start, DateTime end})>[];
      for (final s in slots) {
        final start = studioParseLocal(s.start);
        final end = studioParseLocal(s.end);
        if (start == null || end == null) continue;
        parsed.add((start: start, end: end));
      }
      _freeStarts = parsed.map((e) => e.start).toList()..sort();
      _freeKeys = planningFreeSlotKeys(parsed);
      _rebuildGrid();
      setState(() => _slotsBusy = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _slotsBusy = false;
        _slotsError = _dioText(e, 'دریافت اسلات آزاد ناموفق بود');
        _cells = const [];
      });
    }
  }

  void _rebuildGrid() {
    final busy = <PlanningTimeRange>[];
    final leave = <PlanningTimeRange>[];
    for (final a in widget.feed.appointments) {
      if (a.providerId != _providerId) continue;
      final s = studioParseLocal(a.startAt);
      final e = studioParseLocal(a.endAt);
      if (s == null || e == null) continue;
      busy.add(PlanningTimeRange(start: s, end: e));
    }
    for (final w in widget.feed.workshops) {
      if (w.providerId != _providerId) continue;
      final s = studioParseLocal(w.startAt);
      final e = studioParseLocal(w.endAt);
      if (s == null || e == null) continue;
      busy.add(PlanningTimeRange(start: s, end: e));
    }
    for (final b in widget.feed.blocks) {
      if (b.ownerType != 'provider' || b.ownerId != _providerId) continue;
      final s = studioParseLocal(b.startAt);
      final e = studioParseLocal(b.endAt);
      if (s == null || e == null) continue;
      leave.add(PlanningTimeRange(start: s, end: e));
    }
    _cells = planningBuildGrid(
      weekStart: _weekStart,
      freeKeys: _freeKeys,
      busyRanges: busy,
      leaveRanges: leave,
      shifts: widget.feed.shifts,
      providerId: _providerId,
      selectedKeys: _selectedKeys,
      durationMinutes: _durationMinutes,
    );
  }

  void _rebuildOccurrences() {
    final bases = <DateTime>[];
    for (final key in _selectedKeys) {
      PlanningGridCell? match;
      for (final c in _cells) {
        if (planningSlotKey(c.start) == key) {
          match = c;
          break;
        }
      }
      if (match != null) {
        bases.add(match.start);
        continue;
      }
      final parts = key.split('T');
      if (parts.length != 2) continue;
      final d = DateTime.tryParse(parts[0]);
      final hm = parts[1].split(':');
      if (d == null || hm.length < 2) continue;
      final h = int.tryParse(hm[0]) ?? 0;
      final m = int.tryParse(hm[1]) ?? 0;
      bases.add(DateTime(d.year, d.month, d.day, h, m));
    }

    var rows = planningExpandWeekly(
      baseStarts: bases,
      durationMinutes: _durationMinutes,
      sessionCount: _repeatCount,
    );

    final busy = <PlanningTimeRange>[];
    final leave = <PlanningTimeRange>[];
    final roomBusy = <PlanningTimeRange>[];
    for (final a in widget.feed.appointments) {
      final s = studioParseLocal(a.startAt);
      final e = studioParseLocal(a.endAt);
      if (s == null || e == null) continue;
      if (a.providerId == _providerId) {
        busy.add(PlanningTimeRange(start: s, end: e));
      }
      if (_roomId > 0 && a.resourceId == _roomId) {
        roomBusy.add(PlanningTimeRange(start: s, end: e));
      }
    }
    for (final w in widget.feed.workshops) {
      final s = studioParseLocal(w.startAt);
      final e = studioParseLocal(w.endAt);
      if (s == null || e == null) continue;
      if (w.providerId == _providerId) {
        busy.add(PlanningTimeRange(start: s, end: e));
      }
      if (_roomId > 0 && w.resourceId == _roomId) {
        roomBusy.add(PlanningTimeRange(start: s, end: e));
      }
    }
    for (final b in widget.feed.blocks) {
      if (b.ownerType != 'provider' || b.ownerId != _providerId) continue;
      final s = studioParseLocal(b.startAt);
      final e = studioParseLocal(b.endAt);
      if (s == null || e == null) continue;
      leave.add(PlanningTimeRange(start: s, end: e));
    }

    // برای تکرار هفتگی، اسلات‌های آزاد هفتهٔ فعلی را به‌صورت حدس برای پیشنهاد نگه می‌داریم
    // و بازه‌های بعدی را با همان ساعت جابه‌جا می‌کنیم.
    final expandedFree = <DateTime>[
      for (final f in _freeStarts) ...[
        for (var w = 0; w < _repeatCount + 4; w++)
          f.add(Duration(days: 7 * w)),
      ],
    ]..sort();

    rows = planningAnnotateConflicts(
      rows: rows,
      leaveRanges: leave,
      busyRanges: busy,
      roomBusyRanges: roomBusy,
      freeSlotStarts: expandedFree,
      bufferMinutes: widget.feed.bufferMinutes,
      checkRoom: _mode == 'in_person' && _roomId > 0,
    );
    setState(() {
      _occurrences = rows;
      _results = const [];
    });
  }

  void _applyWaitlist(WaitlistEntryData entry) {
    setState(() {
      _waitlistId = entry.id;
      _clientId = entry.clientId;
      _serviceId = entry.serviceId > 0 ? entry.serviceId : _serviceId;
      if (entry.providerId != null && entry.providerId! > 0) {
        _providerId = entry.providerId!;
      }
      _formError = null;
    });
    unawaited(_loadCases(entry.clientId));
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.step.value;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StepStrip(step: step),
          const SizedBox(height: 12),
          switch (step) {
            0 => _buildStepClient(),
            1 => _buildStepSlots(),
            _ => _buildStepReview(),
          },
        ],
      ),
    );
  }

  Widget _buildStepClient() {
    final clientItems = <(int, String)>[
      (_none, 'انتخاب مراجع…'),
      for (final c in widget.clients)
        if (c.status != 'archived')
          (
            c.clientId,
            c.fullName.trim().isEmpty ? 'مراجع' : c.fullName.trim(),
          ),
    ];
    final serviceItems = <(int, String)>[
      (_none, 'انتخاب خدمت…'),
      for (final s in widget.services)
        if (s.isActive)
          (
            s.id,
            () {
              final name = s.name.trim().isEmpty ? 'خدمت' : s.name.trim();
              final dur = s.durationMinutes > 0 ? s.durationMinutes : 50;
              final price = CommerceFormat.money(s.basePrice);
              return '$name · $dur دقیقه · $price';
            }(),
          ),
    ];
    final branchItems = <(int, String)>[
      (studioAllBranches, 'همه شعب / آنلاین'),
      for (final b in widget.branches)
        if (b.isActive)
          (b.id, b.name.trim().isEmpty ? 'شعبه' : b.name.trim()),
    ];
    final caseItems = <(int, String)>[
      (_none, 'بدون پرونده'),
      for (final c in _cases)
        (
          c.id,
          c.code.trim().isEmpty
              ? (c.statusLabel.isEmpty ? 'پرونده' : c.statusLabel)
              : '${c.code} · ${c.statusLabel.isEmpty ? c.status : c.statusLabel}',
        ),
    ];
    final waiting = widget.waitlist
        .where((e) => e.isWaiting || e.isOffered)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitSectionCard(
          icon: Icons.person_search_outlined,
          title: 'مراجع و خدمت',
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (waiting.isNotEmpty) ...[
                  const KitFieldLabel('از فهرست انتظار'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final e in waiting.take(8))
                        _WaitlistChip(
                          label:
                              '${studioClientName(widget.clients, e.clientId)} · ${studioServiceName(widget.services, e.serviceId)}',
                          selected: _waitlistId == e.id,
                          onTap: () => _applyWaitlist(e),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                const KitFieldLabel('مراجع', required: true),
                AdminDropdown<int>(
                  value: clientItems.any((e) => e.$1 == _clientId)
                      ? _clientId
                      : _none,
                  items: clientItems,
                  searchable: true,
                  searchHint: 'نام مراجع…',
                  onChanged: (v) {
                    final id = v ?? _none;
                    setState(() {
                      _clientId = id;
                      _waitlistId = null;
                      _caseId = _none;
                      _carePlans = const [];
                      _formError = null;
                    });
                    unawaited(_loadCases(id));
                  },
                ),
                const SizedBox(height: 12),
                const KitFieldLabel('پرونده (اختیاری)'),
                if (_casesBusy)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: LinearProgressIndicator(minHeight: 2),
                  )
                else
                  AdminDropdown<int>(
                    value: caseItems.any((e) => e.$1 == _caseId)
                        ? _caseId
                        : _none,
                    items: caseItems,
                    onChanged: (v) {
                      final id = v ?? _none;
                      setState(() => _caseId = id);
                      unawaited(_loadCarePlans(id));
                    },
                  ),
                if (_carePlans.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  KitNotice(
                    title: 'برنامهٔ مراقبت مرتبط (فقط مشاهده)',
                    message: _carePlans
                        .take(3)
                        .map(
                          (plan) =>
                              '• ${plan.title.trim().isEmpty ? 'برنامه' : plan.title}'
                              '${plan.periodLabel.trim().isEmpty ? '' : ' · ${plan.periodLabel}'}',
                        )
                        .join('\n'),
                    tone: KitNoticeTone.info,
                  ),
                ],
                const SizedBox(height: 12),
                const KitFieldLabel('خدمت', required: true),
                AdminDropdown<int>(
                  value: serviceItems.any((e) => e.$1 == _serviceId)
                      ? _serviceId
                      : _none,
                  items: serviceItems,
                  searchable: true,
                  searchHint: 'نام خدمت…',
                  onChanged: (v) {
                    setState(() {
                      _serviceId = v ?? _none;
                      _providerServiceIds = {};
                      _roomId = _none;
                      _formError = null;
                    });
                    _refreshAssignment();
                  },
                ),
                const SizedBox(height: 12),
                const KitFieldLabel('نحوه برگزاری'),
                AdminChoiceGroup(
                  options: _deliveryModeChoices,
                  value: _mode == 'online' ? 1 : 0,
                  onSelected: (i) {
                    setState(
                      () => _mode = i == 1 ? 'online' : 'in_person',
                    );
                    _refreshAssignment();
                  },
                ),
                const SizedBox(height: 12),
                const KitFieldLabel('تعداد جلسات (برای درخواست برنامه‌ریزی)'),
                AdminDropdown<int>(
                  value: _requestCount,
                  items: const [
                    (1, '۱ جلسه'),
                    (2, '۲ جلسه'),
                    (3, '۳ جلسه'),
                    (4, '۴ جلسه'),
                    (6, '۶ جلسه'),
                    (8, '۸ جلسه'),
                    (12, '۱۲ جلسه'),
                  ],
                  onChanged: (v) => setState(() => _requestCount = v ?? 1),
                ),
                const SizedBox(height: 12),
                const KitFieldLabel('شعبه'),
                AdminDropdown<int>(
                  value: branchItems.any(
                    (e) => e.$1 == (_branchId ?? studioAllBranches),
                  )
                      ? (_branchId ?? studioAllBranches)
                      : studioAllBranches,
                  items: branchItems,
                  onChanged: (v) {
                    setState(() {
                      _branchId =
                          v == null || v == studioAllBranches ? null : v;
                      _roomId = _none;
                    });
                    _refreshAssignment();
                  },
                ),
                if (_mode == 'in_person') ...[
                  const SizedBox(height: 12),
                  ResourceAssignmentRow(
                    state: _assignment,
                    onOverride: (id) {
                      var label = _assignment.resolvedLabel;
                      for (final o in _assignment.freeOptions) {
                        if (o.$1 == id) {
                          label = o.$2;
                          break;
                        }
                      }
                      setState(() {
                        _roomId = id;
                        _assignment = _assignment.copyWith(
                          resolvedId: id,
                          resolvedLabel: label,
                          manualOverride: true,
                          clearReason: true,
                        );
                      });
                    },
                    onClearOverride: () {
                      setState(() => _roomId = _none);
                      _refreshAssignment();
                    },
                  ),
                ],
                if (_formError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _formError!,
                    style: AdminText.ts(
                      AdminText.caption,
                      FontWeight.w600,
                      AdminTokens.red,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStepSlots() {
    final providerItems = <(int, String)>[
      (_none, 'انتخاب مشاور…'),
      for (final row in _providersForService)
        (
          row.id,
          row.fullName.trim().isEmpty ? 'مشاور' : row.fullName.trim(),
        ),
    ];
    final weekTitle =
        '${DateHelper.toPersianDateShort(_weekStart)} تا ${DateHelper.toPersianDateShort(_weekStart.add(const Duration(days: 6)))}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitSectionCard(
          icon: Icons.schedule_rounded,
          title: 'مشاور و زمان‌ها',
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const KitFieldLabel('مشاور', required: true),
                AdminDropdown<int>(
                  value: providerItems.any((e) => e.$1 == _providerId)
                      ? _providerId
                      : _none,
                  items: providerItems,
                  searchable: providerItems.length > 6,
                  searchHint: 'نام مشاور…',
                  enabled: _manageAllCounselors,
                  onChanged: (v) {
                    setState(() {
                      _providerId = v ?? _none;
                      _selectedKeys.clear();
                      _formError = null;
                    });
                    unawaited(_reloadSlots());
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    IconButton(
                      tooltip: 'هفته قبل',
                      onPressed: () {
                        setState(() {
                          _weekStart =
                              _weekStart.subtract(const Duration(days: 7));
                          _selectedKeys.clear();
                        });
                        unawaited(_reloadSlots());
                      },
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                    Expanded(
                      child: Text(
                        weekTitle,
                        textAlign: TextAlign.center,
                        style: AdminText.ts(
                          13.5,
                          FontWeight.w800,
                          AdminTokens.ink,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'هفته بعد',
                      onPressed: () {
                        setState(() {
                          _weekStart =
                              _weekStart.add(const Duration(days: 7));
                          _selectedKeys.clear();
                        });
                        unawaited(_reloadSlots());
                      },
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: KitToggle(
                        value: _repeatCount > 1,
                        onChanged: (v) => setState(() {
                          _repeatCount = v ? 4 : 1;
                          _formError = null;
                        }),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 4,
                      child: Text(
                        _repeatCount > 1
                            ? 'تکرار هفتگی · $_repeatCount جلسه برای هر انتخاب'
                            : 'تکرار هفتگی غیرفعال',
                        style: AdminText.ts(
                          12.5,
                          FontWeight.w600,
                          AdminTokens.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_repeatCount > 1) ...[
                  const SizedBox(height: 8),
                  AdminDropdown<int>(
                    value: _repeatCount,
                    items: const [
                      (2, '۲ جلسه'),
                      (3, '۳ جلسه'),
                      (4, '۴ جلسه'),
                      (6, '۶ جلسه'),
                      (8, '۸ جلسه'),
                      (12, '۱۲ جلسه'),
                    ],
                    onChanged: (v) => setState(() {
                      _repeatCount = v ?? 4;
                    }),
                  ),
                ],
                const SizedBox(height: 12),
                const _SlotLegend(),
                const SizedBox(height: 8),
                if (_slotsBusy)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_slotsError != null)
                  KitNotice(
                    title: _slotsError!,
                    tone: KitNoticeTone.danger,
                  )
                else if (_providerId <= 0)
                  const KitNotice(
                    title: 'ابتدا مشاور را انتخاب کنید.',
                    tone: KitNoticeTone.info,
                  )
                else
                  PlanningSlotGrid(
                    weekStart: _weekStart,
                    cells: _cells,
                    onToggle: (cell) {
                      setState(() {
                        final next = planningToggleSlot(
                          selected: _selectedKeys,
                          cell: cell,
                        );
                        _selectedKeys
                          ..clear()
                          ..addAll(next);
                        _rebuildGrid();
                        _formError = null;
                      });
                    },
                  ),
                if (_selectedKeys.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    '${studioFaNum(_selectedKeys.length)} زمان در این هفته انتخاب شده'
                    '${_repeatCount > 1 ? ' · جمعاً حدود ${studioFaNum(_selectedKeys.length * _repeatCount)} جلسه' : ''}',
                    style: AdminText.ts(
                      12.5,
                      FontWeight.w600,
                      AdminTokens.muted,
                    ),
                  ),
                ],
                if (_formError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _formError!,
                    style: AdminText.ts(
                      AdminText.caption,
                      FontWeight.w600,
                      AdminTokens.red,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStepReview() {
    final clientName = studioClientName(widget.clients, _clientId);
    final providerName = studioProviderName(widget.providers, _providerId);
    final serviceName = studioServiceName(widget.services, _serviceId);
    final svc = _service;
    final failed = _results.where((r) => !r.ok).toList();
    final succeeded = _results.where((r) => r.ok).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitSectionCard(
          icon: Icons.checklist_rounded,
          title: 'مرور و ثبت',
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: AdminTokens.hoverPale,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AdminTokens.border),
                  ),
                  child: Column(
                    children: [
                      KitDetailRow(
                        label: 'مراجع',
                        value: Text(clientName),
                      ),
                      KitDetailRow(
                        label: 'مشاور',
                        value: Text(providerName),
                      ),
                      KitDetailRow(
                        label: 'خدمت',
                        value: Text(
                          '$serviceName · $_durationMinutes دقیقه${svc != null ? ' · ${CommerceFormat.money(svc.basePrice)}' : ''}',
                        ),
                      ),
                      KitDetailRow(
                        label: 'نحوه',
                        value: Text(_mode == 'online' ? 'آنلاین' : 'حضوری'),
                        last: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'جلسات (${studioFaNum(_occurrences.length)})',
                  style: AdminText.ts(13, FontWeight.w800, AdminTokens.ink),
                ),
                const SizedBox(height: 8),
                PlanningConflictList(
                  rows: _occurrences,
                  results: _results,
                  onRemove: (index) {
                    setState(() {
                      _occurrences =
                          _occurrences.where((r) => r.index != index).toList();
                      _results =
                          _results.where((r) => r.index != index).toList();
                    });
                  },
                  onEditTime: (index) async {
                    final row = _occurrences.firstWhere((r) => r.index == index);
                    final picked = await showDialog<DateTime>(
                      context: context,
                      builder: (_) => JalaliDateTimePickerDialog(
                        initial: row.start,
                        includeTime: true,
                      ),
                    );
                    if (picked == null || !mounted) return;
                    setState(() {
                      _occurrences = [
                        for (final r in _occurrences)
                          if (r.index == index)
                            r.copyWith(
                              start: picked,
                              end: picked.add(
                                Duration(minutes: _durationMinutes),
                              ),
                              conflicts: const [],
                              clearSuggested: true,
                            )
                          else
                            r,
                      ];
                      _rebuildOccurrencesKeepingEdits();
                    });
                  },
                  onApplySuggested: (index) {
                    setState(() {
                      _occurrences = [
                        for (final r in _occurrences)
                          if (r.index == index && r.suggestedStart != null)
                            r.copyWith(
                              start: r.suggestedStart,
                              end: r.suggestedStart!.add(
                                Duration(minutes: _durationMinutes),
                              ),
                              conflicts: const [],
                              clearSuggested: true,
                            )
                          else
                            r,
                      ];
                      _rebuildOccurrencesKeepingEdits();
                    });
                  },
                ),
                if (succeeded.isNotEmpty || failed.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  KitNotice(
                    title: failed.isEmpty
                        ? 'همهٔ ${studioFaNum(succeeded.length)} جلسه ثبت شد.'
                        : '${studioFaNum(succeeded.length)} جلسه ثبت شد · ${studioFaNum(failed.length)} مورد ناموفق',
                    message: failed.isEmpty
                        ? null
                        : failed
                            .map(
                              (f) =>
                                  '• ${DateHelper.toPersianDateTime(f.start)}: ${f.error ?? 'خطا'}',
                            )
                            .join('\n'),
                    tone: failed.isEmpty
                        ? KitNoticeTone.success
                        : KitNoticeTone.danger,
                  ),
                  if (failed.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: KitPrimaryButton(
                        label: 'تلاش مجدد برای موارد ناموفق',
                        onPressed: _retryFailed,
                      ),
                    ),
                  ],
                ],
                if (_formError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _formError!,
                    style: AdminText.ts(
                      AdminText.caption,
                      FontWeight.w600,
                      AdminTokens.red,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _rebuildOccurrencesKeepingEdits() {
    final busy = <PlanningTimeRange>[];
    final leave = <PlanningTimeRange>[];
    final roomBusy = <PlanningTimeRange>[];
    for (final a in widget.feed.appointments) {
      final s = studioParseLocal(a.startAt);
      final e = studioParseLocal(a.endAt);
      if (s == null || e == null) continue;
      if (a.providerId == _providerId) {
        busy.add(PlanningTimeRange(start: s, end: e));
      }
      if (_roomId > 0 && a.resourceId == _roomId) {
        roomBusy.add(PlanningTimeRange(start: s, end: e));
      }
    }
    for (final b in widget.feed.blocks) {
      if (b.ownerType != 'provider' || b.ownerId != _providerId) continue;
      final s = studioParseLocal(b.startAt);
      final e = studioParseLocal(b.endAt);
      if (s == null || e == null) continue;
      leave.add(PlanningTimeRange(start: s, end: e));
    }
    final expandedFree = <DateTime>[
      for (final f in _freeStarts) ...[
        for (var w = 0; w < _repeatCount + 4; w++)
          f.add(Duration(days: 7 * w)),
      ],
    ]..sort();
    setState(() {
      _occurrences = planningAnnotateConflicts(
        rows: _occurrences,
        leaveRanges: leave,
        busyRanges: busy,
        roomBusyRanges: roomBusy,
        freeSlotStarts: expandedFree,
        bufferMinutes: widget.feed.bufferMinutes,
        checkRoom: _mode == 'in_person' && _roomId > 0,
      );
    });
  }
}

class _StepStrip extends StatelessWidget {
  const _StepStrip({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < _stepTitles.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: 6),
                color: step >= i ? AdminTokens.green : AdminTokens.border,
              ),
            ),
          _chip(i),
        ],
      ],
    );
  }

  Widget _chip(int index) {
    final active = step == index;
    final done = step > index;
    final color = active
        ? AdminTokens.blue
        : done
            ? AdminTokens.green
            : AdminTokens.muted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: active || done ? color : AdminTokens.hoverPale,
            shape: BoxShape.circle,
          ),
          child: Icon(
            done ? Icons.check_rounded : Icons.circle_rounded,
            size: done ? 14 : 8,
            color: active || done ? Colors.white : AdminTokens.muted,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          _stepTitles[index],
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 12,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _WaitlistChip extends StatelessWidget {
  const _WaitlistChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AdminTokens.bluePale : AdminTokens.hoverPale,
      borderRadius: BorderRadius.circular(AdminTokens.radiusPill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AdminTokens.radiusPill),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AdminTokens.radiusPill),
            border: Border.all(
              color: selected
                  ? AdminTokens.blue.withValues(alpha: 0.4)
                  : AdminTokens.border,
            ),
          ),
          child: Text(
            label,
            style: AdminText.ts(
              12,
              FontWeight.w700,
              selected ? AdminTokens.blue : AdminTokens.muted,
            ),
          ),
        ),
      ),
    );
  }
}

class _SlotLegend extends StatelessWidget {
  const _SlotLegend();

  @override
  Widget build(BuildContext context) {
    Widget item(Color color, String label) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
              border: Border.all(color: AdminTokens.border),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: AdminText.ts(11.5, FontWeight.w600, AdminTokens.muted),
          ),
        ],
      );
    }

    return Wrap(
      spacing: 12,
      runSpacing: 6,
      children: [
        item(const Color(0xFFE8F5E9), 'آزاد'),
        item(const Color(0xFFFFEBEE), 'اشغال'),
        item(const Color(0xFFFFF3E0), 'مرخصی'),
        item(const Color(0xFFF5F5F5), 'خارج از شیفت'),
        item(AdminTokens.bluePale, 'انتخاب‌شده'),
      ],
    );
  }
}

/// شبکهٔ اسلات هفتگی — قابل تست در ویجت‌تست.
class PlanningSlotGrid extends StatelessWidget {
  const PlanningSlotGrid({
    super.key,
    required this.weekStart,
    required this.cells,
    required this.onToggle,
  });

  final DateTime weekStart;
  final List<PlanningGridCell> cells;
  final ValueChanged<PlanningGridCell> onToggle;

  @override
  Widget build(BuildContext context) {
    final byDay = <int, List<PlanningGridCell>>{};
    for (final c in cells) {
      final di = studioDateOnly(c.start).difference(studioDateOnly(weekStart)).inDays;
      if (di < 0 || di > 6) continue;
      (byDay[di] ??= []).add(c);
    }

    return Column(
      children: [
        Row(
          children: [
            const SizedBox(width: 44),
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Text(
                  _planningWeekdayLabels[i],
                  textAlign: TextAlign.center,
                  style: AdminText.ts(11, FontWeight.w700, AdminTokens.muted),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 280,
          child: ListView.builder(
            itemCount: (studioGridEndHour - studioGridStartHour) *
                (60 ~/ studioSlotMinutes),
            itemBuilder: (ctx, row) {
              final minute =
                  studioGridStartHour * 60 + row * studioSlotMinutes;
              final hh = (minute ~/ 60).toString().padLeft(2, '0');
              final mm = (minute % 60).toString().padLeft(2, '0');
              return SizedBox(
                height: 28,
                child: Row(
                  children: [
                    SizedBox(
                      width: 44,
                      child: Text(
                        studioClock('$hh:$mm'),
                        style: AdminText.ts(
                          10,
                          FontWeight.w600,
                          AdminTokens.muted,
                        ),
                      ),
                    ),
                    for (var d = 0; d < 7; d++)
                      Expanded(
                        child: () {
                          final dayCells = byDay[d] ?? const [];
                          PlanningGridCell? cell;
                          for (final c in dayCells) {
                            if (c.start.hour * 60 + c.start.minute == minute) {
                              cell = c;
                              break;
                            }
                          }
                          if (cell == null) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.all(1),
                            child: PlanningSlotCell(
                              cell: cell,
                              onTap: cell.isSelectable || cell.selected
                                  ? () => onToggle(cell!)
                                  : null,
                            ),
                          );
                        }(),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class PlanningSlotCell extends StatelessWidget {
  const PlanningSlotCell({
    super.key,
    required this.cell,
    this.onTap,
  });

  final PlanningGridCell cell;
  final VoidCallback? onTap;

  Color get _fill {
    if (cell.selected) return AdminTokens.bluePale;
    return switch (cell.kind) {
      PlanningCellKind.free => const Color(0xFFE8F5E9),
      PlanningCellKind.busy => const Color(0xFFFFEBEE),
      PlanningCellKind.leave => const Color(0xFFFFF3E0),
      PlanningCellKind.outsideShift => const Color(0xFFF5F5F5),
      PlanningCellKind.occupied => const Color(0xFFEEEEEE),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _fill,
      borderRadius: BorderRadius.circular(4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: cell.selected
                  ? AdminTokens.blue
                  : AdminTokens.border.withValues(alpha: 0.6),
            ),
          ),
        ),
      ),
    );
  }
}

/// فهرست رخدادها با تداخل — قابل تست در ویجت‌تست.
class PlanningConflictList extends StatelessWidget {
  const PlanningConflictList({
    super.key,
    required this.rows,
    this.results = const [],
    this.onRemove,
    this.onEditTime,
    this.onApplySuggested,
  });

  final List<PlanningOccurrence> rows;
  final List<PlanningCreateResult> results;
  final ValueChanged<int>? onRemove;
  final ValueChanged<int>? onEditTime;
  final ValueChanged<int>? onApplySuggested;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return const KitNotice(
        title: 'جلسه‌ای برای ثبت نیست.',
        tone: KitNoticeTone.info,
      );
    }
    return Column(
      children: [
        for (final row in rows)
          PlanningConflictRow(
            row: row,
            result: () {
              for (final r in results) {
                if (r.index == row.index) return r;
              }
              return null;
            }(),
            onRemove: onRemove == null ? null : () => onRemove!(row.index),
            onEditTime: onEditTime == null ? null : () => onEditTime!(row.index),
            onApplySuggested: onApplySuggested == null ||
                    row.suggestedStart == null
                ? null
                : () => onApplySuggested!(row.index),
          ),
      ],
    );
  }
}

class PlanningConflictRow extends StatelessWidget {
  const PlanningConflictRow({
    super.key,
    required this.row,
    this.result,
    this.onRemove,
    this.onEditTime,
    this.onApplySuggested,
  });

  final PlanningOccurrence row;
  final PlanningCreateResult? result;
  final VoidCallback? onRemove;
  final VoidCallback? onEditTime;
  final VoidCallback? onApplySuggested;

  @override
  Widget build(BuildContext context) {
    final ok = result?.ok == true;
    final fail = result != null && !result!.ok;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: ok
            ? const Color(0xFFE8F5E9)
            : row.hasConflict || fail
                ? const Color(0xFFFFF8E1)
                : AdminTokens.hoverPale,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AdminTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'جلسه ${studioFaNum(row.index + 1)} · ${DateHelper.toPersianDateTime(row.start)}',
                  style: AdminText.ts(12.5, FontWeight.w700, AdminTokens.ink),
                ),
              ),
              if (onEditTime != null)
                IconButton(
                  tooltip: 'ویرایش زمان',
                  onPressed: onEditTime,
                  icon: const Icon(Icons.edit_calendar_outlined, size: 18),
                ),
              if (onRemove != null)
                IconButton(
                  tooltip: 'حذف',
                  onPressed: onRemove,
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
            ],
          ),
          if (row.hasConflict) ...[
            const SizedBox(height: 4),
            Text(
              row.conflicts.map(planningConflictLabel).join(' · '),
              style: AdminText.ts(12, FontWeight.w600, AdminTokens.red),
            ),
          ],
          if (fail && result?.error != null) ...[
            const SizedBox(height: 4),
            Text(
              result!.error!,
              style: AdminText.ts(12, FontWeight.w600, AdminTokens.red),
            ),
          ],
          if (ok) ...[
            const SizedBox(height: 4),
            Text(
              'ثبت شد',
              style: AdminText.ts(12, FontWeight.w700, AdminTokens.green),
            ),
          ],
          if (row.suggestedStart != null && onApplySuggested != null) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onApplySuggested,
                child: Text(
                  'پیشنهاد: ${DateHelper.toPersianDateTime(row.suggestedStart!)}',
                  style: AdminText.ts(12, FontWeight.w700, AdminTokens.blue),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
