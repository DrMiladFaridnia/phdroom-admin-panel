// دفتر زمان — چیدمان اپ (موبایل / مرورگر باریک)
// هدر شستشوی برند + کاروسل روز + تایم‌لاین عمودی بومی؛ بدون فشرده‌سازی دسکتاپ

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
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_calendar_layout.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_models.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_visuals.dart';

typedef AppCreateKind = void Function(String kind);
typedef AppSelect = void Function(StudioSelection sel);

class BranchCalendarAppShell extends StatelessWidget {
  const BranchCalendarAppShell({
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
    required this.onToday,
    required this.onPrev,
    required this.onNext,
    required this.onPickDate,
    required this.onJumpDay,
    required this.onView,
    required this.onAxis,
    required this.onBranch,
    required this.onToggleProvider,
    this.onCreate,
    required this.onSettings,
    required this.onSelect,
    required this.onClearSelection,
    required this.waitlistLabel,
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
  final VoidCallback onToday;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onPickDate;
  final ValueChanged<DateTime> onJumpDay;
  final ValueChanged<StudioViewMode> onView;
  final ValueChanged<StudioAxis> onAxis;
  final ValueChanged<int?> onBranch;
  final ValueChanged<int> onToggleProvider;
  final AppCreateKind? onCreate;
  final VoidCallback onSettings;
  final AppSelect onSelect;
  final VoidCallback onClearSelection;
  final String Function(WaitlistEntryData) waitlistLabel;
  final bool showBranchPicker;

  @override
  Widget build(BuildContext context) {
    final events = _agenda();
    final j = Jalali.fromDateTime(anchor);
    final primary = context.primary;

    return ColoredBox(
      color: StudioVisuals.canvas,
      child: Stack(
        children: [
          Column(
            children: [
              _AppHeader(
                primary: primary,
                title: switch (view) {
                  StudioViewMode.day => studioDayTitle(anchor),
                  StudioViewMode.week => studioWeekTitle(anchor),
                  StudioViewMode.month => studioMonthTitle(anchor),
                },
                subtitle:
                    '${studioJalaliMonths[j.month - 1]} ${studioFaNum(j.year)}',
                count: events.length,
                loading: loading,
                onPickDate: onPickDate,
                onToday: onToday,
                onFilters: () => _filters(context),
                onSettings: onSettings,
              ),
              _DayCarousel(
                primary: primary,
                anchor: anchor,
                busyDays: feed.busyDays.toSet(),
                onPick: onJumpDay,
              ),
              if (waitlist.isNotEmpty)
                _MobileWaitBanner(
                  count: waitlist.length,
                  sample: waitlistLabel(waitlist.first),
                ),
              Expanded(
                child: error.isNotEmpty && events.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                error,
                                textAlign: TextAlign.center,
                                style: StudioVisuals.body(13),
                              ),
                              const SizedBox(height: 10),
                              AdminButton(
                                label: 'تلاش دوباره',
                                icon: Icons.refresh_rounded,
                                kind: AdminButtonKind.ghost,
                                onPressed: onRetry,
                              ),
                            ],
                          ),
                        ),
                      )
                    : view == StudioViewMode.month
                        ? _MonthGlance(
                            primary: primary,
                            anchor: anchor,
                            busyDays: feed.busyDays.toSet(),
                            onJump: onJumpDay,
                          )
                        : events.isEmpty
                            ? _AppEmpty(primary: primary)
                            : view == StudioViewMode.week
                                ? _WeekAgenda(
                                    events: events,
                                    selection: selection,
                                    onSelect: onSelect,
                                  )
                                : _DayTimeline(
                                    anchor: anchor,
                                    events: events,
                                    selection: selection,
                                    onSelect: onSelect,
                                  ),
              ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _AppDock(
              primary: primary,
              view: view,
              onView: onView,
              onPrev: onPrev,
              onNext: onNext,
              onCreate: onCreate,
            ),
          ),
        ],
      ),
    );
  }

  List<_MEvent> _agenda() {
    final day = studioDateOnly(anchor);
    final items = <_MEvent>[];
    final weekStart = studioWeekStart(anchor);
    final weekEnd = weekStart.add(const Duration(days: 6));

    bool inView(DateTime start) {
      if (view == StudioViewMode.day) return studioSameDay(start, day);
      if (view == StudioViewMode.week) {
        final d = studioDateOnly(start);
        return !d.isBefore(weekStart) && !d.isAfter(weekEnd);
      }
      final range = studioJalaliMonthRange(anchor);
      final d = studioDateOnly(start);
      return !d.isBefore(range.$1) && !d.isAfter(range.$2);
    }

    for (final a in feed.appointments) {
      final start = studioParseLocal(a.startAt);
      final end = studioParseLocal(a.endAt);
      if (start == null || !inView(start)) continue;
      if (a.providerId != null &&
          a.providerId! > 0 &&
          hiddenProviders.contains(a.providerId)) {
        continue;
      }
      items.add(
        _MEvent(
          kind: 'appointment',
          id: a.id,
          startAt: a.startAt,
          start: start,
          end: end,
          title: studioClientName(clients, a.clientId, fallback: a.clientName),
          subtitle: studioServiceName(services, a.serviceId),
          meta: studioResourceName(resources, a.resourceId),
          color: a.attendance == 'present'
              ? StudioVisuals.mint
              : StudioVisuals.accent,
          icon: a.mode == 'online'
              ? Icons.videocam_rounded
              : Icons.person_rounded,
        ),
      );
    }
    for (final w in feed.workshops) {
      final start = studioParseLocal(w.startAt);
      final end = studioParseLocal(w.endAt);
      if (start == null || !inView(start)) continue;
      items.add(
        _MEvent(
          kind: 'workshop',
          id: w.id,
          startAt: w.startAt,
          start: start,
          end: end,
          title: w.title.trim().isEmpty ? 'کارگاه' : w.title.trim(),
          subtitle: 'کلاس گروهی',
          meta: w.mode == 'online' ? 'آنلاین' : 'حضوری',
          color: StudioVisuals.violet,
          icon: Icons.groups_rounded,
        ),
      );
    }
    for (final b in feed.blocks) {
      final start = studioParseLocal(b.startAt);
      final end = studioParseLocal(b.endAt);
      if (start == null || !inView(start)) continue;
      items.add(
        _MEvent(
          kind: 'block',
          id: b.id,
          startAt: b.startAt,
          start: start,
          end: end,
          title: b.title.trim().isEmpty
              ? (b.reason.trim().isEmpty ? 'مسدود / مرخصی' : b.reason.trim())
              : b.title.trim(),
          subtitle: 'مسدود',
          meta: '',
          color: StudioVisuals.ember,
          icon: Icons.block_rounded,
        ),
      );
    }
    items.sort((a, b) => a.start.compareTo(b.start));
    return items;
  }

  Future<void> _filters(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _FilterSheet(
        branches: branches,
        branchId: branchId,
        axis: axis,
        providers: providers,
        hiddenProviders: hiddenProviders,
        resources: resources,
        waitlist: waitlist,
        waitlistLabel: waitlistLabel,
        onBranch: onBranch,
        onAxis: onAxis,
        onToggleProvider: onToggleProvider,
        showBranchPicker: showBranchPicker,
      ),
    );
  }
}

