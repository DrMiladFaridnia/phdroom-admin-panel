// دفتر زمان — کنترلر دادهٔ تقویم شعبه و منابع.

import 'dart:async';

import 'package:access_actions/access_actions.dart';
import 'package:booking/booking.dart';
import 'package:centers/centers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:group_events/group_events.dart';
import 'package:online_meetings/online_meetings.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:resources/resources.dart';
import 'package:scheduling/scheduling.dart';
import 'package:service_catalog/service_catalog.dart';
import 'package:service_sessions/service_sessions.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:waitlist/waitlist.dart';

import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/auto_plan_start_dialog.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/branch_calendar_app_shell.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/branch_calendar_desktop_shell.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/calendar_sync_provider.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/planning_wizard_dialog.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_calendar_layout.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_dialogs.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_left_inspector.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_models.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_visuals.dart';

class BranchCalendarStudioView extends ConsumerStatefulWidget {
  const BranchCalendarStudioView({
    super.key,
    this.appLayout = false,
    this.sharedBranchId,
    this.onSharedBranchChanged,
    this.hideInlineBranchPicker = false,
  });

  /// چیدمان اپ (موبایل / مرورگر باریک) — نه فشرده‌سازی دسکتاپ.
  final bool appLayout;

  /// شعبهٔ مشترک هدر فضای عملیات. null یعنی همه شعب / آنلاین.
  final int? sharedBranchId;
  final ValueChanged<int?>? onSharedBranchChanged;

  /// انتخابگر شعبهٔ داخل تقویم پنهان می‌شود و هدر فضای عملیات آن را نگه می‌دارد.
  final bool hideInlineBranchPicker;

  @override
  ConsumerState<BranchCalendarStudioView> createState() =>
      _BranchCalendarStudioViewState();
}

