// بوم تقویم استودیو — روز / هفته / ماه، کشیدن، تغییر مدت، انتخاب بازه.

import 'package:flutter/material.dart';
import 'package:profiles/profiles.dart';
import 'package:resources/resources.dart';
import 'package:scheduling/scheduling.dart';
import 'package:service_catalog/service_catalog.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_calendar_layout.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_models.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_visuals.dart';

typedef StudioCreate = void Function(
  String kind,
  DateTime start,
  DateTime end,
  StudioColumn column,
);

typedef StudioDrop = void Function(
  StudioDragData data,
  DateTime start,
  StudioColumn column,
);

typedef StudioResize = void Function(
  CalendarAppointmentItem item,
  DateTime newEnd,
);

class StudioCalendarCanvas extends StatelessWidget {
  const StudioCalendarCanvas({
    super.key,
    required this.view,
    required this.axis,
    required this.anchor,
    required this.feed,
    required this.providers,
    required this.resources,
    required this.clients,
    required this.services,
    required this.selected,
    required this.onSelect,
    this.onCreate,
    this.onDrop,
    this.onResize,
    required this.onJumpDay,
  });

  final StudioViewMode view;
  final StudioAxis axis;
  final DateTime anchor;
  final CalendarFeedData feed;
  final List<ProviderSummary> providers;
  final List<ResourceData> resources;
  final List<ClientSummary> clients;
  final List<ServiceData> services;
  final StudioSelection? selected;
  final ValueChanged<StudioSelection> onSelect;
  final StudioCreate? onCreate;
  final StudioDrop? onDrop;
  final StudioResize? onResize;
  final ValueChanged<DateTime> onJumpDay;

  @override
  Widget build(BuildContext context) {
    if (view == StudioViewMode.month) {
      return _MonthGrid(
        anchor: anchor,
        feed: _feedForSpan(),
        clients: clients,
        selected: selected,
        onSelect: onSelect,
        onJumpDay: onJumpDay,
        onDrop: onDrop,
      );
    }
    final columns = _columns();
    if (columns.isEmpty) {
      return const Center(child: Text('ستونی برای نمایش نیست'));
    }
    return _TimeGrid(
      key: ValueKey(
        'grid-${studioIsoDate(studioSelectedDay(anchor))}-$view-$axis',
      ),
      columns: columns,
      feed: view == StudioViewMode.week ? _feedForSpan() : feed,
      clients: clients,
      services: services,
      resources: resources,
      selected: selected,
      onSelect: onSelect,
      onCreate: onCreate,
      onDrop: onDrop,
      onResize: onResize,
    );
  }

  List<StudioColumn> _columns() {
    final selected = studioSelectedDay(anchor);
    if (view == StudioViewMode.week) {
      final start = studioWeekStart(selected);
      return [
        for (var i = 0; i < 7; i++)
          StudioColumn(
            id: i,
            kind: 'day',
            day: start.add(Duration(days: i)),
            label: _weekdayShort(start.add(Duration(days: i))),
          ),
      ];
    }
    if (axis == StudioAxis.counselor) {
      final cols = [
        for (final row in providers)
          StudioColumn(
            id: row.id,
            kind: 'provider',
            day: selected,
            label: row.fullName.trim().isEmpty ? 'مشاور' : row.fullName.trim(),
          ),
      ];
      if (_needsUnassignedProvider()) {
        cols.add(
          StudioColumn(
            id: 0,
            kind: 'provider',
            day: selected,
            label: 'بدون تخصیص',
          ),
        );
      }
      return cols;
    }
    final rooms = resources.where(studioRoomLike).toList();
    final source = rooms.isEmpty ? resources.where((r) => r.isActive).toList() : rooms;
    final cols = [
      for (final row in source)
        StudioColumn(
          id: row.id,
          kind: 'resource',
          day: selected,
          label: row.name.trim().isEmpty ? 'اتاق' : row.name.trim(),
        ),
    ];
    if (_needsUnassignedResource()) {
      cols.add(
        StudioColumn(
          id: 0,
          kind: 'resource',
          day: selected,
          label: 'بدون اتاق',
        ),
      );
    }
    if (_hasOnlineOn(selected)) {
      cols.add(
        StudioColumn(
          id: -2,
          kind: 'online',
          day: selected,
          label: 'آنلاین',
        ),
      );
    }
    return cols;
  }

  CalendarFeedData _feedForSpan() {
    bool providerVisible(int? id) {
      if (id == null || id <= 0) return true;
      return providers.any((row) => row.id == id);
    }

    bool resourceVisible(int? id, String mode) {
      if (mode == 'online') return true;
      if (id == null || id <= 0) return true;
      return resources.any((row) => row.id == id);
    }

    if (axis == StudioAxis.counselor) {
      return CalendarFeedData(
        dateFrom: feed.dateFrom,
        dateTo: feed.dateTo,
        branchId: feed.branchId,
        bufferMinutes: feed.bufferMinutes,
        appointments: feed.appointments.where((e) => providerVisible(e.providerId)).toList(),
        workshops: feed.workshops.where((e) => providerVisible(e.providerId)).toList(),
        blocks: feed.blocks
            .where((e) => e.ownerType != 'provider' || providerVisible(e.ownerId))
            .toList(),
        shifts: feed.shifts,
        busyDays: feed.busyDays,
        busyDayCounts: feed.busyDayCounts,
      );
    }
    return CalendarFeedData(
      dateFrom: feed.dateFrom,
      dateTo: feed.dateTo,
      branchId: feed.branchId,
      bufferMinutes: feed.bufferMinutes,
      appointments:
          feed.appointments.where((e) => resourceVisible(e.resourceId, e.mode)).toList(),
      workshops: feed.workshops.where((e) => resourceVisible(e.resourceId, e.mode)).toList(),
      blocks: feed.blocks
          .where((e) => e.ownerType != 'resource' || resourceVisible(e.ownerId, 'in_person'))
          .toList(),
      shifts: feed.shifts,
      busyDays: feed.busyDays,
      busyDayCounts: feed.busyDayCounts,
    );
  }

