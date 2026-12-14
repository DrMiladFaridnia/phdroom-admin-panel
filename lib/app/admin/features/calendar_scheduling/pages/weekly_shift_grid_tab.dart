// Admin · شبکه ساعتی هفتگی شیفت مشاوران + مرخصی + نوبت‌های مشغول — RTL.

import 'dart:async';

import 'package:access_actions/access_actions.dart';
import 'package:centers/centers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:resources/resources.dart';
import 'package:scheduling/scheduling.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/center_desk_dashboard_view.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/calendar_sync_provider.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_models.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_visuals.dart';

const _weekdayLabels = <(int, String)>[
  (5, 'شنبه'),
  (6, 'یکشنبه'),
  (0, 'دوشنبه'),
  (1, 'سه‌شنبه'),
  (2, 'چهارشنبه'),
  (3, 'پنجشنبه'),
  (4, 'جمعه'),
];

const _deliveryChoices = <AdminChoice>[
  AdminChoice(
    label: 'حضوری',
    icon: Icons.meeting_room_outlined,
    description: 'حضور در شعبه',
  ),
  AdminChoice(
    label: 'آنلاین',
    icon: Icons.videocam_outlined,
    description: 'جلسه مجازی',
  ),
  AdminChoice(
    label: 'هر دو',
    icon: Icons.sync_alt_rounded,
    description: 'حضوری یا آنلاین',
  ),
];

const _leaveTypeChoices = <AdminChoice>[
  AdminChoice(
    label: 'مرخصی',
    icon: Icons.beach_access_outlined,
    description: 'مرخصی ثبت‌شده',
    tint: StudioVisuals.ember,
    tintPale: StudioVisuals.emberSoft,
  ),
  AdminChoice(
    label: 'عدم حضور',
    icon: Icons.block_outlined,
    description: 'بازه مسدود',
    tint: StudioVisuals.amber,
    tintPale: StudioVisuals.amberSoft,
  ),
];

const double _gutterW = 64;
const double _colMinW = 112;
const double _slotH = studioHourHeight / (60 / studioSlotMinutes);

String _persianWeekRangeTitle(DateTime weekStart) {
  final a = Jalali.fromDateTime(weekStart);
  final b = Jalali.fromDateTime(weekStart.add(const Duration(days: 6)));
  if (a.year == b.year && a.month == b.month) {
    return '${studioFaNum(a.day)} تا ${studioFaNum(b.day)} '
        '${studioJalaliMonths[a.month - 1]} ${studioFaNum(a.year)}';
  }
  if (a.year == b.year) {
    return '${studioFaNum(a.day)} ${studioJalaliMonths[a.month - 1]} تا '
        '${studioFaNum(b.day)} ${studioJalaliMonths[b.month - 1]} '
        '${studioFaNum(a.year)}';
  }
  return '${studioFaNum(a.day)} ${studioJalaliMonths[a.month - 1]} '
      '${studioFaNum(a.year)} تا ${studioFaNum(b.day)} '
      '${studioJalaliMonths[b.month - 1]} ${studioFaNum(b.year)}';
}

String _deliveryLabel(String mode) {
  switch (mode) {
    case 'online':
      return 'آنلاین';
    case 'both':
      return 'هر دو';
    default:
      return 'حضوری';
  }
}

String _deliveryApi(int index) {
  switch (index) {
    case 1:
      return 'online';
    case 2:
      return 'both';
    default:
      return 'in_person';
  }
}

int _deliveryIndex(String mode) {
  switch (mode) {
    case 'online':
      return 1;
    case 'both':
      return 2;
    default:
      return 0;
  }
}

List<(String, String)> _timeOptions({int fromH = 7, int toH = 22}) {
  final out = <(String, String)>[];
  for (var h = fromH; h <= toH; h++) {
    for (final m in const [0, 30]) {
      if (h == toH && m != 0) continue;
      final v =
          '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
      out.add((v, studioClock(v)));
    }
  }
  return out;
}

String _normalizeHm(String raw) {
  final parts = raw.split(':');
  if (parts.length < 2) return raw;
  return '${parts[0].padLeft(2, '0')}:${parts[1].padLeft(2, '0')}';
}

String _hmFromMinutes(int minutes) {
  final h = (minutes ~/ 60).clamp(0, 23);
  final m = minutes % 60;
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
}

int _slotCount() =>
    ((studioGridEndHour - studioGridStartHour) * 60) ~/ studioSlotMinutes;

String _hmFromSlot(int slot) {
  final mins = studioGridStartHour * 60 + slot * studioSlotMinutes;
  return _hmFromMinutes(mins);
}

bool _isAbsenceReason(String reason) {
  final t = reason.trim();
  return t.contains('عدم حضور') || t.contains('مسدود');
}

class WeeklyShiftGridTab extends ConsumerStatefulWidget {
  const WeeklyShiftGridTab({super.key, this.branchId});

  /// When set, only counselors assigned to this branch are shown.
  final int? branchId;

  @override
  ConsumerState<WeeklyShiftGridTab> createState() => _WeeklyShiftGridTabState();
}

