// دفتر زمان — چیدمان دسکتاپ
// تختهٔ شبکهٔ زمانی به‌عنوان نمای اصلی + نوار عملیات + ریل هفته؛
// فهرست خطی حالت دوم است (نه پیش‌فرض قبلی).

import 'package:centers/centers.dart';
import 'package:flutter/material.dart';
import 'package:profiles/profiles.dart';
import 'package:resources/resources.dart';
import 'package:scheduling/scheduling.dart';
import 'package:service_catalog/service_catalog.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:waitlist/waitlist.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_calendar_canvas.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_models.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_visuals.dart';

typedef DeskCreate = void Function(String kind);
typedef DeskSelect = void Function(StudioSelection sel);
typedef DeskCreateAt = void Function(
  String kind,
  DateTime start,
  DateTime end,
  StudioColumn column,
);

class BranchCalendarDesktopShell extends StatefulWidget {
  const BranchCalendarDesktopShell({
    super.key,
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.anchor,
    required this.view,
    required this.axis,
    required this.feed,
    required this.branches,
    required this.branchId,
    required this.providers,
    required this.resources,
    required this.clients,
    required this.services,
    required this.waitlist,
    required this.hiddenProviders,
    required this.selection,
    required this.poolTags,
    required this.onToday,
    required this.onPrev,
    required this.onNext,
    required this.onPickDate,
    required this.onJumpDay,
    required this.onView,
    required this.onAxis,
    required this.onBranch,
    required this.onToggleProvider,
    this.onEditProvider,
    this.onCreateResource,
    this.onCreate,
    this.onCreateAt,
    required this.onSettings,
    required this.onSelect,
    this.onDrop,
    this.onResize,
    required this.waitlistLabel,
    required this.onShift,
    this.showBranchPicker = true,
  });

  final bool loading;
  final String error;
  final VoidCallback onRetry;
  final DateTime anchor;
  final StudioViewMode view;
  final StudioAxis axis;
  final CalendarFeedData feed;
  final List<BranchData> branches;
  final int? branchId;
  final List<ProviderSummary> providers;
  final List<ResourceData> resources;
  final List<ClientSummary> clients;
  final List<ServiceData> services;
  final List<WaitlistEntryData> waitlist;
  final Set<int> hiddenProviders;
  final StudioSelection? selection;
  final Map<int, List<String>> poolTags;
  final VoidCallback onToday;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onPickDate;
  final ValueChanged<DateTime> onJumpDay;
  final ValueChanged<StudioViewMode> onView;
  final ValueChanged<StudioAxis> onAxis;
  final ValueChanged<int?> onBranch;
  final ValueChanged<int> onToggleProvider;
  final ValueChanged<ProviderSummary>? onEditProvider;
  final VoidCallback? onCreateResource;
  final DeskCreate? onCreate;
  final DeskCreateAt? onCreateAt;
  final VoidCallback onSettings;
  final DeskSelect onSelect;
  final StudioDrop? onDrop;
  final StudioResize? onResize;
  final String Function(WaitlistEntryData) waitlistLabel;
  final bool Function(int providerId) onShift;
  final bool showBranchPicker;

  @override
  State<BranchCalendarDesktopShell> createState() =>
      _BranchCalendarDesktopShellState();
}

