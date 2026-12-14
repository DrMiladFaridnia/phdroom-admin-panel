// مدل پاسخ /api/v1/dashboard/manager/

import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';

class ManagerDashboardData {
  const ManagerDashboardData({
    required this.header,
    this.layout = ManagerLayout.management,
    this.filters = ManagerFilters.empty,
    required this.kpis,
    required this.introductionStatus,
    required this.caseTrend,
    required this.caseStages,
    required this.actionInbox,
    required this.todaySchedule,
    required this.ageComposition,
    required this.provinceDistribution,
    required this.map,
    required this.responseQuality,
    required this.examCompletion,
    required this.serviceIncome,
    required this.followupCases,
    required this.mediatorsPerformance,
  });

  final ManagerHeader header;
  final ManagerLayout layout;
  final ManagerFilters filters;
  final List<ManagerKpi> kpis;
  final ManagerIntroStatus introductionStatus;
  final ManagerCaseTrend caseTrend;
  final ManagerCaseStages caseStages;
  final ManagerActionInbox actionInbox;
  final List<ManagerScheduleItem> todaySchedule;
  final ManagerAgeComposition ageComposition;
  final ManagerProvinceDist provinceDistribution;
  final MapPayload map;
  final ManagerResponseQuality responseQuality;
  final List<ManagerExamItem> examCompletion;
  final ManagerServiceIncome serviceIncome;
  final ManagerFollowups followupCases;
  final ManagerMediators mediatorsPerformance;

  bool get isStaffView => layout.isStaff;

  factory ManagerDashboardData.fromJson(Map<String, dynamic> json) =>
      ManagerDashboardData(
        header: ManagerHeader.fromJson(
          (json['header'] as Map?)?.cast<String, dynamic>() ?? const {},
        ),
        layout: ManagerLayout.fromJson(
          (json['layout'] as Map?)?.cast<String, dynamic>(),
        ),
        filters: ManagerFilters.fromJson(
          (json['filters'] as Map?)?.cast<String, dynamic>(),
        ),
        kpis: _mapList(json['kpis'], ManagerKpi.fromJson),
        introductionStatus: ManagerIntroStatus.fromJson(
          (json['introduction_status'] as Map?)?.cast<String, dynamic>() ??
              const {},
        ),
        caseTrend: ManagerCaseTrend.fromJson(
          (json['case_trend'] as Map?)?.cast<String, dynamic>() ?? const {},
        ),
        caseStages: ManagerCaseStages.fromJson(
          (json['case_stages'] as Map?)?.cast<String, dynamic>() ?? const {},
        ),
        actionInbox: ManagerActionInbox.fromJson(
          (json['action_inbox'] as Map?)?.cast<String, dynamic>() ?? const {},
        ),
        todaySchedule: _mapList(json['today_schedule'], ManagerScheduleItem.fromJson),
        ageComposition: ManagerAgeComposition.fromJson(
          (json['age_composition'] as Map?)?.cast<String, dynamic>() ?? const {},
        ),
        provinceDistribution: ManagerProvinceDist.fromJson(
          (json['province_distribution'] as Map?)?.cast<String, dynamic>() ??
              const {},
        ),
        map: MapPayload.fromJson(
          (json['map'] as Map?)?.cast<String, dynamic>() ?? const {},
        ),
        responseQuality: ManagerResponseQuality.fromJson(
          (json['response_quality'] as Map?)?.cast<String, dynamic>() ?? const {},
        ),
        examCompletion: _mapList(json['exam_completion'], ManagerExamItem.fromJson),
        serviceIncome: ManagerServiceIncome.fromJson(
          (json['service_income'] as Map?)?.cast<String, dynamic>() ?? const {},
        ),
        followupCases: ManagerFollowups.fromJson(
          (json['followup_cases'] as Map?)?.cast<String, dynamic>() ?? const {},
        ),
        mediatorsPerformance: ManagerMediators.fromJson(
          (json['mediators_performance'] as Map?)?.cast<String, dynamic>() ??
              const {},
        ),
      );
}

/// چیدمان نقش‌محور داشبورد — مدیریت در برابر واسط/مشاور/پذیرش.
class ManagerLayout {
  const ManagerLayout({
    this.mode = 'management',
    this.persona = '',
    this.showMap = true,
    this.showCaseStages = true,
    this.showIncome = true,
    this.showExam = true,
    this.showStaffTable = true,
    this.showFollowup = true,
    this.ageReplacesStages = false,
    this.followupReplacesIncomeExam = false,
  });

