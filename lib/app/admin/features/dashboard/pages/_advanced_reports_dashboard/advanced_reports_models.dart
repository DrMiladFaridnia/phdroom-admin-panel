// مدل پاسخ /api/v1/dashboard/advanced-reports/

import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';

class AdvancedReportsData {
  const AdvancedReportsData({
    required this.header,
    required this.filters,
    required this.kpis,
    required this.overview,
    required this.comprehensive,
    required this.financial,
    required this.centers,
    required this.users,
    required this.analyticsCharts,
    required this.meta,
  });

  final AdvHeader header;
  final AdvFilters filters;
  final List<AdvKpi> kpis;
  final AdvOverview overview;
  final AdvComprehensive comprehensive;
  final AdvFinancial financial;
  final AdvCenters centers;
  final AdvUsers users;
  final List<AdvAnalyticsChart> analyticsCharts;
  final AdvMeta meta;

  factory AdvancedReportsData.fromJson(Map<String, dynamic> json) =>
      AdvancedReportsData(
        header: AdvHeader.fromJson(_map(json['header'])),
        filters: AdvFilters.fromJson(_map(json['filters'])),
        kpis: _list(json['kpis'], AdvKpi.fromJson),
        overview: AdvOverview.fromJson(_map(json['overview'])),
        comprehensive: AdvComprehensive.fromJson(_map(json['comprehensive'])),
        financial: AdvFinancial.fromJson(_map(json['financial'])),
        centers: AdvCenters.fromJson(_map(json['centers'])),
        users: AdvUsers.fromJson(_map(json['users'])),
        analyticsCharts:
            _list(json['analytics_charts'], AdvAnalyticsChart.fromJson),
        meta: AdvMeta.fromJson(_map(json['meta'])),
      );
}

class AdvHeader {
  const AdvHeader({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.scopeLabel,
    required this.updatedLabel,
  });

  final String title;
  final String subtitle;
  final String badge;
  final String scopeLabel;
  final String updatedLabel;

  factory AdvHeader.fromJson(Map<String, dynamic> json) => AdvHeader(
        title: '${json['title'] ?? ''}',
        subtitle: '${json['subtitle'] ?? ''}',
        badge: '${json['badge'] ?? ''}',
        scopeLabel: '${json['scope_label'] ?? ''}',
        updatedLabel: '${json['updated_label'] ?? ''}',
      );
}

class AdvMeta {
  const AdvMeta({required this.version, required this.product});

  final String version;
  final String product;

  factory AdvMeta.fromJson(Map<String, dynamic> json) => AdvMeta(
        version: '${json['version'] ?? '۲.۰'}',
        product: '${json['product'] ?? ''}',
      );
}

class AdvFilterOption {
  const AdvFilterOption({required this.value, required this.label});

  final String value;
  final String label;

  factory AdvFilterOption.fromJson(Map<String, dynamic> json) => AdvFilterOption(
        value: '${json['value'] ?? ''}',
        label: '${json['label'] ?? ''}',
      );
}

class AdvFilterScope {
  const AdvFilterScope({
    required this.id,
    required this.name,
    this.regionId,
  });

  final int id;
  final String name;
  final int? regionId;

  factory AdvFilterScope.fromJson(Map<String, dynamic> json) => AdvFilterScope(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: '${json['name'] ?? ''}',
        regionId: (json['region_id'] as num?)?.toInt(),
      );
}

class AdvContextOption {
  const AdvContextOption({
    required this.centerId,
    required this.regionId,
    required this.label,
    required this.scope,
  });

  final int centerId;
  final int regionId;
  final String label;
  final String scope;

  factory AdvContextOption.fromJson(Map<String, dynamic> json) =>
      AdvContextOption(
        centerId: (json['center_id'] as num?)?.toInt() ?? -1,
        regionId: (json['region_id'] as num?)?.toInt() ?? -1,
        label: '${json['label'] ?? ''}',
        scope: '${json['scope'] ?? ''}',
      );
}