class _BranchCalendarDesktopShellState extends State<BranchCalendarDesktopShell> {
  /// false = تختهٔ شبکه (پیش‌فرض) · true = فهرست خطی
  bool _listMode = false;
  String _query = '';
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<_PulseEvent> get _stream {
    final day = studioDateOnly(widget.anchor);
    final q = _query.trim();
    final items = <_PulseEvent>[];
    for (final a in widget.feed.appointments) {
      final start = studioParseLocal(a.startAt);
      final end = studioParseLocal(a.endAt);
      if (start == null) continue;
      if (!_inScope(start, day)) continue;
      if (a.providerId != null &&
          a.providerId! > 0 &&
          widget.hiddenProviders.contains(a.providerId)) {
        continue;
      }
      final title = studioClientName(
        widget.clients,
        a.clientId,
        fallback: a.clientName,
      );
      final subtitle = studioServiceName(widget.services, a.serviceId);
      if (q.isNotEmpty &&
          !'$title $subtitle'.contains(q) &&
          !studioProviderName(widget.providers, a.providerId).contains(q)) {
        continue;
      }
      items.add(
        _PulseEvent(
          kind: 'appointment',
          id: a.id,
          startAt: a.startAt,
          start: start,
          end: end,
          title: title,
          subtitle: subtitle,
          meta: [
            studioProviderName(widget.providers, a.providerId),
            if ((studioResourceName(widget.resources, a.resourceId)).isNotEmpty)
              studioResourceName(widget.resources, a.resourceId),
            if (a.mode == 'online') 'آنلاین',
          ].where((e) => e.trim().isNotEmpty).join(' · '),
          color: a.attendance == 'present'
              ? StudioVisuals.mint
              : StudioVisuals.accent,
          icon: a.mode == 'online'
              ? Icons.videocam_rounded
              : Icons.person_rounded,
        ),
      );
    }
    for (final w in widget.feed.workshops) {
      final start = studioParseLocal(w.startAt);
      final end = studioParseLocal(w.endAt);
      if (start == null || !_inScope(start, day)) continue;
      final title = w.title.trim().isEmpty ? 'کارگاه' : w.title.trim();
      if (q.isNotEmpty && !title.contains(q)) continue;
      items.add(
        _PulseEvent(
          kind: 'workshop',
          id: w.id,
          startAt: w.startAt,
          start: start,
          end: end,
          title: title,
          subtitle: 'کلاس گروهی',
          meta: w.mode == 'online' ? 'آنلاین' : 'حضوری',
          color: StudioVisuals.violet,
          icon: Icons.groups_rounded,
        ),
      );
    }
    for (final b in widget.feed.blocks) {
      final start = studioParseLocal(b.startAt);
      final end = studioParseLocal(b.endAt);
      if (start == null || !_inScope(start, day)) continue;
      final title = b.title.trim().isEmpty
          ? (b.reason.trim().isEmpty ? 'مسدود / مرخصی' : b.reason.trim())
          : b.title.trim();
      if (q.isNotEmpty && !title.contains(q)) continue;
      items.add(
        _PulseEvent(
          kind: 'block',
          id: b.id,
          startAt: b.startAt,
          start: start,
          end: end,
          title: title,
          subtitle: b.ownerType == 'provider' ? 'مشاور' : 'منبع',
          meta: '',
          color: StudioVisuals.ember,
          icon: Icons.block_rounded,
        ),
      );
    }
    items.sort((a, b) => a.start.compareTo(b.start));
    return items;
  }

  bool _inScope(DateTime start, DateTime day) {
    if (widget.view == StudioViewMode.day) return studioSameDay(start, day);
    if (widget.view == StudioViewMode.week) {
      final ws = studioWeekStart(widget.anchor);
      final we = ws.add(const Duration(days: 6));
      final d = studioDateOnly(start);
      return !d.isBefore(ws) && !d.isAfter(we);
    }
    final range = studioJalaliMonthRange(widget.anchor);
    final d = studioDateOnly(start);
    return !d.isBefore(range.$1) && !d.isAfter(range.$2);
  }