class _WeeklyShiftGridTabState extends ConsumerState<WeeklyShiftGridTab>
    with WidgetsBindingObserver {
  bool _loading = true;
  bool _hasLoaded = false;
  bool _sidecarReady = false;
  bool _appActive = true;
  String _error = '';
  String? _feedVersion;
  List<ShiftData> _shifts = const [];
  List<AvailabilityExceptionData> _exceptions = const [];
  List<ProviderSummary> _providers = const [];
  List<BranchData> _branches = const [];
  List<ResourceData> _rooms = const [];
  List<CalendarAppointmentItem> _appointments = const [];
  DateTime _weekStart = studioWeekStart(DateTime.now());
  int? _selectedProviderId;
  int _gen = 0;

  Timer? _pollTimer;
  Timer? _sidecarTimer;

  static const _pollEvery = Duration(seconds: 15);
  static const _sidecarEvery = Duration(minutes: 2);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _load();
      _startTimers();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _sidecarTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    _appActive = active;
    if (active) unawaited(_checkFeedVersion());
  }

  @override
  void didUpdateWidget(covariant WeeklyShiftGridTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.branchId != widget.branchId) {
      _feedVersion = null;
      _load(soft: true, forceSidecar: true);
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

  CenterProvider get _center =>
      p.Provider.of<CenterProvider>(context, listen: false);

  String _isoDate(DateTime d) => studioIsoDate(d);

  String _dioMsg(Object e, String fallback) {
    if (e is DioException) {
      final friendly = e.friendlyMessage.trim();
      if (friendly.isNotEmpty) return friendly;
      final am = (e.error is ApiError) ? (e.error as ApiError).message.trim() : '';
      if (am.isNotEmpty) return am;
    }
    final t = e.toString().trim();
    return t.isNotEmpty ? t : fallback;
  }

  /// Live permission via [canAction] so host overrides / «مدیریت کل» rebuild.
  bool _watchCanManageSchedule() {
    final fromAction = ref.canAction(SchedulingActions.manage);
    final auth = p.Provider.of<AuthProvider>(context, listen: false);
    return fromAction || auth.user?.isSuperuser == true;
  }

  bool _readCanManageSchedule() {
    final fromAction = ref.readCanAction(SchedulingActions.manage);
    final auth = p.Provider.of<AuthProvider>(context, listen: false);
    return fromAction || auth.user?.isSuperuser == true;
  }

  /// Admins / superusers manage every counselor; counselors only themselves.
  bool _manageAllCounselors(bool canManage) {
    if (!canManage) return false;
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

  List<ProviderSummary> _rosterProviders({required bool manageAll}) {
    var rows = _providers;
    final branch = widget.branchId;
    if (branch != null) {
      rows = rows.where((pvd) => pvd.branchIds.contains(branch)).toList();
    }
    if (!manageAll) {
      final self = _selfProvider(rows);
      if (self != null) return [self];
      // Fallback: empty if counselor record not linked yet.
      return const [];
    }
    return rows;
  }

  int? _resolvedSelection(List<ProviderSummary> roster) {
    if (roster.isEmpty) return null;
    if (_selectedProviderId != null &&
        roster.any((e) => e.id == _selectedProviderId)) {
      return _selectedProviderId;
    }
    final self = _selfProvider(roster);
    return self?.id ?? roster.first.id;
  }

  Future<void> _checkFeedVersion() async {
    final center = _center;
    if (center.centerId <= 0 || !_hasLoaded) return;
    try {
      final weekEnd = _weekStart.add(const Duration(days: 6));
      final version =
          await ref.read(schedulingRepositoryProvider).getCalendarFeedVersion(
                centerId: center.centerId,
                regionId: center.regionId,
                dateFrom: _isoDate(_weekStart),
                dateTo: _isoDate(weekEnd),
                branchId: widget.branchId,
              );
      if (!mounted) return;
      if (_feedVersion == null) {
        _feedVersion = version;
        return;
      }
      if (version == _feedVersion) return;
      _feedVersion = version;
      await _load(soft: true, feedOnly: true);
    } catch (_) {}
  }

  Future<void> _refreshVersionToken() async {
    final center = _center;
    if (center.centerId <= 0) return;
    try {
      final weekEnd = _weekStart.add(const Duration(days: 6));
      final version =
          await ref.read(schedulingRepositoryProvider).getCalendarFeedVersion(
                centerId: center.centerId,
                regionId: center.regionId,
                dateFrom: _isoDate(_weekStart),
                dateTo: _isoDate(weekEnd),
                branchId: widget.branchId,
              );
      if (mounted) _feedVersion = version;
    } catch (_) {}
  }

  Future<void> _load({
    bool soft = false,
    bool feedOnly = false,
    bool forceSidecar = false,
  }) async {
    final gen = ++_gen;
    final showSkeleton = !soft && !_hasLoaded;
    setState(() {
      if (showSkeleton) _loading = true;
      if (!soft) _error = '';
    });
    try {
      final center = _center;
      final repo = ref.read(schedulingRepositoryProvider);
      final weekEnd = _weekStart.add(const Duration(days: 6));
      final needSidecar =
          forceSidecar || !_sidecarReady || (!feedOnly && !soft);

      final shifts = await repo.listShifts(
        centerId: center.centerId,
        regionId: center.regionId,
      );
      if (!mounted || gen != _gen) return;

      var exceptions = <AvailabilityExceptionData>[];
      try {
        exceptions = await repo.listExceptions(
          centerId: center.centerId,
          regionId: center.regionId,
        );
      } catch (_) {}

      var appointments = <CalendarAppointmentItem>[];
      try {
        final feed = await repo.listCalendarFeed(
          centerId: center.centerId,
          regionId: center.regionId,
          dateFrom: _isoDate(_weekStart),
          dateTo: _isoDate(weekEnd),
          branchId: widget.branchId,
        );
        appointments = feed.appointments;
      } catch (_) {}

      List<ProviderSummary>? providers;
      List<BranchData>? branches;
      List<ResourceData>? rooms;
      if (needSidecar) {
        try {
          providers = await ref.read(profilesRepositoryProvider).listProviders(
                centerId: center.centerId,
                regionId: center.regionId,
              );
        } catch (_) {
          providers = const [];
        }
        try {
          branches = await ref.read(centersRepositoryProvider).listBranches(
                centerId: center.centerId,
                regionId: center.regionId,
              );
        } catch (_) {
          branches = const [];
        }
        try {
          final all = await ref.read(resourcesRepositoryProvider).listResources(
                centerId: center.centerId,
                regionId: center.regionId,
              );
          rooms = all
              .where(
                (r) =>
                    r.isActive &&
                    (r.typeCode.toLowerCase().contains('room') ||
                        r.typeCode.toLowerCase().contains('class') ||
                        r.typeTitleFa.contains('اتاق') ||
                        r.typeTitleFa.contains('کلاس') ||
                        r.typeCode.toLowerCase().contains('hall') ||
                        r.typeTitleFa.contains('سالن')),
              )
              .toList();
          if (rooms.isEmpty) {
            rooms = all.where((r) => r.isActive).toList();
          }
        } catch (_) {
          rooms = const [];
        }
      }

      if (!mounted || gen != _gen) return;
      setState(() {
        _shifts = shifts.where((s) => s.isActive).toList();
        _exceptions = exceptions.where((e) => e.isActive).toList();
        _appointments = appointments;
        if (providers != null) _providers = providers;
        if (branches != null) _branches = branches;
        if (rooms != null) _rooms = rooms;
        if (needSidecar) _sidecarReady = true;
        _hasLoaded = true;
        _loading = false;
        _error = '';
      });
      unawaited(_refreshVersionToken());
    } catch (e) {
      if (!mounted || gen != _gen) return;
      setState(() {
        _loading = false;
        if (!_hasLoaded) {
          _error = _dioMsg(e, 'خطا در دریافت شیفت‌ها');
        }
      });
      if (_hasLoaded && mounted) {
        ToastService().showError(
          context,
          _dioMsg(e, 'به‌روزرسانی شیفت‌ها ناموفق بود'),
        );
      }
    }
  }

  Future<void> _goWeek(DateTime next) async {
    setState(() => _weekStart = studioWeekStart(next));
    _feedVersion = null;
    await _load(soft: true, feedOnly: true);
  }

  String _counselorLabel(String fullName) {
    final name = fullName.trim();
    return name.isEmpty ? 'مشاور' : name;
  }

  String _branchShortForProvider(ProviderSummary pvd) {
    final active = widget.branchId;
    if (active != null) {
      for (final b in _branches) {
        if (b.id == active) {
          final n = b.name.trim();
          return n.isEmpty ? 'شعبه' : n;
        }
      }
    }
    for (final id in pvd.branchIds) {
      for (final b in _branches) {
        if (b.id == id) {
          final n = b.name.trim();
          if (n.isNotEmpty) return n;
        }
      }
    }
    return '';
  }

  String _roomLabel(int? resourceId) {
    if (resourceId == null || resourceId <= 0) return '';
    for (final r in _rooms) {
      if (r.id == resourceId) {
        final n = r.name.trim();
        return n.isEmpty ? r.typeTitleFa : n;
      }
    }
    return '';
  }

  String _placeLabel(ProviderSummary pvd, ShiftData s) {
    final room = _roomLabel(s.resourceId);
    if (room.isNotEmpty) return room;
    return _branchShortForProvider(pvd);
  }

  bool _shiftActiveOn(ShiftData s, DateTime day) {
    if (s.weekday == null) {
      if (s.startDate == null || s.endDate == null) return false;
      final from = DateTime.tryParse(s.startDate!);
      final to = DateTime.tryParse(s.endDate!);
      if (from == null || to == null) return false;
      final d = DateTime(day.year, day.month, day.day);
      return !d.isBefore(from) && !d.isAfter(to);
    }
    final schedulingWeekday = day.weekday - 1;
    if (s.weekday != schedulingWeekday) return false;
    if (s.startDate != null) {
      final from = DateTime.tryParse(s.startDate!);
      if (from != null &&
          DateTime(day.year, day.month, day.day).isBefore(from)) {
        return false;
      }
    }
    if (s.endDate != null) {
      final to = DateTime.tryParse(s.endDate!);
      if (to != null && DateTime(day.year, day.month, day.day).isAfter(to)) {
        return false;
      }
    }
    return true;
  }

  bool _exceptionCovers(AvailabilityExceptionData e, DateTime day) {
    if (e.kind != 'block') return false;
    final d = DateTime(day.year, day.month, day.day);
    if (e.date != null) {
      final one = DateTime.tryParse(e.date!);
      if (one != null &&
          one.year == d.year &&
          one.month == d.month &&
          one.day == d.day) {
        return true;
      }
    }
    if (e.startDate != null && e.endDate != null) {
      final from = DateTime.tryParse(e.startDate!);
      final to = DateTime.tryParse(e.endDate!);
      if (from != null && to != null && !d.isBefore(from) && !d.isAfter(to)) {
        return true;
      }
    }
    return false;
  }

  bool _canEditProvider(int providerId, {required bool canManage, required bool manageAll}) {
    if (!canManage) return false;
    if (manageAll) return true;
    return providerId == _selectedProviderId;
  }

  Future<void> _openShiftDialog({
    ShiftData? existing,
    int? prefillProviderId,
    DateTime? prefillDay,
    String? prefillStart,
    String? prefillEnd,
  }) async {
    final canManage = _readCanManageSchedule();
    final manageAll = _manageAllCounselors(canManage);
    if (!canManage) return;

    final roster = _rosterProviders(manageAll: manageAll);
    final providerItems = <(int, String)>[
      for (final pvd in roster) (pvd.id, _counselorLabel(pvd.fullName)),
    ];
    if (providerItems.isEmpty) {
      ToastService().showError(context, 'مشاوری برای ثبت شیفت یافت نشد');
      return;
    }

    var providerId = existing?.ownerId ??
        prefillProviderId ??
        _selectedProviderId ??
        providerItems.first.$1;
    if (!providerItems.any((e) => e.$1 == providerId)) {
      providerId = providerItems.first.$1;
    }
    if (!_canEditProvider(
      providerId,
      canManage: canManage,
      manageAll: manageAll,
    )) {
      return;
    }

    final day = prefillDay ?? DateTime.now();
    var selectedDay = day;
    var weekday = existing?.weekday ?? (day.weekday - 1);
    var startTime = _normalizeHm(
      existing?.startTime ?? prefillStart ?? '09:00',
    );
    var endTime = _normalizeHm(
      existing?.endTime ??
          prefillEnd ??
          _hmFromMinutes((studioMinutes(startTime) ?? (9 * 60)) + 60),
    );
    var deliveryIdx = _deliveryIndex(existing?.deliveryMode ?? 'in_person');
    var resourceId = existing?.resourceId ?? 0;
    var repeatWeekly = existing == null ? true : existing.weekday != null;
    var isActive = existing?.isActive ?? true;
    String? formError;
    final busy = ValueNotifier(false);
    var deleted = false;
    VoidCallback? submitFn;
    VoidCallback? deleteFn;

    final roomItems = <(int, String)>[
      (0, 'بدون اتاق / شعبه پیش‌فرض'),
      for (final r in _rooms)
        if (widget.branchId == null ||
            r.branchId == null ||
            r.branchId == widget.branchId)
          (
            r.id,
            r.name.trim().isEmpty ? r.typeTitleFa : r.name.trim(),
          ),
    ];
    final timeItems = _timeOptions();
    if (!timeItems.any((e) => e.$1 == startTime)) {
      timeItems.insert(0, (startTime, studioClock(startTime)));
    }
    if (!timeItems.any((e) => e.$1 == endTime)) {
      timeItems.insert(0, (endTime, studioClock(endTime)));
    }

    final ok = await showAdminDialog<bool>(
      context,
      title: existing == null ? 'شیفت جدید' : 'ویرایش شیفت',
      subtitle: existing == null
          ? 'تعیین حضور مشاور در روز هفته'
          : 'ویرایش یا حذف شیفت',
      icon: Icons.schedule_rounded,
      width: 640,
      height: 760,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          Future<void> submit() async {
            if (busy.value) return;
            if (providerId <= 0) {
              setLocal(() => formError = 'مشاور لازم است');
              return;
            }
            final startM = studioMinutes(startTime) ?? 0;
            final endM = studioMinutes(endTime) ?? 0;
            if (endM <= startM) {
              setLocal(() => formError = 'ساعت پایان باید بعد از شروع باشد');
              return;
            }
            busy.value = true;
            setLocal(() => formError = null);
            try {
              final center = p.Provider.of<CenterProvider>(ctx, listen: false);
              final repo = ref.read(schedulingRepositoryProvider);
              final body = <String, dynamic>{
                'owner_type': 'provider',
                'owner_id': providerId,
                'start_time': startTime.length == 5 ? '$startTime:00' : startTime,
                'end_time': endTime.length == 5 ? '$endTime:00' : endTime,
                'is_active': isActive,
                'delivery_mode': _deliveryApi(deliveryIdx),
                'resource_id': resourceId > 0 ? resourceId : null,
              };
              if (repeatWeekly) {
                body['weekday'] = weekday;
                body['start_date'] = _isoDate(_weekStart);
                body['end_date'] = _isoDate(
                  _weekStart.add(const Duration(days: 90)),
                );
              } else {
                body['weekday'] = null;
                body['start_date'] = _isoDate(selectedDay);
                body['end_date'] = _isoDate(selectedDay);
              }
              if (existing == null) {
                await repo.createShift(
                  body,
                  centerId: center.centerId,
                  regionId: center.regionId,
                );
              } else {
                await repo.patchShift(
                  existing.id,
                  body,
                  centerId: center.centerId,
                  regionId: center.regionId,
                );
              }
              if (!ctx.mounted) return;
              Navigator.of(ctx, rootNavigator: true).pop(true);
            } catch (e) {
              busy.value = false;
              if (!ctx.mounted) return;
              setLocal(
                () => formError = _dioMsg(e, 'ثبت شیفت ناموفق بود'),
              );
            }
          }

          Future<void> delete() async {
            if (existing == null || busy.value) return;
            busy.value = true;
            setLocal(() => formError = null);
            try {
              final center = p.Provider.of<CenterProvider>(ctx, listen: false);
              await ref.read(schedulingRepositoryProvider).deleteShift(
                    existing.id,
                    centerId: center.centerId,
                    regionId: center.regionId,
                  );
              deleted = true;
              if (!ctx.mounted) return;
              Navigator.of(ctx, rootNavigator: true).pop(true);
            } catch (e) {
              busy.value = false;
              if (!ctx.mounted) return;
              setLocal(
                () => formError = _dioMsg(e, 'حذف شیفت ناموفق بود'),
              );
            }
          }

          submitFn = submit;
          deleteFn = delete;

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KitSectionCard(
                  icon: Icons.person_outline_rounded,
                  title: 'مشاور و زمان',
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        KitFieldLabel('مشاور', required: true),
                        AdminDropdown<int>(
                          value: providerId,
                          items: providerItems,
                          enabled: manageAll,
                          onChanged: (v) =>
                              setLocal(() => providerId = v ?? providerId),
                        ),
                        const SizedBox(height: 14),
                        if (repeatWeekly) ...[
                          KitFieldLabel('روز هفته', required: true),
                          AdminDropdown<int>(
                            value: weekday,
                            items: [
                              for (final row in _weekdayLabels) (row.$1, row.$2),
                            ],
                            onChanged: (v) =>
                                setLocal(() => weekday = v ?? weekday),
                          ),
                        ] else ...[
                          _KitDateTap(
                            label: 'تاریخ',
                            isRequired: true,
                            icon: Icons.calendar_today_outlined,
                            valueText:
                                DateHelper.toPersianDateShort(selectedDay),
                            onTap: () async {
                              final picked = await showDialog<DateTime>(
                                context: ctx,
                                builder: (_) => JalaliDateTimePickerDialog(
                                  initial: selectedDay,
                                  includeTime: false,
                                ),
                              );
                              if (picked != null) {
                                setLocal(() {
                                  selectedDay = picked;
                                  weekday = picked.weekday - 1;
                                });
                              }
                            },
                          ),
                        ],
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  KitFieldLabel('از ساعت', required: true),
                                  AdminDropdown<String>(
                                    value: startTime,
                                    items: timeItems,
                                    onChanged: (v) => setLocal(
                                      () => startTime = v ?? startTime,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  KitFieldLabel('تا ساعت', required: true),
                                  AdminDropdown<String>(
                                    value: endTime,
                                    items: timeItems,
                                    onChanged: (v) => setLocal(
                                      () => endTime = v ?? endTime,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                KitSectionCard(
                  icon: Icons.tune_rounded,
                  title: 'نحوه ارائه و تکرار',
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        KitFieldLabel('نحوه ارائه'),
                        AdminChoiceGroup(
                          options: _deliveryChoices,
                          value: deliveryIdx,
                          onSelected: (i) => setLocal(() => deliveryIdx = i),
                        ),
                        const SizedBox(height: 14),
                        KitFieldLabel('شعبه / اتاق'),
                        AdminDropdown<int>(
                          value: roomItems.any((e) => e.$1 == resourceId)
                              ? resourceId
                              : 0,
                          items: roomItems,
                          onChanged: (v) =>
                              setLocal(() => resourceId = v ?? 0),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            KitToggle(
                              value: repeatWeekly,
                              onChanged: (v) =>
                                  setLocal(() => repeatWeekly = v),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'تکرار هفتگی',
                              style: AdminText.ts(
                                13,
                                FontWeight.w700,
                                AdminTokens.ink,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            KitToggle(
                              value: isActive,
                              onChanged: (v) => setLocal(() => isActive = v),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'فعال',
                              style: AdminText.ts(
                                13,
                                FontWeight.w700,
                                AdminTokens.ink,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (formError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    formError!,
                    style: AdminText.ts(
                      AdminText.caption,
                      FontWeight.w600,
                      AdminTokens.red,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
      actions: [
        if (existing != null) ...[
          KitSecondaryButton(
            label: 'حذف',
            onPressed: () => deleteFn?.call(),
          ),
          const SizedBox(width: 10),
        ],
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: existing == null ? 'ثبت شیفت' : 'ذخیره',
          icon: Icons.check_rounded,
          onPressed: () => submitFn?.call(),
        ),
      ],
    );
    busy.dispose();
    if (ok == true && mounted) {
      ToastService().showSuccess(
        context,
        deleted
            ? 'شیفت حذف شد'
            : existing == null
                ? 'شیفت ثبت شد'
                : 'شیفت ذخیره شد',
      );
      _bumpSync();
    }
  }

  Future<void> _openLeaveDialog({
    AvailabilityExceptionData? existing,
    int? prefillProviderId,
    DateTime? prefillDay,
  }) async {
    final canManage = _readCanManageSchedule();
    final manageAll = _manageAllCounselors(canManage);
    if (!canManage) return;

    final roster = _rosterProviders(manageAll: manageAll);
    final providerItems = <(int, String)>[
      for (final pvd in roster) (pvd.id, _counselorLabel(pvd.fullName)),
    ];
    if (providerItems.isEmpty) {
      ToastService().showError(context, 'مشاوری برای ثبت مرخصی یافت نشد');
      return;
    }

    var providerId = existing?.ownerId ??
        prefillProviderId ??
        _selectedProviderId ??
        providerItems.first.$1;
    if (!providerItems.any((e) => e.$1 == providerId)) {
      providerId = providerItems.first.$1;
    }
    if (!_canEditProvider(
      providerId,
      canManage: canManage,
      manageAll: manageAll,
    )) {
      return;
    }

    var useRange = existing?.date == null &&
        existing?.startDate != null &&
        existing?.endDate != null;
    DateTime? date = existing?.date != null
        ? DateTime.tryParse(existing!.date!)
        : (prefillDay ?? DateTime.now());
    DateTime? startDate = existing?.startDate != null
        ? DateTime.tryParse(existing!.startDate!)
        : prefillDay;
    DateTime? endDate = existing?.endDate != null
        ? DateTime.tryParse(existing!.endDate!)
        : prefillDay;
    var leaveType = _isAbsenceReason(existing?.reason ?? '') ? 1 : 0;
    var useTimeWindow = existing?.startTime != null && existing?.endTime != null;
    var startTime = _normalizeHm(existing?.startTime ?? '09:00');
    var endTime = _normalizeHm(existing?.endTime ?? '13:00');
    final reasonCtrl = TextEditingController(text: existing?.reason ?? '');
    String? formError;
    final busy = ValueNotifier(false);
    var deleted = false;
    VoidCallback? submitFn;
    VoidCallback? deleteFn;
    final timeItems = _timeOptions();

    final ok = await showAdminDialog<bool>(
      context,
      title: existing == null ? 'ثبت مرخصی' : 'ویرایش مرخصی / استثنا',
      subtitle: 'مسدود کردن حضور مشاور در بازه مشخص',
      icon: Icons.event_busy_outlined,
      width: 640,
      height: 720,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          Future<void> pick(DateTime? initial, ValueChanged<DateTime> apply) async {
            final picked = await showDialog<DateTime>(
              context: ctx,
              builder: (_) => JalaliDateTimePickerDialog(
                initial: initial ?? DateTime.now(),
                includeTime: false,
              ),
            );
            if (picked != null) setLocal(() => apply(picked));
          }

          Future<void> submit() async {
            if (busy.value) return;
            if (providerId <= 0) {
              setLocal(() => formError = 'مشاور لازم است');
              return;
            }
            if (!useRange && date == null) {
              setLocal(() => formError = 'تاریخ لازم است');
              return;
            }
            if (useRange && (startDate == null || endDate == null)) {
              setLocal(() => formError = 'بازه تاریخ لازم است');
              return;
            }
            busy.value = true;
            setLocal(() => formError = null);
            try {
              final center = p.Provider.of<CenterProvider>(ctx, listen: false);
              final repo = ref.read(schedulingRepositoryProvider);
              final defaultReason = leaveType == 0 ? 'مرخصی' : 'عدم حضور';
              final reason = reasonCtrl.text.trim().isEmpty
                  ? defaultReason
                  : reasonCtrl.text.trim();
              final body = <String, dynamic>{
                'owner_type': 'provider',
                'owner_id': providerId,
                'kind': 'block',
                'reason': reason,
                'is_active': true,
                if (!useRange) 'date': _isoDate(date!),
                if (!useRange) 'start_date': null,
                if (!useRange) 'end_date': null,
                if (useRange) 'date': null,
                if (useRange) 'start_date': _isoDate(startDate!),
                if (useRange) 'end_date': _isoDate(endDate!),
                if (useTimeWindow)
                  'start_time':
                      startTime.length == 5 ? '$startTime:00' : startTime,
                if (useTimeWindow)
                  'end_time': endTime.length == 5 ? '$endTime:00' : endTime,
                if (!useTimeWindow) 'start_time': null,
                if (!useTimeWindow) 'end_time': null,
              };
              if (existing == null) {
                await repo.createException(
                  body,
                  centerId: center.centerId,
                  regionId: center.regionId,
                );
              } else {
                await repo.patchException(
                  existing.id,
                  body,
                  centerId: center.centerId,
                  regionId: center.regionId,
                );
              }
              if (!ctx.mounted) return;
              Navigator.of(ctx, rootNavigator: true).pop(true);
            } catch (e) {
              busy.value = false;
              if (!ctx.mounted) return;
              setLocal(
                () => formError = _dioMsg(e, 'ثبت مرخصی ناموفق بود'),
              );
            }
          }

          Future<void> delete() async {
            if (existing == null || busy.value) return;
            busy.value = true;
            setLocal(() => formError = null);
            try {
              final center = p.Provider.of<CenterProvider>(ctx, listen: false);
              await ref.read(schedulingRepositoryProvider).deleteException(
                    existing.id,
                    centerId: center.centerId,
                    regionId: center.regionId,
                  );
              deleted = true;
              if (!ctx.mounted) return;
              Navigator.of(ctx, rootNavigator: true).pop(true);
            } catch (e) {
              busy.value = false;
              if (!ctx.mounted) return;
              setLocal(
                () => formError = _dioMsg(e, 'حذف مرخصی ناموفق بود'),
              );
            }
          }

          submitFn = submit;
          deleteFn = delete;

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KitSectionCard(
                  icon: Icons.event_busy_outlined,
                  title: 'مشاور و نوع',
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        KitFieldLabel('مشاور', required: true),
                        AdminDropdown<int>(
                          value: providerId,
                          items: providerItems,
                          enabled: manageAll,
                          onChanged: (v) =>
                              setLocal(() => providerId = v ?? providerId),
                        ),
                        const SizedBox(height: 14),
                        KitFieldLabel('نوع'),
                        AdminChoiceGroup(
                          options: _leaveTypeChoices,
                          value: leaveType,
                          onSelected: (i) => setLocal(() {
                            leaveType = i;
                            if (reasonCtrl.text.trim().isEmpty ||
                                reasonCtrl.text.trim() == 'مرخصی' ||
                                reasonCtrl.text.trim() == 'عدم حضور') {
                              reasonCtrl.text = i == 0 ? 'مرخصی' : 'عدم حضور';
                            }
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                KitSectionCard(
                  icon: Icons.date_range_outlined,
                  title: 'بازه زمانی',
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            KitToggle(
                              value: useRange,
                              onChanged: (v) => setLocal(() => useRange = v),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'بازه چندروزه',
                              style: AdminText.ts(
                                13,
                                FontWeight.w700,
                                AdminTokens.ink,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (!useRange) ...[
                          _KitDateTap(
                            label: 'تاریخ',
                            isRequired: true,
                            icon: Icons.calendar_today_outlined,
                            valueText: date == null
                                ? 'انتخاب'
                                : DateHelper.toPersianDateShort(date!),
                            onTap: () => pick(date, (d) => date = d),
                          ),
                        ] else ...[
                          _KitDateTap(
                            label: 'از تاریخ',
                            isRequired: true,
                            icon: Icons.calendar_month_outlined,
                            valueText: startDate == null
                                ? 'انتخاب'
                                : DateHelper.toPersianDateShort(startDate!),
                            onTap: () => pick(startDate, (d) => startDate = d),
                          ),
                          const SizedBox(height: 10),
                          _KitDateTap(
                            label: 'تا تاریخ',
                            isRequired: true,
                            icon: Icons.event_outlined,
                            valueText: endDate == null
                                ? 'انتخاب'
                                : DateHelper.toPersianDateShort(endDate!),
                            onTap: () => pick(endDate, (d) => endDate = d),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            KitToggle(
                              value: useTimeWindow,
                              onChanged: (v) =>
                                  setLocal(() => useTimeWindow = v),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'بازه ساعتی (اختیاری)',
                              style: AdminText.ts(
                                13,
                                FontWeight.w700,
                                AdminTokens.ink,
                              ),
                            ),
                          ],
                        ),
                        if (useTimeWindow) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: AdminDropdown<String>(
                                  value: startTime,
                                  items: timeItems,
                                  onChanged: (v) => setLocal(
                                    () => startTime = v ?? startTime,
                                  ),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 8),
                                child: Text('تا'),
                              ),
                              Expanded(
                                child: AdminDropdown<String>(
                                  value: endTime,
                                  items: timeItems,
                                  onChanged: (v) =>
                                      setLocal(() => endTime = v ?? endTime),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 12),
                        KitTextField(
                          controller: reasonCtrl,
                          label: 'یادداشت',
                          hint: 'مثلاً مرخصی استحقاقی',
                          icon: Icons.notes_outlined,
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                ),
                if (formError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    formError!,
                    style: AdminText.ts(
                      AdminText.caption,
                      FontWeight.w600,
                      AdminTokens.red,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
      actions: [
        if (existing != null) ...[
          KitSecondaryButton(
            label: 'حذف',
            onPressed: () => deleteFn?.call(),
          ),
          const SizedBox(width: 10),
        ],
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: existing == null ? 'ثبت مرخصی' : 'ذخیره',
          icon: Icons.check_rounded,
          onPressed: () => submitFn?.call(),
        ),
      ],
    );
    reasonCtrl.dispose();
    busy.dispose();
    if (ok == true && mounted) {
      ToastService().showSuccess(
        context,
        deleted
            ? 'مرخصی حذف شد'
            : existing == null
                ? 'مرخصی ثبت شد'
                : 'مرخصی ذخیره شد',
      );
      _bumpSync();
    }
  }

  Widget _buildHeader(
    BuildContext context, {
    required bool canManage,
    required bool manageAll,
    required List<ProviderSummary> roster,
    required int? selectedProviderId,
  }) {
    final primary = context.primary;
    final providerItems = <(int, String)>[
      for (final pvd in roster) (pvd.id, _counselorLabel(pvd.fullName)),
    ];
    final selected = selectedProviderId;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
      decoration: BoxDecoration(
        gradient: StudioVisuals.brandWash(primary),
        borderRadius: BorderRadius.circular(StudioVisuals.radiusLg),
        border: Border.all(color: primary.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'شیفت و مرخصی مشاوران',
                      style: AdminText.ts(12, FontWeight.w700, primary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _persianWeekRangeTitle(_weekStart),
                      style: StudioVisuals.displayTitle(24),
                    ),
                  ],
                ),
              ),
              if (canManage) ...[
                _HeaderCta(
                  label: 'ثبت مرخصی',
                  icon: Icons.event_busy_outlined,
                  outlined: true,
                  onTap: () => _openLeaveDialog(
                    prefillProviderId: selected,
                  ),
                ),
                const SizedBox(width: 8),
                _HeaderCta(
                  label: 'شیفت جدید',
                  icon: Icons.add_rounded,
                  onTap: () => _openShiftDialog(
                    prefillProviderId: selected,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 240,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    KitFieldLabel('مشاور'),
                    AdminDropdown<int>(
                      value: selected ?? 0,
                      items: providerItems.isEmpty
                          ? const [(0, 'مشاوری نیست')]
                          : providerItems,
                      enabled: manageAll && providerItems.isNotEmpty,
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() => _selectedProviderId = v);
                      },
                    ),
                  ],
                ),
              ),
              _NavChip(
                label: 'هفته قبل',
                icon: Icons.chevron_right_rounded,
                onTap: () =>
                    _goWeek(_weekStart.subtract(const Duration(days: 7))),
              ),
              _NavChip(
                label: 'این هفته',
                icon: Icons.today_rounded,
                primary: true,
                onTap: () => _goWeek(DateTime.now()),
              ),
              _NavChip(
                label: 'هفته بعد',
                icon: Icons.chevron_left_rounded,
                onTap: () => _goWeek(_weekStart.add(const Duration(days: 7))),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(calendarSyncProvider, (prev, next) {
      if (prev == null || prev == next) return;
      unawaited(_load(soft: true, feedOnly: true));
    });

    final canManage = _watchCanManageSchedule();
    final manageAll = _manageAllCounselors(canManage);
    final roster = _rosterProviders(manageAll: manageAll);
    final selectedId = _resolvedSelection(roster);

    final days = [
      for (var i = 0; i < 7; i++) _weekStart.add(Duration(days: i)),
    ];
    final today = DateTime.now();
    ProviderSummary? selectedProvider;
    if (selectedId != null) {
      for (final row in roster) {
        if (row.id == selectedId) {
          selectedProvider = row;
          break;
        }
      }
    }

    if (_loading && _shifts.isEmpty && _error.isEmpty) {
      return ColoredBox(
        color: StudioVisuals.canvas,
        child: Column(
          children: [
            _buildHeader(
              context,
              canManage: canManage,
              manageAll: manageAll,
              roster: roster,
              selectedProviderId: selectedId,
            ),
            const Expanded(child: Center(child: CircularProgressIndicator())),
          ],
        ),
      );
    }

    return ColoredBox(
      color: StudioVisuals.canvas,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(
            context,
            canManage: canManage,
            manageAll: manageAll,
            roster: roster,
            selectedProviderId: selectedId,
          ),
          if (_loading) const LinearProgressIndicator(minHeight: 2),
          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    _error,
                    style: AdminText.ts(14, FontWeight.w600, AdminTokens.red),
                  ),
                  const SizedBox(height: 8),
                  AdminButton(
                    label: 'تلاش مجدد',
                    icon: Icons.refresh,
                    kind: AdminButtonKind.ghost,
                    onPressed: _load,
                  ),
                ],
              ),
            )
          else
            Expanded(
              child: () {
                final pvd = selectedProvider;
                if (pvd == null) {
                  return Center(
                    child: Text(
                      canManage
                          ? 'مشاوری در این فیلتر نیست'
                          : 'پروفایل مشاور برای شما یافت نشد',
                      style: StudioVisuals.title(15),
                    ),
                  );
                }
                return _HourlyWeekGrid(
                  days: days,
                  today: today,
                  canEdit: _canEditProvider(
                    pvd.id,
                    canManage: canManage,
                    manageAll: manageAll,
                  ),
                  placeLabel: (s) => _placeLabel(pvd, s),
                  shifts: _shifts
                      .where(
                        (s) =>
                            s.ownerType == 'provider' &&
                            s.ownerId == pvd.id,
                      )
                      .toList(),
                  leaves: _exceptions
                      .where(
                        (e) =>
                            e.ownerType == 'provider' &&
                            e.ownerId == pvd.id,
                      )
                      .toList(),
                  appointments: _appointments
                      .where((a) => a.providerId == pvd.id)
                      .toList(),
                  shiftActiveOn: _shiftActiveOn,
                  exceptionCovers: _exceptionCovers,
                  onEmptyRange: (day, startHm, endHm) => _openShiftDialog(
                    prefillProviderId: pvd.id,
                    prefillDay: day,
                    prefillStart: startHm,
                    prefillEnd: endHm,
                  ),
                  onShift: (s) => _openShiftDialog(existing: s),
                  onLeave: (e) => _openLeaveDialog(existing: e),
                );
              }(),
            ),
        ],
      ),
    );
  }
}

class _HeaderCta extends StatelessWidget {
  const _HeaderCta({
    required this.label,
    required this.icon,
    required this.onTap,
    this.outlined = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final bg = outlined ? Colors.white : StudioVisuals.mint;
    final fg = outlined ? StudioVisuals.ink : Colors.white;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: outlined ? Border.all(color: StudioVisuals.line) : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: fg, size: 16),
              const SizedBox(width: 6),
              Text(
                label.startsWith('+') ? label : '+ $label',
                style: AdminText.ts(12.5, FontWeight.w800, fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavChip extends StatelessWidget {
  const _NavChip({
    required this.label,
    required this.icon,
    required this.onTap,
    this.primary = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final tone = primary ? context.primary : StudioVisuals.ink;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: primary
                  ? tone.withValues(alpha: 0.35)
                  : StudioVisuals.line,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: tone),
              const SizedBox(width: 6),
              Text(
                label,
                style: AdminText.ts(12.5, FontWeight.w800, tone),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _BlockKind { shift, leave, busy }

class _GridBlock {
  const _GridBlock({
    required this.kind,
    required this.top,
    required this.height,
    required this.title,
    required this.subtitle,
    this.shift,
    this.leave,
  });

  final _BlockKind kind;
  final double top;
  final double height;
  final String title;
  final String subtitle;
  final ShiftData? shift;
  final AvailabilityExceptionData? leave;
}

class _HourlyWeekGrid extends StatelessWidget {
  const _HourlyWeekGrid({
    required this.days,
    required this.today,
    required this.canEdit,
    required this.placeLabel,
    required this.shifts,
    required this.leaves,
    required this.appointments,
    required this.shiftActiveOn,
    required this.exceptionCovers,
    required this.onEmptyRange,
    required this.onShift,
    required this.onLeave,
  });

  final List<DateTime> days;
  final DateTime today;
  final bool canEdit;
  final String Function(ShiftData s) placeLabel;
  final List<ShiftData> shifts;
  final List<AvailabilityExceptionData> leaves;
  final List<CalendarAppointmentItem> appointments;
  final bool Function(ShiftData s, DateTime day) shiftActiveOn;
  final bool Function(AvailabilityExceptionData e, DateTime day) exceptionCovers;
  final void Function(DateTime day, String startHm, String endHm) onEmptyRange;
  final ValueChanged<ShiftData> onShift;
  final ValueChanged<AvailabilityExceptionData> onLeave;

  int get _slots => _slotCount();
  double get _gridH => _slots * _slotH;

  String _dayHeader(DateTime day) {
    final py = day.weekday - 1;
    for (final row in _weekdayLabels) {
      if (row.$1 == py) return row.$2;
    }
    return 'روز';
  }

  String _daySub(DateTime day) {
    final j = Jalali.fromDateTime(day);
    return '${studioFaNum(j.day)} ${studioJalaliMonths[j.month - 1]}';
  }

  bool _isToday(DateTime day) =>
      day.year == today.year &&
      day.month == today.month &&
      day.day == today.day;

  (double, double)? _placeMinutes(int startMin, int endMin) {
    final origin = studioGridStartHour * 60;
    final span = (studioGridEndHour - studioGridStartHour) * 60;
    final s = (startMin - origin).clamp(0, span);
    final e = (endMin - origin).clamp(0, span);
    if (e <= s) return null;
    return ((s / studioSlotMinutes) * _slotH, ((e - s) / studioSlotMinutes) * _slotH);
  }

  List<_GridBlock> _blocksForDay(DateTime day) {
    final out = <_GridBlock>[];

    for (final a in appointments) {
      final start = studioParseLocal(a.startAt);
      final end = studioParseLocal(a.endAt);
      if (start == null || end == null || !studioSameDay(start, day)) continue;
      final placed = _placeMinutes(
        start.hour * 60 + start.minute,
        end.hour * 60 + end.minute,
      );
      if (placed == null) continue;
      final who = a.clientName.trim().isEmpty ? 'نوبت' : a.clientName.trim();
      out.add(
        _GridBlock(
          kind: _BlockKind.busy,
          top: placed.$1,
          height: placed.$2,
          title: who,
          subtitle: a.packageLabel.trim().isEmpty ? 'مشغول' : a.packageLabel,
        ),
      );
    }

    for (final s in shifts) {
      if (!shiftActiveOn(s, day)) continue;
      final startM = studioMinutes(s.startTime) ?? 0;
      final endM = studioMinutes(s.endTime) ?? startM + 60;
      final placed = _placeMinutes(startM, endM);
      if (placed == null) continue;
      final place = placeLabel(s);
      out.add(
        _GridBlock(
          kind: _BlockKind.shift,
          top: placed.$1,
          height: placed.$2,
          title:
              '${studioClock(s.startTime)}–${studioClock(s.endTime)}',
          subtitle: [
            _deliveryLabel(s.deliveryMode),
            if (place.isNotEmpty) place,
          ].join(' · '),
          shift: s,
        ),
      );
    }

    for (final e in leaves) {
      if (!exceptionCovers(e, day)) continue;
      final startM = e.startTime != null
          ? (studioMinutes(e.startTime!) ?? studioGridStartHour * 60)
          : studioGridStartHour * 60;
      final endM = e.endTime != null
          ? (studioMinutes(e.endTime!) ?? studioGridEndHour * 60)
          : studioGridEndHour * 60;
      final placed = _placeMinutes(startM, endM);
      if (placed == null) continue;
      final absence = _isAbsenceReason(e.reason);
      out.add(
        _GridBlock(
          kind: _BlockKind.leave,
          top: placed.$1,
          height: placed.$2,
          title: absence ? 'بازه مسدود' : 'مرخصی',
          subtitle: e.reason.trim().isEmpty
              ? (e.startTime != null && e.endTime != null
                  ? '${studioClock(e.startTime!)}–${studioClock(e.endTime!)}'
                  : 'تمام روز')
              : e.reason.trim(),
          leave: e,
        ),
      );
    }

    return out;
  }

  bool _slotOccupied(DateTime day, int slot) {
    final startM = studioGridStartHour * 60 + slot * studioSlotMinutes;
    final endM = startM + studioSlotMinutes;
    for (final b in _blocksForDay(day)) {
      if (b.kind == _BlockKind.busy) continue;
      final bStart = (b.top / _slotH).floor() * studioSlotMinutes +
          studioGridStartHour * 60;
      final bEnd = bStart +
          ((b.height / _slotH).ceil() * studioSlotMinutes);
      if (startM < bEnd && endM > bStart) return true;
    }
    // Also treat appointments as occupied for drag empty-range.
    for (final a in appointments) {
      final start = studioParseLocal(a.startAt);
      final end = studioParseLocal(a.endAt);
      if (start == null || end == null || !studioSameDay(start, day)) continue;
      final aStart = start.hour * 60 + start.minute;
      final aEnd = end.hour * 60 + end.minute;
      if (startM < aEnd && endM > aStart) return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final colW =
            ((c.maxWidth - _gutterW - 32) / 7).clamp(_colMinW, 200.0);
        final width = _gutterW + 7 * colW;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            children: [
              SizedBox(
                height: 52,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: width,
                    child: Row(
                      children: [
                        const SizedBox(width: _gutterW),
                        for (final day in days)
                          SizedBox(
                            width: colW,
                            child: Container(
                              margin:
                                  const EdgeInsets.symmetric(horizontal: 2),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: _isToday(day)
                                    ? StudioVisuals.accentSoft
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                                border: _isToday(day)
                                    ? Border.all(
                                        color: StudioVisuals.accent
                                            .withValues(alpha: 0.28),
                                      )
                                    : null,
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    _dayHeader(day),
                                    style: AdminText.ts(
                                      12,
                                      FontWeight.w800,
                                      _isToday(day)
                                          ? StudioVisuals.accentDeep
                                          : AdminTokens.ink,
                                    ),
                                  ),
                                  Text(
                                    _daySub(day),
                                    style: AdminText.ts(
                                      11,
                                      FontWeight.w600,
                                      AdminTokens.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: SingleChildScrollView(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: width,
                      height: _gridH,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _TimeGutter(height: _gridH),
                          for (final day in days)
                            _DayColumn(
                              day: day,
                              width: colW,
                              height: _gridH,
                              slotCount: _slots,
                              canEdit: canEdit,
                              blocks: _blocksForDay(day),
                              isOccupied: (slot) => _slotOccupied(day, slot),
                              onEmptyRange: canEdit
                                  ? (fromSlot, toSlot) {
                                      final a = fromSlot < toSlot
                                          ? fromSlot
                                          : toSlot;
                                      final b = fromSlot < toSlot
                                          ? toSlot
                                          : fromSlot;
                                      final startHm = _hmFromSlot(a);
                                      final endHm = _hmFromSlot(b + 1);
                                      onEmptyRange(day, startHm, endHm);
                                    }
                                  : null,
                              onShift: onShift,
                              onLeave: onLeave,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const _LegendRow(),
            ],
          ),
        );
      },
    );
  }
}

class _TimeGutter extends StatelessWidget {
  const _TimeGutter({required this.height});
  final double height;

  @override
  Widget build(BuildContext context) {
    final hours = studioGridEndHour - studioGridStartHour;
    return SizedBox(
      width: _gutterW,
      height: height,
      child: Stack(
        children: [
          for (var i = 0; i < hours; i++)
            Positioned(
              top: i * studioHourHeight,
              right: 6,
              child: Text(
                studioClock(
                  '${(studioGridStartHour + i).toString().padLeft(2, '0')}:00',
                ),
                style: AdminText.ts(11, FontWeight.w600, AdminTokens.muted),
              ),
            ),
        ],
      ),
    );
  }
}

class _DayColumn extends StatelessWidget {
  const _DayColumn({
    required this.day,
    required this.width,
    required this.height,
    required this.slotCount,
    required this.canEdit,
    required this.blocks,
    required this.isOccupied,
    this.onEmptyRange,
    required this.onShift,
    required this.onLeave,
  });

  final DateTime day;
  final double width;
  final double height;
  final int slotCount;
  final bool canEdit;
  final List<_GridBlock> blocks;
  final bool Function(int slot) isOccupied;
  final void Function(int fromSlot, int toSlot)? onEmptyRange;
  final ValueChanged<ShiftData> onShift;
  final ValueChanged<AvailabilityExceptionData> onLeave;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: [
          for (var i = 0; i < slotCount; i++)
            Positioned(
              top: i * _slotH,
              left: 0,
              right: 0,
              height: _slotH,
              child: _SlotCell(
                occupied: isOccupied(i),
                enabled: canEdit && onEmptyRange != null,
                onTap: () => onEmptyRange?.call(i, i),
                onRange: (slots) {
                  final end = (i + slots - 1).clamp(i, slotCount - 1);
                  onEmptyRange?.call(i, end);
                },
              ),
            ),
          for (final b in blocks)
            Positioned(
              top: b.top.clamp(0, height - 16),
              left: 3,
              right: 3,
              height: b.height.clamp(18, height),
              child: _BlockCard(
                block: b,
                onTap: !canEdit
                    ? null
                    : () {
                        if (b.shift != null) onShift(b.shift!);
                        if (b.leave != null) onLeave(b.leave!);
                      },
              ),
            ),
        ],
      ),
    );
  }
}

class _SlotCell extends StatefulWidget {
  const _SlotCell({
    required this.occupied,
    required this.enabled,
    required this.onTap,
    required this.onRange,
  });

  final bool occupied;
  final bool enabled;
  final VoidCallback onTap;
  final ValueChanged<int> onRange;

  @override
  State<_SlotCell> createState() => _SlotCellState();
}

class _SlotCellState extends State<_SlotCell> {
  double _dragDy = 0;
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.enabled && !widget.occupied ? widget.onTap : null,
        onVerticalDragStart: widget.enabled && !widget.occupied
            ? (_) => _dragDy = 0
            : null,
        onVerticalDragUpdate: widget.enabled && !widget.occupied
            ? (d) => _dragDy += d.delta.dy
            : null,
        onVerticalDragEnd: widget.enabled && !widget.occupied
            ? (_) {
                final count = (_dragDy / _slotH).round().abs().clamp(1, 16);
                if (count >= 1) widget.onRange(count);
              }
            : null,
        child: CustomPaint(
          painter: widget.occupied ? const _HatchPainter() : null,
          child: Container(
            decoration: BoxDecoration(
              color: _hover && widget.enabled && !widget.occupied
                  ? StudioVisuals.accentSoft.withValues(alpha: 0.7)
                  : (widget.occupied
                      ? const Color(0xFFF1F5F9)
                      : Colors.white),
              border: const Border(
                left: BorderSide(color: StudioVisuals.line, width: 0.6),
                bottom: BorderSide(color: StudioVisuals.lineSoft, width: 0.4),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HatchPainter extends CustomPainter {
  const _HatchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF94A3B8).withValues(alpha: 0.4)
      ..strokeWidth = 1;
    for (double x = -size.height; x < size.width; x += 7) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BlockCard extends StatelessWidget {
  const _BlockCard({required this.block, this.onTap});

  final _GridBlock block;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    final Color border;
    final bool hatch;
    switch (block.kind) {
      case _BlockKind.shift:
        bg = StudioVisuals.mintSoft;
        fg = StudioVisuals.mint;
        border = StudioVisuals.mint.withValues(alpha: 0.4);
        hatch = false;
      case _BlockKind.leave:
        bg = StudioVisuals.emberSoft;
        fg = StudioVisuals.ember;
        border = StudioVisuals.ember.withValues(alpha: 0.4);
        hatch = false;
      case _BlockKind.busy:
        bg = const Color(0xFFE2E8F0);
        fg = const Color(0xFF475569);
        border = const Color(0xFF94A3B8).withValues(alpha: 0.5);
        hatch = true;
    }

    final tappable = onTap != null &&
        (block.kind == _BlockKind.shift || block.kind == _BlockKind.leave);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: tappable ? onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: CustomPaint(
          painter: hatch ? const _HatchPainter() : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(
              color: bg.withValues(alpha: hatch ? 0.85 : 1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  block.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(10.5, FontWeight.w800, fg),
                ),
                if (block.height > 28)
                  Text(
                    block.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AdminText.ts(9.5, FontWeight.w600, fg),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow();

  @override
  Widget build(BuildContext context) {
    Widget chip(Color bg, Color fg, String label, {bool hatch = false}) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(
            painter: hatch ? const _HatchPainter() : null,
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: fg.withValues(alpha: 0.45)),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(label, style: AdminText.ts(11, FontWeight.w700, fg)),
        ],
      );
    }

    return Wrap(
      spacing: 16,
      runSpacing: 6,
      children: [
        chip(StudioVisuals.mintSoft, StudioVisuals.mint, 'شیفت'),
        chip(StudioVisuals.emberSoft, StudioVisuals.ember, 'مرخصی / مسدود'),
        chip(
          const Color(0xFFE2E8F0),
          const Color(0xFF475569),
          'نوبت مشغول',
          hatch: true,
        ),
      ],
    );
  }
}

/// تاریخ قابل‌لمس داخل دیالوگ — همان قاب Kit، بدون InputDecoration.
class _KitDateTap extends StatelessWidget {
  const _KitDateTap({
    required this.label,
    required this.valueText,
    required this.onTap,
    this.icon = Icons.calendar_month_outlined,
    this.isRequired = false,
  });

  final String label;
  final String valueText;
  final VoidCallback onTap;
  final IconData icon;
  final bool isRequired;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitFieldLabel(label, required: isRequired),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
          child: Container(
            height: DialogKit.inputHeight,
            decoration: BoxDecoration(
              color: DialogKit.inputFill,
              borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
              border: Border.all(color: DialogKit.inputBorder),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Icon(icon, size: 20, color: context.primary),
                const SizedBox(width: 10),
                Expanded(child: Text(valueText, style: adminCellStyle())),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