class AdvFilters {
  const AdvFilters({
    this.regionSelectable = false,
    this.centerSelectable = false,
    this.regions = const [],
    this.centers = const [],
    this.statuses = const [],
    this.datePresets = const [],
    this.availableContexts = const [],
    this.applied = const AdvAppliedFilters(),
  });

  final bool regionSelectable;
  final bool centerSelectable;
  final List<AdvFilterScope> regions;
  final List<AdvFilterScope> centers;
  final List<AdvFilterOption> statuses;
  final List<AdvFilterOption> datePresets;
  final List<AdvContextOption> availableContexts;
  final AdvAppliedFilters applied;

  factory AdvFilters.fromJson(Map<String, dynamic> json) => AdvFilters(
        regionSelectable: json['region_selectable'] == true,
        centerSelectable: json['center_selectable'] == true,
        regions: _list(json['regions'], AdvFilterScope.fromJson),
        centers: _list(json['centers'], AdvFilterScope.fromJson),
        statuses: _list(json['statuses'], AdvFilterOption.fromJson),
        datePresets: _list(json['date_presets'], AdvFilterOption.fromJson),
        availableContexts:
            _list(json['available_contexts'], AdvContextOption.fromJson),
        applied: AdvAppliedFilters.fromJson(_map(json['applied'])),
      );
}

class AdvAppliedFilters {
  const AdvAppliedFilters({
    this.status = '',
    this.regionId,
    this.centerId,
    this.datePreset = '6m',
  });

  final String status;
  final int? regionId;
  final int? centerId;
  final String datePreset;

  factory AdvAppliedFilters.fromJson(Map<String, dynamic> json) =>
      AdvAppliedFilters(
        status: '${json['status'] ?? ''}',
        regionId: (json['region_id'] as num?)?.toInt(),
        centerId: (json['center_id'] as num?)?.toInt(),
        datePreset: '${json['date_preset'] ?? '6m'}',
      );
}

class AdvKpi {
  const AdvKpi({
    required this.key,
    required this.label,
    required this.value,
    required this.display,
    required this.tone,
    required this.icon,
    this.changePercent,
    this.periodLabel,
    this.sparkline = const [],
  });

  final String key;
  final String label;
  final num value;
  final String display;
  final String tone;
  final String icon;
  final num? changePercent;
  final String? periodLabel;
  final List<num> sparkline;

  factory AdvKpi.fromJson(Map<String, dynamic> json) => AdvKpi(
        key: '${json['key'] ?? ''}',
        label: '${json['label'] ?? ''}',
        value: (json['value'] as num?) ?? 0,
        display: '${json['display'] ?? json['value'] ?? ''}',
        tone: '${json['tone'] ?? 'primary'}',
        icon: '${json['icon'] ?? 'chart'}',
        changePercent: json['change_percent'] as num?,
        periodLabel: json['period_label']?.toString(),
        sparkline: (json['sparkline'] as List? ?? const [])
            .whereType<num>()
            .toList(growable: false),
      );
}

class AdvSeriesMeta {
  const AdvSeriesMeta({required this.key, required this.label});

  final String key;
  final String label;

  factory AdvSeriesMeta.fromJson(Map<String, dynamic> json) => AdvSeriesMeta(
        key: '${json['key'] ?? ''}',
        label: '${json['label'] ?? ''}',
      );
}

class AdvTrendPoint {
  const AdvTrendPoint(this.raw);

  final Map<String, dynamic> raw;

  String get x => '${raw['x'] ?? ''}';

  double numOf(String key) => (raw[key] as num?)?.toDouble() ?? 0;
}

class AdvNamedTrend {
  const AdvNamedTrend({
    required this.title,
    required this.series,
    required this.points,
    this.locked = false,
  });

  final String title;
  final List<AdvSeriesMeta> series;
  final List<AdvTrendPoint> points;
  final bool locked;

