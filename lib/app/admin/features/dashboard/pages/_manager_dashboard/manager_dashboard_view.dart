// داشبورد مدیر — بازسازی مو به مو از دو تصویر Hatef (بدون استوری).
// داده از /api/v1/dashboard/manager/

import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:persian_number_utility/persian_number_utility.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/dashboard_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/curved_footer_nav/hatef_footer_scroll_inset.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_region_map_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/_manager_dashboard/manager_dashboard_models.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/_manager_dashboard/manager_story_bar.dart';

/// پالت دقیق تصویر
abstract final class _C {
  static const card = Color(0xFFFFFFFF);
  static const ink = Color(0xFF0F1B2D);
  static const muted = Color(0xFF667085);
  static const line = Color(0xFFE8EDF4);
  static const blue = Color(0xFF2F80ED);
  static const navy = Color(0xFF0D2B45);
  static const teal = Color(0xFF14B8A6);
  static const green = Color(0xFF12A66A);
  static const orange = Color(0xFFF59E0B);
  static const softBlue = Color(0xFFEEF5FF);
  static const softTeal = Color(0xFFE6F7F5);
  static const softOrange = Color(0xFFFFF4E5);
}

String _fa(dynamic v) => v.toString().toPersianDigit();

String? _kpiNote(num? change) {
  if (change == null) return null;
  final arrow = change >= 0 ? '↑' : '↓';
  return '$arrow ${_fa(change.abs())}٪';
}

List<ManagerFilterScope> _centersFor(
  List<ManagerFilterScope> centers,
  int? regionId,
) {
  if (regionId == null) return centers;
  return centers
      .where((c) => c.regionId == regionId)
      .toList(growable: false);
}

List<(String, String)> _choiceItems(List<ManagerFilterOption> options) => [
      for (final o in options) (o.value, o.label),
    ];

List<(int, String)> _scopeItems(
  List<ManagerFilterScope> options,
  String allLabel,
) =>
    [
      (0, allLabel),
      for (final o in options) (o.id, o.name),
    ];

TextStyle _t(
  double size,
  FontWeight w,
  Color c, {
  double height = 1.35,
}) =>
    TextStyle(
      fontFamily: 'Vazirmatn',
      fontSize: size,
      fontWeight: w,
      color: c,
      height: height,
    );

class ManagerDashboardView extends StatefulWidget {
  const ManagerDashboardView({super.key});

  @override
  State<ManagerDashboardView> createState() => _ManagerDashboardViewState();
}

class _ManagerDashboardViewState extends State<ManagerDashboardView> {
  final _service = DashboardService();
  ManagerDashboardData? _data;
  String _error = '';
  bool _loading = true;
  CenterProvider? _center;
  int _loadGen = 0;

  String trendRole = 'admission';
  int? trendRegionId;
  int? trendCenterId;
  String introGender = '';
  int? stagesCenterId;
  String ageMetric = 'all';
  String responseRole = 'mediator';
  String staffRole = 'mediator';
  int? staffCenterId;
  int? followupCenterId;
  String geoMode = 'residence';
  int? mapRegionId;
  int? mapCenterId;

  void _setFilter(VoidCallback fn) {
    setState(fn);
    _reload();
  }

  Map<String, String> _query(CenterProvider center) {
    final q = <String, String>{
      'center_id': '${center.centerId}',
      'region_id': '${center.regionId}',
    };
    void add(String key, Object? value) {
      if (value == null) return;
      final text = value.toString();
      if (text.isEmpty) return;
      q[key] = text;
    }

    add('trend_role', trendRole);
    add('trend_region_id', trendRegionId);
    add('trend_center_id', trendCenterId);
    add('intro_gender', introGender);
    add('stages_center_id', stagesCenterId);
    add('age_metric', ageMetric);
    add('response_role', responseRole);
    add('staff_role', staffRole);
    add('staff_center_id', staffCenterId);
    add('followup_center_id', followupCenterId);
    add('geo_mode', geoMode);
    add('map_region_id', mapRegionId);
    add('map_center_id', mapCenterId);
    return q;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final center = context.read<CenterProvider>();
    if (!identical(_center, center)) {
      _center?.removeListener(_reload);
      _center = center;
      center.addListener(_reload);
      WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
    }
  }