  final String mode;
  final String persona;
  final bool showMap;
  final bool showCaseStages;
  final bool showIncome;
  final bool showExam;
  final bool showStaffTable;
  final bool showFollowup;
  final bool ageReplacesStages;
  final bool followupReplacesIncomeExam;

  bool get isStaff => mode == 'staff';

  static const management = ManagerLayout();

  factory ManagerLayout.fromJson(Map<String, dynamic>? json) {
    if (json == null) return management;
    return ManagerLayout(
      mode: json['mode']?.toString() ?? 'management',
      persona: json['persona']?.toString() ?? '',
      showMap: json['show_map'] != false,
      showCaseStages: json['show_case_stages'] != false,
      showIncome: json['show_income'] != false,
      showExam: json['show_exam'] != false,
      showStaffTable: json['show_staff_table'] != false,
      showFollowup: json['show_followup'] != false,
      ageReplacesStages: json['age_replaces_stages'] == true,
      followupReplacesIncomeExam: json['followup_replaces_income_exam'] == true,
    );
  }
}

/// گزینهٔ `{value, label}` در کاتالوگ فیلتر.
class ManagerFilterOption {
  const ManagerFilterOption({required this.value, required this.label});

  final String value;
  final String label;

  factory ManagerFilterOption.fromJson(Map<String, dynamic> json) =>
      ManagerFilterOption(
        value: json['value']?.toString() ?? '',
        label: json['label']?.toString() ?? '',
      );
}

/// منطقه یا مرکز `{id, name}`؛ مرکز `regionId` هم دارد.
class ManagerFilterScope {
  const ManagerFilterScope({
    required this.id,
    required this.name,
    this.regionId,
  });

  final int id;
  final String name;
  final int? regionId;

  factory ManagerFilterScope.fromJson(Map<String, dynamic> json) =>
      ManagerFilterScope(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name']?.toString() ?? '',
        regionId: (json['region_id'] as num?)?.toInt(),
      );
}

/// کاتالوگ `filters` — گزینه‌های سلکت هر کارت.
class ManagerFilters {
  const ManagerFilters({
    this.regionSelectable = false,
    this.centerSelectable = false,
    this.regions = const [],
    this.centers = const [],
    this.trendRoles = const [],
    this.introGenders = const [],
    this.ageMetrics = const [],
    this.responseRoles = const [],
    this.staffRoles = const [],
    this.geoModes = const [],
  });

  final bool regionSelectable;
  final bool centerSelectable;
  final List<ManagerFilterScope> regions;
  final List<ManagerFilterScope> centers;
  final List<ManagerFilterOption> trendRoles;
  final List<ManagerFilterOption> introGenders;
  final List<ManagerFilterOption> ageMetrics;
  final List<ManagerFilterOption> responseRoles;
  final List<ManagerFilterOption> staffRoles;
  final List<ManagerFilterOption> geoModes;

  static const empty = ManagerFilters();

  factory ManagerFilters.fromJson(Map<String, dynamic>? json) {
    if (json == null) return empty;
    return ManagerFilters(
      regionSelectable: json['region_selectable'] == true,
      centerSelectable: json['center_selectable'] == true,
      regions: _mapList(json['regions'], ManagerFilterScope.fromJson),
      centers: _mapList(json['centers'], ManagerFilterScope.fromJson),
      trendRoles: _mapList(json['trend_roles'], ManagerFilterOption.fromJson),
      introGenders:
          _mapList(json['intro_genders'], ManagerFilterOption.fromJson),
      ageMetrics: _mapList(json['age_metrics'], ManagerFilterOption.fromJson),
      responseRoles:
          _mapList(json['response_roles'], ManagerFilterOption.fromJson),
      staffRoles: _mapList(json['staff_roles'], ManagerFilterOption.fromJson),
      geoModes: _mapList(json['geo_modes'], ManagerFilterOption.fromJson),
    );
  }
}

class ManagerHeader {
  const ManagerHeader({
    required this.title,
    required this.subtitle,
    required this.scopeLabel,
    required this.todayLabel,
    required this.periodLabel,
  });

  final String title;
  final String subtitle;
  final String scopeLabel;
  final String todayLabel;
  final String periodLabel;

  factory ManagerHeader.fromJson(Map<String, dynamic> json) => ManagerHeader(
        title: json['title']?.toString() ?? 'داشبورد مدیریت',
        subtitle: json['subtitle']?.toString() ?? '',
        scopeLabel: json['scope_label']?.toString() ?? '',
        todayLabel: json['today_label']?.toString() ?? '',
        periodLabel: json['period_label']?.toString() ?? '',
      );
}