  factory AdvNamedTrend.fromJson(Map<String, dynamic> json) => AdvNamedTrend(
        title: '${json['title'] ?? ''}',
        series: _list(json['series'], AdvSeriesMeta.fromJson),
        points: (json['points'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => AdvTrendPoint(e.cast<String, dynamic>()))
            .toList(growable: false),
        locked: json['locked'] == true,
      );
}

class AdvSlice {
  const AdvSlice({
    required this.label,
    required this.value,
    required this.percent,
    this.key = '',
  });

  final String key;
  final String label;
  final num value;
  final num percent;

  factory AdvSlice.fromJson(Map<String, dynamic> json) => AdvSlice(
        key: '${json['key'] ?? ''}',
        label: '${json['label'] ?? ''}',
        value: (json['value'] as num?) ?? 0,
        percent: (json['percent'] as num?) ?? 0,
      );
}

class AdvDonut {
  const AdvDonut({
    required this.title,
    required this.total,
    required this.totalLabel,
    required this.slices,
    this.insight = '',
    this.percent,
    this.centerLabel = '',
    this.changePercent,
    this.sparkline = const [],
  });

  final String title;
  final num total;
  final String totalLabel;
  final List<AdvSlice> slices;
  final String insight;
  final num? percent;
  final String centerLabel;
  final num? changePercent;
  final List<num> sparkline;

  factory AdvDonut.fromJson(Map<String, dynamic> json) => AdvDonut(
        title: '${json['title'] ?? ''}',
        total: (json['total'] as num?) ??
            (json['total_cases'] as num?) ??
            0,
        totalLabel: '${json['total_label'] ?? json['center_label'] ?? ''}',
        slices: _list(json['slices'], AdvSlice.fromJson),
        insight: '${json['insight'] ?? ''}',
        percent: json['percent'] as num?,
        centerLabel: '${json['center_label'] ?? ''}',
        changePercent: json['change_percent'] as num?,
        sparkline: (json['sparkline'] as List? ?? const [])
            .whereType<num>()
            .toList(growable: false),
      );
}

class AdvBar {
  const AdvBar({
    required this.label,
    required this.value,
    this.values = const {},
  });

  final String label;
  final num value;
  final Map<String, num> values;

  factory AdvBar.fromJson(Map<String, dynamic> json) {
    final raw = json['values'];
    final map = <String, num>{};
    if (raw is Map) {
      raw.forEach((key, value) {
        if (value is num) map['$key'] = value;
      });
    }
    return AdvBar(
      label: '${json['label'] ?? ''}',
      value: (json['value'] as num?) ?? 0,
      values: map,
    );
  }

  num metric(String key) {
    if (key.isEmpty) return value;
    return values[key] ?? value;
  }
}

class AdvBars {
  const AdvBars({
    required this.title,
    required this.bars,
    this.metrics = const [],
    this.defaultMetric = 'marriages',
  });

  final String title;
  final List<AdvBar> bars;
  final List<AdvFilterOption> metrics;
  final String defaultMetric;

  factory AdvBars.fromJson(Map<String, dynamic> json) => AdvBars(
        title: '${json['title'] ?? ''}',
        bars: _list(json['bars'], AdvBar.fromJson),
        metrics: _list(json['metrics'], AdvFilterOption.fromJson),
        defaultMetric: '${json['default_metric'] ?? 'marriages'}',
      );
}

class AdvInsight {
  const AdvInsight({
    required this.title,
    required this.text,
    required this.suggestion,
    required this.ctaLabel,
    this.todayTitle = 'امروز',
    this.todayText = '',
    this.generalTitle = 'گزارش کلی',
    this.generalText = '',
  });

  final String title;
  final String text;
  final String suggestion;
  final String ctaLabel;
  final String todayTitle;
  final String todayText;
  final String generalTitle;
  final String generalText;

