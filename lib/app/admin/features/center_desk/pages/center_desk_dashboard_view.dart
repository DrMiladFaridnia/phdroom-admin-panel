// Admin · پیشخوان امروز تابان — hero + KPI + دسترسی سریع + نمودارها
// نقش‌ها از Center Role Mapping: manager · receptionist · counselor

import 'package:center_desk/center_desk.dart';
import 'package:centers/centers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/desk_dashboard_charts.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/taban_dashboard_ui.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/taban_story_bar.dart';
import 'package:smart_admin_app/shared/center_desk/desk_persona.dart';

export 'package:smart_admin_app/shared/center_desk/desk_persona.dart';

class CenterDeskDashboardView extends ConsumerStatefulWidget {
  const CenterDeskDashboardView({
    super.key,
    this.embedded = false,
  });

  /// When true, omit outer Scaffold chrome used by the unified workspace.
  final bool embedded;

  @override
  ConsumerState<CenterDeskDashboardView> createState() =>
      _CenterDeskDashboardViewState();
}

class _CenterDeskDashboardViewState
    extends ConsumerState<CenterDeskDashboardView> {
  bool _loading = true;
  String? _error;
  DeskDashboardSnapshot? _snap;
  int _trendDays = 7;
  List<CenterRoleMappingRow> _mappings = const [];
  DeskPersona _persona = DeskPersona.manager;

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
      List<CenterRoleMappingRow> mappings = _mappings;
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
        _mappings = mappings;
        _persona = resolveDeskPersona(auth.roles, mappings: mappings);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت داشبورد میز';
      });
    }
  }

  int _remainingTasks(DeskDashboardSnapshot snap) {
    return snap.alerts.unpaidSessions +
        snap.alerts.unsignedConsents +
        snap.alerts.openClinicalNotes +
        snap.expiringHolds +
        snap.openIntakeRequests +
        snap.licenseWarnings +
        (_persona == DeskPersona.counselor ? snap.counselor.openSoapNotes : 0) +
        (_persona == DeskPersona.receptionist
            ? snap.receptionist.unconfirmedBookings +
                snap.receptionist.openSettlements
            : 0);
  }

  /// Primary Bahar-Neko-style KPI band (4 cards) — clinic domain for Taban.
  List<
      ({
        String label,
        String value,
        IconData icon,
        Color accent,
        double? delta,
        List<int> sparkline,
      })> _primaryKpis(DeskDashboardSnapshot snap) {
    final d = snap.kpiDeltas;
    final sp = snap.kpiSparklines;
    return [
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
  }

  List<TabanQuickTile> _quickTiles(DeskPersona persona) {
    final tiles = <TabanQuickTile>[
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
      TabanQuickTile(
        label: 'گزارش‌ها',
        icon: Icons.insights_rounded,
        accent: TabanDash.amber,
        onTap: () => context.go('/reporting/indicators?tab=reports'),
      ),
    ];
    if (persona == DeskPersona.counselor) {
      tiles.insert(
        1,
        TabanQuickTile(
          label: 'اتاق آنلاین',
          icon: Icons.meeting_room_rounded,
          accent: TabanDash.coral,
          onTap: () => context.go(
            _snap?.counselor.onlineJoinPath.isNotEmpty == true
                ? _snap!.counselor.onlineJoinPath
                : '/online-meetings/join',
          ),
        ),
      );
    }
    return tiles;
  }

  Widget _receptionistQueue(DeskDashboardSnapshot snap) {
    final r = snap.receptionist;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TabanPulseStrip(
          title: 'صف پذیرش',
          subtitle: 'کارهایی که میز پذیرش باید همین حالا جمع کند',
          chips: [
            TabanPulseChip(
              label: DeskStrings.unconfirmedBookings,
              value: CommerceFormat.qty(r.unconfirmedBookings),
              icon: Icons.mark_email_unread_outlined,
              accent: TabanDash.coral,
              onTap: () => context.go('/desk/reception?tab=today'),
            ),
            TabanPulseChip(
              label: DeskStrings.waitlistCount,
              value: CommerceFormat.qty(r.waitlistCount),
              icon: Icons.groups_outlined,
              accent: TabanDash.plum,
              onTap: () => context.go('/desk/reception?tab=waitlist'),
            ),
            TabanPulseChip(
              label: DeskStrings.openSettlements,
              value: CommerceFormat.qty(r.openSettlements),
              icon: Icons.point_of_sale_rounded,
              accent: TabanDash.amber,
              onTap: () => context.go('/desk/reception?tab=today'),
            ),
            TabanPulseChip(
              label: DeskStrings.openIntake,
              value: CommerceFormat.qty(r.openIntakeRequests),
              icon: Icons.assignment_ind_outlined,
              accent: TabanDash.teal,
              onTap: () => context.go('/desk/reception?tab=triage'),
            ),
            TabanPulseChip(
              label: DeskStrings.expiringHolds,
              value: CommerceFormat.qty(r.expiringHolds),
              icon: Icons.timer_outlined,
              accent: TabanDash.indigo,
              onTap: () => context.go('/desk/reception?tab=today'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: () => context.go('/desk/reception?tab=today'),
              style: FilledButton.styleFrom(
                backgroundColor: TabanDash.forest,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.add_circle_outline, size: 18),
              label: Text(
                DeskStrings.newAppointment,
                style: AdminText.ts(13, FontWeight.w800, Colors.white),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => context.go('/desk/reception?tab=today'),
              style: OutlinedButton.styleFrom(
                foregroundColor: TabanDash.forest,
                side: BorderSide(color: TabanDash.forest.withValues(alpha: 0.35)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
              label: Text(
                DeskStrings.intakeClient,
                style: AdminText.ts(13, FontWeight.w700, TabanDash.forest),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _counselorTimeline(DeskDashboardSnapshot snap) {
    final sessions = snap.counselor.sessionsToday;
    final soapOpen = snap.counselor.openSoapNotes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (soapOpen > 0) ...[
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => context.go('/clinical-cases'),
              borderRadius: BorderRadius.circular(TabanDash.radiusMd),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: TabanDash.wash(TabanDash.amber, 0.22),
                  borderRadius: BorderRadius.circular(TabanDash.radiusMd),
                  border: Border.all(
                    color: TabanDash.amber.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.note_alt_outlined,
                      color: TabanDash.amber,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${DeskStrings.openSoapNotes}: ${CommerceFormat.qty(soapOpen)}',
                        style: AdminText.ts(
                          13.5,
                          FontWeight.w800,
                          TabanDash.amber,
                        ),
                      ),
                    ),
                    Text(
                      'پرونده‌ها',
                      style: AdminText.ts(
                        12.5,
                        FontWeight.w700,
                        TabanDash.forest,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        TabanPanel(
          accent: TabanDash.teal,
          height:
              sessions.isEmpty ? 180 : (120.0 + sessions.length * 68).clamp(180, 440),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'زمان‌بندی جلسات امروز',
                      style: AdminText.ts(15, FontWeight.w800, TabanDash.ink),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => context.go(
                      snap.counselor.onlineJoinPath.isEmpty
                          ? '/online-meetings/join'
                          : snap.counselor.onlineJoinPath,
                    ),
                    icon: const Icon(Icons.meeting_room_outlined, size: 18),
                    label: Text(
                      DeskStrings.joinOnlineRoom,
                      style: AdminText.ts(12.5, FontWeight.w700, TabanDash.teal),
                    ),
                    style: TextButton.styleFrom(foregroundColor: TabanDash.teal),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: sessions.isEmpty
                    ? Center(
                        child: Text(
                          'جلسه‌ای برای امروز ندارید',
                          style: AdminText.ts(
                            13,
                            FontWeight.w600,
                            TabanDash.muted,
                          ),
                        ),
                      )
                    : ListView.separated(
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: sessions.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final s = sessions[i];
                          final start = s.startAt.length >= 16
                              ? s.startAt.substring(11, 16)
                              : s.startAt;
                          final end = s.endAt.length >= 16
                              ? s.endAt.substring(11, 16)
                              : s.endAt;
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: TabanDash.wash(TabanDash.teal, 0.12),
                              borderRadius:
                                  BorderRadius.circular(TabanDash.radiusSm),
                              border: Border.all(
                                color: TabanDash.teal.withValues(alpha: 0.22),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 4,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: TabanDash.teal,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.code.isEmpty
                                            ? 'نوبت #${s.bookingId}'
                                            : s.code,
                                        style: AdminText.ts(
                                          13.5,
                                          FontWeight.w800,
                                          TabanDash.ink,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '$start – $end · ${s.status}',
                                        style: AdminText.ts(
                                          12,
                                          FontWeight.w500,
                                          TabanDash.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: DeskStrings.joinOnlineRoom,
                                  onPressed: () => context.go(
                                    s.onlineJoinPath.isEmpty
                                        ? '/online-meetings/join'
                                        : s.onlineJoinPath,
                                  ),
                                  icon: const Icon(
                                    Icons.login_rounded,
                                    color: TabanDash.teal,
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
      ],
    );
  }

  Widget _body(DeskDashboardSnapshot snap, DeskPersona persona) {
    final auth = p.Provider.of<AuthProvider>(context);
    final center = p.Provider.of<CenterProvider>(context);
    final userName = (auth.user?.fullName ?? auth.user?.username ?? '').trim();
    final centerName = (center.currentCenter?.name ?? 'تابان').trim();
    final kpis = _primaryKpis(snap);
    final remaining = _remainingTasks(snap);

    // Bahar Neko layout grammar for Taban clinic:
    // slim header → 4 KPIs → charts (donut|trend) → ops (inbox|stages|stories)
    // → schedule/perf/followups → occupancy.
    final trendPanel = DeskChartPanel(
      title: DeskStrings.trendTitle,
      dark: true,
      height: 320,
      trailing: DeskTrendToggle(
        days: _trendDays,
        onChanged: (d) => _load(days: d),
      ),
      child: DeskTrendChart(points: snap.trend, dark: true),
    );
    final donutPanel = DeskChartPanel(
      title: DeskStrings.statusTitle,
      height: 320,
      child: DeskStatusDonut(status: snap.sessionStatus),
    );

    return DecoratedBox(
      decoration: BoxDecoration(gradient: TabanDash.pageWash()),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
        children: [
          TabanReveal(
            child: TabanDeskHero(
              userName: userName,
              centerName: centerName,
              personaLabel: TabanDash.personaLabel(persona.name),
              remainingTasks: remaining,
              onRefresh: _load,
              asOf: snap.asOf,
            ),
          ),
          const SizedBox(height: 14),
          TabanReveal(
            delay: const Duration(milliseconds: 40),
            child: LayoutBuilder(
              builder: (context, c) {
                final wide = c.maxWidth >= 960;
                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < kpis.length; i++) ...[
                        if (i > 0) const SizedBox(width: 12),
                        Expanded(
                          child: TabanMetricCard(
                            label: kpis[i].label,
                            value: kpis[i].value,
                            icon: kpis[i].icon,
                            accent: kpis[i].accent,
                            deltaPct: kpis[i].delta,
                            sparkline: kpis[i].sparkline,
                          ),
                        ),
                      ],
                    ],
                  );
                }
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: kpis.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.15,
                  ),
                  itemBuilder: (context, i) => TabanMetricCard(
                    label: kpis[i].label,
                    value: kpis[i].value,
                    icon: kpis[i].icon,
                    accent: kpis[i].accent,
                    deltaPct: kpis[i].delta,
                    sparkline: kpis[i].sparkline,
                    compact: true,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          TabanReveal(
            delay: const Duration(milliseconds: 70),
            child: TabanSecondaryMetrics(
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
                if (persona == DeskPersona.manager)
                  (
                    label: DeskStrings.calendarOccupancy,
                    value:
                        '${CommerceFormat.qty(snap.manager.calendarOccupancy.round())}٪',
                    icon: Icons.pie_chart_outline_rounded,
                    accent: TabanDash.indigo,
                    onTap: null,
                  ),
                if (persona == DeskPersona.manager)
                  (
                    label: DeskStrings.cancellationRate,
                    value:
                        '${CommerceFormat.qty(snap.manager.cancellationRate.round())}٪',
                    icon: Icons.trending_down_rounded,
                    accent: TabanDash.coral,
                    onTap: null,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TabanReveal(
            delay: const Duration(milliseconds: 90),
            child: TabanQuickAccess(tiles: _quickTiles(persona)),
          ),
          if (persona == DeskPersona.counselor) ...[
            const SizedBox(height: 14),
            TabanReveal(
              delay: const Duration(milliseconds: 110),
              child: _counselorTimeline(snap),
            ),
          ],
          if (persona == DeskPersona.receptionist) ...[
            const SizedBox(height: 14),
            TabanReveal(
              delay: const Duration(milliseconds: 110),
              child: _receptionistQueue(snap),
            ),
          ],
          const SizedBox(height: 16),
          TabanReveal(
            delay: const Duration(milliseconds: 130),
            child: LayoutBuilder(
              builder: (context, c) {
                final wide = c.maxWidth >= 980;
                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 5, child: donutPanel),
                      const SizedBox(width: 12),
                      Expanded(flex: 7, child: trendPanel),
                    ],
                  );
                }
                return Column(
                  children: [
                    donutPanel,
                    const SizedBox(height: 12),
                    trendPanel,
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          TabanReveal(
            delay: const Duration(milliseconds: 160),
            child: LayoutBuilder(
              builder: (context, c) {
                final wide = c.maxWidth >= 1100;
                final inbox = TabanActionInboxCard(
                  inbox: snap.actionInbox,
                  onOpen: (path) => context.go(
                    path.isEmpty ? '/desk/reception?tab=today' : path,
                  ),
                );
                final stages = TabanDistributionCard(
                  title: DeskStrings.workDistributionTitle,
                  data: snap.workDistribution.bars.isEmpty
                      ? snap.todayPipeline
                      : snap.workDistribution,
                  accent: TabanDash.forest,
                  colors: const [
                    Color(0xFF1A8A9A),
                    Color(0xFF0D6B56),
                    Color(0xFF6B5B95),
                    Color(0xFFC47A2C),
                    Color(0xFF3D5A80),
                  ],
                );
                const stories = TabanStoryBar(height: 300);
                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 5, child: inbox),
                      const SizedBox(width: 12),
                      Expanded(flex: 4, child: stages),
                      const SizedBox(width: 12),
                      const Expanded(flex: 3, child: stories),
                    ],
                  );
                }
                return Column(
                  children: [
                    inbox,
                    const SizedBox(height: 12),
                    stages,
                    const SizedBox(height: 12),
                    stories,
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          TabanReveal(
            delay: const Duration(milliseconds: 190),
            child: LayoutBuilder(
              builder: (context, c) {
                final wide = c.maxWidth >= 980;
                final schedule = TabanTodayScheduleCard(
                  items: snap.todaySchedule,
                  onOpenReception: () =>
                      context.go('/desk/reception?tab=today'),
                );
                final risk = TabanDistributionCard(
                  title: DeskStrings.caseRiskTitle,
                  data: snap.caseRisk,
                  accent: TabanDash.coral,
                  colors: const [
                    Color(0xFFC24B4B),
                    Color(0xFFC47A2C),
                    Color(0xFF1A8A9A),
                    Color(0xFF0D6B56),
                  ],
                );
                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: schedule),
                      const SizedBox(width: 12),
                      Expanded(flex: 2, child: risk),
                    ],
                  );
                }
                return Column(
                  children: [
                    schedule,
                    const SizedBox(height: 12),
                    risk,
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          TabanReveal(
            delay: const Duration(milliseconds: 210),
            child: LayoutBuilder(
              builder: (context, c) {
                final wide = c.maxWidth >= 980;
                final perf = TabanCounselorPerfCard(
                  rows: snap.counselorPerformance,
                );
                final follow = TabanFollowupsCard(
                  rows: snap.followups,
                  onOpen: (path) => context.go(path),
                );
                final hourly = TabanHourlyLoadCard(buckets: snap.hourlyLoad);
                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: perf),
                      const SizedBox(width: 12),
                      Expanded(child: follow),
                      const SizedBox(width: 12),
                      Expanded(child: hourly),
                    ],
                  );
                }
                return Column(
                  children: [
                    perf,
                    const SizedBox(height: 12),
                    follow,
                    const SizedBox(height: 12),
                    hourly,
                  ],
                );
              },
            ),
          ),
          if (persona != DeskPersona.counselor) ...[
            const SizedBox(height: 16),
            TabanReveal(
              delay: const Duration(milliseconds: 230),
              child: LayoutBuilder(
                builder: (context, oc) {
                  final sideBySide = oc.maxWidth >= 900;
                  final providers = DeskOccupancyBars(
                    title: DeskStrings.occupancyProviders,
                    bars: snap.occupancyProviders,
                    accent: TabanDash.teal,
                  );
                  final rooms = DeskOccupancyBars(
                    title: DeskStrings.occupancyRooms,
                    bars: snap.occupancyResources,
                    accent: TabanDash.indigo,
                  );
                  if (sideBySide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: providers),
                        const SizedBox(width: 12),
                        Expanded(child: rooms),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      providers,
                      const SizedBox(height: 12),
                      rooms,
                    ],
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 16),
          TabanReveal(
            delay: const Duration(milliseconds: 250),
            child: TabanInsightsStrip(insights: snap.insights),
          ),
          const SizedBox(height: 12),
          TabanReveal(
            delay: const Duration(milliseconds: 270),
            child: TabanPeriodChips(period: snap.period),
          ),
          const SizedBox(height: 12),
          TabanReveal(
            delay: const Duration(milliseconds: 290),
            child: TabanAlertsGrid(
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
                if (snap.alerts.unpaidBalance > 0)
                  TabanAlertTile(
                    label: DeskStrings.unpaidBalance,
                    value: CommerceFormat.money(snap.alerts.unpaidBalance),
                    icon: Icons.account_balance_wallet_outlined,
                    accent: TabanDash.coral,
                    onTap: () => context.go('/desk/reception?tab=today'),
                  ),
              ],
            ),
          ),
        ],
      ),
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

    if (_loading && _snap == null) {
      return DecoratedBox(
        decoration: BoxDecoration(gradient: TabanDash.pageWash()),
        child: const Center(
          child: CircularProgressIndicator(color: TabanDash.forest),
        ),
      );
    }

    if (_error != null && _snap == null) {
      return DecoratedBox(
        decoration: BoxDecoration(gradient: TabanDash.pageWash()),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                style: AdminText.ts(14, FontWeight.w700, TabanDash.coral),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _load,
                style: FilledButton.styleFrom(
                  backgroundColor: TabanDash.forest,
                ),
                child: const Text('تلاش مجدد'),
              ),
            ],
          ),
        ),
      );
    }

    final snap = _snap;
    if (snap == null) {
      return DecoratedBox(
        decoration: BoxDecoration(gradient: TabanDash.pageWash()),
        child: Center(
          child: Text(
            'آمار مرکز جاری هنوز آماده نیست',
            style: AdminText.ts(14, FontWeight.w600, TabanDash.muted),
          ),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Stack(
        children: [
          _body(snap, _persona),
          if (_loading)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(
                minHeight: 2,
                color: TabanDash.forest,
                backgroundColor: Colors.transparent,
              ),
            ),
        ],
      ),
    );
  }
}