class ManagerKpi {
  const ManagerKpi({
    required this.key,
    required this.label,
    required this.value,
    this.changePercent,
    this.periodLabel,
    this.sparkline = const [],
  });

  final String key;
  final String label;
  final int value;
  final num? changePercent;
  final String? periodLabel;
  final List<double> sparkline;

  factory ManagerKpi.fromJson(Map<String, dynamic> json) => ManagerKpi(
        key: json['key']?.toString() ?? '',
        label: json['label']?.toString() ?? '',
        value: (json['value'] as num?)?.toInt() ?? 0,
        changePercent: json['change_percent'] as num?,
        periodLabel: json['period_label']?.toString(),
        sparkline: (json['sparkline'] as List? ?? const [])
            .map((e) => (e as num?)?.toDouble() ?? 0)
            .toList(growable: false),
      );
}

class ManagerIntroStatus {
  const ManagerIntroStatus({
    required this.total,
    required this.slices,
    required this.footnote,
  });

  final int total;
  final List<ManagerSlice> slices;
  final String footnote;

  factory ManagerIntroStatus.fromJson(Map<String, dynamic> json) =>
      ManagerIntroStatus(
        total: (json['total'] as num?)?.toInt() ?? 0,
        slices: _mapList(json['slices'], ManagerSlice.fromJson),
        footnote: json['footnote']?.toString() ?? '',
      );
}

class ManagerSlice {
  const ManagerSlice({
    required this.key,
    required this.label,
    required this.value,
    required this.percent,
  });

  final String key;
  final String label;
  final int value;
  final double percent;

  factory ManagerSlice.fromJson(Map<String, dynamic> json) => ManagerSlice(
        key: json['key']?.toString() ?? '',
        label: json['label']?.toString() ?? '',
        value: (json['value'] as num?)?.toInt() ?? 0,
        percent: (json['percent'] as num?)?.toDouble() ?? 0,
      );
}

class ManagerCaseTrend {
  const ManagerCaseTrend({
    required this.points,
    required this.incomingTotal,
    required this.reviewedTotal,
    required this.incomingLabel,
    required this.reviewedLabel,
    this.role = '',
    this.roleLabel = '',
  });

  final List<ManagerTrendPoint> points;
  final int incomingTotal;
  final int reviewedTotal;
  final String incomingLabel;
  final String reviewedLabel;
  final String role;
  final String roleLabel;

  factory ManagerCaseTrend.fromJson(Map<String, dynamic> json) =>
      ManagerCaseTrend(
        points: _mapList(json['points'], ManagerTrendPoint.fromJson),
        incomingTotal: (json['incoming_total'] as num?)?.toInt() ?? 0,
        reviewedTotal: (json['reviewed_total'] as num?)?.toInt() ?? 0,
        incomingLabel: json['incoming_label']?.toString() ?? 'ورودی',
        reviewedLabel: json['reviewed_label']?.toString() ?? 'بررسی‌شده',
        role: json['role']?.toString() ?? '',
        roleLabel: json['role_label']?.toString() ?? '',
      );
}

class ManagerTrendPoint {
  const ManagerTrendPoint({
    required this.x,
    required this.incoming,
    required this.reviewed,
  });

  final String x;
  final int incoming;
  final int reviewed;

  factory ManagerTrendPoint.fromJson(Map<String, dynamic> json) =>
      ManagerTrendPoint(
        x: json['x']?.toString() ?? '',
        incoming: (json['incoming'] as num?)?.toInt() ?? 0,
        reviewed: (json['reviewed'] as num?)?.toInt() ?? 0,
      );
}

class ManagerCaseStages {
  const ManagerCaseStages({required this.total, required this.bars});

  final int total;
  final List<ManagerBar> bars;

  factory ManagerCaseStages.fromJson(Map<String, dynamic> json) =>
      ManagerCaseStages(
        total: (json['total'] as num?)?.toInt() ?? 0,
        bars: _mapList(json['bars'], ManagerBar.fromJson),
      );
}

class ManagerBar {
  const ManagerBar({required this.label, required this.value});

  final String label;
  final int value;

  factory ManagerBar.fromJson(Map<String, dynamic> json) => ManagerBar(
        label: json['label']?.toString() ?? '',
        value: (json['value'] as num?)?.toInt() ?? 0,
      );
}

class ManagerActionInbox {
  const ManagerActionInbox({
    required this.total,
    required this.rows,
    required this.linkLabel,
  });