  factory AdvInsight.fromJson(Map<String, dynamic> json) => AdvInsight(
        title: '${json['title'] ?? ''}',
        text: '${json['text'] ?? ''}',
        suggestion: '${json['suggestion'] ?? ''}',
        ctaLabel: '${json['cta_label'] ?? 'مشاهده جزئیات'}',
        todayTitle: '${json['today_title'] ?? 'امروز'}',
        todayText: '${json['today_text'] ?? ''}',
        generalTitle: '${json['general_title'] ?? 'گزارش کلی'}',
        generalText: '${json['general_text'] ?? ''}',
      );
}

class AdvScoreCriterion {
  const AdvScoreCriterion({
    required this.label,
    required this.value,
    required this.hint,
  });

  final String label;
  final num value;
  final String hint;

  factory AdvScoreCriterion.fromJson(Map<String, dynamic> json) =>
      AdvScoreCriterion(
        label: '${json['label'] ?? ''}',
        value: (json['value'] as num?) ?? 0,
        hint: '${json['hint'] ?? ''}',
      );
}

class AdvScoreSection {
  const AdvScoreSection({
    required this.key,
    required this.label,
    required this.weight,
    required this.score,
    required this.grade,
    required this.description,
    required this.criteria,
    this.scope = '',
  });

  final String key;
  final String label;
  final int weight;
  final num score;
  final String grade;
  final String description;
  final String scope;
  final List<AdvScoreCriterion> criteria;

  factory AdvScoreSection.fromJson(Map<String, dynamic> json) =>
      AdvScoreSection(
        key: '${json['key'] ?? ''}',
        label: '${json['label'] ?? ''}',
        weight: (json['weight'] as num?)?.toInt() ?? 0,
        score: (json['score'] as num?) ?? 0,
        grade: '${json['grade'] ?? ''}',
        description: '${json['description'] ?? ''}',
        scope: '${json['scope'] ?? ''}',
        criteria: _list(json['criteria'], AdvScoreCriterion.fromJson),
      );
}

class AdvScorecard {
  const AdvScorecard({
    required this.title,
    required this.subtitle,
    required this.templateName,
    required this.templateNote,
    required this.score,
    required this.grade,
    required this.staffCount,
    required this.metrics,
    required this.sections,
  });

  final String title;
  final String subtitle;
  final String templateName;
  final String templateNote;
  final num score;
  final String grade;
  final int staffCount;
  final List<AdvBar> metrics;
  final List<AdvScoreSection> sections;

  factory AdvScorecard.fromJson(Map<String, dynamic> json) => AdvScorecard(
        title: '${json['title'] ?? ''}',
        subtitle: '${json['subtitle'] ?? ''}',
        templateName: '${json['template_name'] ?? ''}',
        templateNote: '${json['template_note'] ?? ''}',
        score: (json['score'] as num?) ?? 0,
        grade: '${json['grade'] ?? ''}',
        staffCount: (json['staff_count'] as num?)?.toInt() ?? 0,
        metrics: _list(json['metrics'], AdvBar.fromJson),
        sections: _list(json['sections'], AdvScoreSection.fromJson),
      );
}

class AdvOverview {
  const AdvOverview({
    required this.performanceTrend,
    required this.conversion,
    required this.gender,
    required this.topCenters,
    required this.aiInsight,
  });

  final AdvNamedTrend performanceTrend;
  final AdvDonut conversion;
  final AdvDonut gender;
  final AdvBars topCenters;
  final AdvInsight aiInsight;

  factory AdvOverview.fromJson(Map<String, dynamic> json) => AdvOverview(
        performanceTrend:
            AdvNamedTrend.fromJson(_map(json['performance_trend'])),
        conversion: AdvDonut.fromJson(_map(json['conversion'])),
        gender: AdvDonut.fromJson(_map(json['gender'])),
        topCenters: AdvBars.fromJson(_map(json['top_centers'])),
        aiInsight: AdvInsight.fromJson(_map(json['ai_insight'])),
      );
}

class AdvFunnelLayer {
  const AdvFunnelLayer({
    required this.key,
    required this.label,
    required this.value,
    required this.tone,
  });

  final String key;
  final String label;
  final num value;
  final String tone;

