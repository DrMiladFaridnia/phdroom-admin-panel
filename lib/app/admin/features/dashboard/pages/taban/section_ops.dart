import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:service_catalog/service_catalog.dart';

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/reception_desk_dialogs.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_dashboard_api.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_models.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_providers.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_theme.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/dash_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/empty_hint.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/error_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/half_gauge.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/heatmap.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/initials_avatar.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/kpi_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/ring_gauge.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/section_header.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/skeleton_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/sparkline.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/stacked_bar.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/status_chip.dart';

class SectionOps extends ConsumerStatefulWidget {
  const SectionOps({super.key, required this.scope, required this.canBook});

  final TabanScope scope;
  final bool canBook;

  @override
  ConsumerState<SectionOps> createState() => _SectionOpsState();
}

class _SectionOpsState extends ConsumerState<SectionOps> {
  final _actionsKey = GlobalKey();
  var _booking = false;

  Future<void> _book() async {
    if (_booking || !widget.canBook) return;
    setState(() => _booking = true);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final clients = await ref
          .read(profilesRepositoryProvider)
          .listClients(centerId: center.centerId, regionId: center.regionId);
      var providers = <ProviderSummary>[];
      try {
        providers = await ref
            .read(profilesRepositoryProvider)
            .listProviders(
              centerId: center.centerId,
              regionId: center.regionId,
            );
      } catch (_) {
        providers = const [];
      }
      var services = <ServiceData>[];
      try {
        services = await ref
            .read(serviceCatalogRepositoryProvider)
            .listServices(centerId: center.centerId, regionId: center.regionId);
      } catch (_) {
        services = const [];
      }
      if (!mounted) return;
      final ok = await showWalkInBookingDialog(
        context,
        clients: clients,
        providers: providers,
        services: services,
      );
      if (ok == true && mounted) {
        await ref.read(tabanOpsProvider(widget.scope).notifier).refresh();
      }
    } catch (_) {
      if (mounted) {
        ToastService().showError(context, 'باز کردن فرم نوبت ممکن نشد');
      }
    } finally {
      if (mounted) setState(() => _booking = false);
    }
  }

  void _scrollToActions() {
    final target = _actionsKey.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      alignment: 0.08,
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(tabanOpsProvider(widget.scope));
    final data = async.valueOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (data != null)
          _Hero(
            data: data,
            canBook: widget.canBook,
            busy: _booking,
            onBook: _book,
            onAlerts: _scrollToActions,
          )
        else if (async.isLoading)
          const SkeletonCard(height: 236),
        const SizedBox(height: 24),
        const SectionHeader(
          index: '01',
          title: 'عملیات امروز',
          subtitle: 'نبض مرکز، اتاق‌ها و جریان نوبت‌ها',
          tone: TabanSectionTone.live,
        ),
        const SizedBox(height: 12),
        TabanRefreshBar(active: async.isLoading && data != null),
        const SizedBox(height: 16),
        if (data != null)
          _OpsBody(data: data, actionsKey: _actionsKey)
        else if (async.isLoading)
          const _OpsSkeleton()
        else
          ErrorCard(
            message: async.hasError
                ? tabanErrorText(async.error!)
                : 'دریافت اطلاعات ناموفق بود',
            onRetry: () =>
                ref.read(tabanOpsProvider(widget.scope).notifier).refresh(),
          ),
      ],
    );
  }
}

class _OpsBody extends StatelessWidget {
  const _OpsBody({required this.data, required this.actionsKey});