class _MEvent {
  const _MEvent({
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

class _AppHeader extends StatelessWidget {
  const _AppHeader({
    required this.primary,
    required this.title,
    required this.subtitle,
    required this.count,
    required this.loading,
    required this.onPickDate,
    required this.onToday,
    required this.onFilters,
    required this.onSettings,
  });

  final Color primary;
  final String title;
  final String subtitle;
  final int count;
  final bool loading;
  final VoidCallback onPickDate;
  final VoidCallback onToday;
  final VoidCallback onFilters;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.alphaBlend(primary.withValues(alpha: 0.16), Colors.white),
            StudioVisuals.canvas,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: onPickDate,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'دفتر زمان',
                        style: AdminText.ts(11.5, FontWeight.w700, primary),
                      ),
                      const SizedBox(height: 4),
                      Text(title, style: StudioVisuals.displayTitle(22)),
                      Text(subtitle, style: StudioVisuals.body(12)),
                    ],
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: primary.withValues(alpha: 0.25)),
                ),
                child: Text(
                  '${studioFaNum(count)} رویداد',
                  style: AdminText.ts(12, FontWeight.w800, primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _AppChip(label: 'امروز', onTap: onToday, primary: primary),
              const SizedBox(width: 8),
              _AppIcon(icon: Icons.tune_rounded, onTap: onFilters),
              const SizedBox(width: 8),
              _AppIcon(icon: Icons.settings_rounded, onTap: onSettings),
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

class _AppChip extends StatelessWidget {
  const _AppChip({
    required this.label,
    required this.onTap,
    required this.primary,
  });
  final String label;
  final VoidCallback onTap;
  final Color primary;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: primary.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Text(
            label,
            style: AdminText.ts(12.5, FontWeight.w800, primary),
          ),
        ),
      ),
    );
  }
}