  @override
  void dispose() {
    _center?.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final center = _center;
    if (center == null || !mounted) return;
    final gen = ++_loadGen;
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final raw = await _service.fetchManagerDashboard(_query(center));
      if (!mounted || gen != _loadGen) return;
      final parsed = ManagerDashboardData.fromJson(raw);
      setState(() {
        _data = parsed;
        // نقش‌محور: نقش روند/پاسخ را با سرور هم‌تراز کن
        if (parsed.isStaffView) {
          if (parsed.caseTrend.role.isNotEmpty) {
            trendRole = parsed.caseTrend.role;
          }
          if (parsed.responseQuality.role.isNotEmpty) {
            responseRole = parsed.responseQuality.role;
          }
        }
        _loading = false;
      });
    } on DashboardApiException catch (e) {
      if (!mounted || gen != _loadGen) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || gen != _loadGen) return;
      setState(() {
        _error = 'بارگذاری داشبورد مدیر ناموفق بود.';
        _loading = false;
      });
    }
  }

  Widget _kpiRow(List<ManagerKpi> items) {
    if (items.isEmpty) return const SizedBox.shrink();
    const icons = [
      Icons.folder_open_rounded,
      Icons.link_rounded,
      Icons.event_available_rounded,
      Icons.favorite_rounded,
    ];
    const tones = [
      KpiTone.blue,
      KpiTone.teal,
      KpiTone.purple,
      KpiTone.orange,
    ];
    final cards = [
      for (var i = 0; i < items.length; i++)
        AdminKpiData(
          label: items[i].label,
          value: _fa(items[i].value),
          icon: icons[i % icons.length],
          tone: tones[i % tones.length],
          note: _kpiNote(items[i].changePercent),
        ),
    ];
    // موبایل: ۲×۲ — کنار هم و زیر هم
    return LayoutBuilder(builder: (context, c) {
      return AdminKpiRow(
        compact: c.maxWidth < 720,
        cards: cards,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _data == null) {
      return const Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_data == null) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error.isEmpty ? 'داده‌ای نیست' : _error,
                  style: _t(15, FontWeight.w600, _C.muted)),
              const SizedBox(height: 12),
              FilledButton(onPressed: _reload, child: const Text('تلاش دوباره')),
            ],
          ),
        ),
      );
    }

    final d = _data!;
    final layout = d.layout;
    final filters = d.filters;
    final staff = d.isStaffView;
    final trendCenters = _centersFor(filters.centers, trendRegionId);
    final showTrendRegion =
        !staff && filters.regionSelectable && filters.regions.isNotEmpty;
    final showTrendCenter =
        filters.centerSelectable && trendCenters.isNotEmpty;
    final showCenter = filters.centerSelectable && filters.centers.isNotEmpty;
    final sections = <Widget>[
      RepaintBoundary(child: _kpiRow(d.kpis)),
      const SizedBox(height: 16),
      RepaintBoundary(
        child: _Row2(
          height: 340,
          aFlex: 7,
          bFlex: 5,
          a: _CaseTrendCard(
            data: d.caseTrend,
            roles: filters.trendRoles,
            role: trendRole,
            onRole: (v) => _setFilter(() => trendRole = v),
            regions: filters.regions,
            regionId: trendRegionId,
            showRegion: showTrendRegion,
            onRegion: (v) => _setFilter(() {
              trendRegionId = v;
              if (v != null &&
                  trendCenterId != null &&
                  !filters.centers.any(
                    (c) => c.id == trendCenterId && c.regionId == v,
                  )) {
                trendCenterId = null;
              }
            }),
            centers: trendCenters,
            centerId: trendCenterId,
            showCenter: showTrendCenter,
            onCenter: (v) => _setFilter(() => trendCenterId = v),
          ),
          b: _IntroStatusCard(
            data: d.introductionStatus,
            genders: filters.introGenders,
            gender: introGender,
            onGender: (v) => _setFilter(() => introGender = v),
          ),
        ),
      ),
      const SizedBox(height: 16),
      RepaintBoundary(
        child: _Row2(
          height: 300,
          aFlex: 5,
          bFlex: 6,
          a: layout.ageReplacesStages
              ? _AgeCard(
                  data: d.ageComposition,
                  metrics: filters.ageMetrics,
                  metric: ageMetric,
                  onMetric: (v) => _setFilter(() => ageMetric = v),
                )
              : _StageBarsCard(
                  data: d.caseStages,
                  centers: filters.centers,
                  centerId: stagesCenterId,
                  showCenter: showCenter,
                  onCenter: (v) => _setFilter(() => stagesCenterId = v),
                ),
          b: _ActionInboxCard(data: d.actionInbox),
        ),
      ),
      if (!staff) ...[
        const SizedBox(height: 28),
        const RepaintBoundary(child: ManagerStoryBar()),
        const SizedBox(height: 16),
        RepaintBoundary(
          child: _Row2(
            height: 520,
            aFlex: 7,
            bFlex: 3,
            a: _MapCard(
              payload: d.map,
              geoMode: geoMode,
              onGeoMode: (mode) => _setFilter(() => geoMode = mode),
              selectedRegionId: mapRegionId ?? -1,
              selectedCenterId: mapCenterId ?? -1,
              onRegion: (id) => _setFilter(() {
                mapRegionId = id;
                mapCenterId = null;
              }),
              onCenter: (id) => _setFilter(() {
                mapCenterId = id;
              }),
              onClear: () => _setFilter(() {
                mapRegionId = null;
                mapCenterId = null;
              }),
            ),
            b: _AgeCard(
              data: d.ageComposition,
              metrics: filters.ageMetrics,
              metric: ageMetric,
              onMetric: (v) => _setFilter(() => ageMetric = v),
            ),
          ),
        ),
        const SizedBox(height: 16),
        RepaintBoundary(
          child: _ScheduleStrip(
            items: d.todaySchedule,
            dateLabel: d.header.todayLabel,
          ),
        ),
      ],
      if (staff) ...[
        const SizedBox(height: 16),
        RepaintBoundary(
          child: _ScheduleStrip(
            items: d.todaySchedule,
            dateLabel: d.header.todayLabel,
          ),
        ),
      ],
      const SizedBox(height: 16),
      if (layout.followupReplacesIncomeExam)
        RepaintBoundary(
          child: _Row2(
            height: 300,
            aFlex: 5,
            bFlex: 4,
            a: _FollowupTable(
              data: d.followupCases,
              centers: filters.centers,
              centerId: followupCenterId,
              showCenter: showCenter,
              onCenter: (v) => _setFilter(() => followupCenterId = v),
            ),
            b: _ResponseGaugeCard(
              data: d.responseQuality,
              roles: filters.responseRoles,
              role: responseRole,
              onRole: (v) => _setFilter(() => responseRole = v),
            ),
          ),
        )
      else ...[
        RepaintBoundary(
          child: _Row3(
            height: 300,
            flex: const [3, 3, 3],
            children: [
              _IncomeCard(data: d.serviceIncome),
              _ExamCard(items: d.examCompletion),
              _ResponseGaugeCard(
                data: d.responseQuality,
                roles: filters.responseRoles,
                role: responseRole,
                onRole: (v) => _setFilter(() => responseRole = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        RepaintBoundary(
          child: _Row2(
            height: 340,
            aFlex: 5,
            bFlex: 6,
            a: _MediatorsTable(
              data: d.mediatorsPerformance,
              roles: filters.staffRoles,
              role: staffRole,
              onRole: (v) => _setFilter(() => staffRole = v),
              centers: filters.centers,
              centerId: staffCenterId,
              showCenter: showCenter,
              onCenter: (v) => _setFilter(() => staffCenterId = v),
            ),
            b: _FollowupTable(
              data: d.followupCases,
              centers: filters.centers,
              centerId: followupCenterId,
              showCenter: showCenter,
              onCenter: (v) => _setFilter(() => followupCenterId = v),
            ),
          ),
        ),
      ],
    ];

    // فاصلهٔ پایین داخل اسکرول (نه کوتاه‌کردن ویوپورت) تا محتوا زیر
    // فوتر curved ادمین نرود و باند خاکستری ساخته نشود.
    final footerPad = hatefAdminFooterScrollPad(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: RefreshIndicator(
          onRefresh: _reload,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  20,
                  8,
                  20,
                  28 + footerPad,
                ),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => sections[index],
                    childCount: sections.length,
                    addAutomaticKeepAlives: false,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// Layout
// ═══════════════════════════════════════════════════════════

class _Card extends StatelessWidget {
  const _Card({
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color = _C.card,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F1B2D).withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: padding,
      child: child,
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle(this.title, {this.trailing, this.size = 15.5});

  final String title;
  final Widget? trailing;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _t(size, FontWeight.w800, _C.ink),
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );
  }
}

/// چیپ فیلتر هدر کارت — روی [AdminDropdown].
class _MgrSelect<T> extends StatelessWidget {
  const _MgrSelect({
    required this.value,
    required this.items,
    required this.onChanged,
    this.width = 124,
  });

  final T? value;
  final List<(T, String)> items;
  final ValueChanged<T?> onChanged;
  final double width;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return AdminDropdown<T>(
      value: value,
      items: items,
      onChanged: onChanged,
      width: width,
    );
  }
}

class _Row2 extends StatelessWidget {
  const _Row2({
    required this.height,
    required this.aFlex,
    required this.bFlex,
    required this.a,
    required this.b,
  });

  final double height;
  final int aFlex;
  final int bFlex;
  final Widget a;
  final Widget b;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth < 960) {
        return Column(
          children: [
            SizedBox(height: height, child: a),
            const SizedBox(height: 14),
            SizedBox(height: height, child: b),
          ],
        );
      }
      // RTL: a سمت راست، b سمت چپ
      return SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: aFlex, child: a),
            const SizedBox(width: 14),
            Expanded(flex: bFlex, child: b),
          ],
        ),
      );
    });
  }
}

