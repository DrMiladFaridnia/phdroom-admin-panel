// Dedicated mobile *app* shell for Taban desk dashboard — not a squeezed desktop.
// Shown whenever appChromeModeOf is true (native app OR narrow browser preview).

import 'package:center_desk/center_desk.dart';
import 'package:centers/centers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/center_desk_dashboard_view.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/desk_dashboard_charts.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/taban_dashboard_ui.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/taban_story_bar.dart';

class CenterDeskDashboardMobileView extends ConsumerStatefulWidget {
  const CenterDeskDashboardMobileView({
    super.key,
    this.showBottomChrome = true,
  });

  /// When embedded inside reports mobile workspace, hide local bottom nav.
  final bool showBottomChrome;

  @override
  ConsumerState<CenterDeskDashboardMobileView> createState() =>
      _CenterDeskDashboardMobileViewState();
}

class _CenterDeskDashboardMobileViewState
    extends ConsumerState<CenterDeskDashboardMobileView> {
  bool _loading = true;
  String? _error;
  DeskDashboardSnapshot? _snap;
  int _trendDays = 7;
  DeskPersona _persona = DeskPersona.manager;
  int _section = 0; // 0 overview · 1 analytics · 2 alerts

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load({int? days}) async {
    if (!ref.read(canViewDeskProvider)) {
      setState(() {
        _loading = false;
        _error = null;
        _snap = null;
      });
      return;
    }
    final nextDays = days ?? _trendDays;
    setState(() {
      _loading = true;
      _error = null;
      _trendDays = nextDays;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final auth = p.Provider.of<AuthProvider>(context, listen: false);
      final deskFuture = ref.read(deskRepositoryProvider).fetchDashboard(
            centerId: center.centerId,
            regionId: center.regionId,
            days: nextDays,
          );
      List<CenterRoleMappingRow> mappings = const [];
      try {
        mappings = await ref.read(centersRepositoryProvider).listRoleMappings(
              centerId: center.centerId,
              regionId: center.regionId,
            );
      } catch (_) {}
      final snap = await deskFuture;
      if (!mounted) return;
      setState(() {
        _snap = snap;
        _persona = resolveDeskPersona(auth.roles, mappings: mappings);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت داشبورد';
      });
    }
  }

  int _remaining(DeskDashboardSnapshot snap) =>
      snap.alerts.unpaidSessions +
      snap.alerts.unsignedConsents +
      snap.alerts.openClinicalNotes +
      snap.expiringHolds +
      snap.openIntakeRequests +
      snap.licenseWarnings;

  Widget _embeddedFeed(DeskDashboardSnapshot snap) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      children: [
        ..._overviewChildren(snap),
        const SizedBox(height: 12),
        TabanActionInboxCard(
          inbox: snap.actionInbox,
          compact: true,
          onOpen: (path) => context.go(
            path.isEmpty ? '/desk/reception?tab=today' : path,
          ),
        ),
        const SizedBox(height: 12),
        DeskChartPanel(
          title: DeskStrings.statusTitle,
          height: 220,
          child: DeskStatusDonut(status: snap.sessionStatus),
        ),
        const SizedBox(height: 12),
        TabanAlertsGrid(
          compact: true,
          items: [
            TabanAlertTile(
              label: DeskStrings.unpaidSessions,
              value: CommerceFormat.qty(snap.alerts.unpaidSessions),
              icon: Icons.payments_outlined,
              accent: TabanDash.amber,
              onTap: () => context.go('/desk/reception?tab=today'),
            ),
            TabanAlertTile(
              label: DeskStrings.unsignedConsents,
              value: CommerceFormat.qty(snap.alerts.unsignedConsents),
              icon: Icons.fact_check_outlined,
              accent: TabanDash.plum,
              onTap: () => context.go('/clinical-cases'),
            ),
            TabanAlertTile(
              label: DeskStrings.openClinicalNotes,
              value: CommerceFormat.qty(snap.alerts.openClinicalNotes),
              icon: Icons.note_alt_outlined,
              accent: TabanDash.teal,
              onTap: () => context.go('/clinical-cases'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _overview(DeskDashboardSnapshot snap) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: _overviewChildren(snap),
    );
  }

  List<Widget> _overviewChildren(DeskDashboardSnapshot snap) {
    final auth = p.Provider.of<AuthProvider>(context);
    final center = p.Provider.of<CenterProvider>(context);
    final userName = (auth.user?.fullName ?? auth.user?.username ?? '').trim();
    final centerName = (center.currentCenter?.name ?? 'تابان').trim();
    final d = snap.kpiDeltas;
    final sp = snap.kpiSparklines;
    // App-first primary band — same 4 KPIs as desktop Bahar Neko grammar.
    final kpis = <
        ({
          String label,
          String value,
          IconData icon,
          Color accent,
          double? delta,
          List<int> sparkline,
        })>[
      (
        label: DeskStrings.todayAppointments,
        value: CommerceFormat.qty(snap.todayAppointments),
        icon: Icons.event_available_rounded,
        accent: TabanDash.teal,
        delta: d.appointmentsPct,
        sparkline: sp.appointments,
      ),
      (
        label: DeskStrings.completedToday,
        value: CommerceFormat.qty(snap.completedToday),
        icon: Icons.task_alt_rounded,
        accent: TabanDash.indigo,
        delta: d.completedPct,
        sparkline: sp.completed,
      ),
      (
        label: DeskStrings.uniqueClientsToday,
        value: CommerceFormat.qty(snap.uniqueClientsToday),
        icon: Icons.person_search_rounded,
        accent: TabanDash.forest,
        delta: d.clientsPct,
        sparkline: sp.clients,
      ),
      (
        label: DeskStrings.todayRevenue,
        value: CommerceFormat.money(snap.todayRevenue),
        icon: Icons.payments_rounded,
        accent: TabanDash.amber,
        delta: d.revenuePct,
        sparkline: sp.revenue,
      ),
    ];

    return [
      TabanDeskHero(
        userName: userName,
        centerName: centerName,
        personaLabel: TabanDash.personaLabel(_persona.name),
        remainingTasks: _remaining(snap),
        onRefresh: _load,
        compact: true,
        asOf: snap.asOf,
      ),
      const SizedBox(height: 12),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: kpis.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.92,
        ),
        itemBuilder: (context, i) {
          final k = kpis[i];
          return TabanMetricCard(
            label: k.label,
            value: k.value,
            icon: k.icon,
            accent: k.accent,
            deltaPct: k.delta,
            sparkline: k.sparkline,
            compact: true,
          );
        },
      ),
      const SizedBox(height: 12),
      TabanSecondaryMetrics(
        items: [
          (
            label: DeskStrings.activeSessions,
            value: CommerceFormat.qty(snap.activeSessions),
            icon: Icons.videocam_rounded,
            accent: TabanDash.forest,
            onTap: () => context.go('/service-sessions'),
          ),
          (
            label: DeskStrings.waitlistCount,
            value: CommerceFormat.qty(snap.waitlistCount),
            icon: Icons.groups_rounded,
            accent: TabanDash.plum,
            onTap: () => context.go('/desk/reception?tab=waitlist'),
          ),
          (
            label: DeskStrings.openIntake,
            value: CommerceFormat.qty(snap.openIntakeRequests),
            icon: Icons.assignment_ind_outlined,
            accent: TabanDash.teal,
            onTap: () => context.go('/desk/reception?tab=triage'),
          ),
          (
            label: DeskStrings.expiringHolds,
            value: CommerceFormat.qty(snap.expiringHolds),
            icon: Icons.timer_outlined,
            accent: TabanDash.coral,
            onTap: () => context.go('/desk/reception?tab=today'),
          ),
        ],
      ),
      const SizedBox(height: 12),
      TabanQuickAccess(
        compact: true,
        tiles: [
          TabanQuickTile(
            label: 'میز پذیرش',
            icon: Icons.support_agent_rounded,
            accent: TabanDash.forest,
            onTap: () => context.go('/desk/reception?tab=today'),
          ),
          TabanQuickTile(
            label: 'تقویم',
            icon: Icons.calendar_month_rounded,
            accent: TabanDash.teal,
            onTap: () => context.go('/calendar-scheduling'),
          ),
          TabanQuickTile(
            label: 'مراجعان',
            icon: Icons.people_alt_rounded,
            accent: TabanDash.indigo,
            onTap: () => context.go('/clinical-cases'),
          ),
          TabanQuickTile(
            label: 'جلسات',
            icon: Icons.event_note_rounded,
            accent: TabanDash.plum,
            onTap: () => context.go('/service-sessions'),
          ),
        ],
      ),
      const SizedBox(height: 12),
      TabanActionInboxCard(
        inbox: snap.actionInbox,
        compact: true,
        onOpen: (path) => context.go(
          path.isEmpty ? '/desk/reception?tab=today' : path,
        ),
      ),
      const SizedBox(height: 12),
      TabanDistributionCard(
        title: DeskStrings.workDistributionTitle,
        data: snap.workDistribution.bars.isEmpty
            ? snap.todayPipeline
            : snap.workDistribution,
        compact: true,
        accent: TabanDash.forest,
      ),
      const SizedBox(height: 12),
      const TabanStoryBar(height: 240),
      const SizedBox(height: 12),
      TabanTodayScheduleCard(
        items: snap.todaySchedule,
        compact: true,
        onOpenReception: () => context.go('/desk/reception?tab=today'),
      ),
      if (_persona == DeskPersona.receptionist) ...[
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => context.go('/desk/reception?tab=today'),
            style: FilledButton.styleFrom(
              backgroundColor: TabanDash.forest,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(Icons.add_rounded),
            label: Text(
              DeskStrings.newAppointment,
              style: AdminText.ts(14, FontWeight.w800, Colors.white),
            ),
          ),
        ),
      ],
      if (_persona == DeskPersona.counselor) ...[
        const SizedBox(height: 12),
        TabanPanel(
          accent: TabanDash.teal,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'جلسات امروز',
                style: AdminText.ts(14.5, FontWeight.w800, TabanDash.ink),
              ),
              const SizedBox(height: 10),
              if (snap.counselor.sessionsToday.isEmpty)
                Text(
                  'جلسه‌ای برای امروز ندارید',
                  style: AdminText.ts(13, FontWeight.w600, TabanDash.muted),
                )
              else
                for (final s in snap.counselor.sessionsToday.take(4)) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: TabanDash.wash(TabanDash.teal, 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${s.code.isEmpty ? '#${s.bookingId}' : s.code} · ${s.status}',
                      style: AdminText.ts(13, FontWeight.w700, TabanDash.ink),
                    ),
                  ),
                ],
            ],
          ),
        ),
      ],
    ];
  }

  Widget _analytics(DeskDashboardSnapshot snap) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        TabanSectionHeader(
          icon: Icons.analytics_outlined,
          title: 'تحلیل تصویری',
          subtitle: 'روند و وضعیت جلسات',
          accent: TabanDash.indigo,
          trailing: DeskTrendToggle(
            days: _trendDays,
            onChanged: (d) => _load(days: d),
          ),
        ),
        DeskChartPanel(
          title: DeskStrings.statusTitle,
          height: 240,
          child: DeskStatusDonut(status: snap.sessionStatus),
        ),
        const SizedBox(height: 12),
        DeskChartPanel(
          title: DeskStrings.trendTitle,
          height: 260,
          dark: true,
          child: DeskTrendChart(points: snap.trend, dark: true),
        ),
        const SizedBox(height: 12),
        TabanDistributionCard(
          title: DeskStrings.caseRiskTitle,
          data: snap.caseRisk,
          compact: true,
          accent: TabanDash.coral,
          colors: const [
            Color(0xFFC24B4B),
            Color(0xFFC47A2C),
            Color(0xFF1A8A9A),
            Color(0xFF0D6B56),
          ],
        ),
        const SizedBox(height: 12),
        TabanCounselorPerfCard(
          rows: snap.counselorPerformance,
          compact: true,
        ),
        const SizedBox(height: 12),
        TabanHourlyLoadCard(buckets: snap.hourlyLoad, height: 160),
        const SizedBox(height: 12),
        TabanPeriodChips(period: snap.period),
        if (_persona != DeskPersona.counselor) ...[
          const SizedBox(height: 12),
          DeskOccupancyBars(
            title: DeskStrings.occupancyProviders,
            bars: snap.occupancyProviders,
            accent: TabanDash.teal,
          ),
          const SizedBox(height: 12),
          DeskOccupancyBars(
            title: DeskStrings.occupancyRooms,
            bars: snap.occupancyResources,
            accent: TabanDash.indigo,
          ),
        ],
      ],
    );
  }

  Widget _alerts(DeskDashboardSnapshot snap) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        TabanActionInboxCard(
          inbox: snap.actionInbox,
          compact: true,
          onOpen: (path) => context.go(
            path.isEmpty ? '/desk/reception?tab=today' : path,
          ),
        ),
        const SizedBox(height: 12),
        TabanFollowupsCard(
          rows: snap.followups,
          compact: true,
          onOpen: (path) => context.go(path),
        ),
        const SizedBox(height: 14),
        TabanAlertsGrid(
          compact: true,
          items: [
            TabanAlertTile(
              label: DeskStrings.unpaidSessions,
              value: CommerceFormat.qty(snap.alerts.unpaidSessions),
              icon: Icons.payments_outlined,
              accent: TabanDash.amber,
              onTap: () => context.go('/desk/reception?tab=today'),
            ),
            TabanAlertTile(
              label: DeskStrings.unsignedConsents,
              value: CommerceFormat.qty(snap.alerts.unsignedConsents),
              icon: Icons.fact_check_outlined,
              accent: TabanDash.plum,
              onTap: () => context.go('/clinical-cases'),
            ),
            TabanAlertTile(
              label: DeskStrings.openClinicalNotes,
              value: CommerceFormat.qty(snap.alerts.openClinicalNotes),
              icon: Icons.note_alt_outlined,
              accent: TabanDash.teal,
              onTap: () => context.go('/clinical-cases'),
            ),
            TabanAlertTile(
              label: DeskStrings.expiringHolds,
              value: CommerceFormat.qty(snap.expiringHolds),
              icon: Icons.timer_outlined,
              accent: TabanDash.coral,
              onTap: () => context.go('/desk/reception?tab=today'),
            ),
            TabanAlertTile(
              label: DeskStrings.openIntake,
              value: CommerceFormat.qty(snap.openIntakeRequests),
              icon: Icons.assignment_ind_outlined,
              accent: TabanDash.indigo,
              onTap: () => context.go('/desk/reception?tab=triage'),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final canView = ref.watch(canViewDeskProvider);
    if (!canView) {
      return Center(
        child: Text(
          'مجوز مشاهدهٔ داشبورد میز را ندارید.',
          style: AdminText.ts(14, FontWeight.w600, TabanDash.muted),
        ),
      );
    }

    final snap = _snap;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: TabanDash.pageWash()),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.showBottomChrome)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            gradient: TabanDash.heroWash(),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: TabanDash.softLift(TabanDash.forest),
                          ),
                          child: const Icon(
                            Icons.dashboard_customize_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                DeskStrings.dashboardTitle,
                                style: AdminText.ts(
                                  17,
                                  FontWeight.w900,
                                  TabanDash.ink,
                                ),
                              ),
                              Text(
                                switch (_section) {
                                  1 => 'تحلیل تصویری',
                                  2 => 'هشدارها',
                                  _ => 'پیشخوان امروز',
                                },
                                style: AdminText.ts(
                                  12,
                                  FontWeight.w600,
                                  TabanDash.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: _load,
                          icon: const Icon(Icons.refresh_rounded),
                          color: TabanDash.forest,
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: _loading && snap == null
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: TabanDash.forest,
                          ),
                        )
                      : _error != null && snap == null
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _error!,
                                    style: AdminText.ts(
                                      14,
                                      FontWeight.w700,
                                      TabanDash.coral,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  FilledButton(
                                    onPressed: _load,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: TabanDash.forest,
                                    ),
                                    child: const Text('تلاش مجدد'),
                                  ),
                                ],
                              ),
                            )
                          : snap == null
                              ? Center(
                                  child: Text(
                                    'داده‌ای نیست',
                                    style: AdminText.ts(
                                      14,
                                      FontWeight.w600,
                                      TabanDash.muted,
                                    ),
                                  ),
                                )
                              : widget.showBottomChrome
                                  ? IndexedStack(
                                      index: _section,
                                      children: [
                                        _overview(snap),
                                        _analytics(snap),
                                        _alerts(snap),
                                      ],
                                    )
                                  : _embeddedFeed(snap),
                ),
                if (widget.showBottomChrome)
                  _MobileSectionNav(
                    index: _section,
                    onChanged: (i) => setState(() => _section = i),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MobileSectionNav extends StatelessWidget {
  const _MobileSectionNav({
    required this.index,
    required this.onChanged,
  });

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final items = const [
      (Icons.home_rounded, 'پیشخوان'),
      (Icons.insights_rounded, 'تحلیل'),
      (Icons.notifications_active_rounded, 'هشدار'),
    ];
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: TabanDash.line),
          boxShadow: TabanDash.softLift(TabanDash.forest),
        ),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => onChanged(i),
                    borderRadius: BorderRadius.circular(16),
                    child: AnimatedContainer(
                      duration: TabanDash.anim,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        gradient: index == i ? TabanDash.heroWash() : null,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            items[i].$1,
                            size: 20,
                            color: index == i ? Colors.white : TabanDash.muted,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            items[i].$2,
                            style: AdminText.ts(
                              11,
                              FontWeight.w800,
                              index == i ? Colors.white : TabanDash.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