  factory AdvFunnelLayer.fromJson(Map<String, dynamic> json) => AdvFunnelLayer(
        key: '${json['key'] ?? ''}',
        label: '${json['label'] ?? ''}',
        value: (json['value'] as num?) ?? 0,
        tone: '${json['tone'] ?? 'primary'}',
      );
}

class AdvFunnel {
  const AdvFunnel({required this.title, required this.layers});

  final String title;
  final List<AdvFunnelLayer> layers;

  factory AdvFunnel.fromJson(Map<String, dynamic> json) => AdvFunnel(
        title: '${json['title'] ?? ''}',
        layers: _list(json['layers'], AdvFunnelLayer.fromJson),
      );
}

class AdvFinanceRow {
  const AdvFinanceRow({
    required this.index,
    required this.label,
    required this.amount,
    required this.amountDisplay,
    required this.percent,
    this.isTotal = false,
  });

  final int index;
  final String label;
  final num amount;
  final String amountDisplay;
  final num percent;
  final bool isTotal;

  factory AdvFinanceRow.fromJson(Map<String, dynamic> json) => AdvFinanceRow(
        index: (json['index'] as num?)?.toInt() ?? 0,
        label: '${json['label'] ?? ''}',
        amount: (json['amount'] as num?) ?? 0,
        amountDisplay: '${json['amount_display'] ?? ''}',
        percent: (json['percent'] as num?) ?? 0,
        isTotal: json['is_total'] == true,
      );
}

class AdvFinanceTable {
  const AdvFinanceTable({
    required this.title,
    required this.rows,
    this.locked = false,
    this.total = 0,
  });

  final String title;
  final List<AdvFinanceRow> rows;
  final bool locked;
  final num total;

  factory AdvFinanceTable.fromJson(Map<String, dynamic> json) =>
      AdvFinanceTable(
        title: '${json['title'] ?? ''}',
        rows: _list(json['rows'], AdvFinanceRow.fromJson),
        locked: json['locked'] == true,
        total: (json['total'] as num?) ?? 0,
      );
}

class AdvOlap {
  const AdvOlap({
    required this.title,
    required this.provinces,
    required this.map,
    required this.dimensions,
    required this.values,
  });

  final String title;
  final AdvBars provinces;
  final MapPayload map;
  final List<AdvFilterOption> dimensions;
  final List<AdvFilterOption> values;

  factory AdvOlap.fromJson(Map<String, dynamic> json) {
    final provincesRaw = _map(json['provinces']);
    return AdvOlap(
      title: '${json['title'] ?? ''}',
      provinces: AdvBars(
        title: '${provincesRaw['title'] ?? 'رتبه‌بندی استان‌ها'}',
        bars: _list(provincesRaw['bars'], AdvBar.fromJson),
      ),
      map: MapPayload.fromJson(_map(json['map'])),
      dimensions: _list(json['dimensions'], AdvFilterOption.fromJson),
      values: _list(json['values'], AdvFilterOption.fromJson),
    );
  }
}

class AdvComprehensive {
  const AdvComprehensive({
    required this.monthlyByService,
    required this.olap,
    required this.ageDistribution,
    required this.incomeExpense,
    required this.financialTable,
    required this.smartSearchTrend,
    required this.marriageFunnel,
  });

  final AdvNamedTrend monthlyByService;
  final AdvOlap olap;
  final AdvDonut ageDistribution;
  final AdvNamedTrend incomeExpense;
  final AdvFinanceTable financialTable;
  final AdvNamedTrend smartSearchTrend;
  final AdvFunnel marriageFunnel;

  factory AdvComprehensive.fromJson(Map<String, dynamic> json) =>
      AdvComprehensive(
        monthlyByService:
            AdvNamedTrend.fromJson(_map(json['monthly_by_service'])),
        olap: AdvOlap.fromJson(_map(json['olap'])),
        ageDistribution: AdvDonut.fromJson(_map(json['age_distribution'])),
        incomeExpense: AdvNamedTrend.fromJson(_map(json['income_expense'])),
        financialTable: AdvFinanceTable.fromJson(_map(json['financial_table'])),
        smartSearchTrend:
            AdvNamedTrend.fromJson(_map(json['smart_search_trend'])),
        marriageFunnel: AdvFunnel.fromJson(_map(json['marriage_funnel'])),
      );
}

class AdvFinancial {
  const AdvFinancial({
    required this.locked,
    required this.incomeTrend,
    required this.table,
    required this.byType,
    required this.kpis,
  });