  final TabanOperations data;
  final Key actionsKey;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (data.kpis == null)
          const DashCard(child: EmptyHint())
        else
          TabanGrid(
            wide: 6,
            mid: 2,
            narrow: 1,
            children: [for (final kpi in data.kpis!) _kpi(kpi)],
          ),
        const SizedBox(height: 16),
        TabanSplit(
          spans: const [8, 4],
          children: [
            _TimelineCard(timeline: data.timeline),
            _ActionsCard(actions: data.actions, cardKey: actionsKey),
          ],
        ),
        const SizedBox(height: 16),
        TabanSplit(
          spans: const [5, 7],
          children: [
            _RoomsCard(rooms: data.roomsLive, onlineNow: data.onlineNowCount),
            _HeatCard(heatmap: data.occupancyHeatmap),
          ],
        ),
        const SizedBox(height: 16),
        TabanSplit(
          spans: const [7, 5],
          children: [
            _HourlyCard(
              hours: data.hourlyLoad,
              capacity: data.concurrentCapacity,
            ),
            _QualityCard(quality: data.quality),
          ],
        ),
      ],
    );
  }

  Widget _kpi(TabanKpi kpi) {
    final (value, unit) = _kpiValue(kpi);
    return KpiCard(
      label: _kpiLabel(kpi.key),
      value: value,
      unit: unit,
      deltaText: _kpiDelta(kpi),
      deltaGood: _kpiGood(kpi),
      spark: kpi.spark,
      sparkColor: _kpiAccent(kpi.key),
      accent: _kpiAccent(kpi.key),
      foot: _kpiFoot(kpi),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.data,
    required this.canBook,
    required this.busy,
    required this.onBook,
    required this.onAlerts,
  });

  final TabanOperations data;
  final bool canBook;
  final bool busy;
  final VoidCallback onBook;
  final VoidCallback onAlerts;

  @override
  Widget build(BuildContext context) {
    final hero = data.hero;
    final pulse = data.pulse;
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < TabanTheme.midBp;
        final actions = _HeroActions(
          canBook: canBook,
          busy: busy,
          onBook: onBook,
          onAlerts: onAlerts,
        );
        final text = _HeroCopy(hero: hero, actions: actions);
        final ring = Tooltip(
          message: _pulseTip(pulse),
          child: RingGauge(
            score: pulse?.score ?? 0,
            label: pulse?.label ?? hero?.pulseLabelHint ?? '',
            size: narrow ? 120 : 132,
            pulse: true,
            color: Colors.white,
            trackColor: Colors.white.withValues(alpha: 0.22),
          ),
        );
        final tiles = _GlassColumn(hero: hero, expand: !narrow);
        final inner = narrow
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  text,
                  const SizedBox(height: 16),
                  Center(child: ring),
                  const SizedBox(height: 16),
                  tiles,
                ],
              )
            : SizedBox(
                height: 204,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 5, child: text),
                    const SizedBox(width: 12),
                    Center(child: ring),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: constraints.maxWidth < 1100 ? 168 : 210,
                      child: tiles,
                    ),
                  ],
                ),
              );
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(TabanTheme.radius),
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [TabanTheme.deep, TabanTheme.primary, Color(0xFF2BBF86)],
            ),
            boxShadow: TabanTheme.cardShadow,
          ),
          child: inner,
        );
      },
    );
  }
}

class _HeroCopy extends StatelessWidget {
  const _HeroCopy({required this.hero, required this.actions});

  final TabanHero? hero;
  final Widget actions;