  final int total;
  final List<ManagerActionRow> rows;
  final String linkLabel;

  factory ManagerActionInbox.fromJson(Map<String, dynamic> json) =>
      ManagerActionInbox(
        total: (json['total'] as num?)?.toInt() ?? 0,
        rows: _mapList(json['rows'], ManagerActionRow.fromJson),
        linkLabel: json['link_label']?.toString() ?? '',
      );
}

class ManagerActionRow {
  const ManagerActionRow({
    required this.action,
    required this.responsible,
    required this.count,
    required this.priority,
  });

  final String action;
  final String responsible;
  final int count;
  final String priority;

  factory ManagerActionRow.fromJson(Map<String, dynamic> json) =>
      ManagerActionRow(
        action: json['action']?.toString() ?? '',
        responsible: json['responsible']?.toString() ?? '',
        count: (json['count'] as num?)?.toInt() ?? 0,
        priority: json['priority']?.toString() ?? '',
      );
}

class ManagerScheduleItem {
  const ManagerScheduleItem({
    required this.time,
    required this.title,
    required this.status,
  });

  final String time;
  final String title;
  final String status;

  factory ManagerScheduleItem.fromJson(Map<String, dynamic> json) =>
      ManagerScheduleItem(
        time: json['time']?.toString() ?? '',
        title: json['title']?.toString() ?? '',
        status: json['status']?.toString() ?? '',
      );
}

class ManagerAgeComposition {
  const ManagerAgeComposition({
    required this.categories,
    required this.series,
    this.insight = '',
    this.metric = '',
  });

  final List<String> categories;
  final List<ManagerAgeSeries> series;
  final String insight;
  final String metric;