  @override
  Widget build(BuildContext context) {
    final primary = context.primary;
    final stream = _stream;
    final visibleProviders = widget.providers
        .where((p) => !widget.hiddenProviders.contains(p.id))
        .toList();
    final apptCount = stream.where((e) => e.kind == 'appointment').length;
    final workshopCount = stream.where((e) => e.kind == 'workshop').length;

    return ColoredBox(
      color: StudioVisuals.canvas,
      child: Column(
        children: [
          _CommandRibbon(
            primary: primary,
            title: switch (widget.view) {
              StudioViewMode.day => studioDayTitle(widget.anchor),
              StudioViewMode.week => studioWeekTitle(widget.anchor),
              StudioViewMode.month => studioMonthTitle(widget.anchor),
            },
            subtitle: studioMonthTitle(widget.anchor),
            loading: widget.loading,
            apptCount: apptCount,
            workshopCount: workshopCount,
            waitCount: widget.waitlist.length,
            onToday: widget.onToday,
            onPrev: widget.onPrev,
            onNext: widget.onNext,
            onPickDate: widget.onPickDate,
            onSettings: widget.onSettings,
            onCreate: widget.onCreate,
            listMode: _listMode,
            onToggleList: () => setState(() => _listMode = !_listMode),
            view: widget.view,
            onView: widget.onView,
            branches: widget.branches,
            branchId: widget.branchId,
            onBranch: widget.onBranch,
            showBranchPicker: widget.showBranchPicker,
            searchCtrl: _searchCtrl,
            onSearch: (v) => setState(() => _query = v),
          ),
          _CrewStrip(
            primary: primary,
            providers: widget.providers,
            hidden: widget.hiddenProviders,
            onToggle: widget.onToggleProvider,
            onEdit: widget.onEditProvider,
            onShift: widget.onShift,
            axis: widget.axis,
            onAxis: widget.onAxis,
            onCreateResource: widget.onCreateResource,
            resourceCount: widget.resources.length,
          ),
          if (widget.waitlist.isNotEmpty)
            _WaitStrip(
              items: widget.waitlist,
              labelOf: widget.waitlistLabel,
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 196,
                    child: _WeekOpsRail(
                      primary: primary,
                      anchor: widget.anchor,
                      busyDays: widget.feed.busyDays.toSet(),
                      onJump: widget.onJumpDay,
                      apptCount: apptCount,
                      workshopCount: workshopCount,
                      waitCount: widget.waitlist.length,
                      resourceCount: widget.resources.length,
                      onCreate: widget.onCreate,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DecoratedBox(
                      decoration: AdminTokens.ledgerShell(context),
                      child: ClipRRect(
                        borderRadius:
                            BorderRadius.circular(AdminTokens.radiusXl),
                        child: widget.error.isNotEmpty &&
                                stream.isEmpty &&
                                _listMode
                            ? _ErrorBoard(
                                message: widget.error,
                                onRetry: widget.onRetry,
                              )
                            : AnimatedSwitcher(
                                duration: const Duration(milliseconds: 260),
                                child: _listMode
                                    ? _AgendaBoard(
                                        key: ValueKey(
                                          'list-${studioIsoDate(widget.anchor)}',
                                        ),
                                        events: stream,
                                        selected: widget.selection,
                                        onSelect: widget.onSelect,
                                      )
                                    : _BoardStage(
                                        key: ValueKey(
                                          'board-${studioIsoDate(studioSelectedDay(widget.anchor))}-${widget.view.name}-${widget.axis.name}',
                                        ),
                                        view: widget.view,
                                        axis: widget.axis,
                                        anchor: studioSelectedDay(widget.anchor),
                                        feed: widget.feed,
                                        providers: visibleProviders,
                                        resources: widget.resources,
                                        clients: widget.clients,
                                        services: widget.services,
                                        selected: widget.selection,
                                        onSelect: widget.onSelect,
                                        onCreate: widget.onCreateAt,
                                        onDrop: widget.onDrop,
                                        onResize: widget.onResize,
                                        onJumpDay: widget.onJumpDay,
                                      ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PulseEvent {
  const _PulseEvent({
    required this.kind,
    required this.id,
    required this.startAt,
    required this.start,
    required this.end,
    required this.title,
    required this.subtitle,
    required this.meta,
    required this.color,
    required this.icon,
  });

  final String kind;
  final int id;
  final String startAt;
  final DateTime start;
  final DateTime? end;
  final String title;
  final String subtitle;
  final String meta;
  final Color color;
  final IconData icon;
}

class _CommandRibbon extends StatelessWidget {
  const _CommandRibbon({
    required this.primary,
    required this.title,
    required this.subtitle,
    required this.loading,
    required this.apptCount,
    required this.workshopCount,
    required this.waitCount,
    required this.onToday,
    required this.onPrev,
    required this.onNext,
    required this.onPickDate,
    required this.onSettings,
    required this.onCreate,
    required this.listMode,
    required this.onToggleList,
    required this.view,
    required this.onView,
    required this.branches,
    required this.branchId,
    required this.onBranch,
    this.showBranchPicker = true,
    required this.searchCtrl,
    required this.onSearch,
  });

  final Color primary;
  final String title;
  final String subtitle;
  final bool loading;
  final int apptCount;
  final int workshopCount;
  final int waitCount;
  final VoidCallback onToday;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onPickDate;
  final VoidCallback onSettings;
  final DeskCreate? onCreate;
  final bool listMode;
  final VoidCallback onToggleList;
  final StudioViewMode view;
  final ValueChanged<StudioViewMode> onView;
  final List<BranchData> branches;
  final int? branchId;
  final ValueChanged<int?> onBranch;
  final bool showBranchPicker;
  final TextEditingController searchCtrl;
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) {
    final branchValue = branchId ?? studioAllBranches;
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      decoration: BoxDecoration(
        gradient: StudioVisuals.brandWash(primary),
        borderRadius: BorderRadius.circular(StudioVisuals.radiusLg),
        border: Border.all(
          color: Color.alphaBlend(
            primary.withValues(alpha: 0.14),
            StudioVisuals.line,
          ),
        ),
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
                      'دفتر زمان',
                      style: AdminText.ts(
                        12,
                        FontWeight.w700,
                        primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    GestureDetector(
                      onTap: onPickDate,
                      child: Text(
                        title,
                        style: StudioVisuals.displayTitle(26),
                      ),
                    ),
                    Text(
                      subtitle,
                      style: StudioVisuals.body(12.5),
                    ),
                  ],
                ),
              ),
              _MiniKpi(
                label: 'نوبت',
                value: studioFaNum(apptCount),
                tone: primary,
              ),
              const SizedBox(width: 8),
              _MiniKpi(
                label: 'کارگاه',
                value: studioFaNum(workshopCount),
                tone: StudioVisuals.violet,
              ),
              const SizedBox(width: 8),
              _MiniKpi(
                label: 'انتظار',
                value: studioFaNum(waitCount),
                tone: StudioVisuals.ember,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _ToneBtn(label: 'امروز', onTap: onToday, tone: primary),
              _SquareIcon(icon: Icons.chevron_right_rounded, onTap: onPrev),
              _SquareIcon(icon: Icons.chevron_left_rounded, onTap: onNext),
              _ViewSeg(view: view, onView: onView, primary: primary),
              if (showBranchPicker)
                SizedBox(
                  width: 200,
                  child: AdminDropdown<int>(
                    value: branchValue,
                    items: [
                      (studioAllBranches, 'همه شعب / آنلاین'),
                      for (final b in branches)
                        if (b.isActive)
                          (
                            b.id,
                            b.name.trim().isEmpty ? 'شعبه' : b.name.trim(),
                          ),
                    ],
                    onChanged: (v) => onBranch(
                      v == null || v == studioAllBranches ? null : v,
                    ),
                  ),
                ),
              SizedBox(
                width: 200,
                height: 40,
                child: TextField(
                  controller: searchCtrl,
                  onChanged: onSearch,
                  style: AdminText.ts(13, FontWeight.w600, StudioVisuals.ink),
                  decoration: InputDecoration(
                    hintText: 'جستجوی مراجع / خدمت…',
                    hintStyle: StudioVisuals.body(12.5),
                    prefixIcon: Icon(Icons.search_rounded,
                        size: 18, color: primary),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: StudioVisuals.line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: StudioVisuals.line),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: primary, width: 1.4),
                    ),
                  ),
                ),
              ),
              _ToneBtn(
                label: listMode ? 'تختهٔ شبکه' : 'فهرست',
                icon: listMode
                    ? Icons.grid_view_rounded
                    : Icons.view_agenda_rounded,
                onTap: onToggleList,
                tone: StudioVisuals.ink,
                outlined: true,
              ),
              _SquareIcon(icon: Icons.tune_rounded, onTap: onSettings),
              if (onCreate != null) ...[
                _ToneBtn(
                  label: 'شروع برنامه‌ریزی',
                  icon: Icons.auto_awesome_rounded,
                  onTap: () => onCreate!('plan'),
                  tone: StudioVisuals.mint,
                  outlined: true,
                ),
                PopupMenuButton<String>(
                  onSelected: onCreate,
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'appointment',
                      child: Text('نوبت جدید'),
                    ),
                    PopupMenuItem(
                      value: 'plan',
                      child: Text('شروع برنامه‌ریزی'),
                    ),
                    PopupMenuItem(
                      value: 'manual_plan',
                      child: Text('رزرو دستی چند جلسه'),
                    ),
                    PopupMenuItem(
                      value: 'workshop',
                      child: Text('کلاس / کارگاه'),
                    ),
                    PopupMenuItem(
                      value: 'block',
                      child: Text('مسدودسازی / مرخصی'),
                    ),
                  ],
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: StudioVisuals.mint,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: AdminTokens.liftShadow(
                        context,
                        StudioVisuals.mint,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add_rounded,
                            color: Colors.white, size: 18),
                        const SizedBox(width: 6),
                        Text(
                          'ثبت',
                          style: AdminText.ts(
                            13,
                            FontWeight.w800,
                            Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (loading) ...[
            const SizedBox(height: 10),
            LinearProgressIndicator(
              minHeight: 2,
              color: primary,
              backgroundColor: primary.withValues(alpha: 0.12),
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniKpi extends StatelessWidget {
  const _MiniKpi({
    required this.label,
    required this.value,
    required this.tone,
  });
  final String label;
  final String value;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 78,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tone.withValues(alpha: 0.28)),
      ),
      child: Column(
        children: [
          Text(value, style: AdminText.ts(18, FontWeight.w900, tone)),
          Text(label, style: StudioVisuals.body(11)),
        ],
      ),
    );
  }
}

class _ToneBtn extends StatelessWidget {
  const _ToneBtn({
    required this.label,
    required this.onTap,
    required this.tone,
    this.icon,
    this.outlined = false,
  });
  final String label;
  final VoidCallback onTap;
  final Color tone;
  final IconData? icon;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: outlined ? Colors.white : tone.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: outlined
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: StudioVisuals.line),
                )
              : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: tone),
                const SizedBox(width: 6),
              ],
              Text(label, style: AdminText.ts(12.5, FontWeight.w800, tone)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SquareIcon extends StatelessWidget {
  const _SquareIcon({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: StudioVisuals.line),
          ),
          child: Icon(icon, color: StudioVisuals.ink, size: 20),
        ),
      ),
    );
  }
}

class _ViewSeg extends StatelessWidget {
  const _ViewSeg({
    required this.view,
    required this.onView,
    required this.primary,
  });
  final StudioViewMode view;
  final ValueChanged<StudioViewMode> onView;
  final Color primary;

  @override
  Widget build(BuildContext context) {
    const labels = ['روز', 'هفته', 'ماه'];
    return Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: StudioVisuals.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            GestureDetector(
              onTap: () => onView(StudioViewMode.values[i]),
              child: AnimatedContainer(
                duration: AdminTokens.animFast,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: view.index == i
                      ? primary.withValues(alpha: 0.14)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  labels[i],
                  style: AdminText.ts(
                    12,
                    FontWeight.w800,
                    view.index == i ? primary : StudioVisuals.muted,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CrewStrip extends StatelessWidget {
  const _CrewStrip({
    required this.primary,
    required this.providers,
    required this.hidden,
    required this.onToggle,
    required this.onEdit,
    required this.onShift,
    required this.axis,
    required this.onAxis,
    required this.onCreateResource,
    required this.resourceCount,
  });

  final Color primary;
  final List<ProviderSummary> providers;
  final Set<int> hidden;
  final ValueChanged<int> onToggle;
  final ValueChanged<ProviderSummary>? onEdit;
  final bool Function(int) onShift;
  final StudioAxis axis;
  final ValueChanged<StudioAxis> onAxis;
  final VoidCallback? onCreateResource;
  final int resourceCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
      child: Row(
        children: [
          _AxisSwitch(axis: axis, onAxis: onAxis, primary: primary),
          const SizedBox(width: 10),
          Expanded(
            child: SizedBox(
              height: 48,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: providers.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final p = providers[i];
                  final on = !hidden.contains(p.id);
                  final name =
                      p.fullName.trim().isEmpty ? 'مشاور' : p.fullName.trim();
                  final initial = name.isEmpty
                      ? 'م'
                      : String.fromCharCode(name.runes.first);
                  return GestureDetector(
                    onTap: () => onToggle(p.id),
                    onLongPress: onEdit == null ? null : () => onEdit!(p),
                    child: AnimatedContainer(
                      duration: AdminTokens.animFast,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: on
                            ? Color.alphaBlend(
                                primary.withValues(alpha: 0.08),
                                Colors.white,
                              )
                            : StudioVisuals.mistDeep,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: on
                              ? primary.withValues(alpha: 0.45)
                              : StudioVisuals.line,
                          width: on ? 1.4 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 13,
                            backgroundColor: on
                                ? primary.withValues(alpha: 0.16)
                                : StudioVisuals.lineSoft,
                            child: Text(
                              initial,
                              style: AdminText.ts(
                                12,
                                FontWeight.w800,
                                on ? primary : StudioVisuals.muted,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 110),
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AdminText.ts(
                                12.5,
                                FontWeight.w700,
                                on ? StudioVisuals.ink : StudioVisuals.muted,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: onShift(p.id)
                                  ? StudioVisuals.mint
                                  : StudioVisuals.muted,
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
          ),
          if (onCreateResource != null) ...[
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: onCreateResource,
              icon: Icon(Icons.meeting_room_outlined, size: 16, color: primary),
              label: Text(
                'منابع (${studioFaNum(resourceCount)})',
                style: AdminText.ts(12, FontWeight.w700, primary),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AxisSwitch extends StatelessWidget {
  const _AxisSwitch({
    required this.axis,
    required this.onAxis,
    required this.primary,
  });
  final StudioAxis axis;
  final ValueChanged<StudioAxis> onAxis;
  final Color primary;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: StudioVisuals.line),
      ),
      child: Row(
        children: [
          _chip('مشاور', axis == StudioAxis.counselor, () {
            onAxis(StudioAxis.counselor);
          }),
          _chip('اتاق', axis == StudioAxis.resource, () {
            onAxis(StudioAxis.resource);
          }),
        ],
      ),
    );
  }

  Widget _chip(String label, bool on, VoidCallback tap) {
    return InkWell(
      onTap: tap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: on ? primary.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          style: AdminText.ts(
            12,
            FontWeight.w800,
            on ? primary : StudioVisuals.muted,
          ),
        ),
      ),
    );
  }
}

class _WaitStrip extends StatelessWidget {
  const _WaitStrip({required this.items, required this.labelOf});
  final List<WaitlistEntryData> items;
  final String Function(WaitlistEntryData) labelOf;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      margin: const EdgeInsets.fromLTRB(14, 6, 14, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: StudioVisuals.emberSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: StudioVisuals.ember.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          const Icon(Icons.hourglass_top_rounded,
              size: 16, color: StudioVisuals.ember),
          const SizedBox(width: 8),
          Text(
            'لیست انتظار',
            style: AdminText.ts(12, FontWeight.w800, StudioVisuals.ember),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => Container(
                alignment: Alignment.center,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  labelOf(items[i]),
                  style: AdminText.ts(11.5, FontWeight.w700, StudioVisuals.ink),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekOpsRail extends StatelessWidget {
  const _WeekOpsRail({
    required this.primary,
    required this.anchor,
    required this.busyDays,
    required this.onJump,
    required this.apptCount,
    required this.workshopCount,
    required this.waitCount,
    required this.resourceCount,
    required this.onCreate,
  });

  final Color primary;
  final DateTime anchor;
  final Set<String> busyDays;
  final ValueChanged<DateTime> onJump;
  final int apptCount;
  final int workshopCount;
  final int waitCount;
  final int resourceCount;
  final DeskCreate? onCreate;

  @override
  Widget build(BuildContext context) {
    final start = studioWeekStart(anchor);
    final now = DateTime.now();
    final labels = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
    return Container(
      decoration: AdminTokens.surface(context, radius: StudioVisuals.radiusLg),
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('هفته', style: StudioVisuals.title(13)),
          const SizedBox(height: 4),
          Text(
            studioHm(now),
            style: AdminText.ts(20, FontWeight.w900, primary),
          ),
          Text('الان', style: StudioVisuals.body(11)),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              itemCount: 7,
              separatorBuilder: (_, _) => const SizedBox(height: 6),
              itemBuilder: (_, i) {
                final day = start.add(Duration(days: i));
                final j = Jalali.fromDateTime(day);
                final on = studioSameDay(day, studioSelectedDay(anchor));
                final busy = busyDays.contains(studioIsoDate(day));
                return InkWell(
                  onTap: () => onJump(day),
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: AdminTokens.animFast,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: on
                          ? primary.withValues(alpha: 0.12)
                          : StudioVisuals.mist,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: on ? primary : Colors.transparent,
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          labels[i],
                          style: AdminText.ts(
                            12,
                            FontWeight.w700,
                            on ? primary : StudioVisuals.muted,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          studioFaNum(j.day),
                          style: AdminText.ts(
                            15,
                            FontWeight.w900,
                            on ? StudioVisuals.ink : StudioVisuals.ink,
                          ),
                        ),
                        const Spacer(),
                        if (busy)
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: StudioVisuals.amber,
                              shape: BoxShape.circle,
                            ),
                          )
                        else
                          Text(
                            'آزاد',
                            style: AdminText.ts(
                              10.5,
                              FontWeight.w700,
                              StudioVisuals.mint,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          _RailStat(label: 'نوبت‌ها', value: studioFaNum(apptCount)),
          _RailStat(label: 'کارگاه‌ها', value: studioFaNum(workshopCount)),
          _RailStat(label: 'منابع', value: studioFaNum(resourceCount)),
          _RailStat(label: 'انتظار', value: studioFaNum(waitCount)),
          if (onCreate != null) ...[
            const SizedBox(height: 8),
            FilledButton.tonal(
              onPressed: () => onCreate!('appointment'),
              style: FilledButton.styleFrom(
                backgroundColor: primary.withValues(alpha: 0.12),
                foregroundColor: primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('نوبت سریع'),
            ),
          ],
        ],
      ),
    );
  }
}

class _RailStat extends StatelessWidget {
  const _RailStat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Text(label, style: StudioVisuals.body(11.5)),
          const Spacer(),
          Text(value, style: StudioVisuals.title(12.5)),
        ],
      ),
    );
  }
}

class _BoardStage extends StatelessWidget {
  const _BoardStage({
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
  final DeskSelect onSelect;
  final DeskCreateAt? onCreate;
  final StudioDrop? onDrop;
  final StudioResize? onResize;
  final ValueChanged<DateTime> onJumpDay;

  @override
  Widget build(BuildContext context) {
    return StudioCalendarCanvas(
      view: view,
      axis: axis,
      anchor: anchor,
      feed: feed,
      providers: providers,
      resources: resources,
      clients: clients,
      services: services,
      selected: selected,
      onSelect: onSelect,
      onCreate: onCreate,
      onDrop: onDrop,
      onResize: onResize,
      onJumpDay: onJumpDay,
    );
  }
}

class _AgendaBoard extends StatelessWidget {
  const _AgendaBoard({
    super.key,
    required this.events,
    required this.selected,
    required this.onSelect,
  });

  final List<_PulseEvent> events;
  final StudioSelection? selected;
  final DeskSelect onSelect;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return const _EmptyBoard();
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: events.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final e = events[i];
        final active =
            selected?.same(e.kind, e.id, e.startAt) ?? false;
        final hm = studioHm(e.start);
        final end = e.end == null ? '' : studioHm(e.end!);
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => onSelect(
              StudioSelection(kind: e.kind, id: e.id, startAt: e.startAt),
            ),
            borderRadius: BorderRadius.circular(16),
            child: AnimatedContainer(
              duration: AdminTokens.animFast,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: active
                    ? e.color.withValues(alpha: 0.08)
                    : StudioVisuals.mist,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: active ? e.color : StudioVisuals.lineSoft,
                  width: active ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 54,
                    child: Column(
                      children: [
                        Text(
                          hm,
                          style: AdminText.ts(14, FontWeight.w900, e.color),
                        ),
                        if (end.isNotEmpty)
                          Text(end, style: StudioVisuals.body(11)),
                      ],
                    ),
                  ),
                  Container(
                    width: 3,
                    height: 42,
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: e.color,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Icon(e.icon, color: e.color, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: StudioVisuals.title(14),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          e.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: StudioVisuals.body(12),
                        ),
                        if (e.meta.isNotEmpty)
                          Text(
                            e.meta,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                AdminText.ts(11, FontWeight.w700, e.color),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EmptyBoard extends StatelessWidget {
  const _EmptyBoard();

  @override
  Widget build(BuildContext context) {
    final primary = context.primary;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Icon(Icons.event_available_rounded,
                color: primary, size: 34),
          ),
          const SizedBox(height: 14),
          Text('هنوز رویدادی در این بازه نیست',
              style: StudioVisuals.title(16)),
          const SizedBox(height: 6),
          Text(
            'با ثبت نوبت یا کشیدن روی شبکه، دفتر روشن می‌شود',
            style: StudioVisuals.body(12.5),
          ),
        ],
      ),
    );
  }
}

class _ErrorBoard extends StatelessWidget {
  const _ErrorBoard({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message,
                textAlign: TextAlign.center, style: StudioVisuals.body(13)),
            const SizedBox(height: 12),
            AdminButton(
              label: 'تلاش دوباره',
              icon: Icons.refresh_rounded,
              kind: AdminButtonKind.ghost,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}