  @override
  Widget build(BuildContext context) {
    final name = hero?.firstName ?? '';
    final greet = hero?.greeting.isNotEmpty == true ? hero!.greeting : 'سلام';
    final base = TabanTheme.ts(
      13,
      FontWeight.w500,
      Colors.white.withValues(alpha: 0.92),
      height: 1.55,
    );
    final bold = TabanTheme.ts(13, FontWeight.w800, Colors.white, height: 1.55);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          name.isEmpty ? greet : '$greet، $name',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TabanTheme.ts(22, FontWeight.w800, Colors.white, height: 1.3),
        ),
        const SizedBox(height: 8),
        if (hero == null)
          Text('داده‌ای ثبت نشده', style: base)
        else
          Text.rich(
            TextSpan(
              style: base,
              children: [
                const TextSpan(text: 'امروز '),
                TextSpan(text: faNum(hero!.todayTotal), style: bold),
                const TextSpan(text: ' نوبت دارید؛ '),
                TextSpan(text: faNum(hero!.done), style: bold),
                const TextSpan(text: ' انجام شده و '),
                TextSpan(text: faNum(hero!.upcoming), style: bold),
                const TextSpan(text: ' پیش رو است.'),
                if (hero!.workshopsToday > 0) ...[
                  const TextSpan(text: ' '),
                  TextSpan(text: faNum(hero!.workshopsToday), style: bold),
                  const TextSpan(text: ' کارگاه'),
                ],
                if (hero!.pendingActionsTotal > 0) ...[
                  const TextSpan(text: ' و '),
                  TextSpan(text: faNum(hero!.pendingActionsTotal), style: bold),
                  const TextSpan(text: ' اقدام در انتظار.'),
                ],
              ],
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        if (hero != null &&
            (hero!.remainingToday > 0 || hero!.lastShiftEnd != null)) ...[
          const SizedBox(height: 6),
          Text(
            [
              if (hero!.remainingToday > 0)
                '${faNum(hero!.remainingToday)} نوبت مانده',
              if (hero!.lastShiftEnd != null)
                'تا ${faDigits(hero!.lastShiftEnd!)}',
            ].join(' '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TabanTheme.ts(
              12,
              FontWeight.w500,
              Colors.white.withValues(alpha: 0.8),
            ),
          ),
        ],
        const SizedBox(height: 12),
        actions,
      ],
    );
  }
}

class _HeroActions extends StatelessWidget {
  const _HeroActions({
    required this.canBook,
    required this.busy,
    required this.onBook,
    required this.onAlerts,
  });

  final bool canBook;
  final bool busy;
  final VoidCallback onBook;
  final VoidCallback onAlerts;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _HeroButton(
          label: 'نوبت جدید',
          icon: Icons.add_rounded,
          filled: true,
          busy: busy,
          onPressed: canBook && !busy ? onBook : null,
          disabledTooltip: canBook ? null : 'مجوز ثبت نوبت ندارید',
        ),
        _HeroButton(
          label: 'مرور هشدارها',
          icon: Icons.notifications_none_rounded,
          filled: false,
          onPressed: onAlerts,
        ),
      ],
    );
  }
}

class _HeroButton extends StatelessWidget {
  const _HeroButton({
    required this.label,
    required this.icon,
    required this.filled,
    this.onPressed,
    this.busy = false,
    this.disabledTooltip,
  });

  final String label;
  final IconData icon;
  final bool filled;
  final VoidCallback? onPressed;
  final bool busy;
  final String? disabledTooltip;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final fg = filled ? TabanTheme.deep : Colors.white;
    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: filled ? Colors.white : Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: filled ? Colors.white : Colors.white.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (busy)
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: fg),
            )
          else
            Icon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
          Text(label, style: TabanTheme.ts(13, FontWeight.w700, fg)),
        ],
      ),
    );
    final button = MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.forbidden,
      child: GestureDetector(
        onTap: enabled ? onPressed : () {},
        child: Opacity(opacity: enabled || busy ? 1 : 0.55, child: child),
      ),
    );
    if (disabledTooltip == null) return button;
    return Tooltip(message: disabledTooltip!, child: button);
  }
}

class _GlassColumn extends StatelessWidget {
  const _GlassColumn({required this.hero, required this.expand});

  final TabanHero? hero;
  final bool expand;

  Widget _tile(Widget tile) => expand ? Expanded(child: tile) : tile;

  @override
  Widget build(BuildContext context) {
    final sat = hero?.satisfactionAvg;
    final wait = hero?.avgWaitDays;
    return Column(
      children: [
        _tile(
          _GlassTile(
            icon: Icons.star_rounded,
            label: 'رضایت',
            value: sat == null ? '—' : faFixed(sat, 1),
            delta: hero?.satisfactionDelta == null
                ? null
                : faSignedDecimal(hero!.satisfactionDelta!),
            deltaGood: (hero?.satisfactionDelta ?? 0) >= 0,
          ),
        ),
        const SizedBox(height: 8),
        _tile(
          _GlassTile(
            icon: Icons.schedule_rounded,
            label: 'انتظار',
            value: wait == null ? '—' : '${faNum(wait)} روز',
            delta: hero?.avgWaitDelta == null
                ? null
                : faSigned(hero!.avgWaitDelta!),
            deltaGood: (hero?.avgWaitDelta ?? 0) <= 0,
          ),
        ),
        const SizedBox(height: 8),
        _tile(
          _GlassTile(
            icon: Icons.bar_chart_rounded,
            label: 'بار ساعتی',
            value: '',
            child: Sparkline(
              values: hero?.hourlyLoad ?? const [],
              color: Colors.white,
              height: 22,
            ),
          ),
        ),
      ],
    );
  }
}