class _Row3 extends StatelessWidget {
  const _Row3({
    required this.height,
    required this.flex,
    required this.children,
  });

  final double height;
  final List<int> flex;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth < 1100) {
        return Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              SizedBox(height: height, child: children[i]),
              if (i < children.length - 1) const SizedBox(height: 14),
            ],
          ],
        );
      }
      return SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              Expanded(flex: flex[i], child: children[i]),
              if (i < children.length - 1) const SizedBox(width: 14),
            ],
          ],
        ),
      );
    });
  }
}

// ═══════════════════════════════════════════════════════════
// Intro donut
// ═══════════════════════════════════════════════════════════

class _IntroStatusCard extends StatelessWidget {
  const _IntroStatusCard({
    required this.data,
    required this.genders,
    required this.gender,
    required this.onGender,
  });

  final ManagerIntroStatus data;
  final List<ManagerFilterOption> genders;
  final String gender;
  final ValueChanged<String> onGender;

  static const _colors = [
    Color(0xFF2F80ED),
    Color(0xFF2DD4BF),
    Color(0xFFFDBA74),
  ];

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(
            'وضعیت معرفی‌ها',
            trailing: genders.isEmpty
                ? null
                : _MgrSelect<String>(
                    value: gender,
                    width: 112,
                    items: _choiceItems(genders),
                    onChanged: (v) {
                      if (v != null) onGender(v);
                    },
                  ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          startDegreeOffset: -90,
                          sectionsSpace: 2.5,
                          centerSpaceRadius: 52,
                          sections: [
                            for (var i = 0; i < data.slices.length; i++)
                              PieChartSectionData(
                                value: math.max(
                                    data.slices[i].value.toDouble(), 0.001),
                                color: _colors[i % _colors.length],
                                radius: 26,
                                showTitle: false,
                              ),
                            if (data.slices.isEmpty)
                              PieChartSectionData(
                                value: 1,
                                color: _C.line,
                                radius: 26,
                                showTitle: false,
                              ),
                          ],
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_fa(data.total),
                              style: _t(28, FontWeight.w900, _C.ink)),
                          Text('معرفی',
                              style: _t(12, FontWeight.w600, _C.muted)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 5,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < data.slices.length; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: _colors[i % _colors.length],
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  data.slices[i].label,
                                  style: _t(13, FontWeight.w700, _C.ink),
                                ),
                              ),
                              Text(
                                _fa(data.slices[i].value),
                                style: _t(14, FontWeight.w900, _C.ink),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (data.footnote.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: _C.softTeal,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.link_rounded, size: 16, color: _C.teal),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      data.footnote,
                      style: _t(12.5, FontWeight.w700, const Color(0xFF0F766E)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// Case trend (dark)
// ═══════════════════════════════════════════════════════════

class _CaseTrendCard extends StatelessWidget {
  const _CaseTrendCard({
    required this.data,
    required this.roles,
    required this.role,
    required this.onRole,
    required this.regions,
    required this.regionId,
    required this.showRegion,
    required this.onRegion,
    required this.centers,
    required this.centerId,
    required this.showCenter,
    required this.onCenter,
  });

  final ManagerCaseTrend data;
  final List<ManagerFilterOption> roles;
  final String role;
  final ValueChanged<String> onRole;
  final List<ManagerFilterScope> regions;
  final int? regionId;
  final bool showRegion;
  final ValueChanged<int?> onRegion;
  final List<ManagerFilterScope> centers;
  final int? centerId;
  final bool showCenter;
  final ValueChanged<int?> onCenter;

  @override
  Widget build(BuildContext context) {
    final points = data.points;
    return _Card(
      color: _C.navy,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            data.roleLabel.isEmpty
                ? 'روند ورود و بررسی پرونده‌ها'
                : 'روند ورود و بررسی پرونده‌ها · ${data.roleLabel}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _t(15.5, FontWeight.w800, Colors.white),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (roles.isNotEmpty)
                _MgrSelect<String>(
                  value: role,
                  width: 116,
                  items: _choiceItems(roles),
                  onChanged: (v) {
                    if (v != null && v.isNotEmpty) onRole(v);
                  },
                ),
              if (showRegion && regions.isNotEmpty)
                _MgrSelect<int>(
                  value: regionId ?? 0,
                  width: 128,
                  items: _scopeItems(regions, 'همه مناطق'),
                  onChanged: (v) => onRegion(v == null || v <= 0 ? null : v),
                ),
              if (showCenter && centers.isNotEmpty)
                _MgrSelect<int>(
                  value: centerId ?? 0,
                  width: 128,
                  items: _scopeItems(centers, 'همه مراکز'),
                  onChanged: (v) => onCenter(v == null || v <= 0 ? null : v),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _Legend(color: const Color(0xFF38BDF8), label: data.incomingLabel, dark: true),
              const SizedBox(width: 14),
              _Legend(color: const Color(0xFFFDBA74), label: data.reviewedLabel, dark: true),
              const Spacer(),
              Text(
                'ورودی ${_fa(data.incomingTotal)}  ·  بررسی‌شده ${_fa(data.reviewedTotal)}',
                style: _t(12, FontWeight.w600, Colors.white60),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: points.isEmpty
                ? Center(
                    child: Text('داده‌ای در بازه نیست',
                        style: _t(13, FontWeight.w600, Colors.white54)))
                : LineChart(
                    LineChartData(
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (_) => FlLine(
                          color: Colors.white.withValues(alpha: 0.08),
                          strokeWidth: 1,
                        ),
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 30,
                            getTitlesWidget: (v, _) => Text(
                              _fa(v.toInt()),
                              style: _t(11, FontWeight.w600, Colors.white54),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: math.max(1, (points.length / 6).ceilToDouble()),
                            getTitlesWidget: (v, _) {
                              final i = v.round();
                              if (i < 0 || i >= points.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  points[i].x,
                                  style: _t(10.5, FontWeight.w600, Colors.white54),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      lineBarsData: [
                        LineChartBarData(
                          spots: [
                            for (var i = 0; i < points.length; i++)
                              FlSpot(i.toDouble(), points[i].incoming.toDouble()),
                          ],
                          isCurved: true,
                          color: const Color(0xFF38BDF8),
                          barWidth: 3,
                          dotData: FlDotData(
                            show: true,
                            getDotPainter: (spot, percent, bar, index) =>
                                FlDotCirclePainter(
                              radius: 3.5,
                              color: _C.navy,
                              strokeWidth: 2,
                              strokeColor: const Color(0xFF38BDF8),
                            ),
                          ),
                          belowBarData: BarAreaData(
                            show: true,
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                const Color(0xFF38BDF8).withValues(alpha: 0.28),
                                const Color(0xFF38BDF8).withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                        LineChartBarData(
                          spots: [
                            for (var i = 0; i < points.length; i++)
                              FlSpot(i.toDouble(), points[i].reviewed.toDouble()),
                          ],
                          isCurved: true,
                          color: const Color(0xFFFDBA74),
                          barWidth: 3,
                          dotData: FlDotData(
                            show: true,
                            getDotPainter: (spot, percent, bar, index) =>
                                FlDotCirclePainter(
                              radius: 3.5,
                              color: _C.navy,
                              strokeWidth: 2,
                              strokeColor: const Color(0xFFFDBA74),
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

class _Legend extends StatelessWidget {
  const _Legend({
    required this.color,
    required this.label,
    this.dark = false,
    this.size = 12,
  });

  final Color color;
  final String label;
  final bool dark;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: _t(size, FontWeight.w700, dark ? Colors.white70 : _C.muted),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════
// Action inbox + stages
// ═══════════════════════════════════════════════════════════

class _ActionInboxCard extends StatelessWidget {
  const _ActionInboxCard({required this.data});

  final ManagerActionInbox data;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(
            'کارتابل اقدام‌های امروز',
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _C.softBlue,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${_fa(data.total)} مورد',
                style: _t(12, FontWeight.w800, _C.blue),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(flex: 4, child: Text('اقدام مورد نیاز', style: _t(12, FontWeight.w700, _C.muted))),
                Expanded(flex: 3, child: Text('مسئول پیگیری', style: _t(12, FontWeight.w700, _C.muted))),
                SizedBox(width: 44, child: Text('تعداد', textAlign: TextAlign.center, style: _t(12, FontWeight.w700, _C.muted))),
                SizedBox(width: 64, child: Text('اولویت', textAlign: TextAlign.center, style: _t(12, FontWeight.w700, _C.muted))),
              ],
            ),
          ),
          Expanded(
            child: data.rows.isEmpty
                ? Center(child: Text('اقدام معلقی نیست', style: _t(13, FontWeight.w600, _C.muted)))
                : ListView.separated(
                    itemCount: data.rows.length,
                    separatorBuilder: (_, _) => Divider(height: 1, color: _C.line),
                    itemBuilder: (_, i) {
                      final r = data.rows[i];
                      final high = r.priority == 'بالا';
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 4,
                              child: Text(r.action, style: _t(13.5, FontWeight.w800, _C.ink)),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(r.responsible, style: _t(13, FontWeight.w600, _C.muted)),
                            ),
                            SizedBox(
                              width: 44,
                              child: Text(_fa(r.count),
                                  textAlign: TextAlign.center,
                                  style: _t(15, FontWeight.w900, _C.ink)),
                            ),
                            SizedBox(
                              width: 64,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: high ? _C.softOrange : _C.softBlue,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    r.priority,
                                    style: _t(
                                      11.5,
                                      FontWeight.w800,
                                      high ? _C.orange : _C.blue,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const Icon(Icons.chevron_left_rounded,
                                size: 16, color: _C.muted),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => context.go('/matchmaking/cases'),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 14),
              label: Text(
                data.linkLabel.isEmpty ? 'مشاهده کارتابل مرکز' : data.linkLabel,
                style: _t(13, FontWeight.w800, _C.blue),
              ),
              style: TextButton.styleFrom(foregroundColor: _C.blue),
            ),
          ),
        ],
      ),
    );
  }
}

class _StageBarsCard extends StatelessWidget {
  const _StageBarsCard({
    required this.data,
    required this.centers,
    required this.centerId,
    required this.showCenter,
    required this.onCenter,
  });

  final ManagerCaseStages data;
  final List<ManagerFilterScope> centers;
  final int? centerId;
  final bool showCenter;
  final ValueChanged<int?> onCenter;

  static const _barColors = [
    Color(0xFF93C5FD),
    Color(0xFF38BDF8),
    Color(0xFF3B82F6),
    Color(0xFF1D4ED8),
    Color(0xFF14B8A6),
  ];

  @override
  Widget build(BuildContext context) {
    final maxV = data.bars.fold<int>(1, (m, b) => b.value > m ? b.value : m);
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(
            'توزیع پرونده‌های باز',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showCenter && centers.isNotEmpty) ...[
                  _MgrSelect<int>(
                    value: centerId ?? 0,
                    width: 128,
                    items: _scopeItems(centers, 'همه مراکز'),
                    onChanged: (v) => onCenter(v == null || v <= 0 ? null : v),
                  ),
                  const SizedBox(width: 8),
                ],
                Text(_fa(data.total), style: _t(14, FontWeight.w900, _C.blue)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: data.bars.isEmpty
                ? Center(child: Text('پرونده بازی نیست', style: _t(13, FontWeight.w600, _C.muted)))
                : Column(
                    children: [
                      for (var i = 0; i < data.bars.length; i++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 128,
                                  child: Text(data.bars[i].label,
                                      style: _t(13, FontWeight.w700, _C.ink)),
                                ),
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      value: data.bars[i].value / maxV,
                                      minHeight: 12,
                                      backgroundColor: const Color(0xFFEEF2F7),
                                      color: _barColors[i % _barColors.length],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                SizedBox(
                                  width: 36,
                                  child: Text(
                                    _fa(data.bars[i].value),
                                    textAlign: TextAlign.end,
                                    style: _t(14, FontWeight.w900, _C.ink),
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

// ═══════════════════════════════════════════════════════════
// Schedule strip
// ═══════════════════════════════════════════════════════════

class _ScheduleStrip extends StatelessWidget {
  const _ScheduleStrip({required this.items, required this.dateLabel});

  final List<ManagerScheduleItem> items;
  final String dateLabel;

  static const _dotColors = [
    Color(0xFF2F80ED),
    Color(0xFF14B8A6),
    Color(0xFF8B5CF6),
    Color(0xFFF59E0B),
  ];

  @override
  Widget build(BuildContext context) {
    return _Card(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      child: items.isEmpty
          ? Row(
              children: [
                Text('برنامهٔ امروز', style: _t(15.5, FontWeight.w800, _C.ink)),
                const SizedBox(width: 12),
                Text('جلسه‌ای برای امروز ثبت نشده',
                    style: _t(13.5, FontWeight.w600, _C.muted)),
              ],
            )
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('برنامهٔ امروز',
                            style: _t(15.5, FontWeight.w800, _C.ink)),
                        if (dateLabel.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(dateLabel,
                              style: _t(12, FontWeight.w600, _C.muted)),
                        ],
                      ],
                    ),
                    for (var i = 0; i < items.length; i++) ...[
                      Container(
                        width: 1,
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        color: _C.line,
                      ),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: _dotColors[i % _dotColors.length],
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            items[i].time,
                            style: _t(
                              15,
                              FontWeight.w900,
                              _dotColors[i % _dotColors.length],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(items[i].title,
                              style: _t(13.5, FontWeight.w700, _C.ink)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// Age / Province / Map
// ═══════════════════════════════════════════════════════════

class _AgeCard extends StatelessWidget {
  const _AgeCard({
    required this.data,
    required this.metrics,
    required this.metric,
    required this.onMetric,
  });

  final ManagerAgeComposition data;
  final List<ManagerFilterOption> metrics;
  final String metric;
  final ValueChanged<String> onMetric;

  @override
  Widget build(BuildContext context) {
    final male = data.series.where((s) => s.key == 'male').firstOrNull;
    final female = data.series.where((s) => s.key == 'female').firstOrNull;
    final cats = data.categories;
    final maxV = [
      ...(male?.values ?? const <int>[]),
      ...(female?.values ?? const <int>[]),
    ].fold<int>(1, (m, v) => v > m ? v : m);

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(
            'ترکیب سنی متقاضیان',
            trailing: metrics.isEmpty
                ? null
                : _MgrSelect<String>(
                    value: metric,
                    width: 108,
                    items: _choiceItems(metrics),
                    onChanged: (v) {
                      if (v != null && v.isNotEmpty) onMetric(v);
                    },
                  ),
          ),
          const SizedBox(height: 6),
          const Row(
            children: [
              _Legend(color: Color(0xFF14B8A6), label: 'آقایان'),
              SizedBox(width: 10),
              _Legend(color: Color(0xFF1086C2), label: 'بانوان'),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: cats.isEmpty
                ? Center(child: Text('داده‌ای نیست', style: _t(13, FontWeight.w600, _C.muted)))
                : BarChart(
                    BarChartData(
                      maxY: maxV * 1.25,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (_) => FlLine(
                          color: _C.line,
                          strokeWidth: 1,
                          dashArray: [4, 4],
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            getTitlesWidget: (v, _) => Text(
                              _fa(v.toInt()),
                              style: _t(10.5, FontWeight.w600, _C.muted),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (v, _) {
                              final i = v.toInt();
                              if (i < 0 || i >= cats.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(cats[i],
                                    style: _t(11.5, FontWeight.w700, _C.muted)),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: [
                        for (var i = 0; i < cats.length; i++)
                          BarChartGroupData(
                            x: i,
                            barsSpace: 5,
                            barRods: [
                              BarChartRodData(
                                toY: (male?.values.elementAtOrNull(i) ?? 0)
                                    .toDouble(),
                                color: const Color(0xFF14B8A6),
                                width: 12,
                                borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(5)),
                              ),
                              BarChartRodData(
                                toY: (female?.values.elementAtOrNull(i) ?? 0)
                                    .toDouble(),
                                color: const Color(0xFF1086C2),
                                width: 12,
                                borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(5)),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
          ),
          if (data.insight.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: _C.softTeal,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.groups_outlined, size: 16, color: _C.teal),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      data.insight,
                      style: _t(12.5, FontWeight.w700, const Color(0xFF0F766E)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MapCard extends StatelessWidget {
  const _MapCard({
    required this.payload,
    required this.geoMode,
    required this.onGeoMode,
    required this.selectedRegionId,
    required this.selectedCenterId,
    required this.onRegion,
    required this.onCenter,
    this.onClear,
  });

  final MapPayload payload;
  final String geoMode;
  final ValueChanged<String> onGeoMode;
  final int selectedRegionId;
  final int selectedCenterId;
  final ValueChanged<int?> onRegion;
  final ValueChanged<int> onCenter;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return _Card(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle('تراکم جغرافیایی متقاضیان'),
          const SizedBox(height: 14),
          Expanded(
            child: DashboardRegionMapCard(
              payload: payload,
              onRegion: onRegion,
              onCenter: onCenter,
              onClear: onClear,
              selectedRegionId: selectedRegionId,
              selectedCenterId: selectedCenterId,
              geoMode: geoMode,
              onGeoMode: onGeoMode,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// Response gauge (semi-circle) / Exam / Income
// ═══════════════════════════════════════════════════════════

class _ResponseGaugeCard extends StatelessWidget {
  const _ResponseGaugeCard({
    required this.data,
    required this.roles,
    required this.role,
    required this.onRole,
  });

  final ManagerResponseQuality data;
  final List<ManagerFilterOption> roles;
  final String role;
  final ValueChanged<String> onRole;

  @override
  Widget build(BuildContext context) {
    final p = (data.percent.clamp(0, 100)) / 100.0;
    return _Card(
      color: _C.navy,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  data.title.isEmpty ? 'کیفیت پاسخ‌گویی' : data.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(15.5, FontWeight.w800, Colors.white),
                ),
              ),
              if (roles.isNotEmpty) ...[
                const SizedBox(width: 8),
                _MgrSelect<String>(
                  value: role,
                  width: 112,
                  items: _choiceItems(roles),
                  onChanged: (v) {
                    if (v != null && v.isNotEmpty) onRole(v);
                  },
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'رسیدگی به درخواست‌های متقاضیان',
            style: _t(12, FontWeight.w500, Colors.white60),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: CustomPaint(
                    painter: _SemiGaugePainter(
                      progress: p,
                      color: const Color(0xFF22D3EE),
                    ),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('${_fa(data.percent)}٪',
                                style: _t(30, FontWeight.w900, Colors.white)),
                            Text(
                              data.gaugeLabel.isEmpty
                                  ? 'پاسخ به‌موقع'
                                  : data.gaugeLabel,
                              style: _t(12, FontWeight.w600, Colors.white70),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 1,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  color: Colors.white24,
                ),
                Expanded(
                  flex: 4,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(data.medianLabel,
                          style: _t(20, FontWeight.w900, Colors.white)),
                      const SizedBox(height: 2),
                      Text(
                        data.medianCaption.isEmpty
                            ? 'میانهٔ زمان پاسخ'
                            : data.medianCaption,
                        style: _t(11.5, FontWeight.w600, Colors.white60),
                      ),
                      const SizedBox(height: 14),
                      Text(data.detail,
                          style: _t(14, FontWeight.w800, const Color(0xFF67E8F9))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'هدف پاسخ‌گویی: کمتر از ۲۴ ساعت',
            style: _t(11.5, FontWeight.w600, Colors.white54),
          ),
        ],
      ),
    );
  }
}

class _SemiGaugePainter extends CustomPainter {
  _SemiGaugePainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = 14.0;
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.72),
      width: size.width * 0.78,
      height: size.width * 0.78,
    );
    final bg = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final fg = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    const start = math.pi;
    const sweep = math.pi;
    canvas.drawArc(rect, start, sweep, false, bg);
    canvas.drawArc(rect, start, sweep * progress.clamp(0.0, 1.0), false, fg);
  }

  @override
  bool shouldRepaint(covariant _SemiGaugePainter old) =>
      old.progress != progress || old.color != color;
}

class _ExamCard extends StatelessWidget {
  const _ExamCard({required this.items});

  final List<ManagerExamItem> items;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle('وضعیت تکمیل آزمون‌ها'),
          const SizedBox(height: 12),
          Expanded(
            child: items.isEmpty
                ? Center(child: Text('آزمونی در دامنه نیست', style: _t(13, FontWeight.w600, _C.muted)))
                : Column(
                    children: [
                      for (var i = 0; i < items.length; i++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Builder(builder: (_) {
                              final e = items[i];
                              const tones = [
                                Color(0xFF2F80ED),
                                Color(0xFF14B8A6),
                                Color(0xFF8B5CF6),
                                Color(0xFF38BDF8),
                              ];
                              final tone = tones[i % tones.length];
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(e.label,
                                            style: _t(13.5, FontWeight.w800, _C.ink)),
                                      ),
                                      Text('${_fa(e.percent)}٪',
                                          style: _t(13.5, FontWeight.w900, tone)),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      value: (e.percent / 100).clamp(0, 1),
                                      minHeight: 9,
                                      backgroundColor: const Color(0xFFEEF2F7),
                                      color: tone,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${_fa(e.done)} از ${_fa(e.total)}',
                                    style: _t(11.5, FontWeight.w600, _C.muted),
                                  ),
                                ],
                              );
                            }),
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

class _IncomeCard extends StatefulWidget {
  const _IncomeCard({required this.data});

  final ManagerServiceIncome data;

  static const _palette = [_C.blue, _C.teal, Color(0xFF8B5CF6), _C.orange];

  @override
  State<_IncomeCard> createState() => _IncomeCardState();
}

class _IncomeCardState extends State<_IncomeCard> {
  /// اندیس میلهٔ انتخاب‌شده — tooltip تا لمس بعدی می‌ماند.
  int? _selectedGroup;

  String _fmtToman(int v) {
    if (v >= 1000000) {
      final m = v / 1e6;
      final text = m == m.roundToDouble()
          ? m.toInt().toString()
          : m.toStringAsFixed(1);
      return '${_fa(text)} میلیون';
    }
    if (v >= 1000) {
      return '${_fa((v / 1000).round())} هزار';
    }
    return '${_fa(v)} تومان';
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    if (data.locked) {
      return _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardTitle('درآمد خدمات', size: 17),
            const Spacer(),
            Center(child: Text('دسترسی مالی فعال نیست', style: _t(15, FontWeight.w700, _C.muted))),
            const Spacer(),
          ],
        ),
      );
    }
    final points = data.points;
    final series = data.series;
    final selected = _selectedGroup;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(
            'درآمد خدمات',
            size: 17,
            trailing: Text(data.totalLabel, style: _t(16.5, FontWeight.w900, _C.green)),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: points.isEmpty || series.isEmpty
                ? Center(child: Text('درآمدی در بازه نیست', style: _t(13, FontWeight.w600, _C.muted)))
                : BarChart(
                    BarChartData(
                      gridData: const FlGridData(show: false),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (v, _) {
                              final i = v.toInt();
                              if (i < 0 || i >= points.length) {
                                return const SizedBox.shrink();
                              }
                              if (points.length > 6 && i % 2 != 0) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(points[i].x,
                                    style: _t(12.5, FontWeight.w700, _C.muted)),
                              );
                            },
                          ),
                        ),
                      ),
                      barTouchData: BarTouchData(
                        enabled: true,
                        // لمس داخلی fl_chart tooltip را لحظه‌ای نشان می‌دهد و
                        // رها می‌کند؛ خودمان sticky نگه می‌داریم.
                        handleBuiltInTouches: false,
                        touchCallback: (event, response) {
                          if (!event.isInterestedForInteractions) return;
                          final spot = response?.spot;
                          if (spot == null) return;
                          final idx = spot.touchedBarGroupIndex;
                          setState(() {
                            _selectedGroup =
                                _selectedGroup == idx ? null : idx;
                          });
                        },
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipColor: (_) => const Color(0xFF0F1B2D),
                          tooltipPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            if (groupIndex < 0 || groupIndex >= points.length) {
                              return null;
                            }
                            final point = points[groupIndex];
                            final lines = <String>[point.x];
                            var dayTotal = 0;
                            for (final key in series) {
                              final v = point.values[key] ?? 0;
                              if (v <= 0) continue;
                              dayTotal += v;
                              lines.add('$key: ${_fmtToman(v)}');
                            }
                            lines.add('جمع: ${_fmtToman(dayTotal)}');
                            return BarTooltipItem(
                              lines.join('\n'),
                              _t(11.5, FontWeight.w700, Colors.white),
                            );
                          },
                        ),
                      ),
                      barGroups: [
                        for (var i = 0; i < points.length; i++)
                          BarChartGroupData(
                            x: i,
                            showingTooltipIndicators:
                                selected == i ? const [0] : const [],
                            barRods: [
                              () {
                                final vals = [
                                  for (final key in series)
                                    (points[i].values[key] ?? 0).toDouble(),
                                ];
                                final scaled = [
                                  for (final v in vals) v / 1e6,
                                ];
                                final total =
                                    scaled.fold<double>(0, (a, b) => a + b);
                                final stacks = <BarChartRodStackItem>[];
                                var acc = 0.0;
                                for (var s = 0; s < scaled.length; s++) {
                                  final next = acc + scaled[s];
                                  stacks.add(BarChartRodStackItem(
                                    acc,
                                    next,
                                    _IncomeCard._palette[
                                        s % _IncomeCard._palette.length],
                                  ));
                                  acc = next;
                                }
                                return BarChartRodData(
                                  toY: total,
                                  width: 14,
                                  borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(5)),
                                  rodStackItems: stacks,
                                  color: _IncomeCard._palette.first,
                                );
                              }(),
                            ],
                          ),
                      ],
                    ),
                  ),
          ),
          if (selected != null &&
              selected >= 0 &&
              selected < points.length) ...[
            const SizedBox(height: 4),
            _IncomeDetailStrip(
              point: points[selected],
              series: series,
              palette: _IncomeCard._palette,
              format: _fmtToman,
            ),
          ],
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            children: [
              for (var s = 0; s < series.length; s++)
                _Legend(
                  color: _IncomeCard._palette[s % _IncomeCard._palette.length],
                  label: series[s],
                  size: 14,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _IncomeDetailStrip extends StatelessWidget {
  const _IncomeDetailStrip({
    required this.point,
    required this.series,
    required this.palette,
    required this.format,
  });

  final ManagerIncomePoint point;
  final List<String> series;
  final List<Color> palette;
  final String Function(int) format;

  @override
  Widget build(BuildContext context) {
    final parts = <Widget>[
      Text(point.x, style: _t(12.5, FontWeight.w800, _C.ink)),
    ];
    var total = 0;
    for (var s = 0; s < series.length; s++) {
      final v = point.values[series[s]] ?? 0;
      if (v <= 0) continue;
      total += v;
      parts.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: palette[s % palette.length],
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '${series[s]} ${format(v)}',
              style: _t(11.5, FontWeight.w700, _C.muted),
            ),
          ],
        ),
      );
    }
    parts.add(
      Text('جمع ${format(total)}', style: _t(12, FontWeight.w900, _C.green)),
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: _C.softBlue,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: parts,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// Tables
// ═══════════════════════════════════════════════════════════

class _FollowupTable extends StatelessWidget {
  const _FollowupTable({
    required this.data,
    required this.centers,
    required this.centerId,
    required this.showCenter,
    required this.onCenter,
  });

  final ManagerFollowups data;
  final List<ManagerFilterScope> centers;
  final int? centerId;
  final bool showCenter;
  final ValueChanged<int?> onCenter;

  Color _toneOf(String tone) {
    if (tone == 'danger') return _C.orange;
    if (tone == 'warning') return _C.muted;
    return _C.green;
  }

  (Color, Color) _phaseColors(int i) {
    const pairs = [
      (Color(0xFFEEF5FF), Color(0xFF2F80ED)),
      (Color(0xFFF3E8FF), Color(0xFF7C3AED)),
      (Color(0xFFE8F8F0), Color(0xFF12A66A)),
      (Color(0xFFFFF4E5), Color(0xFFF59E0B)),
    ];
    return pairs[i % pairs.length];
  }

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(
            'پرونده‌های نیازمند پیگیری',
            trailing: showCenter && centers.isNotEmpty
                ? _MgrSelect<int>(
                    value: centerId ?? 0,
                    width: 132,
                    items: _scopeItems(centers, 'همه مراکز'),
                    onChanged: (v) => onCenter(v == null || v <= 0 ? null : v),
                  )
                : null,
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(flex: 2, child: Text('متقاضی', style: _t(12, FontWeight.w700, _C.muted))),
                Expanded(flex: 3, child: Text('مرحله', style: _t(12, FontWeight.w700, _C.muted))),
                Expanded(flex: 3, child: Text('مسئول', style: _t(12, FontWeight.w700, _C.muted))),
                Expanded(flex: 2, child: Text('مهلت اقدام', style: _t(12, FontWeight.w700, _C.muted))),
                SizedBox(width: 28, child: Text('اقدام', textAlign: TextAlign.center, style: _t(12, FontWeight.w700, _C.muted))),
              ],
            ),
          ),
          Expanded(
            child: data.rows.isEmpty
                ? Center(child: Text('موردی نیست', style: _t(13, FontWeight.w600, _C.muted)))
                : ListView.separated(
                    itemCount: data.rows.length,
                    separatorBuilder: (_, _) => Divider(height: 1, color: _C.line),
                    itemBuilder: (_, i) {
                      final r = data.rows[i];
                      final colors = _phaseColors(i);
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Text(
                                r.customerName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _t(13, FontWeight.w900, _C.ink),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: colors.$1,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(r.phase,
                                      style: _t(11.5, FontWeight.w800, colors.$2)),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(r.responsible,
                                  style: _t(13, FontWeight.w600, _C.muted)),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                r.deadline,
                                style: _t(12.5, FontWeight.w800, _toneOf(r.tone)),
                              ),
                            ),
                            const SizedBox(
                              width: 28,
                              child: Icon(Icons.chevron_left_rounded,
                                  size: 18, color: _C.muted),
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

class _MediatorsTable extends StatelessWidget {
  const _MediatorsTable({
    required this.data,
    required this.roles,
    required this.role,
    required this.onRole,
    required this.centers,
    required this.centerId,
    required this.showCenter,
    required this.onCenter,
  });

  final ManagerMediators data;
  final List<ManagerFilterOption> roles;
  final String role;
  final ValueChanged<String> onRole;
  final List<ManagerFilterScope> centers;
  final int? centerId;
  final bool showCenter;
  final ValueChanged<int?> onCenter;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(
            data.title.trim().isEmpty ? 'عملکرد کارکنان' : data.title,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (roles.isNotEmpty)
                  _MgrSelect<String>(
                    value: role,
                    width: 108,
                    items: _choiceItems(roles),
                    onChanged: (v) {
                      if (v != null && v.isNotEmpty) onRole(v);
                    },
                  ),
                if (showCenter && centers.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  _MgrSelect<int>(
                    value: centerId ?? 0,
                    width: 128,
                    items: _scopeItems(centers, 'همه مراکز'),
                    onChanged: (v) =>
                        onCenter(v == null || v <= 0 ? null : v),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(flex: 3, child: Text('نام', style: _t(12, FontWeight.w700, _C.muted))),
                Expanded(child: Text('پرونده باز', textAlign: TextAlign.center, style: _t(11.5, FontWeight.w700, _C.muted))),
                Expanded(child: Text('معرفی', textAlign: TextAlign.center, style: _t(12, FontWeight.w700, _C.muted))),
                Expanded(child: Text('دیدار', textAlign: TextAlign.center, style: _t(12, FontWeight.w700, _C.muted))),
                Expanded(flex: 2, child: Text('پاسخ به‌موقع', textAlign: TextAlign.center, style: _t(11.5, FontWeight.w700, _C.muted))),
              ],
            ),
          ),
          Expanded(
            child: data.rows.isEmpty
                ? Center(child: Text('واسطی نیست', style: _t(13, FontWeight.w600, _C.muted)))
                : ListView.separated(
                    itemCount: data.rows.length,
                    separatorBuilder: (_, _) => Divider(height: 1, color: _C.line),
                    itemBuilder: (_, i) {
                      final r = data.rows[i];
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(r.name, style: _t(13.5, FontWeight.w800, _C.ink)),
                            ),
                            Expanded(
                              child: Text(_fa(r.openCases),
                                  textAlign: TextAlign.center,
                                  style: _t(13.5, FontWeight.w800, _C.ink)),
                            ),
                            Expanded(
                              child: Text(_fa(r.introductions),
                                  textAlign: TextAlign.center,
                                  style: _t(13.5, FontWeight.w800, _C.ink)),
                            ),
                            Expanded(
                              child: Text(_fa(r.visits),
                                  textAlign: TextAlign.center,
                                  style: _t(13.5, FontWeight.w800, _C.ink)),
                            ),
                            Expanded(
                              flex: 2,
                              child: Column(
                                children: [
                                  Text('${_fa(r.onTimeRate)}٪',
                                      style: _t(12.5, FontWeight.w900, _C.teal)),
                                  const SizedBox(height: 4),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      value: (r.onTimeRate / 100).clamp(0, 1),
                                      minHeight: 6,
                                      backgroundColor: const Color(0xFFEEF2F7),
                                      color: _C.teal,
                                    ),
                                  ),
                                ],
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
