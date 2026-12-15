// تب کارگاه‌ها — کارت‌ها (پیش‌فرض) / تقویم فشرده + فیلتر شعبه/جستجو/وضعیت.

import 'package:access_actions/access_actions.dart';
import 'package:centers/centers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:group_events/group_events.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:resources/resources.dart';
import 'package:service_catalog/service_catalog.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/authentication/pages/staff_login_routing.dart'
    show kTabanCenterId, kTabanRegionId;
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/resource_requirement_badge.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/calendar_sync_provider.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_models.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_visuals.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/workshop_admin_dialogs.dart';

enum _WorkshopStatus { all, upcoming, ongoing, completed, cancelled, needsResources }

enum _WorkshopView { cards, calendar }

class WorkshopsTrainingTab extends ConsumerStatefulWidget {
  const WorkshopsTrainingTab({
    super.key,
    this.appLayout = false,
    this.branchId,
  });

  /// چیدمان اپ — کارت‌لیست تمام‌عرض، نه شبکه دسکتاپ فشرده.
  final bool appLayout;

  /// فیلتر شعبه از نوار بالای `/calendar-scheduling`؛ null = همه شعب / آنلاین.
  final int? branchId;

  @override
  ConsumerState<WorkshopsTrainingTab> createState() =>
      _WorkshopsTrainingTabState();
}