class _AppIcon extends StatelessWidget {
  const _AppIcon({required this.icon, required this.onTap});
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
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: StudioVisuals.line),
          ),
          child: Icon(icon, color: StudioVisuals.ink, size: 18),
        ),
      ),
    );
  }
}

class _DayCarousel extends StatelessWidget {
  const _DayCarousel({
    required this.primary,
    required this.anchor,
    required this.busyDays,
    required this.onPick,
  });

  final Color primary;
  final DateTime anchor;
  final Set<String> busyDays;
  final ValueChanged<DateTime> onPick;

  @override
  Widget build(BuildContext context) {
    final start = studioWeekStart(anchor);
    final labels = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
    return SizedBox(
      height: 92,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
        scrollDirection: Axis.horizontal,
        itemCount: 7,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final day = start.add(Duration(days: i));
          final j = Jalali.fromDateTime(day);
          final on = studioSameDay(day, studioSelectedDay(anchor));
          final busy = busyDays.contains(studioIsoDate(day));
          return GestureDetector(
            onTap: () => onPick(day),
            child: AnimatedContainer(
              duration: AdminTokens.animFast,
              width: 56,
              decoration: BoxDecoration(
                color: on ? primary : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: on ? primary : StudioVisuals.line,
                ),
                boxShadow: on
                    ? [
                        BoxShadow(
                          color: primary.withValues(alpha: 0.28),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ]
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    labels[i],
                    style: AdminText.ts(
                      11,
                      FontWeight.w700,
                      on ? Colors.white70 : StudioVisuals.muted,
                    ),
                  ),
                  Text(
                    studioFaNum(j.day),
                    style: AdminText.ts(
                      18,
                      FontWeight.w900,
                      on ? Colors.white : StudioVisuals.ink,
                    ),
                  ),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: busy
                          ? (on ? Colors.white : StudioVisuals.amber)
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
    );
  }
}

class _MobileWaitBanner extends StatelessWidget {
  const _MobileWaitBanner({required this.count, required this.sample});
  final int count;
  final String sample;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: StudioVisuals.emberSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: StudioVisuals.ember.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.hourglass_top_rounded,
              size: 16, color: StudioVisuals.ember),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${studioFaNum(count)} در انتظار · $sample',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AdminText.ts(12, FontWeight.w700, StudioVisuals.ember),
            ),
          ),
        ],
      ),
    );
  }
}

/// تایم‌لاین روز — بلوک‌های زمانی مطلق روی محور ساعت
class _DayTimeline extends StatelessWidget {
  const _DayTimeline({
    required this.anchor,
    required this.events,
    required this.selection,
    required this.onSelect,
  });

  final DateTime anchor;
  final List<_MEvent> events;
  final StudioSelection? selection;
  final AppSelect onSelect;

  static const _pxPerHour = 64.0;
  static const _startH = studioGridStartHour;
  static const _endH = studioGridEndHour;

