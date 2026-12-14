// نتیجهٔ پیش‌نویس چیدن خودکار — شبکه هفتگی، چیده‌نشده، انتشار / دور ریختن.

import 'package:access_actions/access_actions.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:resources/resources.dart';
import 'package:scheduling/scheduling.dart';
import 'package:service_catalog/service_catalog.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/calendar_sync_provider.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/planning_suggestions_panel.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_models.dart';

String _dioText(Object error, String fallback) {
  if (error is DioException) {
    final msg = error.friendlyMessage.trim();
    if (msg.isNotEmpty) return msg;
  }
  final text = error.toString().trim();
  return text.isEmpty ? fallback : text;
}

void _pop(BuildContext ctx, [bool ok = false]) {
  Navigator.of(ctx, rootNavigator: true).pop(ok);
}

const _weekdayLabels = <String>[
  'شنبه',
  'یکشنبه',
  'دوشنبه',
  'سه‌شنبه',
  'چهارشنبه',
  'پنجشنبه',
  'جمعه',
];

/// نمایش و ویرایش پیش‌نویس برنامه‌ریزی؛ پس از انتشار تقویم را silently refresh می‌کند.
Future<bool> showPlanningRunResultDialog({
  required BuildContext context,
  required WidgetRef ref,
  required PlanningRunData run,
  List<ClientSummary> clients = const [],
  List<ProviderSummary> providers = const [],
  List<ServiceData> services = const [],
  List<ResourceData> rooms = const [],
}) async {
  final canRun = ref.readCanAction(SchedulingActions.planRun);
  if (!canRun) return false;

  final busy = ValueNotifier<bool>(false);
  final bodyKey = GlobalKey<_PlanningRunResultBodyState>();

  try {
    final ok = await showAdminDialog<bool>(
      context,
      title: 'پیش‌نویس برنامه‌ریزی',
      subtitle: 'بررسی، جابجایی و انتشار',
      icon: Icons.calendar_view_week_rounded,
      width: 1100,
      height: 780,
      body: _PlanningRunResultBody(
        key: bodyKey,
        ref: ref,
        busy: busy,
        initial: run,
        clients: clients,
        providers: providers,
        services: services,
        rooms: rooms,
      ),
      actions: [
        ValueListenableBuilder<bool>(
          valueListenable: busy,
          builder: (ctx, isBusy, _) {
            final canPublish = ref.readCanAction(SchedulingActions.planPublish);
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                KitSecondaryButton(
                  label: 'بستن',
                  onPressed: isBusy ? null : () => _pop(ctx, false),
                ),
                const SizedBox(width: 8),
                KitSecondaryButton(
                  label: 'دور ریختن',
                  onPressed: isBusy
                      ? null
                      : () => bodyKey.currentState?.discard(),
                ),
                if (canPublish) ...[
                  const SizedBox(width: 10),
                  AdminPrimaryButton(
                    busy: busy,
                    label: 'انتشار',
                    icon: Icons.publish_rounded,
                    onPressed: () => bodyKey.currentState?.publish(),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
    return ok == true;
  } finally {
    busy.dispose();
  }
}

class _PlanningRunResultBody extends StatefulWidget {
  const _PlanningRunResultBody({
    super.key,
    required this.ref,
    required this.busy,
    required this.initial,
    required this.clients,
    required this.providers,
    required this.services,
    required this.rooms,
  });

  final WidgetRef ref;
  final ValueNotifier<bool> busy;
  final PlanningRunData initial;
  final List<ClientSummary> clients;
  final List<ProviderSummary> providers;
  final List<ServiceData> services;
  final List<ResourceData> rooms;

  @override
  State<_PlanningRunResultBody> createState() => _PlanningRunResultBodyState();
}

class _PlanningRunResultBodyState extends State<_PlanningRunResultBody> {
  late PlanningRunData _run;
  late DateTime _weekStart;
  String? _error;
  PlanningRunItemData? _dragging;
  int _panel = 0; // 0=grid, 1=suggestions

  @override
  void initState() {
    super.initState();
    _run = widget.initial;
    _weekStart = _initialWeek();
  }

  DateTime _initialWeek() {
    for (final item in _run.items) {
      if (!item.isPlaced) continue;
      final start = studioParseLocal(item.startAt);
      if (start != null) return studioWeekStart(start);
    }
    final from = DateHelper.parseApi(_run.dateFrom)?.toLocal();
    if (from != null) return studioWeekStart(from);
    return studioWeekStart(DateTime.now());
  }

  CenterProvider get _scope =>
      p.Provider.of<CenterProvider>(context, listen: false);

  List<PlanningRunItemData> get _placed =>
      _run.items.where((e) => e.isPlaced && e.startAt != null).toList();

  List<PlanningRunItemData> get _unplaced =>
      _run.items.where((e) => e.isUnplaced).toList();

  void _replaceItem(PlanningRunItemData next) {
    final items = _run.items
        .map((e) => e.id == next.id ? next : e)
        .toList(growable: false);
    final placed = items.where((e) => e.isPlaced).length;
    final unplaced = items.length - placed;
    final stats = Map<String, dynamic>.from(_run.stats)
      ..['placed'] = placed
      ..['unplaced'] = unplaced
      ..['total'] = items.length;
    setState(() {
      _run = _run.copyWith(items: items, stats: stats);
      _error = null;
    });
  }

  Future<void> publish() async {
    if (widget.busy.value) return;
    if (!widget.ref.readCanAction(SchedulingActions.planPublish)) {
      setState(() => _error = 'مجوز انتشار برنامه‌ریزی را ندارید');
      return;
    }
    widget.busy.value = true;
    setState(() => _error = null);
    try {
      final scope = _scope;
      await widget.ref.read(schedulingRepositoryProvider).publishPlanningRun(
            _run.id,
            centerId: scope.centerId,
            regionId: scope.regionId,
          );
      if (!mounted) return;
      widget.ref.read(calendarSyncProvider.notifier).bump();
      _pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = _dioText(e, 'انتشار ناموفق بود'));
    } finally {
      widget.busy.value = false;
    }
  }

  Future<void> discard() async {
    if (widget.busy.value) return;
    final confirm = await showAdminDialog<bool>(
      context,
      title: 'دور ریختن پیش‌نویس',
      subtitle: 'این پیش‌نویس حذف می‌شود و قابل بازیابی نیست',
      icon: Icons.delete_outline_rounded,
      width: 420,
      height: 220,
      body: const Padding(
        padding: EdgeInsets.all(8),
        child: Text('آیا از دور ریختن این پیش‌نویس مطمئن هستید؟'),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => _pop(context, false),
        ),
        const SizedBox(width: 10),
        KitPrimaryButton(
          label: 'دور ریختن',
          icon: Icons.delete_forever_rounded,
          onPressed: () => _pop(context, true),
        ),
      ],
    );
    if (confirm != true || !mounted) return;
    widget.busy.value = true;
    setState(() => _error = null);
    try {
      final scope = _scope;
      await widget.ref.read(schedulingRepositoryProvider).discardPlanningRun(
            _run.id,
            centerId: scope.centerId,
            regionId: scope.regionId,
          );
      if (!mounted) return;
      _pop(context, false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = _dioText(e, 'دور ریختن ناموفق بود'));
    } finally {
      widget.busy.value = false;
    }
  }

  Future<void> _moveItem(
    PlanningRunItemData item, {
    required DateTime start,
    int? providerId,
    List<int>? resources,
  }) async {
    if (widget.busy.value) return;
    final duration = () {
      final a = studioParseLocal(item.startAt);
      final b = studioParseLocal(item.endAt);
      if (a != null && b != null) {
        final m = b.difference(a).inMinutes;
        if (m > 0) return m;
      }
      return 50;
    }();
    final end = start.add(Duration(minutes: duration));
    widget.busy.value = true;
    setState(() => _error = null);
    try {
      final scope = _scope;
      final next = await widget.ref
          .read(schedulingRepositoryProvider)
          .patchPlanningRunItem(
            _run.id,
            item.id,
            {
              'provider_id': providerId ?? item.providerId,
              'start_at': start.toUtc().toIso8601String(),
              'end_at': end.toUtc().toIso8601String(),
              'resources': resources ?? item.resources,
              'mode': item.mode,
            },
            centerId: scope.centerId,
            regionId: scope.regionId,
          );
      if (!mounted) return;
      if (next.isUnplaced) {
        ToastService().showError(
          context,
          next.reason.trim().isEmpty
              ? 'جابجایی پذیرفته نشد'
              : next.reason.trim(),
        );
      }
      _replaceItem(next);
    } catch (e) {
      if (!mounted) return;
      final msg = _dioText(e, 'جابجایی ناموفق بود');
      ToastService().showError(context, msg);
      setState(() => _error = msg);
    } finally {
      widget.busy.value = false;
    }
  }

  Future<void> _openMoveDialog(PlanningRunItemData item) async {
    final start = studioParseLocal(item.startAt) ?? DateTime.now();
    DateTime pickedStart = start;
    int providerId = item.providerId ?? 0;
    final busy = ValueNotifier<bool>(false);

    final providerItems = <(int, String)>[
      (0, 'بدون تغییر مشاور'),
      for (final pvd in widget.providers)
        (
          pvd.id,
          pvd.fullName.trim().isEmpty ? 'مشاور' : pvd.fullName.trim(),
        ),
    ];

    final ok = await showAdminDialog<bool>(
      context,
      title: 'جابجایی جلسه',
      subtitle: studioClientName(widget.clients, item.clientId),
      icon: Icons.swap_horiz_rounded,
      width: 480,
      height: 360,
      body: StatefulBuilder(
        builder: (ctx, setLocal) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const KitFieldLabel('مشاور'),
                  AdminDropdown<int>(
                    value: providerItems.any((e) => e.$1 == providerId)
                        ? providerId
                        : 0,
                    items: providerItems,
                    searchable: providerItems.length > 6,
                    onChanged: (v) => setLocal(() => providerId = v ?? 0),
                  ),
                  const SizedBox(height: 12),
                  const KitFieldLabel('زمان شروع'),
                  Material(
                    color: DialogKit.inputFill,
                    borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
                    child: InkWell(
                      onTap: () async {
                        final picked = await showDialog<DateTime>(
                          context: ctx,
                          builder: (_) => JalaliDateTimePickerDialog(
                            initial: pickedStart,
                            includeTime: true,
                          ),
                        );
                        if (picked != null) {
                          setLocal(() => pickedStart = picked);
                        }
                      },
                      borderRadius:
                          BorderRadius.circular(DialogKit.fieldRadius),
                      child: Container(
                        height: DialogKit.inputHeight,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          borderRadius:
                              BorderRadius.circular(DialogKit.fieldRadius),
                          border: Border.all(color: DialogKit.inputBorder),
                        ),
                        alignment: Alignment.centerRight,
                        child: Text(
                          DateHelper.toPersianDateTime(pickedStart),
                          style: TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => _pop(context, false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'اعمال',
          icon: Icons.check_rounded,
          onPressed: () => _pop(context, true),
        ),
      ],
    );
    busy.dispose();
    if (ok != true || !mounted) return;
    await _moveItem(
      item,
      start: pickedStart,
      providerId: providerId > 0 ? providerId : item.providerId,
    );
  }

  String _client(PlanningRunItemData item) =>
      studioClientName(widget.clients, item.clientId);

  String _provider(PlanningRunItemData item) =>
      studioProviderName(widget.providers, item.providerId);

  String _service(PlanningRunItemData item) =>
      studioServiceName(widget.services, item.serviceId);

  String _room(PlanningRunItemData item) {
    if (item.mode == 'online') return 'آنلاین';
    if (item.mode == 'phone') return 'تلفنی';
    final name = studioResourceName(widget.rooms, item.roomId);
    return name.isEmpty ? '—' : name;
  }

  Map<String, List<PlanningRunItemData>> _cellsForWeek() {
    final map = <String, List<PlanningRunItemData>>{};
    final weekEnd = _weekStart.add(const Duration(days: 7));
    for (final item in _placed) {
      final start = studioParseLocal(item.startAt);
      if (start == null) continue;
      if (start.isBefore(_weekStart) || !start.isBefore(weekEnd)) continue;
      final key =
          '${studioIsoDate(start)}|${start.hour.toString().padLeft(2, '0')}';
      map.putIfAbsent(key, () => []).add(item);
    }
    for (final list in map.values) {
      list.sort((a, b) {
        final as = studioParseLocal(a.startAt) ?? DateTime(0);
        final bs = studioParseLocal(b.startAt) ?? DateTime(0);
        return as.compareTo(bs);
      });
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final cells = _cellsForWeek();
    final weekTitle =
        '${DateHelper.toPersianDateShort(_weekStart)} تا ${DateHelper.toPersianDateShort(_weekStart.add(const Duration(days: 6)))}';
    final hours = List<int>.generate(
      studioGridEndHour - studioGridStartHour,
      (i) => studioGridStartHour + i,
    );
    final canSuggest =
        widget.ref.readCanAction(SchedulingActions.planSuggest);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _SummaryChip(
                label: 'چیده شده',
                value: studioFaNum(_run.placedCount),
                color: AdminTokens.green,
              ),
              _SummaryChip(
                label: 'چیده نشده',
                value: studioFaNum(_run.unplacedCount),
                color: AdminTokens.orange,
              ),
              _SummaryChip(
                label: 'مصرف منابع',
                value: '${studioFaNum(_run.usagePercent)}٪',
                color: AdminTokens.blue,
              ),
              if (canSuggest) ...[
                const SizedBox(width: 4),
                _ResultPanelChip(
                  label: 'شبکه پیش‌نویس',
                  active: _panel == 0,
                  onTap: () => setState(() => _panel = 0),
                ),
                _ResultPanelChip(
                  label: 'پیشنهادهای بهبود چینش',
                  active: _panel == 1,
                  onTap: () => setState(() => _panel = 1),
                ),
              ],
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: AdminText.ts(
                AdminText.caption,
                FontWeight.w600,
                AdminTokens.red,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Expanded(
            child: canSuggest && _panel == 1
                ? PlanningSuggestionsPanel(
                    runId: _run.id,
                    branchId: _run.branchId,
                    embedded: true,
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 3,
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: AdminTokens.border),
                            borderRadius: BorderRadius.circular(12),
                            color: Colors.white,
                          ),
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                                child: Row(
                                  children: [
                                    IconButton(
                                      tooltip: 'هفته قبل',
                                      onPressed: () => setState(() {
                                        _weekStart = _weekStart
                                            .subtract(const Duration(days: 7));
                                      }),
                                      icon: const Icon(
                                        Icons.chevron_right_rounded,
                                      ),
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
                                      onPressed: () => setState(() {
                                        _weekStart = _weekStart
                                            .add(const Duration(days: 7));
                                      }),
                                      icon: const Icon(
                                        Icons.chevron_left_rounded,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Divider(height: 1),
                              Expanded(
                                child: _WeekGrid(
                                  weekStart: _weekStart,
                                  hours: hours,
                                  cells: cells,
                                  dragging: _dragging,
                                  clientLabel: _client,
                                  providerLabel: _provider,
                                  serviceLabel: _service,
                                  roomLabel: _room,
                                  onDragStarted: (item) =>
                                      setState(() => _dragging = item),
                                  onDragEnded: () =>
                                      setState(() => _dragging = null),
                                  onMoveTap: _openMoveDialog,
                                  onDrop: (item, day, hour) {
                                    final start = DateTime(
                                      day.year,
                                      day.month,
                                      day.day,
                                      hour,
                                    );
                                    return _moveItem(
                                      item,
                                      start: start,
                                      providerId: item.providerId,
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 280,
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: AdminTokens.border),
                            borderRadius: BorderRadius.circular(12),
                            color: AdminTokens.hoverPale,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(12, 12, 12, 8),
                                child: Text(
                                  'چیده نشده (${studioFaNum(_unplaced.length)})',
                                  style: AdminText.ts(
                                    13.5,
                                    FontWeight.w800,
                                    AdminTokens.ink,
                                  ),
                                ),
                              ),
                              const Divider(height: 1),
                              Expanded(
                                child: _unplaced.isEmpty
                                    ? Center(
                                        child: Text(
                                          'همه موارد چیده شدند',
                                          style: AdminText.ts(
                                            12.5,
                                            FontWeight.w600,
                                            AdminTokens.muted,
                                          ),
                                        ),
                                      )
                                    : ListView.separated(
                                        padding: const EdgeInsets.all(10),
                                        itemCount: _unplaced.length,
                                        separatorBuilder: (_, _) =>
                                            const SizedBox(height: 8),
                                        itemBuilder: (ctx, i) {
                                          final item = _unplaced[i];
                                          return Container(
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              border: Border.all(
                                                color: AdminTokens.border,
                                              ),
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: [
                                                Text(
                                                  _client(item),
                                                  style: AdminText.ts(
                                                    13,
                                                    FontWeight.w800,
                                                    AdminTokens.ink,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  _service(item),
                                                  style: AdminText.ts(
                                                    12,
                                                    FontWeight.w600,
                                                    AdminTokens.muted,
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                  item.reason.trim().isEmpty
                                                      ? 'دلیل ثبت نشده'
                                                      : item.reason.trim(),
                                                  style: AdminText.ts(
                                                    12,
                                                    FontWeight.w600,
                                                    AdminTokens.orange,
                                                  ),
                                                ),
                                                Align(
                                                  alignment:
                                                      Alignment.centerLeft,
                                                  child: TextButton(
                                                    onPressed: () =>
                                                        _openMoveDialog(item),
                                                    child:
                                                        const Text('جابجایی'),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        },
                                      ),
                              ),
                            ],
                          ),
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

class _ResultPanelChip extends StatelessWidget {
  const _ResultPanelChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? AdminTokens.bluePale : AdminTokens.hoverPale,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(
            label,
            style: AdminText.ts(
              12,
              FontWeight.w700,
              active ? AdminTokens.blue : AdminTokens.muted,
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: AdminText.ts(12, FontWeight.w600, AdminTokens.muted),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: AdminText.ts(13, FontWeight.w800, color),
          ),
        ],
      ),
    );
  }
}

class _WeekGrid extends StatelessWidget {
  const _WeekGrid({
    required this.weekStart,
    required this.hours,
    required this.cells,
    required this.dragging,
    required this.clientLabel,
    required this.providerLabel,
    required this.serviceLabel,
    required this.roomLabel,
    required this.onDragStarted,
    required this.onDragEnded,
    required this.onMoveTap,
    required this.onDrop,
  });

  final DateTime weekStart;
  final List<int> hours;
  final Map<String, List<PlanningRunItemData>> cells;
  final PlanningRunItemData? dragging;
  final String Function(PlanningRunItemData) clientLabel;
  final String Function(PlanningRunItemData) providerLabel;
  final String Function(PlanningRunItemData) serviceLabel;
  final String Function(PlanningRunItemData) roomLabel;
  final ValueChanged<PlanningRunItemData> onDragStarted;
  final VoidCallback onDragEnded;
  final ValueChanged<PlanningRunItemData> onMoveTap;
  final Future<void> Function(PlanningRunItemData item, DateTime day, int hour)
      onDrop;

  @override
  Widget build(BuildContext context) {
    final days = List<DateTime>.generate(
      7,
      (i) => weekStart.add(Duration(days: i)),
    );

    return SingleChildScrollView(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Table(
            defaultColumnWidth: const FixedColumnWidth(148),
            columnWidths: const {0: FixedColumnWidth(56)},
            border: TableBorder.all(color: AdminTokens.border, width: 0.7),
            children: [
              TableRow(
                decoration: BoxDecoration(color: AdminTokens.hoverPale),
                children: [
                  _headerCell('ساعت'),
                  for (var i = 0; i < 7; i++)
                    _headerCell(
                      '${_weekdayLabels[i]}\n${DateHelper.toPersianDateShort(days[i])}',
                    ),
                ],
              ),
              for (final hour in hours)
                TableRow(
                  children: [
                    _headerCell(
                      '${studioFaNum(hour)}:۰۰',
                      align: Alignment.center,
                    ),
                    for (final day in days)
                      _SlotCell(
                        day: day,
                        hour: hour,
                        items: cells[
                                '${studioIsoDate(day)}|${hour.toString().padLeft(2, '0')}'] ??
                            const [],
                        dragging: dragging,
                        clientLabel: clientLabel,
                        providerLabel: providerLabel,
                        serviceLabel: serviceLabel,
                        roomLabel: roomLabel,
                        onDragStarted: onDragStarted,
                        onDragEnded: onDragEnded,
                        onMoveTap: onMoveTap,
                        onDrop: onDrop,
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _headerCell(String text, {Alignment align = Alignment.center}) {
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      alignment: align,
      padding: const EdgeInsets.all(6),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AdminText.ts(11.5, FontWeight.w800, AdminTokens.ink),
      ),
    );
  }
}

class _SlotCell extends StatelessWidget {
  const _SlotCell({
    required this.day,
    required this.hour,
    required this.items,
    required this.dragging,
    required this.clientLabel,
    required this.providerLabel,
    required this.serviceLabel,
    required this.roomLabel,
    required this.onDragStarted,
    required this.onDragEnded,
    required this.onMoveTap,
    required this.onDrop,
  });

  final DateTime day;
  final int hour;
  final List<PlanningRunItemData> items;
  final PlanningRunItemData? dragging;
  final String Function(PlanningRunItemData) clientLabel;
  final String Function(PlanningRunItemData) providerLabel;
  final String Function(PlanningRunItemData) serviceLabel;
  final String Function(PlanningRunItemData) roomLabel;
  final ValueChanged<PlanningRunItemData> onDragStarted;
  final VoidCallback onDragEnded;
  final ValueChanged<PlanningRunItemData> onMoveTap;
  final Future<void> Function(PlanningRunItemData item, DateTime day, int hour)
      onDrop;

  @override
  Widget build(BuildContext context) {
    return DragTarget<PlanningRunItemData>(
      onWillAcceptWithDetails: (details) => details.data.id > 0,
      onAcceptWithDetails: (details) {
        onDrop(details.data, day, hour);
      },
      builder: (ctx, candidate, rejected) {
        final highlight = candidate.isNotEmpty;
        return Container(
          constraints: const BoxConstraints(minHeight: 72),
          color: highlight
              ? AdminTokens.blue.withValues(alpha: 0.08)
              : Colors.white,
          padding: const EdgeInsets.all(4),
          child: items.isEmpty
              ? const SizedBox.shrink()
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final item in items)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: _ItemCard(
                            item: item,
                            client: clientLabel(item),
                            counselor: providerLabel(item),
                            service: serviceLabel(item),
                            room: roomLabel(item),
                            onDragStarted: () => onDragStarted(item),
                            onDragEnded: onDragEnded,
                            onMoveTap: () => onMoveTap(item),
                          ),
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    required this.item,
    required this.client,
    required this.counselor,
    required this.service,
    required this.room,
    required this.onDragStarted,
    required this.onDragEnded,
    required this.onMoveTap,
  });

  final PlanningRunItemData item;
  final String client;
  final String counselor;
  final String service;
  final String room;
  final VoidCallback onDragStarted;
  final VoidCallback onDragEnded;
  final VoidCallback onMoveTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AdminTokens.hoverPale,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AdminTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            client,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AdminText.ts(11.5, FontWeight.w800, AdminTokens.ink),
          ),
          Text(
            counselor,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AdminText.ts(10.5, FontWeight.w600, AdminTokens.muted),
          ),
          Text(
            service,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AdminText.ts(10.5, FontWeight.w600, AdminTokens.muted),
          ),
          Text(
            room,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AdminText.ts(10.5, FontWeight.w600, AdminTokens.muted),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              onTap: onMoveTap,
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  'جابجایی',
                  style: AdminText.ts(10.5, FontWeight.w700, AdminTokens.blue),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return LongPressDraggable<PlanningRunItemData>(
      data: item,
      onDragStarted: onDragStarted,
      onDragEnd: (_) => onDragEnded(),
      feedback: Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(width: 120, child: card),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: card),
      child: card,
    );
  }
}