class _GlassTile extends StatelessWidget {
  const _GlassTile({
    required this.icon,
    required this.label,
    required this.value,
    this.delta,
    this.deltaGood = true,
    this.child,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? delta;
  final bool deltaGood;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: Colors.white),
              const SizedBox(width: 4),
              Text(
                label,
                style: TabanTheme.ts(
                  11,
                  FontWeight.w600,
                  Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
          if (child != null) ...[
            const SizedBox(height: 4),
            child!,
          ] else ...[
            const SizedBox(height: 2),
            Text(
              value,
              style: TabanTheme.ts(
                15,
                FontWeight.w800,
                Colors.white,
                height: 1,
              ),
            ),
            if (delta != null)
              Text(
                delta!,
                style: TabanTheme.ts(
                  10,
                  FontWeight.w700,
                  deltaGood ? const Color(0xFFD9FFE9) : const Color(0xFFFFD5D2),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _TimelineCard extends StatelessWidget {
  const _TimelineCard({required this.timeline});

  final TabanTimeline? timeline;

  @override
  Widget build(BuildContext context) {
    final data = timeline;
    return DashCard(
      title: 'زمان‌بندی جلسات',
      subtitle: 'لمس هر نوبت، فهرست جلسات را باز می‌کند',
      trailing: data == null
          ? null
          : Text(
              '${faNum(data.doneCount)} انجام · ${faNum(data.upcomingCount)} پیش‌رو',
              style: TabanTheme.ts(11, FontWeight.w600, TabanTheme.muted),
            ),
      child: data == null || data.rows.isEmpty
          ? const EmptyHint()
          : _TimelineBody(timeline: data),
    );
  }
}

class _TimelineBody extends StatelessWidget {
  const _TimelineBody({required this.timeline});

  final TabanTimeline timeline;

  @override
  Widget build(BuildContext context) {
    final hours = timeline.endHour - timeline.startHour;
    final count = hours <= 0 ? 1 : hours;
    final height = (timeline.rows.length * 52.0 + 28).clamp(120.0, 440.0);
    return SizedBox(
      height: height,
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(width: 132),
              Expanded(
                child: Row(
                  children: [
                    for (var i = 0; i <= count; i++)
                      Expanded(
                        child: Text(
                          faNum(timeline.startHour + i),
                          textAlign: i == 0
                              ? TextAlign.right
                              : i == count
                              ? TextAlign.left
                              : TextAlign.center,
                          style: TabanTheme.ts(
                            10,
                            FontWeight.w600,
                            TabanTheme.muted,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Expanded(
            child: ListView.separated(
              itemCount: timeline.rows.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final row = timeline.rows[index];
                final items = timeline.items
                    .where((e) => e.rowId == row.id)
                    .toList();
                final offs = timeline.offShift
                    .where((e) => e.rowId == row.id)
                    .toList();
                return SizedBox(
                  height: 44,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 132,
                        child: Row(
                          children: [
                            InitialsAvatar(
                              initials: row.initials,
                              name: row.name,
                              color: row.color,
                              size: 32,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    row.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TabanTheme.ts(
                                      12,
                                      FontWeight.w700,
                                      TabanTheme.text,
                                    ),
                                  ),
                                  Text(
                                    row.role,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TabanTheme.ts(
                                      10,
                                      FontWeight.w500,
                                      TabanTheme.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: _Track(
                          timeline: timeline,
                          items: items,
                          offShift: offs,
                          rowColor: row.color,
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
    );
  }
}

class _Track extends StatelessWidget {
  const _Track({
    required this.timeline,
    required this.items,
    required this.offShift,
    required this.rowColor,
  });

  final TabanTimeline timeline;
  final List<TabanTimelineItem> items;
  final List<TabanOffShift> offShift;
  final Color rowColor;

  @override
  Widget build(BuildContext context) {
    final start = timeline.startHour * 60;
    final end = mathMax(timeline.endHour * 60, start + 60);
    final span = end - start;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        double leftOf(int minute) {
          final t = ((minute - start) / span).clamp(0.0, 1.0);
          return (1 - t) * width;
        }

        final now = _minutes(timeline.now);
        return Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFFF7FBFA),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: TabanTheme.border),
                ),
              ),
            ),
            for (final off in offShift)
              if (_minutes(off.start) != null && _minutes(off.end) != null)
                _block(
                  leftOf: leftOf,
                  from: _minutes(off.start)!,
                  to: _minutes(off.end)!,
                  color: TabanTheme.text.withValues(alpha: 0.08),
                  child: const SizedBox.shrink(),
                ),
            for (final item in items)
              if (_minutes(item.start) != null && _minutes(item.end) != null)
                _block(
                  leftOf: leftOf,
                  from: _minutes(item.start)!,
                  to: _minutes(item.end)!,
                  color: _itemColor(item, rowColor),
                  onTap: () => context.go('/service-sessions'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      item.clientName.isEmpty ? item.category : item.clientName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TabanTheme.ts(10, FontWeight.w700, Colors.white),
                    ),
                  ),
                  tip:
                      '${item.clientName} · ${item.category} · ${faDigits(item.start)}–${faDigits(item.end)} · ${_statusFa(item.status)}',
                ),
            if (now != null && now >= start && now <= end)
              Positioned(
                left: leftOf(now),
                top: 0,
                bottom: 0,
                child: Container(width: 2, color: TabanTheme.red),
              ),
          ],
        );
      },
    );
  }

  Widget _block({
    required double Function(int) leftOf,
    required int from,
    required int to,
    required Color color,
    required Widget child,
    VoidCallback? onTap,
    String? tip,
  }) {
    final rightEdge = leftOf(from);
    final leftEdge = leftOf(to);
    final width = (rightEdge - leftEdge).clamp(8.0, 4000.0);
    final box = Positioned(
      left: leftEdge,
      width: width,
      top: 6,
      bottom: 6,
      child: Tooltip(
        message: tip ?? '',
        child: Material(
          color: color,
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(6),
            child: Align(alignment: Alignment.centerRight, child: child),
          ),
        ),
      ),
    );
    return box;
  }
}

class _ActionsCard extends StatelessWidget {
  const _ActionsCard({required this.actions, required this.cardKey});

  final List<TabanAction?>? actions;
  final Key cardKey;

  @override
  Widget build(BuildContext context) {
    final items = actions?.whereType<TabanAction>().toList();
    return DashCard(
      key: cardKey,
      title: 'مرکز اقدام',
      subtitle: 'کارهایی که امروز باید بسته شوند',
      child: actions == null || items == null || items.isEmpty
          ? const EmptyHint()
          : Column(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 16, color: TabanTheme.border),
                  _ActionTile(action: items[i]),
                ],
              ],
            ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.action});

  final TabanAction action;

  @override
  Widget build(BuildContext context) {
    final tone = _actionColor(action);
    return InkWell(
      onTap: () => _openAction(context, action),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: tone.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(_actionIcon(action), size: 18, color: tone),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                action.previewText.isEmpty ? action.key : action.previewText,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TabanTheme.ts(
                  13,
                  FontWeight.w600,
                  TabanTheme.text,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(width: 8),
            StatusChip(label: faNum(action.count), color: tone),
            const Icon(
              Icons.chevron_left_rounded,
              color: TabanTheme.muted,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}

class _RoomsCard extends StatelessWidget {
  const _RoomsCard({required this.rooms, required this.onlineNow});

  final List<TabanRoom>? rooms;
  final int? onlineNow;

  @override
  Widget build(BuildContext context) {
    return DashCard(
      title: 'اتاق‌های زنده',
      subtitle: 'وضعیت همین لحظه',
      trailing: onlineNow == null
          ? null
          : StatusChip(
              label: '${faNum(onlineNow!)} آنلاین',
              color: TabanTheme.blue,
            ),
      child: rooms == null
          ? const EmptyHint()
          : rooms!.isEmpty
          ? const EmptyHint()
          : Column(
              children: [
                for (var i = 0; i < rooms!.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _RoomTile(room: rooms![i]),
                ],
              ],
            ),
    );
  }
}

class _RoomTile extends StatelessWidget {
  const _RoomTile({required this.room});

  final TabanRoom room;

  @override
  Widget build(BuildContext context) {
    final (label, color) = _roomStatus(room.status);
    final current = room.current;
    return InkWell(
      onTap: () => context.go('/service-sessions'),
      borderRadius: BorderRadius.circular(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 3,
            height: 64,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        room.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TabanTheme.ts(
                          13,
                          FontWeight.w800,
                          TabanTheme.text,
                        ),
                      ),
                    ),
                    StatusChip(label: label, color: color),
                  ],
                ),
                if (room.group.isNotEmpty)
                  Text(
                    room.group,
                    style: TabanTheme.ts(11, FontWeight.w500, TabanTheme.muted),
                  ),
                if (current != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    [
                      current.service,
                      current.counselor,
                      current.client,
                    ].where((e) => e.isNotEmpty).join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TabanTheme.ts(12, FontWeight.w600, TabanTheme.text),
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: _unit(current.progress),
                      minHeight: 5,
                      color: color,
                      backgroundColor: TabanTheme.border,
                    ),
                  ),
                ],
                if (room.next != null &&
                    (room.next!.start.isNotEmpty ||
                        room.next!.service.isNotEmpty))
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'بعدی ${faDigits(room.next!.start)} ${room.next!.service}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TabanTheme.ts(
                        11,
                        FontWeight.w500,
                        TabanTheme.muted,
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

class _HeatCard extends StatelessWidget {
  const _HeatCard({required this.heatmap});

  final TabanHeatmap? heatmap;

  @override
  Widget build(BuildContext context) {
    final data = heatmap;
    return DashCard(
      title: 'اشغال ساعتی',
      subtitle: 'هفت روز اخیر',
      child: data == null || data.rows.isEmpty
          ? const EmptyHint()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Heatmap(
                  hours: data.hours,
                  peakDay: data.peakDay,
                  peakHour: data.peakHour,
                  rows: [
                    for (final row in data.rows)
                      HeatRowData(
                        label: row.day,
                        today: row.isToday,
                        values: [
                          for (final hour in data.hours) _pctAt(row, hour),
                        ],
                      ),
                  ],
                ),
                if (data.peakDay != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'اوج: ${data.peakDay} ساعت ${faNum(data.peakHour ?? 0)} · ${faNum(data.peakPct ?? 0)}٪',
                    style: TabanTheme.ts(12, FontWeight.w600, TabanTheme.deep),
                  ),
                ],
              ],
            ),
    );
  }
}

class _HourlyCard extends StatelessWidget {
  const _HourlyCard({required this.hours, required this.capacity});

  final List<TabanHourLoad>? hours;
  final int? capacity;

  @override
  Widget build(BuildContext context) {
    return DashCard(
      title: 'بار ساعتی',
      subtitle: capacity == null
          ? 'حضوری، آنلاین و کارگاه'
          : 'ظرفیت همزمان ${faNum(capacity!)}',
      child: hours == null || hours!.isEmpty
          ? const EmptyHint()
          : StackedBarChart(
              capacity: capacity?.toDouble(),
              groups: [
                for (final hour in hours!)
                  StackedBarGroup(
                    label: faNum(hour.hour),
                    segments: [
                      StackSegment(
                        value: hour.inPerson,
                        color: TabanTheme.primary,
                        label: 'حضوری',
                      ),
                      StackSegment(
                        value: hour.online,
                        color: TabanTheme.blue,
                        label: 'آنلاین',
                      ),
                      StackSegment(
                        value: hour.workshop,
                        color: TabanTheme.orange,
                        label: 'کارگاه',
                      ),
                    ],
                  ),
              ],
            ),
    );
  }
}

class _QualityCard extends StatelessWidget {
  const _QualityCard({required this.quality});

  final TabanQuality? quality;

  @override
  Widget build(BuildContext context) {
    final data = quality;
    return DashCard(
      title: 'کیفیت عملیات',
      subtitle: 'نسبت به هدف مرکز',
      child: data == null
          ? const EmptyHint()
          : LayoutBuilder(
              builder: (context, constraints) {
                final gauges = [
                  HalfGauge(
                    label: 'اشغال اتاق',
                    value: data.roomOccupancyPct,
                    target: data.roomOccupancyTarget,
                  ),
                  HalfGauge(
                    label: 'حضور به‌موقع',
                    value: data.onTimeAttendancePct,
                    target: data.onTimeAttendanceTarget,
                  ),
                  HalfGauge(
                    label: 'مستندات',
                    value: data.documentationPct,
                    target: data.documentationTarget,
                  ),
                ];
                if (constraints.maxWidth < 460) {
                  return Column(
                    children: [
                      for (var i = 0; i < gauges.length; i++) ...[
                        if (i > 0) const SizedBox(height: 12),
                        gauges[i],
                      ],
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final gauge in gauges) Expanded(child: gauge),
                  ],
                );
              },
            ),
    );
  }
}

class _OpsSkeleton extends StatelessWidget {
  const _OpsSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        TabanGrid(
          wide: 6,
          mid: 2,
          narrow: 1,
          children: [
            SkeletonCard(height: 112),
            SkeletonCard(height: 112),
            SkeletonCard(height: 112),
            SkeletonCard(height: 112),
            SkeletonCard(height: 112),
            SkeletonCard(height: 112),
          ],
        ),
        SizedBox(height: 16),
        TabanSplit(
          spans: [8, 4],
          children: [SkeletonCard(height: 280), SkeletonCard(height: 280)],
        ),
        SizedBox(height: 16),
        TabanSplit(
          spans: [5, 7],
          children: [SkeletonCard(height: 240), SkeletonCard(height: 240)],
        ),
      ],
    );
  }
}

String _kpiLabel(String key) => switch (key) {
  'today_appointments' => 'نوبت امروز',
  'active_clients' => 'مراجع فعال',
  'open_cases' => 'پرونده باز',
  'waitlist' => 'لیست انتظار',
  'revenue_month_toman' => 'درآمد ماه',
  'no_show_rate' => 'عدم حضور',
  _ => key,
};

Color _kpiAccent(String key) => switch (key) {
  'today_appointments' => TabanTheme.primary,
  'active_clients' => TabanTheme.blue,
  'open_cases' => TabanTheme.purple,
  'waitlist' => TabanTheme.orange,
  'revenue_month_toman' => TabanTheme.deep,
  'no_show_rate' => TabanTheme.red,
  _ => TabanTheme.primary,
};

(String, String?) _kpiValue(TabanKpi kpi) {
  if (kpi.key == 'revenue_month_toman') {
    return (faMillionsCore(kpi.value), 'م تومان');
  }
  if (kpi.key == 'no_show_rate') return (faNum(kpi.value), '٪');
  return (faGrouped(kpi.value), null);
}

String? _kpiDelta(TabanKpi kpi) {
  final delta = kpi.delta;
  if (delta == null) return null;
  final suffix = kpi.deltaLabel.trim();
  if (suffix.isEmpty) return faSigned(delta);
  if (suffix == '٪' || suffix == '%') return faSigned(delta, suffix: '٪');
  return '${faSigned(delta)} $suffix';
}

bool _kpiGood(TabanKpi kpi) {
  final delta = kpi.delta ?? 0;
  if (kpi.better == 'down') return delta <= 0;
  return delta >= 0;
}

String? _kpiFoot(TabanKpi kpi) {
  if (kpi.inPerson != null || kpi.online != null) {
    return 'حضوری ${faNum(kpi.inPerson ?? 0)} · آنلاین ${faNum(kpi.online ?? 0)}';
  }
  if (kpi.suspended != null || kpi.transferred != null) {
    return 'تعلیق ${faNum(kpi.suspended ?? 0)} · انتقال ${faNum(kpi.transferred ?? 0)}';
  }
  if (kpi.overWeek != null) {
    return 'بیش از یک هفته: ${faNum(kpi.overWeek!)}';
  }
  return null;
}

String faSignedDecimal(num value) {
  final sign = value > 0 ? '+' : '';
  return faDigits('$sign${value.toStringAsFixed(1)}');
}

String _pulseTip(TabanPulse? pulse) {
  if (pulse == null || pulse.components.isEmpty) return 'نبض مرکز';
  return pulse.components
      .map((c) => '${c.label} ${faNum(c.score)}')
      .join(' · ');
}

int? _minutes(String? raw) {
  if (raw == null || !raw.contains(':')) return null;
  final parts = raw.split(':');
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts.length > 1 ? parts[1] : '');
  if (h == null || m == null) return null;
  return h * 60 + m;
}

int mathMax(int a, int b) => a > b ? a : b;

Color _itemColor(TabanTimelineItem item, Color rowColor) {
  switch (item.status) {
    case 'done':
    case 'completed':
      return TabanTheme.primary;
    case 'no_show':
      return TabanTheme.red;
    case 'canceled':
    case 'cancelled':
      return TabanTheme.muted;
    case 'in_progress':
    case 'in_session':
    case 'live':
      return TabanTheme.orange;
    default:
      if (item.mode.contains('آنلاین')) return TabanTheme.blue;
      if (item.category.isNotEmpty) return TabanTheme.category(item.category);
      return rowColor;
  }
}

String _statusFa(String status) => switch (status) {
  'done' || 'completed' => 'انجام شده',
  'upcoming' || 'scheduled' || 'confirmed' => 'پیش رو',
  'in_progress' || 'in_session' || 'live' => 'در حال برگزاری',
  'canceled' || 'cancelled' => 'لغو',
  'no_show' => 'عدم حضور',
  _ => status,
};

(String, Color) _roomStatus(String status) => switch (status) {
  'in_session' || 'busy' => ('در جلسه', TabanTheme.primary),
  'free' || 'available' || 'idle' || 'empty' => ('آزاد', TabanTheme.deep),
  'break' => ('استراحت', TabanTheme.orange),
  'soon' || 'upcoming' => ('نزدیک', TabanTheme.blue),
  _ => (status.isEmpty ? 'نامشخص' : status, TabanTheme.muted),
};

double _unit(double value) {
  if (value > 1) return (value / 100).clamp(0, 1);
  return value.clamp(0, 1);
}

int _pctAt(TabanHeatRow row, int hour) {
  for (final cell in row.cells) {
    if (cell.hour == hour) return cell.pct;
  }
  return 0;
}

void _openAction(BuildContext context, TabanAction action) {
  final key = '${action.key} ${action.targetType}';
  if (key.contains('consent')) {
    context.go('/profiles/clients');
    return;
  }
  if (key.contains('subscription')) {
    context.go('/client-subscriptions/plans');
    return;
  }
  context.go('/calendar-scheduling');
}

IconData _actionIcon(TabanAction action) {
  final key = action.key;
  if (key.contains('consent')) return Icons.draw_outlined;
  if (key.contains('subscription')) return Icons.card_membership_outlined;
  if (key.contains('planning')) return Icons.event_note_outlined;
  if (key.contains('leave')) return Icons.beach_access_outlined;
  return Icons.notifications_none_rounded;
}

Color _actionColor(TabanAction action) {
  final key = action.key;
  if (key.contains('consent')) return TabanTheme.orange;
  if (key.contains('subscription')) return TabanTheme.purple;
  if (key.contains('planning')) return TabanTheme.blue;
  return TabanTheme.primary;
}