  @override
  Widget build(BuildContext context) {
    final hours = _endH - _startH;
    final height = hours * _pxPerHour;
    final now = DateTime.now();
    final nowTop = studioNowLineTop(
      now: now,
      day: studioSelectedDay(anchor),
      pxPerMinute: _pxPerHour / 60.0,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 120),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            // خطوط ساعت
            for (var h = _startH; h <= _endH; h++)
              Positioned(
                top: (h - _startH) * _pxPerHour,
                left: 0,
                right: 0,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 44,
                      child: Text(
                        studioClock('${h.toString().padLeft(2, '0')}:00'),
                        style: StudioVisuals.body(11),
                      ),
                    ),
                    Expanded(
                      child: Container(
                        height: 1,
                        color: StudioVisuals.lineSoft,
                      ),
                    ),
                  ],
                ),
              ),
            // نشانگر الان
            if (nowTop != null)
              Positioned(
                top: nowTop,
                left: 44,
                right: 0,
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
                        color: StudioVisuals.ember.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            // رویدادها
            for (final e in events) _placeEvent(e),
          ],
        ),
      ),
    );
  }

  Widget _placeEvent(_MEvent e) {
    final end = e.end ?? e.start.add(const Duration(minutes: 50));
    final placed = studioPlaceEvent(
      start: e.start,
      end: end,
      day: studioSelectedDay(anchor),
      pxPerMinute: _pxPerHour / 60.0,
      minHeight: 36,
    );
    if (placed == null) return const SizedBox.shrink();
    final active = selection?.same(e.kind, e.id, e.startAt) ?? false;

    return Positioned(
      top: placed.top.clamp(0, (_endH - _startH) * _pxPerHour - 20),
      left: 52,
      right: 4,
      height: placed.height.clamp(36, 280),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onSelect(
            StudioSelection(kind: e.kind, id: e.id, startAt: e.startAt),
          ),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            decoration: BoxDecoration(
              color: e.color.withValues(alpha: active ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: e.color.withValues(alpha: active ? 0.9 : 0.45),
                width: active ? 1.6 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(e.icon, size: 16, color: e.color),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        e.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AdminText.ts(13, FontWeight.w800, StudioVisuals.ink),
                      ),
                      Text(
                        '${studioHm(e.start)}${e.end == null ? '' : ' – ${studioHm(e.end!)}'} · ${e.subtitle}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AdminText.ts(11, FontWeight.w600, e.color),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WeekAgenda extends StatelessWidget {
  const _WeekAgenda({
    required this.events,
    required this.selection,
    required this.onSelect,
  });

  final List<_MEvent> events;
  final StudioSelection? selection;
  final AppSelect onSelect;

  @override
  Widget build(BuildContext context) {
    final grouped = <String, List<_MEvent>>{};
    for (final e in events) {
      final key = studioIsoDate(e.start);
      grouped.putIfAbsent(key, () => []).add(e);
    }
    final keys = grouped.keys.toList()..sort();
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 120),
      itemCount: keys.length,
      itemBuilder: (_, i) {
        final dayEvents = grouped[keys[i]]!;
        final day = dayEvents.first.start;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              child: Text(
                studioDayTitle(day),
                style: StudioVisuals.title(13),
              ),
            ),
            for (final e in dayEvents)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _AgendaTile(
                  event: e,
                  active: selection?.same(e.kind, e.id, e.startAt) ?? false,
                  onTap: () => onSelect(
                    StudioSelection(
                      kind: e.kind,
                      id: e.id,
                      startAt: e.startAt,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _AgendaTile extends StatelessWidget {
  const _AgendaTile({
    required this.event,
    required this.active,
    required this.onTap,
  });

  final _MEvent event;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: AdminTokens.animFast,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: active ? event.color : StudioVisuals.lineSoft,
              width: active ? 1.6 : 1,
            ),
            boxShadow: StudioVisuals.shadowSoft,
          ),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 44,
                decoration: BoxDecoration(
                  color: event.color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 10),
              Column(
                children: [
                  Text(
                    studioHm(event.start),
                    style: AdminText.ts(13, FontWeight.w900, event.color),
                  ),
                  if (event.end != null)
                    Text(studioHm(event.end!), style: StudioVisuals.body(10.5)),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: StudioVisuals.title(13.5),
                    ),
                    Text(
                      event.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: StudioVisuals.body(11.5),
                    ),
                  ],
                ),
              ),
              Icon(event.icon, color: event.color, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthGlance extends StatelessWidget {
  const _MonthGlance({
    required this.primary,
    required this.anchor,
    required this.busyDays,
    required this.onJump,
  });

  final Color primary;
  final DateTime anchor;
  final Set<String> busyDays;
  final ValueChanged<DateTime> onJump;

  @override
  Widget build(BuildContext context) {
    final range = studioJalaliMonthRange(anchor);
    final first = range.$1;
    final daysInMonth =
        range.$2.difference(range.$1).inDays + 1;
    final lead = (first.weekday + 1) % 7; // شنبه=۰
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 120),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
      ),
      itemCount: lead + daysInMonth,
      itemBuilder: (_, i) {
        if (i < lead) return const SizedBox.shrink();
        final day = first.add(Duration(days: i - lead));
        final j = Jalali.fromDateTime(day);
        final on = studioSameDay(day, studioSelectedDay(anchor));
        final busy = busyDays.contains(studioIsoDate(day));
        return InkWell(
          onTap: () => onJump(day),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(
              color: on ? primary : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: on ? primary : StudioVisuals.lineSoft,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  studioFaNum(j.day),
                  style: AdminText.ts(
                    13,
                    FontWeight.w800,
                    on ? Colors.white : StudioVisuals.ink,
                  ),
                ),
                if (busy)
                  Container(
                    width: 5,
                    height: 5,
                    margin: const EdgeInsets.only(top: 2),
                    decoration: BoxDecoration(
                      color: on ? Colors.white : StudioVisuals.amber,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AppEmpty extends StatelessWidget {
  const _AppEmpty({required this.primary});
  final Color primary;

  @override
  Widget build(BuildContext context) {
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
                color: primary, size: 32),
          ),
          const SizedBox(height: 14),
          Text('امروز خالی است', style: StudioVisuals.title(15)),
          const SizedBox(height: 6),
          Text('با ثبت نوبت، روز جان می‌گیرد', style: StudioVisuals.body(12.5)),
        ],
      ),
    );
  }
}

class _AppDock extends StatelessWidget {
  const _AppDock({
    required this.primary,
    required this.view,
    required this.onView,
    required this.onPrev,
    required this.onNext,
    this.onCreate,
  });

  final Color primary;
  final StudioViewMode view;
  final ValueChanged<StudioViewMode> onView;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final AppCreateKind? onCreate;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: Color.alphaBlend(
                primary.withValues(alpha: 0.12),
                StudioVisuals.line,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: primary.withValues(alpha: 0.12),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: onPrev,
                icon: const Icon(Icons.chevron_right_rounded),
                color: StudioVisuals.ink,
              ),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final e in [
                      (0, 'روز'),
                      (1, 'هفته'),
                      (2, 'ماه'),
                    ])
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: GestureDetector(
                          onTap: () => onView(StudioViewMode.values[e.$1]),
                          child: AnimatedContainer(
                            duration: AdminTokens.animFast,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: view.index == e.$1
                                  ? primary.withValues(alpha: 0.14)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              e.$2,
                              style: AdminText.ts(
                                12,
                                FontWeight.w800,
                                view.index == e.$1
                                    ? primary
                                    : StudioVisuals.muted,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onNext,
                icon: const Icon(Icons.chevron_left_rounded),
                color: StudioVisuals.ink,
              ),
              if (onCreate != null)
                PopupMenuButton<String>(
                  onSelected: onCreate,
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'appointment', child: Text('نوبت')),
                    PopupMenuItem(
                      value: 'plan',
                      child: Text('شروع برنامه‌ریزی'),
                    ),
                    PopupMenuItem(
                      value: 'manual_plan',
                      child: Text('رزرو دستی چند جلسه'),
                    ),
                    PopupMenuItem(value: 'workshop', child: Text('کارگاه')),
                    PopupMenuItem(value: 'block', child: Text('مسدود')),
                  ],
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: StudioVisuals.mint,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: AdminTokens.liftShadow(
                        context,
                        StudioVisuals.mint,
                      ),
                    ),
                    child: const Icon(Icons.add_rounded, color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterSheet extends StatelessWidget {
  const _FilterSheet({
    required this.branches,
    required this.branchId,
    required this.axis,
    required this.providers,
    required this.hiddenProviders,
    required this.resources,
    required this.waitlist,
    required this.waitlistLabel,
    required this.onBranch,
    required this.onAxis,
    required this.onToggleProvider,
    this.showBranchPicker = true,
  });

  final List<BranchData> branches;
  final int? branchId;
  final StudioAxis axis;
  final List<ProviderSummary> providers;
  final Set<int> hiddenProviders;
  final List<ResourceData> resources;
  final List<WaitlistEntryData> waitlist;
  final String Function(WaitlistEntryData) waitlistLabel;
  final ValueChanged<int?> onBranch;
  final ValueChanged<StudioAxis> onAxis;
  final ValueChanged<int> onToggleProvider;
  final bool showBranchPicker;

  @override
  Widget build(BuildContext context) {
    final branchValue = branchId ?? studioAllBranches;
    final primary = context.primary;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.78,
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
                color: StudioVisuals.line,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Row(
                children: [
                  Text('فیلتر و منابع', style: StudioVisuals.title(16)),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                children: [
                  if (showBranchPicker) ...[
                    Text('شعبه', style: StudioVisuals.title(13)),
                    const SizedBox(height: 8),
                    AdminDropdown<int>(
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
                    const SizedBox(height: 16),
                  ],
                  Text('محور', style: StudioVisuals.title(13)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _AxisTile(
                          label: 'مشاوران',
                          active: axis == StudioAxis.counselor,
                          primary: primary,
                          onTap: () => onAxis(StudioAxis.counselor),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _AxisTile(
                          label: 'اتاق‌ها',
                          active: axis == StudioAxis.resource,
                          primary: primary,
                          onTap: () => onAxis(StudioAxis.resource),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('مشاوران', style: StudioVisuals.title(13)),
                  for (final p in providers)
                    CheckboxListTile(
                      value: !hiddenProviders.contains(p.id),
                      onChanged: (_) => onToggleProvider(p.id),
                      activeColor: primary,
                      dense: true,
                      title: Text(
                        p.fullName.trim().isEmpty ? 'مشاور' : p.fullName.trim(),
                        style: StudioVisuals.title(13),
                      ),
                      controlAffinity: ListTileControlAffinity.leading,
                    ),
                  Text('منابع', style: StudioVisuals.title(13)),
                  if (resources.isEmpty)
                    Text('منبعی نیست', style: StudioVisuals.body(12)),
                  for (final r in resources)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        r.name.trim().isEmpty ? 'منبع' : r.name.trim(),
                        style: StudioVisuals.title(13),
                      ),
                      trailing: Text(
                        '${studioFaNum(r.capacity)} نفر',
                        style: StudioVisuals.body(11.5),
                      ),
                    ),
                  Text('انتظار', style: StudioVisuals.title(13)),
                  if (waitlist.isEmpty)
                    Text('خالی است', style: StudioVisuals.body(12)),
                  for (final w in waitlist)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: StudioVisuals.emberSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        waitlistLabel(w),
                        style: AdminText.ts(
                          12.5,
                          FontWeight.w700,
                          StudioVisuals.ember,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AxisTile extends StatelessWidget {
  const _AxisTile({
    required this.label,
    required this.active,
    required this.primary,
    required this.onTap,
  });

  final String label;
  final bool active;
  final Color primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: active
              ? primary.withValues(alpha: 0.12)
              : StudioVisuals.mistDeep,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active ? primary : StudioVisuals.line,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: AdminText.ts(
            13,
            FontWeight.w800,
            active ? primary : StudioVisuals.muted,
          ),
        ),
      ),
    );
  }
}