  final bool locked;
  final AdvNamedTrend incomeTrend;
  final AdvFinanceTable table;
  final AdvDonut byType;
  final List<KpiItem> kpis;

  factory AdvFinancial.fromJson(Map<String, dynamic> json) => AdvFinancial(
        locked: json['locked'] == true,
        incomeTrend: AdvNamedTrend.fromJson(_map(json['income_trend'])),
        table: AdvFinanceTable.fromJson(_map(json['table'])),
        byType: AdvDonut(
          title: 'تفکیک درآمد',
          total: (_map(json['by_type'])['total'] as num?) ?? 0,
          totalLabel: '',
          slices: _list(_map(json['by_type'])['slices'], AdvSlice.fromJson),
        ),
        kpis: _list(json['kpis'], KpiItem.fromJson),
      );
}

class AdvCenters {
  const AdvCenters({
    required this.comparison,
    required this.provinces,
    required this.map,
    required this.staff,
    required this.scorecard,
  });

  final AdvBars comparison;
  final AdvBars provinces;
  final MapPayload map;
  final ManagerMediatorsLike staff;
  final AdvScorecard scorecard;

  factory AdvCenters.fromJson(Map<String, dynamic> json) {
    final provincesRaw = _map(json['provinces']);
    return AdvCenters(
      comparison: AdvBars.fromJson(_map(json['comparison'])),
      provinces: AdvBars(
        title: 'توزیع استانی',
        bars: _list(provincesRaw['bars'], AdvBar.fromJson),
      ),
      map: MapPayload.fromJson(_map(json['map'])),
      staff: ManagerMediatorsLike.fromJson(_map(json['staff'])),
      scorecard: AdvScorecard.fromJson(_map(json['scorecard'])),
    );
  }
}

class ManagerMediatorsLike {
  const ManagerMediatorsLike({
    this.title = '',
    this.subtitle = '',
    this.rows = const [],
  });

  final String title;
  final String subtitle;
  final List<Map<String, dynamic>> rows;

  factory ManagerMediatorsLike.fromJson(Map<String, dynamic> json) =>
      ManagerMediatorsLike(
        title: '${json['title'] ?? ''}',
        subtitle: '${json['subtitle'] ?? ''}',
        rows: (json['rows'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList(growable: false),
      );
}

class AdvUsers {
  const AdvUsers({
    required this.gender,
    required this.age,
    required this.staff,
  });

  final AdvDonut gender;
  final AdvDonut age;
  final ManagerMediatorsLike staff;

  factory AdvUsers.fromJson(Map<String, dynamic> json) => AdvUsers(
        gender: AdvDonut.fromJson(_map(json['gender'])),
        age: AdvDonut.fromJson(_map(json['age'])),
        staff: ManagerMediatorsLike.fromJson(_map(json['staff'])),
      );
}

class AdvAnalyticsChart {
  const AdvAnalyticsChart({
    required this.title,
    required this.dataset,
    required this.result,
  });

  final String title;
  final String dataset;
  final AnalyticsResult result;

  factory AdvAnalyticsChart.fromJson(Map<String, dynamic> json) {
    final result = AnalyticsResult.fromJson(json);
    return AdvAnalyticsChart(
      title: '${json['title'] ?? result.datasetLabel}',
      dataset: '${json['dataset'] ?? ''}',
      result: result,
    );
  }
}

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? value.cast<String, dynamic>() : <String, dynamic>{};

List<T> _list<T>(dynamic value, T Function(Map<String, dynamic>) map) {
  final list = value as List? ?? const [];
  return list
      .whereType<Map>()
      .map((e) => map(e.cast<String, dynamic>()))
      .toList(growable: false);
}