  bool _hasOnlineOn(DateTime day) {
    for (final item in feed.appointments) {
      if (item.mode != 'online') continue;
      final start = studioParseLocal(item.startAt);
      if (start != null && studioSameDay(start, day)) return true;
    }
    for (final item in feed.workshops) {
      if (item.mode != 'online') continue;
      final start = studioParseLocal(item.startAt);
      if (start != null && studioSameDay(start, day)) return true;
    }
    return false;
  }

  bool _needsUnassignedProvider() {
    final ids = providers.map((e) => e.id).toSet();
    final day = studioSelectedDay(anchor);
    for (final item in feed.appointments) {
      final start = studioParseLocal(item.startAt);
      if (start == null || !studioSameDay(start, day)) continue;
      final id = item.providerId ?? 0;
      if (id <= 0 || !ids.contains(id)) return true;
    }
    return false;
  }

  bool _needsUnassignedResource() {
    final ids = resources.map((e) => e.id).toSet();
    final day = studioSelectedDay(anchor);
    for (final item in feed.appointments) {
      final start = studioParseLocal(item.startAt);
      if (start == null || !studioSameDay(start, day)) continue;
      if (item.mode == 'online') continue;
      final id = item.resourceId ?? 0;
      if (id <= 0 || !ids.contains(id)) return true;
    }
    return false;
  }

  String _weekdayShort(DateTime day) {
    const names = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
    final index = (day.weekday + 1) % 7;
    final j = Jalali.fromDateTime(day);
    return '${names[index]} ${NumberHelper.toPersian(j.day)}';
  }
}

class _TimeGrid extends StatefulWidget {
  const _TimeGrid({
    super.key,
    required this.columns,
    required this.feed,
    required this.clients,
    required this.services,
    required this.resources,
    required this.selected,
    required this.onSelect,
    required this.onCreate,
    required this.onDrop,
    required this.onResize,
  });

  final List<StudioColumn> columns;
  final CalendarFeedData feed;
  final List<ClientSummary> clients;
  final List<ServiceData> services;
  final List<ResourceData> resources;
  final StudioSelection? selected;
  final ValueChanged<StudioSelection> onSelect;
  final StudioCreate? onCreate;
  final StudioDrop? onDrop;
  final StudioResize? onResize;

  @override
  State<_TimeGrid> createState() => _TimeGridState();
}

class _TimeGridState extends State<_TimeGrid> {
  final _header = ScrollController();
  final _body = ScrollController();
  final _vScroll = ScrollController();
  bool _syncing = false;

  int get _slotCount =>
      ((studioGridEndHour - studioGridStartHour) * 60) ~/ studioSlotMinutes;

  double get _gridHeight =>
      (studioGridEndHour - studioGridStartHour) * studioHourHeight;

  @override
  void initState() {
    super.initState();
    _body.addListener(() => _mirror(_body, _header));
    _header.addListener(() => _mirror(_header, _body));
  }

  void _mirror(ScrollController from, ScrollController to) {
    if (_syncing || !from.hasClients || !to.hasClients) return;
    if ((from.offset - to.offset).abs() < 0.5) return;
    _syncing = true;
    to.jumpTo(from.offset.clamp(0.0, to.position.maxScrollExtent));
    _syncing = false;
  }