class _WorkshopsTrainingTabState extends ConsumerState<WorkshopsTrainingTab> {
  CenterProvider? _center;
  bool _loading = true;
  String _error = '';
  List<GroupEventData> _events = const [];
  List<ProviderSummary> _providers = const [];
  List<ClientSummary> _clients = const [];
  List<ServiceData> _services = const [];
  List<ResourceData> _rooms = const [];
  List<ResourcePoolData> _pools = const [];
  List<BranchData> _branches = const [];
  Jalali _month = Jalali.now();
  int? _selectedDay; // null → کل ماه
  _WorkshopStatus _status = _WorkshopStatus.all;
  _WorkshopView _view = _WorkshopView.cards;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _center = p.Provider.of<CenterProvider>(context, listen: false);
      _center!.addListener(_onCenter);
      _load();
    });
  }

  @override
  void didUpdateWidget(covariant WorkshopsTrainingTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.branchId != widget.branchId) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _center?.removeListener(_onCenter);
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onCenter() {
    if (!mounted) return;
    _load();
  }

  Future<void> _load({bool soft = false}) async {
    if (!mounted) return;
    setState(() {
      if (!soft) _loading = true;
      _error = '';
    });
    try {
      await waitForConcreteCenterScope(context);
      if (!mounted) return;
      final resolved = resolveAndSyncCenterScope(context);
      final hasScope =
          resolved.$1 > 0 || (resolved.$1 == -1 && resolved.$2 > 0);
      if (!hasScope) {
        setState(() {
          _loading = false;
          _events = const [];
          _error = 'مرکز یا موسسه را انتخاب کنید';
        });
        return;
      }
      final cid = resolved.$1;
      final rid = resolved.$2 > 0
          ? resolved.$2
          : (cid == kTabanCenterId ? kTabanRegionId : -1);
      List<GroupEventData> events;
      try {
        events = await ref.read(groupEventsRepositoryProvider).listEvents(
              centerId: cid,
              regionId: rid,
            );
      } catch (e, st) {
        debugPrint('WorkshopsTrainingTab.listEvents failed: $e\n$st');
        if (!mounted) return;
        setState(() {
          _loading = false;
          _error = _friendlyLoadError(e);
        });
        return;
      }
      var providers = <ProviderSummary>[];
      var clients = <ClientSummary>[];
      var services = <ServiceData>[];
      var rooms = <ResourceData>[];
      var pools = <ResourcePoolData>[];
      var branches = <BranchData>[];
      try {
        providers = await ref.read(profilesRepositoryProvider).listProviders(
              centerId: cid,
              regionId: rid,
            );
      } catch (_) {}
      try {
        clients = await ref.read(profilesRepositoryProvider).listClients(
              centerId: cid,
              regionId: rid,
            );
      } catch (_) {}
      try {
        services = await ref.read(serviceCatalogRepositoryProvider).listServices(
              centerId: cid,
              regionId: rid,
            );
      } catch (_) {}
      try {
        rooms = await ref.read(resourcesRepositoryProvider).listResources(
              centerId: cid,
              regionId: rid,
            );
      } catch (_) {}
      try {
        pools = await ref.read(resourcesRepositoryProvider).listPools(
              centerId: cid,
              regionId: rid,
            );
      } catch (_) {}
      try {
        branches = await ref.read(centersRepositoryProvider).listBranches(
              centerId: cid,
              regionId: rid,
            );
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _events = events;
        _providers = providers;
        _clients = clients;
        _services = services;
        _pools = pools;
        _rooms = rooms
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
        if (_rooms.isEmpty) {
          _rooms = rooms.where((r) => r.isActive).toList();
        }
        _branches = [for (final b in branches) if (b.isActive) b];
        _loading = false;
        _error = '';
      });
    } catch (e, st) {
      debugPrint('WorkshopsTrainingTab._load failed: $e\n$st');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _friendlyLoadError(e);
      });
    }
  }

  String _friendlyLoadError(Object e) {
    var msg = 'بارگذاری کارگاه‌ها ناموفق بود';
    if (e is DioException) {
      final friendly = e.friendlyMessage.trim();
      if (friendly.isNotEmpty) msg = friendly;
      final am = (e.error is ApiError)
          ? (e.error as ApiError).message.trim()
          : '';
      if (am.contains('مرکز') || e.response?.statusCode == 400) {
        msg =
            'مرکز را انتخاب کنید (این بخش روی مدیریت کل / بهار نکو کار نمی‌کند — تابان را انتخاب کنید)';
      } else if (am.isNotEmpty) {
        msg = am;
      }
    } else if (e.toString().contains('مرکز')) {
      msg =
          'مرکز را انتخاب کنید (این بخش روی مدیریت کل / بهار نکو کار نمی‌کند — تابان را انتخاب کنید)';
    }
    return msg;
  }

  _WorkshopStatus _lifecycle(GroupEventData e) {
    if (!e.isPublished) return _WorkshopStatus.cancelled;
    final now = DateTime.now();
    final start = DateTime.tryParse(e.startAt)?.toLocal();
    final end = DateTime.tryParse(e.endAt)?.toLocal();
    if (start == null) return _WorkshopStatus.upcoming;
    if (now.isBefore(start)) return _WorkshopStatus.upcoming;
    if (end != null && now.isAfter(end)) return _WorkshopStatus.completed;
    return _WorkshopStatus.ongoing;
  }

  String _statusLabel(_WorkshopStatus s) {
    switch (s) {
      case _WorkshopStatus.all:
        return 'همه';
      case _WorkshopStatus.upcoming:
        return 'پیش‌رو';
      case _WorkshopStatus.ongoing:
        return 'در حال برگزاری';
      case _WorkshopStatus.completed:
        return 'برگزارشده';
      case _WorkshopStatus.cancelled:
        return 'لغوشده';
      case _WorkshopStatus.needsResources:
        return ResourcesStrings.needsResourceCompletion;
    }
  }

  (Color, Color) _statusColors(_WorkshopStatus s) {
    switch (s) {
      case _WorkshopStatus.upcoming:
        return (StudioVisuals.skySoft, StudioVisuals.sky);
      case _WorkshopStatus.ongoing:
        return (StudioVisuals.mintSoft, StudioVisuals.mint);
      case _WorkshopStatus.completed:
        return (StudioVisuals.mistDeep, StudioVisuals.muted);
      case _WorkshopStatus.cancelled:
        return (StudioVisuals.emberSoft, StudioVisuals.ember);
      case _WorkshopStatus.needsResources:
        return (StudioVisuals.emberSoft, StudioVisuals.ember);
      case _WorkshopStatus.all:
        return (StudioVisuals.accentSoft, StudioVisuals.accent);
    }
  }

  String _instructor(GroupEventData e) {
    if (e.providerId == null || e.providerId! <= 0) return '';
    for (final p in _providers) {
      if (p.id == e.providerId) {
        return p.fullName.trim();
      }
    }
    return '';
  }

  ResourceData? _roomOf(GroupEventData e) {
    final id = e.resourceId;
    if (id == null || id <= 0) return null;
    for (final r in _rooms) {
      if (r.id == id) return r;
    }
    return null;
  }

  String _branchName(int? branchId) {
    if (branchId == null || branchId <= 0) return '';
    for (final b in _branches) {
      if (b.id == branchId) {
        return b.name.trim().isEmpty ? 'شعبه' : b.name.trim();
      }
    }
    return '';
  }

  String _deliveryLabel(GroupEventData e) {
    if (e.mode == 'online') return 'آنلاین';
    final mode = GroupEventsStrings.modeLabel(e.mode);
    final room = _roomOf(e);
    final roomName = room == null
        ? ''
        : (room.name.trim().isEmpty ? 'اتاق' : room.name.trim());
    final branch = _branchName(room?.branchId);
    if (roomName.isNotEmpty && branch.isNotEmpty) {
      return '$mode · $roomName / $branch';
    }
    if (roomName.isNotEmpty) return '$mode · $roomName';
    if (branch.isNotEmpty) return '$mode · $branch';
    return mode;
  }

  String _scheduleLabel(GroupEventData e) {
    final s = DateTime.tryParse(e.startAt)?.toLocal();
    final end = DateTime.tryParse(e.endAt)?.toLocal();
    if (s == null) return '—';
    final j = Jalali.fromDateTime(s);
    final hm = '${studioHm(s)}${end != null ? '–${studioHm(end)}' : ''}';
    return '${studioFaNum(j.day)} ${studioJalaliMonths[j.month - 1]} ${studioFaNum(j.year)} · $hm';
  }

  String _priceLabel(GroupEventData e) {
    if (e.pricePerPerson <= 0) return 'رایگان';
    return CommerceFormat.money(e.pricePerPerson);
  }

  bool _matchesBranch(GroupEventData e) {
    final bid = widget.branchId;
    if (bid == null) return true;
    if (e.mode == 'online') return true;
    final room = _roomOf(e);
    if (room == null) return true;
    return room.branchId == bid;
  }

  Map<int, String> get _poolNames => {
        for (final p in _pools) p.id: p.name,
      };

  String _resourcesLabel(GroupEventData e) {
    final reqs = <({int groupId, int quantity})>[];
    for (final row in e.resourceRequirements) {
      final gid = (row['resource_group_id'] as num?)?.toInt() ??
          (row['resource_pool_id'] as num?)?.toInt() ??
          0;
      final qty = (row['quantity'] as num?)?.toInt() ?? 1;
      if (gid > 0) reqs.add((groupId: gid, quantity: qty));
    }
    return formatResourceRequirementsBadge(
      requirements: reqs,
      poolNames: _poolNames,
    );
  }

  List<GroupEventData> get _filtered {
    final q = _searchCtrl.text.trim();
    final rows = _events.where((e) {
      if (!_matchesBranch(e)) return false;
      if (_status == _WorkshopStatus.needsResources) {
        if (!e.needsResourceCompletion) return false;
      } else if (_status != _WorkshopStatus.all && _lifecycle(e) != _status) {
        return false;
      }
      if (q.isEmpty) return true;
      final instructor = _instructor(e);
      final hay = '${e.title} $instructor';
      return hay.contains(q);
    }).toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
    return rows;
  }

  List<GroupEventData> get _monthEvents {
    final y = _month.year;
    final m = _month.month;
    return _filtered.where((e) {
      final s = DateTime.tryParse(e.startAt)?.toLocal();
      if (s == null) return false;
      final j = Jalali.fromDateTime(s);
      return j.year == y && j.month == m;
    }).toList();
  }

  List<GroupEventData> get _calendarList {
    final day = _selectedDay;
    if (day == null) return _monthEvents;
    return _monthEvents.where((e) {
      final s = DateTime.tryParse(e.startAt)?.toLocal();
      if (s == null) return false;
      return Jalali.fromDateTime(s).day == day;
    }).toList();
  }

  Set<int> get _busyDays {
    final days = <int>{};
    for (final e in _monthEvents) {
      final s = DateTime.tryParse(e.startAt)?.toLocal();
      if (s == null) continue;
      days.add(Jalali.fromDateTime(s).day);
    }
    return days;
  }

  bool _watchCanManage() => ref.canAction(GroupEventsActions.manage);

  bool _watchCanRegister() => ref.canAnyAction([
        GroupEventsActions.register,
        GroupEventsActions.manage,
      ]);

  bool _readCanManage() => ref.readCanAction(GroupEventsActions.manage);

  bool _readCanRegister() => ref.readCanAnyAction([
        GroupEventsActions.register,
        GroupEventsActions.manage,
      ]);

  Future<void> _create() async {
    if (!_readCanManage()) return;
    final ok = await showWorkshopFormDialog(
      context: context,
      ref: ref,
      start: DateTime.now().add(const Duration(hours: 1)),
      providers: _providers,
      services: _services,
      rooms: _rooms,
      branches: _branches,
    );
    if (ok && mounted) {
      ToastService().showSuccess(context, 'کارگاه ثبت شد و در تقویم منابع رزرو شد');
      await _load(soft: true);
      ref.read(calendarSyncProvider.notifier).bump();
    }
  }

  Future<void> _edit(GroupEventData e) async {
    if (!_readCanManage()) return;
    final start = DateTime.tryParse(e.startAt)?.toLocal() ?? DateTime.now();
    final ok = await showWorkshopFormDialog(
      context: context,
      ref: ref,
      start: start,
      existing: e,
      providers: _providers,
      services: _services,
      rooms: _rooms,
      branches: _branches,
    );
    if (ok && mounted) {
      ToastService().showSuccess(context, 'کارگاه به‌روز شد');
      await _load(soft: true);
      ref.read(calendarSyncProvider.notifier).bump();
    }
  }

  Future<void> _participants(GroupEventData e) async {
    if (!_readCanRegister()) return;
    await showWorkshopParticipantsDialog(
      context: context,
      ref: ref,
      event: e,
      clients: _clients,
    );
    if (mounted) {
      await _load(soft: true);
      ref.read(calendarSyncProvider.notifier).bump();
    }
  }

  Future<void> _cancelWorkshop(GroupEventData e) async {
    if (!_readCanManage()) return;
    final confirm = await showAdminConfirm(
      context,
      title: 'لغو کارگاه',
      message:
          'کارگاه «${e.title.trim().isEmpty ? 'بدون عنوان' : e.title.trim()}» لغو شود؟ از تقویم منابع هم برداشته می‌شود.',
      confirmLabel: 'لغو کارگاه',
      danger: true,
      icon: Icons.event_busy_outlined,
    );
    if (!confirm.confirmed || !mounted) return;
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(groupEventsRepositoryProvider).updateEvent(
            e.id,
            body: {'is_published': false},
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'کارگاه لغو شد');
      await _load(soft: true);
      ref.read(calendarSyncProvider.notifier).bump();
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'لغو کارگاه ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = context.primary;
    return ColoredBox(
      color: StudioVisuals.canvas,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildToolbar(primary),
          if (_loading) const LinearProgressIndicator(minHeight: 2),
          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    _error,
                    textAlign: TextAlign.center,
                    style: StudioVisuals.body(13),
                  ),
                  const SizedBox(height: 8),
                  AdminButton(
                    label: 'تلاش دوباره',
                    icon: Icons.refresh_rounded,
                    kind: AdminButtonKind.ghost,
                    onPressed: _load,
                  ),
                ],
              ),
            )
          else
            Expanded(
              child: _view == _WorkshopView.cards
                  ? _buildCardsView()
                  : _buildCalendarView(primary),
            ),
        ],
      ),
    );
  }

  Widget _buildToolbar(Color primary) {
    final compact = widget.appLayout;
    final canManage = _watchCanManage();
    return Container(
      margin: EdgeInsets.fromLTRB(
        compact ? 14 : 16,
        compact ? 8 : 12,
        compact ? 14 : 16,
        0,
      ),
      padding: EdgeInsets.fromLTRB(
        compact ? 14 : 16,
        compact ? 12 : 14,
        compact ? 14 : 16,
        compact ? 12 : 14,
      ),
      decoration: BoxDecoration(
        gradient: StudioVisuals.brandWash(primary),
        borderRadius: BorderRadius.circular(StudioVisuals.radiusLg),
        border: Border.all(color: primary.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'کارگاه‌ها',
                  style: StudioVisuals.displayTitle(compact ? 18 : 20),
                ),
              ),
              if (canManage)
                Material(
                  color: StudioVisuals.mint,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: _create,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.add_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '+ کارگاه جدید',
                            style: AdminText.ts(
                              12.5,
                              FontWeight.w800,
                              Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AdminSearchField(
                  controller: _searchCtrl,
                  hint: 'جستجو بر اساس عنوان یا مدرس…',
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              _ViewToggle(
                value: _view,
                onChanged: (v) => setState(() {
                  _view = v;
                  if (v == _WorkshopView.calendar && _selectedDay == null) {
                    // keep month-wide list until a day is picked
                  }
                }),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final s in _WorkshopStatus.values) ...[
                  if (s != _WorkshopStatus.values.first) const SizedBox(width: 8),
                  _StatusChip(
                    label: _statusLabel(s),
                    selected: _status == s,
                    primary: primary,
                    onTap: () => setState(() => _status = s),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardsView() {
    final rows = _filtered;
    final canManage = _watchCanManage();
    final canRegister = _watchCanRegister();
    if (rows.isEmpty) {
      return _EmptyState(
        onCreate: canManage ? _create : null,
        filtered: _events.isNotEmpty,
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final cols = maxW >= 1100
            ? 3
            : maxW >= 720
                ? 2
                : 1;
        const gap = 14.0;
        final pad = widget.appLayout ? 14.0 : 16.0;
        final cardW =
            cols == 1 ? maxW - pad * 2 : (maxW - pad * 2 - gap * (cols - 1)) / cols;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(pad, 12, pad, 24),
          child: Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final e in rows)
                SizedBox(
                  width: cardW,
                  child: _WorkshopCard(
                    event: e,
                    statusLabel: _statusLabel(_lifecycle(e)),
                    statusColors: _statusColors(_lifecycle(e)),
                    delivery: _deliveryLabel(e),
                    instructor: _instructor(e),
                    schedule: _scheduleLabel(e),
                    price: _priceLabel(e),
                    resourcesLabel: _resourcesLabel(e),
                    onParticipants:
                        canRegister ? () => _participants(e) : null,
                    onEdit: canManage ? () => _edit(e) : null,
                    onCancel: !canManage ||
                            _lifecycle(e) == _WorkshopStatus.cancelled
                        ? null
                        : () => _cancelWorkshop(e),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCalendarView(Color primary) {
    final list = _calendarList;
    final compact = widget.appLayout;
    final calendar = _CompactMonthCalendar(
      month: _month,
      busyDays: _busyDays,
      selectedDay: _selectedDay,
      primary: primary,
      onPrev: () => setState(() {
        _month = _month.addMonths(-1);
        _selectedDay = null;
      }),
      onNext: () => setState(() {
        _month = _month.addMonths(1);
        _selectedDay = null;
      }),
      onSelectDay: (day) => setState(() {
        _selectedDay = _selectedDay == day ? null : day;
      }),
    );

    final sideList = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _selectedDay == null
                    ? 'کارگاه‌های ${studioJalaliMonths[_month.month - 1]} ${studioFaNum(_month.year)}'
                    : 'کارگاه‌های روز ${studioFaNum(_selectedDay!)}',
                style: StudioVisuals.title(14),
              ),
            ),
            _StatusChip(
              label: 'نمایش کل ماه',
              selected: _selectedDay == null,
              primary: primary,
              onTap: () => setState(() => _selectedDay = null),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: list.isEmpty
              ? Center(
                  child: Text(
                    'کارگاهی در این بازه نیست',
                    style: StudioVisuals.body(13),
                  ),
                )
              : ListView.separated(
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final e = list[i];
                    final canManage = _watchCanManage();
                    final canRegister = _watchCanRegister();
                    return _WorkshopCard(
                      event: e,
                      statusLabel: _statusLabel(_lifecycle(e)),
                      statusColors: _statusColors(_lifecycle(e)),
                      delivery: _deliveryLabel(e),
                      instructor: _instructor(e),
                      schedule: _scheduleLabel(e),
                      price: _priceLabel(e),
                      onParticipants:
                          canRegister ? () => _participants(e) : null,
                      onEdit: canManage ? () => _edit(e) : null,
                      onCancel: !canManage ||
                              _lifecycle(e) == _WorkshopStatus.cancelled
                          ? null
                          : () => _cancelWorkshop(e),
                    );
                  },
                ),
        ),
      ],
    );

    if (compact) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: [
          calendar,
          const SizedBox(height: 14),
          SizedBox(
            height: 420,
            child: sideList,
          ),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 280,
            child: Align(
              alignment: Alignment.topCenter,
              child: calendar,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(child: sideList),
        ],
      ),
    );
  }
}

class _ViewToggle extends StatelessWidget {
  const _ViewToggle({required this.value, required this.onChanged});

  final _WorkshopView value;
  final ValueChanged<_WorkshopView> onChanged;

  @override
  Widget build(BuildContext context) {
    final primary = context.primary;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: StudioVisuals.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _seg(
            label: 'کارت‌ها',
            selected: value == _WorkshopView.cards,
            primary: primary,
            onTap: () => onChanged(_WorkshopView.cards),
          ),
          _seg(
            label: 'تقویم',
            selected: value == _WorkshopView.calendar,
            primary: primary,
            onTap: () => onChanged(_WorkshopView.calendar),
          ),
        ],
      ),
    );
  }

  Widget _seg({
    required String label,
    required bool selected,
    required Color primary,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected ? primary.withValues(alpha: 0.12) : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(
            label,
            style: AdminText.ts(
              12.5,
              FontWeight.w800,
              selected ? primary : StudioVisuals.muted,
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.selected,
    required this.primary,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? primary.withValues(alpha: 0.14) : Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? primary.withValues(alpha: 0.35) : StudioVisuals.line,
            ),
          ),
          child: Text(
            label,
            style: AdminText.ts(
              12,
              FontWeight.w700,
              selected ? primary : StudioVisuals.muted,
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({this.onCreate, required this.filtered});

  final VoidCallback? onCreate;
  final bool filtered;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: StudioVisuals.accentSoft,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                Icons.school_outlined,
                size: 34,
                color: StudioVisuals.accentDeep,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              filtered
                  ? 'نتیجه‌ای با این فیلتر یافت نشد'
                  : 'هنوز کارگاهی ثبت نشده است',
              style: StudioVisuals.title(15),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              filtered
                  ? 'جستجو یا وضعیت را تغییر دهید'
                  : 'اولین کارگاه را بسازید تا در تقویم و کارت‌ها دیده شود',
              textAlign: TextAlign.center,
              style: StudioVisuals.body(12.5),
            ),
            if (!filtered && onCreate != null) ...[
              const SizedBox(height: 16),
              AdminButton(
                label: '+ کارگاه جدید',
                icon: Icons.add_rounded,
                onPressed: onCreate,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// تقویم ماهانه فشرده — ردیف‌ها ارتفاع ثابت ۴۲px، بدون کشیده شدن عمودی.
class _CompactMonthCalendar extends StatelessWidget {
  const _CompactMonthCalendar({
    required this.month,
    required this.busyDays,
    required this.selectedDay,
    required this.primary,
    required this.onPrev,
    required this.onNext,
    required this.onSelectDay,
  });

  final Jalali month;
  final Set<int> busyDays;
  final int? selectedDay;
  final Color primary;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final ValueChanged<int> onSelectDay;

  static const double _rowH = 42;

  @override
  Widget build(BuildContext context) {
    final first = Jalali(month.year, month.month, 1);
    final lead = first.weekDay - 1;
    final daysInMonth = month.monthLength;
    final cells = lead + daysInMonth;
    final rows = ((cells + 6) ~/ 7);
    final today = Jalali.now();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: StudioVisuals.line),
        boxShadow: StudioVisuals.shadowSoft,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: onPrev,
                icon: const Icon(Icons.chevron_right_rounded),
                visualDensity: VisualDensity.compact,
              ),
              Expanded(
                child: Text(
                  '${studioJalaliMonths[month.month - 1]} ${studioFaNum(month.year)}',
                  textAlign: TextAlign.center,
                  style: StudioVisuals.title(14),
                ),
              ),
              IconButton(
                onPressed: onNext,
                icon: const Icon(Icons.chevron_left_rounded),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (final d in ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'])
                Expanded(
                  child: Text(
                    d,
                    textAlign: TextAlign.center,
                    style: AdminText.ts(
                      AdminText.caption,
                      FontWeight.w600,
                      AdminTokens.muted,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (var r = 0; r < rows; r++)
            SizedBox(
              height: _rowH,
              child: Row(
                children: [
                  for (var c = 0; c < 7; c++)
                    Expanded(
                      child: Builder(
                        builder: (_) {
                          final idx = r * 7 + c;
                          final day = idx - lead + 1;
                          if (day < 1 || day > daysInMonth) {
                            return const SizedBox.shrink();
                          }
                          final busy = busyDays.contains(day);
                          final selected = selectedDay == day;
                          final isToday = today.year == month.year &&
                              today.month == month.month &&
                              today.day == day;
                          return InkWell(
                            onTap: () => onSelectDay(day),
                            customBorder: const CircleBorder(),
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 30,
                                    height: 30,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: selected
                                          ? primary
                                          : isToday
                                              ? primary.withValues(alpha: 0.12)
                                              : null,
                                      border: isToday && !selected
                                          ? Border.all(color: primary, width: 1.4)
                                          : null,
                                    ),
                                    child: Text(
                                      studioFaNum(day),
                                      style: AdminText.ts(
                                        12,
                                        FontWeight.w700,
                                        selected
                                            ? Colors.white
                                            : isToday
                                                ? primary
                                                : AdminTokens.ink,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Container(
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: busy
                                          ? (selected
                                              ? Colors.white.withValues(alpha: 0.9)
                                              : primary)
                                          : Colors.transparent,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _WorkshopCard extends StatelessWidget {
  const _WorkshopCard({
    required this.event,
    required this.statusLabel,
    required this.statusColors,
    required this.delivery,
    required this.instructor,
    required this.schedule,
    required this.price,
    this.resourcesLabel = '',
    this.onParticipants,
    this.onEdit,
    this.onCancel,
  });

  final GroupEventData event;
  final String statusLabel;
  final (Color, Color) statusColors;
  final String delivery;
  final String instructor;
  final String schedule;
  final String price;
  final String resourcesLabel;
  final VoidCallback? onParticipants;
  final VoidCallback? onEdit;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final taken = event.seatsTaken;
    final cap = event.capacity <= 0 ? 1 : event.capacity;
    final progress = (taken / cap).clamp(0.0, 1.0);
    final capLabel =
        '${studioFaNum(taken)} از ${studioFaNum(event.capacity)} نفر';
    final hasInstructor = instructor.trim().isNotEmpty;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: StudioVisuals.lineSoft),
          boxShadow: StudioVisuals.shadowSoft,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    event.title.trim().isEmpty ? 'کارگاه' : event.title.trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: StudioVisuals.title(14.5),
                  ),
                ),
                const SizedBox(width: 8),
                _Pill(
                  label: statusLabel,
                  bg: statusColors.$1,
                  fg: statusColors.$2,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                _Pill(
                  label: delivery,
                  bg: StudioVisuals.violetSoft,
                  fg: StudioVisuals.violet,
                ),
                if (event.needsResourceCompletion)
                  resourceRequirementChip(
                    label: ResourcesStrings.needsResourceCompletion,
                    warning: true,
                  ),
                if (resourcesLabel.trim().isNotEmpty)
                  resourceRequirementChip(label: resourcesLabel),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              hasInstructor ? instructor : 'بدون مدرس',
              style: StudioVisuals.body(
                12.5,
                color: hasInstructor ? StudioVisuals.ink : StudioVisuals.muted,
              ),
            ),
            const SizedBox(height: 4),
            Text(schedule, style: StudioVisuals.body(12)),
            const SizedBox(height: 4),
            Text(price, style: StudioVisuals.body(12)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: StudioVisuals.mistDeep,
                      color: progress >= 1
                          ? StudioVisuals.ember
                          : StudioVisuals.signal,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(capLabel, style: StudioVisuals.title(11.5)),
              ],
            ),
            const SizedBox(height: 12),
            if (onParticipants != null || onEdit != null || onCancel != null)
              Row(
                children: [
                  if (onParticipants != null)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onParticipants,
                        icon: const Icon(Icons.people_outline, size: 16),
                        label: const Text('شرکت‌کنندگان'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: StudioVisuals.ink,
                          side: const BorderSide(color: StudioVisuals.line),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          textStyle: AdminText.ts(
                            12,
                            FontWeight.w700,
                            StudioVisuals.ink,
                          ),
                        ),
                      ),
                    ),
                  if (onParticipants != null && onEdit != null)
                    const SizedBox(width: 8),
                  if (onEdit != null)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('ویرایش'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: StudioVisuals.ink,
                          side: const BorderSide(color: StudioVisuals.line),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          textStyle: AdminText.ts(
                            12,
                            FontWeight.w700,
                            StudioVisuals.ink,
                          ),
                        ),
                      ),
                    ),
                  if (onCancel != null) ...[
                    const SizedBox(width: 4),
                    PopupMenuButton<String>(
                      tooltip: 'بیشتر',
                      onSelected: (v) {
                        if (v == 'cancel') onCancel?.call();
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: 'cancel',
                          child: Text('لغو کارگاه'),
                        ),
                      ],
                      icon: const Icon(Icons.more_vert_rounded, size: 20),
                    ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AdminText.ts(10.5, FontWeight.w700, fg),
      ),
    );
  }
}