class _BranchCalendarStudioViewState extends ConsumerState<BranchCalendarStudioView>
    with WidgetsBindingObserver {
  CenterProvider? _center;
  int _gen = 0;
  int _sideGen = 0;
  bool _loading = true;
  bool _hasLoaded = false;
  bool _sideBusy = false;
  bool _branchReady = false;
  bool _sidecarReady = false;
  bool _appActive = true;
  String _error = '';
  String? _feedVersion;
  DateTime _anchor = studioSelectedDay();
  StudioViewMode _view = StudioViewMode.day;
  StudioAxis _axis = StudioAxis.counselor;
  int? _branchId;
  int _buffer = 0;

  List<BranchData> _branches = const [];
  List<ProviderSummary> _providers = const [];
  List<ClientSummary> _clients = const [];
  List<ServiceData> _services = const [];
  List<ResourceData> _resources = const [];
  List<ResourceTypeData> _types = const [];
  List<ResourcePoolData> _pools = const [];
  List<WaitlistEntryData> _waitlist = const [];
  CalendarFeedData _feed = CalendarFeedData.empty;
  StudioSelection? _selection;
  List<ResourceData> _freeRooms = const [];
  int? _suggestedRoomId;
  GroupEventData? _workshop;
  final Set<int> _hiddenProviders = {};

  Timer? _pollTimer;
  Timer? _sidecarTimer;
  Timer? _softDebounce;

  static const _pollEvery = Duration(seconds: 15);
  static const _sidecarEvery = Duration(minutes: 2);
  static const _softDebounceFor = Duration(milliseconds: 400);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _center = p.Provider.of<CenterProvider>(context, listen: false);
      _center!.addListener(_onCenter);
      _load();
      _startTimers();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _sidecarTimer?.cancel();
    _softDebounce?.cancel();
    _center?.removeListener(_onCenter);
    super.dispose();
  }

  /// Soft feed reloads coalesce so rapid bumps/polls don’t fight each other.
  void _queueSoftFeedReload() {
    _softDebounce?.cancel();
    _softDebounce = Timer(_softDebounceFor, () {
      if (!mounted) return;
      unawaited(_load(soft: true, feedOnly: true));
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    _appActive = active;
    if (active) {
      unawaited(_checkFeedVersion());
    }
  }

  void _startTimers() {
    _pollTimer?.cancel();
    _sidecarTimer?.cancel();
    _pollTimer = Timer.periodic(_pollEvery, (_) {
      if (!mounted || !_appActive) return;
      if (!_tabVisible) return;
      unawaited(_checkFeedVersion());
    });
    _sidecarTimer = Timer.periodic(_sidecarEvery, (_) {
      if (!mounted || !_appActive) return;
      if (!_tabVisible) return;
      unawaited(_load(soft: true, forceSidecar: true, feedOnly: false));
    });
  }

  bool get _tabVisible => TickerMode.valuesOf(context).enabled;

  void _bumpSync() => ref.read(calendarSyncProvider.notifier).bump();

  String _isoLocal(DateTime dt) {
    final l = dt.toLocal();
    final y = l.year.toString().padLeft(4, '0');
    final m = l.month.toString().padLeft(2, '0');
    final d = l.day.toString().padLeft(2, '0');
    final hh = l.hour.toString().padLeft(2, '0');
    final mm = l.minute.toString().padLeft(2, '0');
    final ss = l.second.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm:$ss';
  }

  void _patchAppointmentLocally(
    int id, {
    String? startAt,
    String? endAt,
    int? providerId,
    int? resourceId,
    String? status,
    String? attendance,
    bool remove = false,
  }) {
    final next = <CalendarAppointmentItem>[];
    for (final row in _feed.appointments) {
      if (row.id != id) {
        next.add(row);
        continue;
      }
      if (remove) continue;
      next.add(
        row.copyWith(
          startAt: startAt,
          endAt: endAt,
          providerId: providerId,
          resourceId: resourceId,
          status: status,
          attendance: attendance,
        ),
      );
    }
    setState(() => _feed = _feed.copyWith(appointments: next));
  }

  bool get _usesSharedBranch =>
      widget.hideInlineBranchPicker || widget.onSharedBranchChanged != null;

  int? _normalizeBranch(int? id) {
    if (id == null || id == studioAllBranches) return null;
    return id;
  }

  void _onBranchPicked(int? id) {
    final next = _normalizeBranch(id);
    setState(() => _branchId = next);
    widget.onSharedBranchChanged?.call(next);
    _feedVersion = null;
    _load(soft: _hasLoaded, forceSidecar: true);
  }

  @override
  void didUpdateWidget(covariant BranchCalendarStudioView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_usesSharedBranch) return;
    final next = _normalizeBranch(widget.sharedBranchId);
    final prev = _normalizeBranch(oldWidget.sharedBranchId);
    if (next == prev || next == _branchId) return;
    _branchId = next;
    _branchReady = true;
    _feedVersion = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _load(soft: _hasLoaded, forceSidecar: true);
    });
  }

  void _onCenter() {
    final center = _center;
    if (center == null || !mounted) return;
    _branchReady = false;
    _sidecarReady = false;
    _feedVersion = null;
    _branchId = _usesSharedBranch ? _normalizeBranch(widget.sharedBranchId) : null;
    _load(forceSidecar: true);
  }

  CenterProvider get _scope {
    // Heal desync: sidebar «مرکز فعال: تابان» while CenterProvider still -1.
    resolveAndSyncCenterScope(context);
    return _center ?? p.Provider.of<CenterProvider>(context, listen: false);
  }

  Future<T> _soft<T>(Future<T> future, T fallback) async {
    try {
      return await future;
    } catch (_) {
      return fallback;
    }
  }

  Future<void> _checkFeedVersion() async {
    final scope = _scope;
    if (scope.centerId <= 0 || !_hasLoaded) return;
    try {
      final range = studioFeedRange(_anchor);
      final version =
          await ref.read(schedulingRepositoryProvider).getCalendarFeedVersion(
                centerId: scope.centerId,
                regionId: scope.regionId,
                dateFrom: studioIsoDate(range.$1),
                dateTo: studioIsoDate(range.$2),
                branchId: _branchId,
              );
      if (!mounted) return;
      if (_feedVersion == null) {
        _feedVersion = version;
        return;
      }
      if (version == _feedVersion) return;
      _feedVersion = version;
      _queueSoftFeedReload();
    } catch (_) {
      // Poll failures stay silent; next tick or bump retries.
    }
  }

  Future<void> _load({
    bool soft = false,
    bool feedOnly = false,
    bool forceSidecar = false,
  }) async {
    final gen = ++_gen;
    final showSkeleton = !soft && !_hasLoaded;
    if (mounted) {
      setState(() {
        if (showSkeleton) _loading = true;
        if (!soft) _error = '';
      });
    }
    final scope = _scope;
    if (scope.centerId <= 0) {
      if (!mounted || gen != _gen) return;
      setState(() {
        _loading = false;
        _error = 'مرکز را انتخاب کنید';
      });
      return;
    }
    try {
      final needSidecar =
          forceSidecar || !_sidecarReady || (!feedOnly && !soft);
      List<BranchData> branches = _branches;
      if (needSidecar || branches.isEmpty) {
        branches = await ref.read(centersRepositoryProvider).listBranches(
              centerId: scope.centerId,
              regionId: scope.regionId,
            );
      }
      if (!mounted || gen != _gen) return;
      if (!_branchReady) {
        if (_usesSharedBranch) {
          _branchId = _normalizeBranch(widget.sharedBranchId);
        } else {
          final active = branches.where((b) => b.isActive).toList();
          if (active.length == 1) _branchId = active.first.id;
        }
        _branchReady = true;
      }
      final range = studioFeedRange(_anchor);
      final branch = _branchId;
      final repo = ref.read(schedulingRepositoryProvider);
      final feedFuture = repo.listCalendarFeed(
        centerId: scope.centerId,
        regionId: scope.regionId,
        dateFrom: studioIsoDate(range.$1),
        dateTo: studioIsoDate(range.$2),
        branchId: branch,
        includeOnline: true,
      );

      Future<SchedulingSettingsData>? settingsFuture;
      Future<List<ProviderSummary>>? providersFuture;
      Future<List<ClientSummary>>? clientsFuture;
      Future<List<ServiceData>>? servicesFuture;
      Future<List<ResourceData>>? resourcesFuture;
      Future<List<ResourceTypeData>>? typesFuture;
      Future<List<ResourcePoolData>>? poolsFuture;
      Future<List<WaitlistEntryData>>? waitFuture;

      if (needSidecar) {
        settingsFuture = _soft(
          repo.getSchedulingSettings(
            centerId: scope.centerId,
            regionId: scope.regionId,
          ),
          const SchedulingSettingsData(
            interSessionBufferMinutes: 0,
            defaultRoomAutoAllocate: true,
            workingHours: <String, dynamic>{},
            maxDailySessions: 0,
          ),
        );
        providersFuture = _soft(
          ref.read(profilesRepositoryProvider).listProviders(
                centerId: scope.centerId,
                regionId: scope.regionId,
              ),
          <ProviderSummary>[],
        );
        clientsFuture = _soft(
          ref.read(profilesRepositoryProvider).listClients(
                centerId: scope.centerId,
                regionId: scope.regionId,
              ),
          <ClientSummary>[],
        );
        servicesFuture = _soft(
          ref.read(serviceCatalogRepositoryProvider).listServices(
                centerId: scope.centerId,
                regionId: scope.regionId,
              ),
          <ServiceData>[],
        );
        resourcesFuture = _soft(
          ref.read(resourcesRepositoryProvider).listResources(
                centerId: scope.centerId,
                regionId: scope.regionId,
                branchId: branch,
              ),
          <ResourceData>[],
        );
        typesFuture = _soft(
          ref.read(resourcesRepositoryProvider).listTypes(
                centerId: scope.centerId,
                regionId: scope.regionId,
              ),
          <ResourceTypeData>[],
        );
        poolsFuture = _soft(
          ref.read(resourcesRepositoryProvider).listPools(
                centerId: scope.centerId,
                regionId: scope.regionId,
              ),
          <ResourcePoolData>[],
        );
        waitFuture = _soft(
          ref.read(waitlistRepositoryProvider).listEntries(
                centerId: scope.centerId,
                regionId: scope.regionId,
                status: 'waiting',
              ),
          <WaitlistEntryData>[],
        );
      }

      final feed = await feedFuture;
      if (!mounted || gen != _gen) return;

      SchedulingSettingsData? settings;
      List<ProviderSummary>? providers;
      List<ClientSummary>? clients;
      List<ServiceData>? services;
      List<ResourceData>? resources;
      List<ResourceTypeData>? types;
      List<ResourcePoolData>? pools;
      List<WaitlistEntryData>? waiting;
      if (needSidecar) {
        settings = await settingsFuture;
        providers = await providersFuture;
        clients = await clientsFuture;
        services = await servicesFuture;
        resources = await resourcesFuture;
        types = await typesFuture;
        pools = await poolsFuture;
        waiting = await waitFuture;
      }
      if (!mounted || gen != _gen) return;

      setState(() {
        _branches = branches;
        _feed = feed;
        if (settings != null) {
          _buffer = settings.interSessionBufferMinutes > 0
              ? settings.interSessionBufferMinutes
              : feed.bufferMinutes;
        } else if (_buffer <= 0 && feed.bufferMinutes > 0) {
          _buffer = feed.bufferMinutes;
        }
        if (providers != null) _providers = providers;
        if (clients != null) _clients = clients;
        if (services != null) _services = services;
        if (resources != null) _resources = resources;
        if (types != null) _types = types;
        if (pools != null) _pools = pools;
        if (waiting != null) {
          _waitlist = waiting.where((e) => e.isWaiting || e.isOffered).toList();
        }
        if (needSidecar) _sidecarReady = true;
        _hasLoaded = true;
        _loading = false;
        _error = '';
        if (_selection != null && !_selectionStillThere(_selection!)) {
          _selection = null;
        }
      });
      unawaited(_refreshVersionToken());
      final selected = _selection;
      if (selected != null) await _loadSide(selected);
    } catch (e) {
      if (!mounted || gen != _gen) return;
      final msg = e is DioException ? e.friendlyMessage.trim() : e.toString().trim();
      setState(() {
        _loading = false;
        if (!_hasLoaded) {
          _error = msg.isEmpty ? 'خطا در دریافت تقویم' : msg;
        }
      });
      if (_hasLoaded && mounted) {
        ToastService().showError(
          context,
          msg.isEmpty ? 'به‌روزرسانی تقویم ناموفق بود' : msg,
        );
      }
    }
  }

  Future<void> _refreshVersionToken() async {
    final scope = _scope;
    if (scope.centerId <= 0) return;
    try {
      final range = studioFeedRange(_anchor);
      final version =
          await ref.read(schedulingRepositoryProvider).getCalendarFeedVersion(
                centerId: scope.centerId,
                regionId: scope.regionId,
                dateFrom: studioIsoDate(range.$1),
                dateTo: studioIsoDate(range.$2),
                branchId: _branchId,
              );
      if (mounted) _feedVersion = version;
    } catch (_) {}
  }

  bool _selectionStillThere(StudioSelection sel) {
    bool hit(String start, int id) => sel.id == id && sel.startAt == start;
    switch (sel.kind) {
      case 'appointment':
        return _feed.appointments.any((e) => hit(e.startAt, e.id));
      case 'workshop':
        return _feed.workshops.any((e) => hit(e.startAt, e.id));
      case 'block':
        return _feed.blocks.any((e) => hit(e.startAt, e.id));
      default:
        return false;
    }
  }

  List<ProviderSummary> get _branchProviders {
    return _providers.where((row) {
      if (_branchId == null) return true;
      if (row.branchIds.isEmpty) return true;
      return row.branchIds.contains(_branchId);
    }).toList();
  }

  List<ResourceData> get _branchResources {
    return _resources.where((row) {
      if (!row.isActive || row.nameCorrupted) return false;
      final name = row.name.trim();
      if (name.isEmpty) return false;
      var q = 0;
      for (final cu in name.codeUnits) {
        if (cu == 0x3F || cu == 0xFFFD) q++;
      }
      return !(q >= 3 && q * 2 >= name.length);
    }).toList();
  }

  Map<int, List<String>> get _poolTags {
    final map = <int, List<String>>{};
    for (final pool in _pools) {
      final name = pool.name.trim().isEmpty ? 'گروه منابع' : pool.name.trim();
      for (final id in pool.resourceIds) {
        map.putIfAbsent(id, () => []).add(name);
      }
    }
    return map;
  }

  void _shift(int dir) {
    setState(() {
      if (_view == StudioViewMode.month) {
        final j = Jalali.fromDateTime(_anchor);
        var month = j.month + dir;
        var year = j.year;
        while (month > 12) {
          month -= 12;
          year += 1;
        }
        while (month < 1) {
          month += 12;
          year -= 1;
        }
        final len = Jalali(year, month, 1).monthLength;
        final day = j.day > len ? len : j.day;
        _anchor = studioSelectedDay(Jalali(year, month, day).toDateTime());
      } else if (_view == StudioViewMode.week) {
        _anchor = studioSelectedDay(_anchor.add(Duration(days: 7 * dir)));
      } else {
        _anchor = studioSelectedDay(_anchor.add(Duration(days: dir)));
      }
    });
    _feedVersion = null;
    _load(soft: true, feedOnly: true);
  }

  Future<void> _pickDate() async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => JalaliDateTimePickerDialog(initial: _anchor, includeTime: false),
    );
    if (picked == null || !mounted) return;
    setState(() => _anchor = studioSelectedDay(picked));
    _feedVersion = null;
    await _load(soft: true, feedOnly: true);
  }

  String? _conflict({
    required DateTime start,
    required DateTime end,
    int? providerId,
    int? resourceId,
    int? ignoreAppointmentId,
  }) {
    for (final item in _feed.appointments) {
      if (item.id == ignoreAppointmentId) continue;
      final a = studioParseLocal(item.startAt);
      final b = studioParseLocal(item.endAt);
      if (a == null || b == null) continue;
      final sameProvider =
          providerId != null && providerId > 0 && item.providerId == providerId;
      final sameRoom = resourceId != null &&
          resourceId > 0 &&
          item.resourceId == resourceId &&
          item.mode != 'online';
      if (!sameProvider && !sameRoom) continue;
      if (studioRangesOverlap(start, end, a, b, bufferMinutes: _buffer)) {
        final who = studioClientName(_clients, item.clientId, fallback: item.clientName);
        return 'تداخل با نوبت $who';
      }
    }
    for (final item in _feed.workshops) {
      final a = studioParseLocal(item.startAt);
      final b = studioParseLocal(item.endAt);
      if (a == null || b == null) continue;
      final sameProvider =
          providerId != null && providerId > 0 && item.providerId == providerId;
      final sameRoom = resourceId != null && resourceId > 0 && item.resourceId == resourceId;
      if (!sameProvider && !sameRoom) continue;
      if (studioRangesOverlap(start, end, a, b, bufferMinutes: _buffer)) {
        return 'تداخل با کلاس ${item.title}';
      }
    }
    for (final block in _feed.blocks) {
      final a = studioParseLocal(block.startAt);
      final b = studioParseLocal(block.endAt);
      if (a == null || b == null) continue;
      final hitProvider =
          providerId != null && block.ownerType == 'provider' && block.ownerId == providerId;
      final hitRoom =
          resourceId != null && block.ownerType == 'resource' && block.ownerId == resourceId;
      if (!hitProvider && !hitRoom) continue;
      if (studioRangesOverlap(start, end, a, b)) {
        return 'این بازه مسدود یا مرخصی است';
      }
    }
    return null;
  }

  bool _watchCanManageBooking() => ref.canAction(BookingActions.manage);

  bool _watchCanManageWorkshops() => ref.canAction(GroupEventsActions.manage);

  bool _watchCanManageResources() => ref.canAction(ResourcesActions.manage);

  bool _watchCanManageScheduling() => ref.canAction(SchedulingActions.manage);

  bool _watchCanRegisterWorkshops() => ref.canAnyAction([
        GroupEventsActions.register,
        GroupEventsActions.manage,
      ]);

  bool _readCanManageBooking() => ref.readCanAction(BookingActions.manage);

  bool _readCanManageWorkshops() =>
      ref.readCanAction(GroupEventsActions.manage);

  bool _readCanManageResources() =>
      ref.readCanAction(ResourcesActions.manage);

  bool _readCanManageScheduling() =>
      ref.readCanAction(SchedulingActions.manage);

  bool _readCanRegisterWorkshops() => ref.readCanAnyAction([
        GroupEventsActions.register,
        GroupEventsActions.manage,
      ]);

  int _snapStepForAppointment(CalendarAppointmentItem item) {
    for (final s in _services) {
      if (s.id == item.serviceId) {
        return studioResolveSnapStep(serviceStepMinutes: s.durationMinutes);
      }
    }
    return studioDragSnapMinutes;
  }

  Future<void> _reschedule(
    CalendarAppointmentItem item, {
    required DateTime start,
    required DateTime end,
    int? providerId,
    int? resourceId,
  }) async {
    if (!_readCanManageBooking()) return;
    final step = _snapStepForAppointment(item);
    final snappedStart = studioSnapDateTime(start, step: step);
    var snappedEnd = studioSnapDateTime(end, step: step);
    if (!snappedEnd.isAfter(snappedStart.add(const Duration(minutes: 15)))) {
      snappedEnd = snappedStart.add(const Duration(minutes: 15));
    }
    final conflict = _conflict(
      start: snappedStart,
      end: snappedEnd,
      providerId: providerId ?? item.providerId,
      resourceId: resourceId ?? item.resourceId,
      ignoreAppointmentId: item.id,
    );
    if (conflict != null) {
      ToastService().showError(context, conflict);
      return;
    }
    final previous = _feed;
    _patchAppointmentLocally(
      item.id,
      startAt: _isoLocal(snappedStart),
      endAt: _isoLocal(snappedEnd),
      providerId: providerId,
      resourceId: resourceId,
    );
    try {
      final scope = _scope;
      await ref.read(serviceSessionsRepositoryProvider).reschedule(
            item.id,
            startAtIso: snappedStart.toUtc().toIso8601String(),
            endAtIso: snappedEnd.toUtc().toIso8601String(),
            providerId: providerId,
            resourceId: resourceId,
            centerId: scope.centerId,
            regionId: scope.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'نوبت جابه‌جا شد');
      _bumpSync();
    } catch (e) {
      if (!mounted) return;
      // Optimistic rollback — AnimatedPositioned on cards eases back.
      setState(() => _feed = previous);
      final msg = e is DioException ? e.friendlyMessage.trim() : e.toString().trim();
      ToastService().showError(
        context,
        msg.isEmpty ? 'تداخل زمان یا خطای تغییر نوبت' : msg,
      );
    }
  }

  Future<void> _onDrop(StudioDragData data, DateTime start, StudioColumn column) async {
    if (!_readCanManageBooking()) return;
    final waiting = data.waitlist;
    if (waiting != null) {
      final providerId = waiting.providerId ??
          (column.kind == 'provider' && column.id > 0 ? column.id : null);
      final resourceId = column.kind == 'resource' && column.id > 0 ? column.id : null;
      final ok = await showStudioAppointmentDialog(
        context: context,
        ref: ref,
        start: start,
        end: start.add(const Duration(minutes: 50)),
        providerId: providerId,
        clientId: waiting.clientId,
        serviceId: waiting.serviceId,
        resourceId: resourceId,
        branchId: _branchId,
        clients: _clients,
        providers: _branchProviders,
        services: _services,
        rooms: _branchResources.where(studioRoomLike).toList(),
      );
      if (ok && mounted) {
        ToastService().showSuccess(context, 'نوبت ثبت شد');
        _bumpSync();
      }
      return;
    }
    final item = data.appointment;
    if (item == null) {
      ToastService().showError(context, 'جابه‌جایی کلاس و مسدودسازی از روی کارت نوبت انجام می‌شود');
      return;
    }
    final oldStart = studioParseLocal(item.startAt);
    final oldEnd = studioParseLocal(item.endAt);
    if (oldStart == null || oldEnd == null) return;
    final end = start.add(oldEnd.difference(oldStart));
    int? providerId;
    int? resourceId;
    if (column.kind == 'provider' && column.id > 0) providerId = column.id;
    if (column.kind == 'resource' && column.id > 0) resourceId = column.id;
    await _reschedule(
      item,
      start: start,
      end: end,
      providerId: providerId,
      resourceId: resourceId,
    );
  }

  Future<void> _onResize(CalendarAppointmentItem item, DateTime newEnd) async {
    if (!_readCanManageBooking()) return;
    final start = studioParseLocal(item.startAt);
    if (start == null) return;
    await _reschedule(item, start: start, end: newEnd);
  }

  bool _readCanRunPlan() => ref.readCanAction(SchedulingActions.planRun);

  bool _watchCanRunPlan() => ref.canAction(SchedulingActions.planRun);

  Future<void> _onCreate(
    String kind,
    DateTime start,
    DateTime end,
    StudioColumn column,
  ) async {
    if (kind == 'workshop') {
      if (!_readCanManageWorkshops()) return;
    } else if (kind == 'block') {
      if (!_readCanManageBooking() && !_readCanManageScheduling()) return;
    } else if (kind == 'plan') {
      if (!_readCanRunPlan()) {
        if (mounted) {
          ToastService().showError(
            context,
            'مجوز اجرای برنامه‌ریزی خودکار را ندارید',
          );
        }
        return;
      }
    } else if (kind == 'manual_plan') {
      if (!_readCanManageBooking() && !_readCanRunPlan()) {
        if (mounted) {
          ToastService().showError(
            context,
            'برای رزرو دستی به مجوز نوبت‌دهی یا برنامه‌ریزی نیاز است',
          );
        }
        return;
      }
    } else if (!_readCanManageBooking()) {
      return;
    }
    final providerId = column.kind == 'provider' && column.id > 0 ? column.id : null;
    final resourceId = column.kind == 'resource' && column.id > 0 ? column.id : null;
    final rooms = _branchResources.where(studioRoomLike).toList();
    var ok = false;
    if (kind == 'plan') {
      ok = await showAutoPlanStartDialog(
        context: context,
        ref: ref,
        branches: _branches,
        clients: _clients,
        providers: _branchProviders,
        services: _services,
        rooms: rooms.isEmpty ? _branchResources : rooms,
        branchId: _branchId,
        weekAnchor: start,
      );
    } else if (kind == 'manual_plan') {
      ok = await showPlanningWizardDialog(
        context: context,
        ref: ref,
        clients: _clients,
        providers: _branchProviders,
        services: _services,
        branches: _branches,
        rooms: rooms.isEmpty ? _branchResources : rooms,
        waitlist: _waitlist,
        feed: _feed,
        branchId: _branchId,
        weekAnchor: start,
      );
    } else if (kind == 'workshop') {
      ok = await showStudioWorkshopDialog(
        context: context,
        ref: ref,
        start: start,
        end: end,
        providerId: providerId,
        resourceId: resourceId,
        providers: _branchProviders,
        services: _services,
        rooms: rooms.isEmpty ? _branchResources : rooms,
        branches: _branches,
      );
    } else if (kind == 'block') {
      ok = await showStudioBlockDialog(
        context: context,
        ref: ref,
        start: start,
        end: end,
        providerId: providerId,
        resourceId: resourceId,
        branchId: _branchId,
        providers: _branchProviders,
        resources: _branchResources,
        appointments: _feed.appointments,
        clients: _clients,
        services: _services,
        pools: _pools,
        branches: _branches,
      );
    } else {
      ok = await showStudioAppointmentDialog(
        context: context,
        ref: ref,
        start: start,
        end: end,
        providerId: providerId,
        resourceId: resourceId,
        branchId: _branchId,
        clients: _clients,
        providers: _branchProviders,
        services: _services,
        rooms: rooms.isEmpty ? _branchResources : rooms,
      );
    }
    if (ok && mounted) {
      ToastService().showSuccess(context, 'ثبت شد');
      _bumpSync();
    }
  }

  Future<void> _openSettings() async {
    await showStudioSettingsDialog(context: context, ref: ref);
    if (!mounted) return;
    await _load(soft: true, forceSidecar: true);
    _bumpSync();
  }

  Future<void> _editProvider(ProviderSummary provider) async {
    if (!_readCanManageScheduling()) return;
    final ok = await showStudioShiftDialog(
      context: context,
      ref: ref,
      provider: provider,
      anchor: _anchor,
      appointments: _feed.appointments,
      clients: _clients,
      services: _services,
    );
    if (ok && mounted) {
      ToastService().showSuccess(context, 'زمان‌بندی مشاور ذخیره شد');
      _bumpSync();
    }
  }

  Future<void> _createResource() async {
    if (!_readCanManageResources()) return;
    final ok = await showStudioResourceDialog(
      context: context,
      ref: ref,
      types: _types,
      branches: _branches,
      branchId: _branchId,
    );
    if (ok && mounted) {
      ToastService().showSuccess(context, 'منبع ثبت شد');
      await _load(soft: true, forceSidecar: true);
      _bumpSync();
    }
  }

  void _select(StudioSelection sel) {
    setState(() => _selection = sel);
    _loadSide(sel);
    if (widget.appLayout && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _openAppInspector();
      });
    }
  }

  Future<void> _openAppInspector() async {
    final selected = _selection;
    if (selected == null || !mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.86,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: StudioVisuals.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Expanded(
                  child: StudioLeftInspector(
                    collapsed: false,
                    expandWidth: true,
                    onToggle: () {},
                    selection: selected,
                    feed: _feed,
                    clients: _clients,
                    providers: _providers,
                    services: _services,
                    resources: _resources,
                    freeRooms: _freeRooms,
                    suggestedRoomId: _suggestedRoomId,
                    workshop: _workshop,
                    busy: _sideBusy,
                    onClose: () => Navigator.pop(ctx),
                    onRoom: _readCanManageBooking()
                        ? (id) async {
                            await _changeRoom(id);
                            if (ctx.mounted) Navigator.pop(ctx);
                          }
                        : null,
                    onOnline: _readCanManageBooking()
                        ? () async {
                            await _openOnline();
                            if (ctx.mounted) Navigator.pop(ctx);
                          }
                        : null,
                    onAttendance: _readCanManageBooking()
                        ? (v) async {
                            await _setAttendance(v);
                            if (ctx.mounted) Navigator.pop(ctx);
                          }
                        : null,
                    onStatus: _readCanManageBooking()
                        ? (v) async {
                            await _setStatus(v);
                            if (ctx.mounted) Navigator.pop(ctx);
                          }
                        : null,
                    onOpenCase: () {
                      Navigator.pop(ctx);
                      _openCase();
                    },
                    onWorkshopAttendance:
                        (_readCanManageWorkshops() ||
                                _readCanRegisterWorkshops())
                            ? _workshopAttendance
                            : null,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (mounted) setState(() => _selection = null);
  }

  CalendarAppointmentItem? get _selectedAppointment {
    final sel = _selection;
    if (sel == null || sel.kind != 'appointment') return null;
    for (final item in _feed.appointments) {
      if (item.id == sel.id && item.startAt == sel.startAt) return item;
    }
    return null;
  }

  Future<void> _loadSide(StudioSelection sel) async {
    final gen = ++_sideGen;
    setState(() {
      _sideBusy = true;
      _freeRooms = const [];
      _suggestedRoomId = null;
      _workshop = null;
    });
    final scope = _scope;
    try {
      if (sel.kind == 'appointment') {
        final item = _selectedAppointment;
        if (item != null && item.endAt.isNotEmpty) {
          final poolIds = <int>[];
          for (final s in _services) {
            if (s.id == item.serviceId) {
              for (final req in s.resourceRequirements) {
                if (req.resourceGroupId > 0) {
                  poolIds.add(req.resourceGroupId);
                }
              }
              final legacy = s.resourcePoolId;
              if (poolIds.isEmpty && legacy != null && legacy > 0) {
                poolIds.add(legacy);
              }
              break;
            }
          }
          final freeRows = <ResourceData>[];
          final seen = <int>{};
          int? suggested;
          if (poolIds.isEmpty) {
            // Incomplete service: no flat free-room list.
            if (!mounted || gen != _sideGen) return;
            setState(() {
              _freeRooms = const [];
              _suggestedRoomId = null;
              _sideBusy = false;
            });
            return;
          }
          for (final poolId in poolIds) {
            final free =
                await ref.read(resourcesRepositoryProvider).listFreeResources(
                      centerId: scope.centerId,
                      regionId: scope.regionId,
                      startAt: item.startAt,
                      endAt: item.endAt,
                      branchId: _branchId,
                      poolId: poolId,
                      suggest: true,
                    );
            for (final r in free.free) {
              if (r.isActive &&
                  !r.nameCorrupted &&
                  seen.add(r.id)) {
                freeRows.add(r);
              }
            }
            suggested ??= free.suggested?.id;
          }
          if (!mounted || gen != _sideGen) return;
          setState(() {
            _freeRooms = freeRows;
            _suggestedRoomId = suggested;
            _sideBusy = false;
          });
          return;
        }
      } else if (sel.kind == 'workshop') {
        final event = await ref.read(groupEventsRepositoryProvider).getEvent(
              sel.id,
              centerId: scope.centerId,
              regionId: scope.regionId,
            );
        if (!mounted || gen != _sideGen) return;
        setState(() {
          _workshop = event;
          _sideBusy = false;
        });
        return;
      }
    } catch (_) {}
    if (!mounted || gen != _sideGen) return;
    setState(() => _sideBusy = false);
  }

  Future<void> _setAttendance(String attendance) async {
    if (!_readCanManageBooking()) return;
    final item = _selectedAppointment;
    if (item == null) return;
    if (!studioCanSetAttendanceStatus(item.status)) return;
    final previous = _feed;
    _patchAppointmentLocally(item.id, attendance: attendance);
    try {
      final scope = _scope;
      await ref.read(serviceSessionsRepositoryProvider).setAttendance(
            item.id,
            attendance,
            centerId: scope.centerId,
            regionId: scope.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'حضور ثبت شد');
      _bumpSync();
    } catch (e) {
      if (!mounted) return;
      setState(() => _feed = previous);
      final msg = e is DioException ? e.friendlyMessage.trim() : '';
      ToastService().showError(
        context,
        msg.isEmpty
            ? 'ثبت حضور ناموفق بود'
            : studioLocalizeStatusCodes(msg),
      );
    }
  }

  Future<void> _setStatus(String status) async {
    if (!_readCanManageBooking()) return;
    final item = _selectedAppointment;
    if (item == null) return;
    if (status == 'cancelled' && !studioCanCancelStatus(item.status)) return;
    if (status == 'documented' && !studioCanCompleteStatus(item.status)) return;
    final previous = _feed;
    if (status == 'cancelled') {
      _patchAppointmentLocally(item.id, remove: true);
      setState(() => _selection = null);
    } else {
      _patchAppointmentLocally(item.id, status: status);
    }
    try {
      final scope = _scope;
      await ref.read(serviceSessionsRepositoryProvider).reschedule(
            item.id,
            status: status,
            centerId: scope.centerId,
            regionId: scope.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(
        context,
        status == 'cancelled' ? 'نوبت لغو شد' : 'وضعیت جلسه به‌روز شد',
      );
      _bumpSync();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _feed = previous;
        if (status == 'cancelled') {
          _selection = StudioSelection(
            kind: 'appointment',
            id: item.id,
            startAt: item.startAt,
          );
        }
      });
      final msg = e is DioException ? e.friendlyMessage.trim() : '';
      ToastService().showError(
        context,
        msg.isEmpty
            ? 'تغییر وضعیت ناموفق بود'
            : studioLocalizeStatusCodes(msg),
      );
    }
  }

  Future<void> _changeRoom(int resourceId) async {
    if (!_readCanManageBooking()) return;
    final item = _selectedAppointment;
    if (item == null) return;
    final start = studioParseLocal(item.startAt);
    final end = studioParseLocal(item.endAt);
    if (start != null && end != null) {
      final conflict = _conflict(
        start: start,
        end: end,
        providerId: item.providerId,
        resourceId: resourceId,
        ignoreAppointmentId: item.id,
      );
      if (conflict != null) {
        ToastService().showError(context, conflict);
        return;
      }
    }
    final previous = _feed;
    _patchAppointmentLocally(item.id, resourceId: resourceId);
    try {
      final scope = _scope;
      await ref.read(serviceSessionsRepositoryProvider).reschedule(
            item.id,
            resourceId: resourceId,
            centerId: scope.centerId,
            regionId: scope.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'اتاق عوض شد');
      _bumpSync();
    } catch (e) {
      if (!mounted) return;
      setState(() => _feed = previous);
      final msg = e is DioException ? e.friendlyMessage.trim() : '';
      ToastService().showError(context, msg.isEmpty ? 'تغییر اتاق ناموفق بود' : msg);
    }
  }

  Future<void> _openOnline() async {
    if (!_readCanManageBooking()) return;
    final item = _selectedAppointment;
    if (item == null || item.mode != 'online') return;
    try {
      final scope = _scope;
      final room = await ref.read(onlineMeetingsRepositoryProvider).createRoom(
            sessionId: item.id,
            centerId: scope.centerId,
            regionId: scope.regionId,
          );
      if (!mounted) return;
      if (room.id <= 0) {
        ToastService().showSuccess(context, 'درخواست اتاق آنلاین ثبت شد');
        return;
      }
      context.push('/online-meetings/${room.id}');
    } catch (e) {
      if (!mounted) return;
      final msg = e is DioException ? e.friendlyMessage.trim() : '';
      ToastService().showError(
        context,
        msg.isEmpty ? 'ساخت اتاق آنلاین ناموفق بود' : msg,
      );
    }
  }

  void _openCase() {
    final item = _selectedAppointment;
    if (item == null) return;
    final caseId = item.caseId ?? 0;
    final clientId = item.clientId ?? 0;
    // «مراجعان و پرونده‌ها» hub — /clinical-cases/:id is menu-guarded → dashboard.
    if (caseId > 0 && clientId > 0) {
      context.push('/profiles/clients?clientId=$clientId&caseId=$caseId');
      return;
    }
    if (caseId > 0) {
      context.push('/profiles/clients?caseId=$caseId');
      return;
    }
    if (clientId > 0) {
      context.push('/profiles/clients/$clientId');
    }
  }

  Future<void> _workshopAttendance(int registrationId, bool present) async {
    if (!_readCanManageWorkshops() && !_readCanRegisterWorkshops()) return;
    try {
      final scope = _scope;
      await ref.read(groupEventsRepositoryProvider).setAttendance(
            registrationId,
            attendance: present ? 'present' : 'absent',
            centerId: scope.centerId,
            regionId: scope.regionId,
          );
      if (!mounted) return;
      final sel = _selection;
      if (sel != null) await _loadSide(sel);
      if (!mounted) return;
      ToastService().showSuccess(context, 'حضور کلاس ثبت شد');
    } catch (e) {
      if (!mounted) return;
      final msg = e is DioException ? e.friendlyMessage.trim() : '';
      ToastService().showError(context, msg.isEmpty ? 'ثبت حضور کلاس ناموفق بود' : msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(calendarSyncProvider, (prev, next) {
      if (prev == null || prev == next) return;
      _queueSoftFeedReload();
    });

    final selected = _selection;
    final canBook = _watchCanManageBooking();
    final canWorkshop = _watchCanManageWorkshops();
    final canResource = _watchCanManageResources();
    final canSchedule = _watchCanManageScheduling();
    final canRunPlan = _watchCanRunPlan();
    final canRegisterWorkshops = _watchCanRegisterWorkshops();
    final canMutateAppointments =
        canBook || canWorkshop || canSchedule || canRunPlan;
    void createKind(String kind) {
      final day = studioSelectedDay(_anchor);
      final start = DateTime(day.year, day.month, day.day, 9);
      _onCreate(
        kind,
        start,
        start.add(const Duration(minutes: 50)),
        const StudioColumn(id: 0, kind: 'provider', label: ''),
      );
    }

    void softJump(DateTime day) {
      setState(() {
        _anchor = studioSelectedDay(day);
        if (_view == StudioViewMode.month) _view = StudioViewMode.day;
      });
      _feedVersion = null;
      unawaited(_load(soft: true, feedOnly: true));
    }

    if (widget.appLayout) {
      return BranchCalendarAppShell(
        loading: _loading,
        error: _error,
        onRetry: () => _load(forceSidecar: true),
        anchor: _anchor,
        view: _view,
        axis: _axis,
        feed: _feed,
        branches: _branches,
        branchId: _branchId,
        showBranchPicker: !widget.hideInlineBranchPicker,
        providers: _branchProviders,
        resources: _branchResources,
        clients: _clients,
        services: _services,
        waitlist: _waitlist,
        hiddenProviders: _hiddenProviders,
        selection: selected,
        onToday: () => softJump(studioSelectedDay()),
        onPrev: () => _shift(-1),
        onNext: () => _shift(1),
        onPickDate: _pickDate,
        onJumpDay: softJump,
        onView: (v) {
          setState(() => _view = v);
          _feedVersion = null;
          unawaited(_load(soft: true, feedOnly: true));
        },
        onAxis: (v) => setState(() => _axis = v),
        onBranch: _onBranchPicked,
        onToggleProvider: (id) => setState(() {
          if (!_hiddenProviders.add(id)) _hiddenProviders.remove(id);
        }),
        onCreate: canMutateAppointments ? createKind : null,
        onSettings: _openSettings,
        onSelect: _select,
        onClearSelection: () => setState(() => _selection = null),
        waitlistLabel: (entry) {
          final who = studioClientName(_clients, entry.clientId);
          final what = studioServiceName(_services, entry.serviceId);
          return '$who · $what';
        },
      );
    }

    final shell = BranchCalendarDesktopShell(
      loading: _loading,
      error: _error,
      onRetry: () => _load(forceSidecar: true),
      anchor: _anchor,
      view: _view,
      axis: _axis,
      feed: _feed,
      branches: _branches,
      branchId: _branchId,
      showBranchPicker: !widget.hideInlineBranchPicker,
      providers: _branchProviders,
      resources: _branchResources,
      clients: _clients,
      services: _services,
      waitlist: _waitlist,
      hiddenProviders: _hiddenProviders,
      selection: selected,
      poolTags: _poolTags,
      onToday: () => softJump(studioSelectedDay()),
      onPrev: () => _shift(-1),
      onNext: () => _shift(1),
      onPickDate: _pickDate,
      onJumpDay: softJump,
      onView: (v) {
        setState(() => _view = v);
        _feedVersion = null;
        unawaited(_load(soft: true, feedOnly: true));
      },
      onAxis: (v) => setState(() => _axis = v),
      onBranch: _onBranchPicked,
      onToggleProvider: (id) => setState(() {
        if (!_hiddenProviders.add(id)) _hiddenProviders.remove(id);
      }),
      onEditProvider: canSchedule ? _editProvider : null,
      onCreateResource: canResource ? _createResource : null,
      onCreate: canMutateAppointments ? createKind : null,
      onCreateAt: canMutateAppointments ? _onCreate : null,
      onSettings: _openSettings,
      onSelect: _select,
      onDrop: canBook ? _onDrop : null,
      onResize: canBook ? _onResize : null,
      waitlistLabel: (entry) {
        final who = studioClientName(_clients, entry.clientId);
        final what = studioServiceName(_services, entry.serviceId);
        return '$who · $what';
      },
      onShift: (id) => studioOnShiftDay(
        shifts: _feed.shifts,
        blocks: _feed.blocks,
        providerId: id,
        day: _anchor,
      ),
    );

    // جزئیات انتخاب‌شده به‌صورت پنل شناور روی صحنه
    return Stack(
      children: [
        LayoutBuilder(
          builder: (context, c) {
            if (!c.maxHeight.isFinite) {
              return SizedBox(height: 760, child: shell);
            }
            return shell;
          },
        ),
        if (selected != null && !widget.appLayout)
          Positioned(
            top: 12,
            left: 16,
            bottom: 16,
            width: 340,
            child: Material(
              elevation: 12,
              borderRadius: BorderRadius.circular(StudioVisuals.radiusLg),
              clipBehavior: Clip.antiAlias,
              child: StudioLeftInspector(
                collapsed: false,
                expandWidth: true,
                onToggle: () {},
                selection: selected,
                feed: _feed,
                clients: _clients,
                providers: _providers,
                services: _services,
                resources: _resources,
                freeRooms: _freeRooms,
                suggestedRoomId: _suggestedRoomId,
                workshop: _workshop,
                busy: _sideBusy,
                onClose: () => setState(() => _selection = null),
                onRoom: canBook ? _changeRoom : null,
                onOnline: canBook ? _openOnline : null,
                onAttendance: canBook ? _setAttendance : null,
                onStatus: canBook ? _setStatus : null,
                onOpenCase: _openCase,
                onWorkshopAttendance:
                    (canWorkshop || canRegisterWorkshops)
                        ? _workshopAttendance
                        : null,
              ),
            ),
          ),
      ],
    );
  }
}