  @override
  void dispose() {
    _header.dispose();
    _body.dispose();
    _vScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const gutter = 64.0;
    const colW = 176.0;
    final width = gutter + widget.columns.length * colW;
    // اسکرول‌بار افقی خاموش تا عرض هدر و بدنه یکی بماند.
    final noBar = ScrollConfiguration.of(context).copyWith(scrollbars: false);
    return Column(
      children: [
        SizedBox(
          height: 42,
          child: ScrollConfiguration(
            behavior: noBar,
            child: ListView(
              controller: _header,
              scrollDirection: Axis.horizontal,
              children: [
                SizedBox(
                  width: width,
                  child: Row(
                    children: [
                      const SizedBox(width: gutter),
                      for (final col in widget.columns)
                        SizedBox(
                          width: colW,
                          child: Center(
                            child: Text(
                              col.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AdminText.ts(
                                12.5,
                                FontWeight.w700,
                                AdminTokens.ink,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1, color: AdminTokens.border),
        Expanded(
          child: Scrollbar(
            controller: _vScroll,
            child: SingleChildScrollView(
              controller: _vScroll,
              child: SizedBox(
                height: _gridHeight,
                child: ScrollConfiguration(
                  behavior: noBar,
                  child: ListView(
                    controller: _body,
                    scrollDirection: Axis.horizontal,
                    children: [
                      SizedBox(
                        width: width,
                        height: _gridHeight,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Gutter(height: _gridHeight),
                            for (final col in widget.columns)
                              _Column(
                                column: col,
                                width: colW,
                                height: _gridHeight,
                                slotCount: _slotCount,
                                feed: widget.feed,
                                clients: widget.clients,
                                services: widget.services,
                                resources: widget.resources,
                                selected: widget.selected,
                                onSelect: widget.onSelect,
                                onCreate: widget.onCreate,
                                onDrop: widget.onDrop,
                                onResize: widget.onResize,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Gutter extends StatelessWidget {
  const _Gutter({required this.height});
  final double height;

  @override
  Widget build(BuildContext context) {
    final hours = studioGridEndHour - studioGridStartHour;
    return SizedBox(
      width: 64,
      height: height,
      child: Stack(
        children: [
          for (var i = 0; i < hours; i++)
            Positioned(
              top: i * studioHourHeight,
              right: 6,
              child: Text(
                studioClock('${(studioGridStartHour + i).toString().padLeft(2, '0')}:00'),
                style: AdminText.ts(11, FontWeight.w600, AdminTokens.muted),
              ),
            ),
        ],
      ),
    );
  }
}

class _Column extends StatefulWidget {
  const _Column({
    required this.column,
    required this.width,
    required this.height,
    required this.slotCount,
    required this.feed,
    required this.clients,
    required this.services,
    required this.resources,
    required this.selected,
    required this.onSelect,
    required this.onCreate,
    required this.onDrop,
    required this.onResize,
  });

  final StudioColumn column;
  final double width;
  final double height;
  final int slotCount;
  final CalendarFeedData feed;
  final List<ClientSummary> clients;
  final List<ServiceData> services;
  final List<ResourceData> resources;
  final StudioSelection? selected;
  final ValueChanged<StudioSelection> onSelect;
  final StudioCreate? onCreate;
  final StudioDrop? onDrop;
  final StudioResize? onResize;

  @override
  State<_Column> createState() => _ColumnState();
}

class _ColumnState extends State<_Column> {
  DateTime? _ghostStart;
  Duration? _ghostDuration;
  String _ghostLabel = '';
  Color _ghostColor = AdminTokens.blue;

  StudioColumn get column => widget.column;
  CalendarFeedData get feed => widget.feed;
  List<ServiceData> get services => widget.services;

  double get _slotH => studioHourHeight / (60 / studioSlotMinutes);

  DateTime _slotStart(int index) {
    final base = column.day ?? DateTime.now();
    final minutes = studioGridStartHour * 60 + index * studioSlotMinutes;
    return DateTime(base.year, base.month, base.day, minutes ~/ 60, minutes % 60);
  }

  int _snapStepFor(StudioDragData data) {
    final appt = data.appointment;
    if (appt == null) return studioDragSnapMinutes;
    for (final s in services) {
      if (s.id == appt.serviceId) {
        return studioResolveSnapStep(serviceStepMinutes: s.durationMinutes);
      }
    }
    return studioDragSnapMinutes;
  }

  Duration _dragDuration(StudioDragData data) {
    final appt = data.appointment;
    if (appt != null) {
      final start = studioParseLocal(appt.startAt);
      final end = studioParseLocal(appt.endAt);
      if (start != null && end != null && end.isAfter(start)) {
        return end.difference(start);
      }
    }
    return const Duration(minutes: 50);
  }

  DateTime? _timeFromGlobal(Offset global, StudioDragData data) {
    final day = column.day;
    if (day == null) return null;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    // LongPressDraggable reports the feedback top-left; aim near card center.
    final local = box.globalToLocal(global.translate(0, 18));
    return studioTimeFromGridY(
      local.dy.clamp(0.0, widget.height),
      day: day,
      step: _snapStepFor(data),
    );
  }

  void _setGhost(StudioDragData data, DateTime start) {
    final dur = _dragDuration(data);
    final end = start.add(dur);
    final title = data.appointment == null
        ? 'جابه‌جایی'
        : studioClientName(
            widget.clients,
            data.appointment!.clientId,
            fallback: data.appointment!.clientName,
          );
    setState(() {
      _ghostStart = start;
      _ghostDuration = dur;
      _ghostLabel = '$title · ${studioHm(start)} – ${studioHm(end)}';
      _ghostColor = data.appointment == null
          ? AdminTokens.blue
          : studioAppointmentStatusColor(data.appointment!.status);
    });
  }

  void _clearGhost() {
    if (_ghostStart == null) return;
    setState(() {
      _ghostStart = null;
      _ghostDuration = null;
      _ghostLabel = '';
    });
  }

  bool _open(DateTime slot) {
    // مرخصی / مسدود → هاشور
    if (_blocked(slot)) return false;
    final minute = slot.hour * 60 + slot.minute;
    if (column.kind == 'online') return true;
    // فقط خارج از شیفت مشاور/اتاق هاشور می‌خورد؛ بدون شیفت تعریف‌شده = باز.
    if (column.kind == 'provider' && column.id > 0) {
      return studioMinuteInShift(
        shifts: feed.shifts,
        ownerType: 'provider',
        ownerId: column.id,
        day: slot,
        minuteOfDay: minute,
      );
    }
    if (column.kind == 'resource' && column.id > 0) {
      return studioMinuteInShift(
        shifts: feed.shifts,
        ownerType: 'resource',
        ownerId: column.id,
        day: slot,
        minuteOfDay: minute,
      );
    }
    return true;
  }

  bool _blocked(DateTime slot) {
    for (final block in feed.blocks) {
      if (!_blockMatches(block)) continue;
      final start = studioParseLocal(block.startAt);
      final end = studioParseLocal(block.endAt);
      if (start == null || end == null) continue;
      if (!slot.isBefore(start) && slot.isBefore(end)) return true;
      if (slot.isAtSameMomentAs(start)) return true;
    }
    return false;
  }

  bool _blockMatches(CalendarBlockItem block) {
    if (column.kind == 'online') return false;
    if (column.kind == 'day') {
      final start = studioParseLocal(block.startAt);
      final day = column.day;
      return start != null && day != null && studioSameDay(start, day);
    }
    if (column.kind == 'provider') {
      return block.ownerType == 'provider' && block.ownerId == column.id;
    }
    return block.ownerType == 'resource' && block.ownerId == column.id;
  }

  @override
  Widget build(BuildContext context) {
    final cards = _placedCards();
    final nowTop = column.day == null
        ? null
        : studioNowLineTop(now: DateTime.now(), day: column.day!);
    final ghostStart = _ghostStart;
    final ghostDur = _ghostDuration;
    StudioEventPlacement? ghostPlace;
    if (ghostStart != null && ghostDur != null && column.day != null) {
      ghostPlace = studioPlaceEvent(
        start: ghostStart,
        end: ghostStart.add(ghostDur),
        day: column.day!,
      );
    }
    return DragTarget<StudioDragData>(
      onWillAcceptWithDetails: (d) =>
          widget.onDrop != null &&
          (d.data.appointment != null || d.data.waitlist != null),
      onMove: (details) {
        final start = _timeFromGlobal(details.offset, details.data);
        if (start == null) return;
        if (_ghostStart != null &&
            _ghostStart!.hour == start.hour &&
            _ghostStart!.minute == start.minute) {
          return;
        }
        _setGhost(details.data, start);
      },
      onLeave: (_) => _clearGhost(),
      onAcceptWithDetails: (details) {
        final drop = widget.onDrop;
        final start = _timeFromGlobal(details.offset, details.data) ??
            _ghostStart;
        _clearGhost();
        if (drop == null || start == null) return;
        drop(details.data, start, column);
      },
      builder: (context, candidate, _) {
        return SizedBox(
          width: widget.width,
          height: widget.height,
          child: Stack(
            children: [
              for (var i = 0; i < widget.slotCount; i++)
                Positioned(
                  top: i * _slotH,
                  left: 0,
                  right: 0,
                  height: _slotH,
                  child: _Slot(
                    open: _open(_slotStart(i)),
                    hot: candidate.isNotEmpty,
                    onTap: widget.onCreate == null
                        ? null
                        : (_) {
                            // کلیک روی اسلات خالی → رزرو سریع با همان زمان/ستون
                            final start = _slotStart(i);
                            final end = start.add(
                              const Duration(minutes: 50),
                            );
                            widget.onCreate!(
                              'appointment',
                              start,
                              end,
                              column,
                            );
                          },
                    onRange: widget.onCreate == null
                        ? null
                        : (slotCtx, slots) {
                            final from = i;
                            final to =
                                (i + slots).clamp(from + 1, widget.slotCount);
                            _menu(
                              slotCtx,
                              _slotStart(from),
                              _slotStart(to),
                            );
                          },
                  ),
                ),
              for (final card in cards) card,
              if (ghostPlace != null)
                Positioned(
                  top: ghostPlace.top,
                  left: 4,
                  right: 4,
                  height: ghostPlace.height,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: _ghostColor.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _ghostColor,
                          width: 1.4,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Text(
                          _ghostLabel,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AdminText.ts(
                            11,
                            FontWeight.w800,
                            _ghostColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (nowTop != null)
                Positioned(
                  top: nowTop,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: StudioVisuals.ember,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Expanded(
                          child: Container(
                            height: 2,
                            color: StudioVisuals.ember.withValues(alpha: 0.75),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _menu(BuildContext context, DateTime start, DateTime end) async {
    final create = widget.onCreate;
    if (create == null) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) {
      create('appointment', start, end, column);
      return;
    }
    final overlay = Overlay.of(context).context.findRenderObject();
    if (overlay is! RenderBox) return;
    final rect = RelativeRect.fromRect(
      box.localToGlobal(Offset.zero, ancestor: overlay) & box.size,
      Offset.zero & overlay.size,
    );
    final picked = await showMenu<String>(
      context: context,
      position: rect,
      items: const [
        PopupMenuItem(value: 'appointment', child: Text('نوبت')),
        PopupMenuItem(value: 'workshop', child: Text('کلاس')),
        PopupMenuItem(value: 'block', child: Text('مسدودسازی')),
      ],
    );
    if (picked != null) create(picked, start, end, column);
  }

  List<Widget> _placedCards() {
    final day = column.day;
    if (day == null) return const [];
    final clients = widget.clients;
    final resources = widget.resources;
    final selected = widget.selected;
    final onSelect = widget.onSelect;
    final onResize = widget.onResize;
    final width = widget.width;

    final entries = <_GridEntry>[];

    for (final item in feed.appointments) {
      if (!_appointmentMatches(item)) continue;
      final start = studioParseLocal(item.startAt);
      final end = studioParseLocal(item.endAt);
      if (start == null || end == null || !studioSameDay(start, day)) continue;
      final client = studioClientName(
        clients,
        item.clientId,
        fallback: item.clientName,
      );
      final service = studioServiceName(services, item.serviceId);
      final room = item.mode == 'online'
          ? ''
          : studioResourceName(resources, item.resourceId);
      final snapStep = studioResolveSnapStep(
        serviceStepMinutes: () {
          for (final s in services) {
            if (s.id == item.serviceId) return s.durationMinutes;
          }
          return null;
        }(),
      );
      entries.add(
        _GridEntry(
          span: StudioTimeSpan(
            start: start,
            end: end,
            id: 'a-${item.id}-${item.startAt}',
            meta: item,
          ),
          title: client,
          subtitle: service,
          timeLabel: '${studioHm(start)} – ${studioHm(end)}',
          color: studioAppointmentStatusColor(
            item.status,
            attendance: item.attendance,
          ),
          selected:
              selected?.same('appointment', item.id, item.startAt) ?? false,
          room: room,
          online: item.mode == 'online',
          payment: studioPaymentLabel(item.paymentStatus),
          consent: item.consentOk,
          statusLabel: studioStatusLabel(
            item.attendance.trim().isNotEmpty ? item.attendance : item.status,
          ),
          tooltip: [
            client,
            service,
            '${studioHm(start)} – ${studioHm(end)}',
            studioModeLabel(item.mode),
            if (room.isNotEmpty) room,
            studioStatusLabel(item.status),
            if (item.attendance.trim().isNotEmpty)
              studioStatusLabel(item.attendance),
            if (studioPaymentLabel(item.paymentStatus).isNotEmpty)
              studioPaymentLabel(item.paymentStatus),
          ].where((e) => e.trim().isNotEmpty).join('\n'),
          drag: StudioDragData.card(appointment: item),
          onTap: () => onSelect(
            StudioSelection(
              kind: 'appointment',
              id: item.id,
              startAt: item.startAt,
            ),
          ),
          onResizeEnd: onResize == null
              ? null
              : (delta) {
                  final snapped = studioSnapDeltaMinutes(
                    delta,
                    step: snapStep,
                  );
                  if (snapped == 0) return;
                  final next = end.add(Duration(minutes: snapped));
                  if (!next.isAfter(start.add(const Duration(minutes: 15)))) {
                    return;
                  }
                  onResize(item, next);
                },
        ),
      );
    }

    for (final item in feed.workshops) {
      if (!_workshopMatches(item)) continue;
      final start = studioParseLocal(item.startAt);
      final end = studioParseLocal(item.endAt);
      if (start == null || end == null || !studioSameDay(start, day)) continue;
      final cap = item.capacity <= 0 ? 0 : item.capacity;
      final enrolled = item.enrolled;
      final room = item.mode == 'online'
          ? ''
          : studioResourceName(resources, item.resourceId);
      final title = item.title.trim().isEmpty ? 'کلاس' : item.title.trim();
      entries.add(
        _GridEntry(
          span: StudioTimeSpan(
            start: start,
            end: end,
            id: 'w-${item.id}-${item.startAt}',
            meta: item,
          ),
          title: title,
          subtitle: cap == 0
              ? 'کلاس'
              : '${studioFaNum(enrolled)}/${studioFaNum(cap)} نفر',
          timeLabel: '${studioHm(start)} – ${studioHm(end)}',
          color: AdminTokens.purple,
          selected: selected?.same('workshop', item.id, item.startAt) ?? false,
          room: room,
          online: item.mode == 'online',
          capacity: cap == 0 ? null : enrolled / cap,
          statusLabel: 'کارگاه',
          tooltip: [
            title,
            '${studioHm(start)} – ${studioHm(end)}',
            studioModeLabel(item.mode),
            if (room.isNotEmpty) room,
            if (cap > 0) '${studioFaNum(enrolled)}/${studioFaNum(cap)} نفر',
          ].where((e) => e.trim().isNotEmpty).join('\n'),
          drag: StudioDragData.card(workshop: item),
          onTap: () => onSelect(
            StudioSelection(
              kind: 'workshop',
              id: item.id,
              startAt: item.startAt,
            ),
          ),
        ),
      );
    }

    for (final item in feed.blocks) {
      if (!_blockMatches(item)) continue;
      final start = studioParseLocal(item.startAt);
      final end = studioParseLocal(item.endAt);
      if (start == null || end == null || !studioSameDay(start, day)) continue;
      final leave =
          item.reason.contains('مرخص') || item.title.contains('مرخص');
      final title = item.title.trim().isEmpty ? 'مسدود' : item.title.trim();
      entries.add(
        _GridEntry(
          span: StudioTimeSpan(
            start: start,
            end: end,
            id: 'b-${item.id}-${item.startAt}',
            meta: item,
          ),
          title: title,
          subtitle: leave ? 'مرخصی' : 'مسدود',
          timeLabel: '${studioHm(start)} – ${studioHm(end)}',
          color: leave ? AdminTokens.orange : AdminTokens.muted,
          selected: selected?.same('block', item.id, item.startAt) ?? false,
          statusLabel: leave ? 'مرخصی' : 'مسدود',
          showModeIcon: false,
          tooltip: [
            title,
            leave ? 'مرخصی' : 'مسدودسازی',
            '${studioHm(start)} – ${studioHm(end)}',
            if (item.reason.trim().isNotEmpty) item.reason.trim(),
          ].where((e) => e.trim().isNotEmpty).join('\n'),
          drag: StudioDragData.card(block: item),
          onTap: () => onSelect(
            StudioSelection(kind: 'block', id: item.id, startAt: item.startAt),
          ),
        ),
      );
    }

    if (entries.isEmpty) return const [];

    final byId = {for (final e in entries) e.span.id: e};
    final clusters = studioPackOverlapping([
      for (final e in entries) e.span,
    ]);
    final out = <Widget>[];

    for (final cluster in clusters) {
      for (final lane in cluster.placements) {
        if (lane.hidden) continue;
        final entry = byId[lane.span.id];
        if (entry == null) continue;
        final placed = studioPlaceEvent(
          start: entry.span.start,
          end: entry.span.end,
          day: day,
        );
        if (placed == null) continue;
        final laneLeft = 2 + lane.leftFraction * width;
        final laneW = (lane.widthFraction * width - 4).clamp(24.0, width);
        out.add(
          _Card(
            top: placed.top,
            height: placed.height,
            left: laneLeft,
            cardWidth: laneW,
            title: entry.title,
            subtitle: entry.subtitle,
            timeLabel: entry.timeLabel,
            color: entry.color,
            selected: entry.selected,
            room: entry.room,
            online: entry.online,
            payment: entry.payment,
            consent: entry.consent,
            capacity: entry.capacity,
            statusLabel: entry.statusLabel,
            showModeIcon: entry.showModeIcon,
            tooltip: entry.tooltip,
            drag: entry.drag,
            onTap: entry.onTap,
            onResizeEnd: entry.onResizeEnd,
          ),
        );
      }
      if (cluster.overflowCount > 0) {
        final firstHidden = cluster.overflow.first;
        final placed = studioPlaceEvent(
          start: firstHidden.start,
          end: firstHidden.end,
          day: day,
        );
        if (placed == null) continue;
        final overflowEntries = [
          for (final span in cluster.overflow)
            if (byId[span.id] != null) byId[span.id]!,
        ];
        out.add(
          _OverflowChip(
            top: placed.top,
            height: placed.height.clamp(studioEventMinHeight, 36),
            count: cluster.overflowCount,
            entries: overflowEntries,
          ),
        );
      }
    }
    return out;
  }

  bool _appointmentMatches(CalendarAppointmentItem item) {
    if (column.kind == 'online') return item.mode == 'online';
    if (column.kind == 'day') return true;
    if (column.kind == 'provider') {
      final id = item.providerId ?? 0;
      if (column.id == 0) return id <= 0;
      return id == column.id;
    }
    if (item.mode == 'online') return false;
    final id = item.resourceId ?? 0;
    if (column.id == 0) return id <= 0;
    return id == column.id;
  }

  bool _workshopMatches(CalendarWorkshopItem item) {
    if (column.kind == 'online') return item.mode == 'online';
    if (column.kind == 'day') return true;
    if (column.kind == 'provider') {
      final id = item.providerId ?? 0;
      if (column.id == 0) return id <= 0;
      return id == column.id;
    }
    if (item.mode == 'online') return false;
    final id = item.resourceId ?? 0;
    if (column.id == 0) return id <= 0;
    return id == column.id;
  }
}

class _Slot extends StatefulWidget {
  const _Slot({
    required this.open,
    this.hot = false,
    this.onTap,
    this.onRange,
  });

  final bool open;
  final bool hot;
  final void Function(BuildContext ctx)? onTap;
  final void Function(BuildContext ctx, int slots)? onRange;

  @override
  State<_Slot> createState() => _SlotState();
}

class _SlotState extends State<_Slot> {
  double _dragDy = 0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap == null ? null : () => widget.onTap!(context),
      onVerticalDragStart: widget.onRange == null ? null : (_) => _dragDy = 0,
      onVerticalDragUpdate:
          widget.onRange == null ? null : (d) => _dragDy += d.delta.dy,
      onVerticalDragEnd: widget.onRange == null
          ? null
          : (_) {
              final slotH = studioHourHeight / (60 / studioSlotMinutes);
              final count = (_dragDy / slotH).round();
              if (count.abs() >= 1) {
                widget.onRange!(context, count.abs().clamp(1, 8));
              }
            },
      child: CustomPaint(
        painter: widget.open ? null : const _HatchPainter(),
        child: Container(
          decoration: BoxDecoration(
            color: widget.hot
                ? AdminTokens.bluePale.withValues(alpha: 0.85)
                : (widget.open ? Colors.white : const Color(0xFFF4F6F8)),
            border: const Border(
              left: BorderSide(color: AdminTokens.border, width: 0.6),
              bottom: BorderSide(color: AdminTokens.border, width: 0.4),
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
      ..color = const Color(0xFF94A3B8).withValues(alpha: 0.45)
      ..strokeWidth = 1;
    for (double x = -size.height; x < size.width; x += 7) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GridEntry {
  const _GridEntry({
    required this.span,
    required this.title,
    required this.subtitle,
    required this.timeLabel,
    required this.color,
    required this.selected,
    required this.tooltip,
    required this.drag,
    required this.onTap,
    this.room = '',
    this.online = false,
    this.payment = '',
    this.consent,
    this.capacity,
    this.statusLabel = '',
    this.showModeIcon = true,
    this.onResizeEnd,
  });

  final StudioTimeSpan span;
  final String title;
  final String subtitle;
  final String timeLabel;
  final Color color;
  final bool selected;
  final String room;
  final bool online;
  final String payment;
  final bool? consent;
  final double? capacity;
  final String statusLabel;
  final bool showModeIcon;
  final String tooltip;
  final StudioDragData drag;
  final VoidCallback onTap;
  final ValueChanged<double>? onResizeEnd;
}

class _OverflowChip extends StatelessWidget {
  const _OverflowChip({
    required this.top,
    required this.height,
    required this.count,
    required this.entries,
  });

  final double top;
  final double height;
  final int count;
  final List<_GridEntry> entries;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top.clamp(0, 4000),
      left: null,
      right: 4,
      height: height,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () {
            final box = context.findRenderObject();
            if (box is! RenderBox) return;
            final overlay = Overlay.of(context).context.findRenderObject();
            if (overlay is! RenderBox) return;
            final rect = RelativeRect.fromRect(
              box.localToGlobal(Offset.zero, ancestor: overlay) & box.size,
              Offset.zero & overlay.size,
            );
            showMenu<int>(
              context: context,
              position: rect,
              items: [
                for (var i = 0; i < entries.length; i++)
                  PopupMenuItem(
                    value: i,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(entries[i].title),
                      subtitle: Text(
                        '${entries[i].timeLabel}'
                        '${entries[i].subtitle.isEmpty ? '' : ' · ${entries[i].subtitle}'}',
                      ),
                    ),
                  ),
              ],
            ).then((index) {
              if (index == null) return;
              entries[index].onTap();
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: StudioVisuals.ink.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '+${studioFaNum(count)}',
              style: AdminText.ts(11, FontWeight.w800, Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}

class _Card extends StatefulWidget {
  const _Card({
    required this.top,
    required this.height,
    required this.left,
    required this.cardWidth,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.selected,
    required this.drag,
    required this.onTap,
    this.timeLabel = '',
    this.room = '',
    this.online = false,
    this.payment = '',
    this.consent,
    this.capacity,
    this.statusLabel = '',
    this.showModeIcon = true,
    this.tooltip = '',
    this.onResizeEnd,
  });

  final double top;
  final double height;
  final double left;
  final double cardWidth;
  final String title;
  final String subtitle;
  final String timeLabel;
  final Color color;
  final bool selected;
  final String room;
  final bool online;
  final String payment;
  final bool? consent;
  final double? capacity;
  final String statusLabel;
  final bool showModeIcon;
  final String tooltip;
  final StudioDragData drag;
  final VoidCallback onTap;
  final ValueChanged<double>? onResizeEnd;

  @override
  State<_Card> createState() => _CardState();
}

class _CardState extends State<_Card> {
  double _delta = 0;

  @override
  Widget build(BuildContext context) {
    final h = (widget.height + _delta).clamp(studioEventMinHeight, 420.0);
    final timeHint = widget.timeLabel.isEmpty ? '' : widget.timeLabel;
    return AnimatedPositioned(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      top: widget.top.clamp(0, 4000),
      left: widget.left,
      width: widget.cardWidth,
      height: h,
      child: LongPressDraggable<StudioDragData>(
        data: widget.drag,
        feedback: Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: 168,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: widget.color.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white70),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
                if (timeHint.isNotEmpty)
                  Text(
                    timeHint,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
        ),
        childWhenDragging: Opacity(opacity: 0.28, child: _body(h)),
        child: Tooltip(
          message: widget.tooltip.isEmpty ? widget.title : widget.tooltip,
          waitDuration: const Duration(milliseconds: 400),
          child: GestureDetector(
            onTap: widget.onTap,
            child: Stack(
              children: [
                _body(h),
                if (widget.onResizeEnd != null && h >= 44)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 12,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onVerticalDragUpdate: (d) =>
                          setState(() => _delta += d.delta.dy),
                      onVerticalDragEnd: (_) {
                        final delta = _delta;
                        setState(() => _delta = 0);
                        widget.onResizeEnd?.call(delta);
                      },
                      child: const MouseRegion(
                        cursor: SystemMouseCursors.resizeDown,
                        child: SizedBox.expand(),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(double h) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        decoration: BoxDecoration(
          color: widget.color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: widget.selected
                ? StudioVisuals.ink
                : widget.color.withValues(alpha: 0.55),
            width: widget.selected ? 1.7 : 1,
          ),
          boxShadow: widget.selected
              ? [
                  BoxShadow(
                    color: widget.color.withValues(alpha: 0.22),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final cardH = constraints.maxHeight;
            final compact = cardH < 44;
            return ClipRect(
              child: Padding(
                padding: compact
                    ? const EdgeInsets.symmetric(horizontal: 6, vertical: 2)
                    : const EdgeInsets.fromLTRB(8, 4, 6, 4),
                child: compact
                    ? _compactRow()
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _titleRow(barHeight: 12),
                          if (cardH > 36 && widget.subtitle.isNotEmpty)
                            Text(
                              widget.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AdminText.ts(
                                10.5,
                                FontWeight.w600,
                                AdminTokens.ink,
                              ),
                            ),
                          if (cardH > 48 && widget.timeLabel.isNotEmpty)
                            Text(
                              widget.timeLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AdminText.ts(
                                10,
                                FontWeight.w700,
                                widget.color,
                              ),
                            ),
                          if (widget.room.isNotEmpty && cardH > 62)
                            Text(
                              widget.room,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AdminText.ts(
                                10,
                                FontWeight.w600,
                                AdminTokens.muted,
                              ),
                            ),
                          if (widget.capacity != null && cardH > 56) ...[
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                minHeight: 4,
                                value: widget.capacity!.clamp(0, 1),
                                backgroundColor: AdminTokens.purplePale,
                                color: AdminTokens.purple,
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _compactRow() {
    return Row(
      children: [
        Container(
          width: 3,
          height: 10,
          margin: const EdgeInsetsDirectional.only(end: 5),
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Expanded(
          child: Text(
            widget.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AdminText.ts(11, FontWeight.w800, widget.color),
          ),
        ),
        if (widget.showModeIcon)
          Icon(
            widget.online ? Icons.videocam_outlined : Icons.storefront_outlined,
            size: 12,
            color: widget.color,
          ),
      ],
    );
  }

  Widget _titleRow({double barHeight = 14}) {
    return Row(
      children: [
        Container(
          width: 3,
          height: barHeight,
          margin: const EdgeInsetsDirectional.only(end: 6),
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Expanded(
          child: Text(
            widget.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AdminText.ts(12, FontWeight.w800, widget.color),
          ),
        ),
        if (widget.showModeIcon)
          Icon(
            widget.online ? Icons.videocam_outlined : Icons.storefront_outlined,
            size: 14,
            color: widget.color,
          ),
        if (widget.payment.isNotEmpty)
          Container(
            width: 7,
            height: 7,
            margin: const EdgeInsetsDirectional.only(start: 3),
            decoration: BoxDecoration(
              color: widget.payment == 'پرداخت‌شده' ||
                      widget.payment == 'تأییدشده'
                  ? StudioVisuals.accent
                  : StudioVisuals.amber,
              shape: BoxShape.circle,
            ),
          ),
        if (widget.consent != null)
          Container(
            width: 7,
            height: 7,
            margin: const EdgeInsetsDirectional.only(start: 3),
            decoration: BoxDecoration(
              color: widget.consent!
                  ? StudioVisuals.accent
                  : StudioVisuals.amber,
              shape: BoxShape.circle,
            ),
          ),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.anchor,
    required this.feed,
    required this.clients,
    required this.selected,
    required this.onSelect,
    required this.onJumpDay,
    this.onDrop,
  });

  final DateTime anchor;
  final CalendarFeedData feed;
  final List<ClientSummary> clients;
  final StudioSelection? selected;
  final ValueChanged<StudioSelection> onSelect;
  final ValueChanged<DateTime> onJumpDay;
  final StudioDrop? onDrop;

  @override
  Widget build(BuildContext context) {
    final j = Jalali.fromDateTime(anchor);
    final first = Jalali(j.year, j.month, 1).toDateTime();
    final gridStart = studioWeekStart(first);
    const headers = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
    return Column(
      children: [
        SizedBox(
          height: 32,
          child: Row(
            children: [
              for (final h in headers)
                Expanded(
                  child: Center(
                    child: Text(
                      h,
                      style: AdminText.ts(12, FontWeight.w800, AdminTokens.muted),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) {
              const rows = 6;
              final cellH = c.maxHeight / rows;
              return Column(
                children: [
                  for (var r = 0; r < rows; r++)
                    SizedBox(
                      height: cellH,
                      child: Row(
                        children: [
                          for (var d = 0; d < 7; d++)
                            Expanded(
                              child: _MonthCell(
                                day: gridStart.add(Duration(days: r * 7 + d)),
                                inMonth: Jalali.fromDateTime(
                                      gridStart.add(Duration(days: r * 7 + d)),
                                    ).month ==
                                    j.month,
                                feed: feed,
                                clients: clients,
                                selected: selected,
                                onSelect: onSelect,
                                onJumpDay: onJumpDay,
                                onDrop: onDrop,
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MonthCell extends StatelessWidget {
  const _MonthCell({
    required this.day,
    required this.inMonth,
    required this.feed,
    required this.clients,
    required this.selected,
    required this.onSelect,
    required this.onJumpDay,
    this.onDrop,
  });

  final DateTime day;
  final bool inMonth;
  final CalendarFeedData feed;
  final List<ClientSummary> clients;
  final StudioSelection? selected;
  final ValueChanged<StudioSelection> onSelect;
  final ValueChanged<DateTime> onJumpDay;
  final StudioDrop? onDrop;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    var extra = 0;
    void addChip(Widget chip) {
      if (items.length < 3) {
        items.add(chip);
      } else {
        extra++;
      }
    }

    for (final item in feed.appointments) {
      final start = studioParseLocal(item.startAt);
      if (start == null || !studioSameDay(start, day)) continue;
      addChip(
        _MonthChip(
          color: AdminTokens.blue,
          label: studioClientName(clients, item.clientId, fallback: item.clientName),
          selected: selected?.same('appointment', item.id, item.startAt) ?? false,
          onTap: () => onSelect(
            StudioSelection(kind: 'appointment', id: item.id, startAt: item.startAt),
          ),
        ),
      );
    }
    for (final item in feed.workshops) {
      final start = studioParseLocal(item.startAt);
      if (start == null || !studioSameDay(start, day)) continue;
      addChip(
        _MonthChip(
          color: AdminTokens.purple,
          label: item.title,
          selected: selected?.same('workshop', item.id, item.startAt) ?? false,
          onTap: () => onSelect(
            StudioSelection(kind: 'workshop', id: item.id, startAt: item.startAt),
          ),
        ),
      );
    }
    for (final item in feed.blocks) {
      final start = studioParseLocal(item.startAt);
      if (start == null || !studioSameDay(start, day)) continue;
      addChip(
        _MonthChip(
          color: AdminTokens.orange,
          label: item.title,
          selected: selected?.same('block', item.id, item.startAt) ?? false,
          onTap: () => onSelect(
            StudioSelection(kind: 'block', id: item.id, startAt: item.startAt),
          ),
        ),
      );
    }
    final j = Jalali.fromDateTime(day);
    final column = StudioColumn(
      id: 0,
      kind: 'day',
      day: studioDateOnly(day),
      label: '',
    );
    return DragTarget<StudioDragData>(
      onWillAcceptWithDetails: (d) =>
          onDrop != null && d.data.appointment != null,
      onAcceptWithDetails: (d) {
        final drop = onDrop;
        if (drop == null) return;
        final start = studioParseLocal(d.data.appointment!.startAt) ?? day;
        final moved = DateTime(day.year, day.month, day.day, start.hour, start.minute);
        drop(d.data, moved, column);
      },
      builder: (context, candidate, _) {
        return InkWell(
          onTap: () => onJumpDay(day),
          child: Container(
            margin: const EdgeInsets.all(2),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: candidate.isNotEmpty
                  ? AdminTokens.bluePale
                  : (inMonth ? Colors.white : AdminTokens.headerBg),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AdminTokens.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  NumberHelper.toPersian(j.day),
                  style: AdminText.ts(
                    12,
                    FontWeight.w800,
                    inMonth ? AdminTokens.ink : AdminTokens.muted,
                  ),
                ),
                ...items,
                if (extra > 0)
                  Text(
                    '${studioFaNum(extra)} مورد دیگر',
                    style: AdminText.ts(10, FontWeight.w600, AdminTokens.muted),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MonthChip extends StatelessWidget {
  const _MonthChip({
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(top: 2),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: selected ? AdminTokens.ink : color.withValues(alpha: 0.4)),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AdminText.ts(10, FontWeight.w700, color),
        ),
      ),
    );
  }
}