  factory ManagerAgeComposition.fromJson(Map<String, dynamic> json) =>
      ManagerAgeComposition(
        categories: (json['categories'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(growable: false),
        series: _mapList(json['series'], ManagerAgeSeries.fromJson),
        insight: json['insight']?.toString() ?? '',
        metric: json['metric']?.toString() ?? '',
      );
}

class ManagerAgeSeries {
  const ManagerAgeSeries({
    required this.key,
    required this.label,
    required this.values,
  });

  final String key;
  final String label;
  final List<int> values;

  factory ManagerAgeSeries.fromJson(Map<String, dynamic> json) =>
      ManagerAgeSeries(
        key: json['key']?.toString() ?? '',
        label: json['label']?.toString() ?? '',
        values: (json['values'] as List? ?? const [])
            .map((e) => (e as num?)?.toInt() ?? 0)
            .toList(growable: false),
      );
}

class ManagerProvinceDist {
  const ManagerProvinceDist({
    required this.totalOpen,
    required this.bars,
  });

  final int totalOpen;
  final List<ManagerBar> bars;

  factory ManagerProvinceDist.fromJson(Map<String, dynamic> json) =>
      ManagerProvinceDist(
        totalOpen: (json['total_open'] as num?)?.toInt() ?? 0,
        bars: _mapList(json['bars'], ManagerBar.fromJson),
      );
}

class ManagerResponseQuality {
  const ManagerResponseQuality({
    required this.percent,
    required this.medianHours,
    required this.decided,
    required this.total,
    required this.detail,
    required this.medianLabel,
    this.title = 'کیفیت پاسخگویی',
    this.gaugeLabel = 'پاسخ به‌موقع',
    this.medianCaption = 'میانهٔ زمان پاسخ',
    this.role = '',
  });

  final int percent;
  final int medianHours;
  final int decided;
  final int total;
  final String detail;
  final String medianLabel;
  final String title;
  final String gaugeLabel;
  final String medianCaption;
  final String role;

  factory ManagerResponseQuality.fromJson(Map<String, dynamic> json) =>
      ManagerResponseQuality(
        percent: (json['percent'] as num?)?.toInt() ?? 0,
        medianHours: (json['median_hours'] as num?)?.toInt() ?? 0,
        decided: (json['decided'] as num?)?.toInt() ?? 0,
        total: (json['total'] as num?)?.toInt() ?? 0,
        detail: json['detail']?.toString() ?? '',
        medianLabel: json['median_label']?.toString() ?? '',
        title: json['title']?.toString() ?? 'کیفیت پاسخگویی',
        gaugeLabel: json['gauge_label']?.toString() ?? 'پاسخ به‌موقع',
        medianCaption:
            json['median_caption']?.toString() ?? 'میانهٔ زمان پاسخ',
        role: json['role']?.toString() ?? '',
      );
}

class ManagerExamItem {
  const ManagerExamItem({
    required this.key,
    required this.label,
    required this.done,
    required this.total,
    required this.percent,
  });

  final String key;
  final String label;
  final int done;
  final int total;
  final double percent;

  factory ManagerExamItem.fromJson(Map<String, dynamic> json) =>
      ManagerExamItem(
        key: json['key']?.toString() ?? '',
        label: json['label']?.toString() ?? '',
        done: (json['done'] as num?)?.toInt() ?? 0,
        total: (json['total'] as num?)?.toInt() ?? 0,
        percent: (json['percent'] as num?)?.toDouble() ?? 0,
      );
}

class ManagerServiceIncome {
  const ManagerServiceIncome({
    required this.total,
    required this.totalLabel,
    required this.series,
    required this.points,
    required this.locked,
  });

  final int total;
  final String totalLabel;
  final List<String> series;
  final List<ManagerIncomePoint> points;
  final bool locked;

  factory ManagerServiceIncome.fromJson(Map<String, dynamic> json) =>
      ManagerServiceIncome(
        total: (json['total'] as num?)?.toInt() ?? 0,
        totalLabel: json['total_label']?.toString() ?? '',
        series: (json['series'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(growable: false),
        points: _mapList(json['points'], ManagerIncomePoint.fromJson),
        locked: json['locked'] == true,
      );
}

class ManagerIncomePoint {
  const ManagerIncomePoint({required this.x, required this.values});

  final String x;
  final Map<String, int> values;

  factory ManagerIncomePoint.fromJson(Map<String, dynamic> json) {
    final raw = (json['values'] as Map?)?.cast<String, dynamic>() ?? const {};
    return ManagerIncomePoint(
      x: json['x']?.toString() ?? '',
      values: {
        for (final e in raw.entries) e.key: (e.value as num?)?.toInt() ?? 0,
      },
    );
  }
}

class ManagerFollowups {
  const ManagerFollowups({required this.rows});

  final List<ManagerFollowupRow> rows;

  factory ManagerFollowups.fromJson(Map<String, dynamic> json) =>
      ManagerFollowups(
        rows: _mapList(json['rows'], ManagerFollowupRow.fromJson),
      );
}

class ManagerFollowupRow {
  const ManagerFollowupRow({
    required this.caseNumber,
    required this.customerName,
    required this.phase,
    required this.responsible,
    required this.deadline,
    required this.tone,
  });

  final String caseNumber;
  final String customerName;
  final String phase;
  final String responsible;
  final String deadline;
  final String tone;

  factory ManagerFollowupRow.fromJson(Map<String, dynamic> json) =>
      ManagerFollowupRow(
        caseNumber: json['case_number']?.toString() ?? '',
        customerName: json['customer_name']?.toString() ?? '',
        phase: json['phase']?.toString() ?? '',
        responsible: json['responsible']?.toString() ?? '',
        deadline: json['deadline']?.toString() ?? '',
        tone: json['tone']?.toString() ?? '',
      );
}

class ManagerMediators {
  const ManagerMediators({
    required this.rows,
    this.title = '',
    this.role = '',
  });

  final List<ManagerMediatorRow> rows;
  final String title;
  final String role;

  factory ManagerMediators.fromJson(Map<String, dynamic> json) =>
      ManagerMediators(
        rows: _mapList(json['rows'], ManagerMediatorRow.fromJson),
        title: json['title']?.toString() ?? '',
        role: json['role']?.toString() ?? '',
      );
}

class ManagerMediatorRow {
  const ManagerMediatorRow({
    required this.name,
    required this.openCases,
    required this.introductions,
    required this.visits,
    required this.onTimeRate,
  });

  final String name;
  final int openCases;
  final int introductions;
  final int visits;
  final int onTimeRate;

  factory ManagerMediatorRow.fromJson(Map<String, dynamic> json) =>
      ManagerMediatorRow(
        name: json['name']?.toString() ?? '',
        openCases: (json['open_cases'] as num?)?.toInt() ?? 0,
        introductions: (json['introductions'] as num?)?.toInt() ?? 0,
        visits: (json['visits'] as num?)?.toInt() ?? 0,
        onTimeRate: (json['on_time_rate'] as num?)?.toInt() ?? 0,
      );
}

List<T> _mapList<T>(
  dynamic raw,
  T Function(Map<String, dynamic>) map,
) =>
    (raw as List? ?? const [])
        .whereType<Map>()
        .map((e) => map(e.cast<String, dynamic>()))
        .toList(growable: false);
