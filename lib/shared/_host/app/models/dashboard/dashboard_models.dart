// lib/app/models/dashboard/dashboard_models.dart
//
// مدل‌های پاسخ /api/v1/dashboard/* — هر فیلدی که این‌جا خوانده می‌شود از
// بک‌اند می‌آید؛ کلاینت هیچ مقدار ساختگی تولید نمی‌کند و هیچ شناسهٔ مالکیتی
// (customer_id / center_id) را برای سرور نمی‌فرستد مگر به‌عنوان ادعای دامنه
// که سرور آن را مستقل اعتبارسنجی می‌کند.

import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';

/// متن «مقدار مهمِ ثبت‌نشده» — عین همان رشته‌ای که بک‌اند برای فیلد مهمِ خالی
/// می‌فرستد (`dashboard/services/__init__.py`). هیچ‌جا خط تیره، N/A یا null
/// ساخته نمی‌شود؛ فیلد اختیاریِ خالی هم رشتهٔ خالی می‌ماند تا نمایش داده نشود.
const String notRecorded = 'ثبت‌نشده';

/// تعریف یک ویت آن‌طور که رجیستری بک‌اند اعلام می‌کند.
class DashboardWidgetDef {
  const DashboardWidgetDef({
    required this.key,
    required this.title,
    required this.kind,
    required this.source,
    required this.section,
    required this.order,
    required this.capabilities,
    required this.globalFilters,
    this.filters = const [],
    this.route,
    this.analyticsPreset,
    this.metricOptions = const [],
  });

  final String key;
  final String title;

  /// kpi | table | chart | list | calendar | map | slider | cards
  final String kind;

  /// summary | table | analytics | calendar | activity | map | context | customer
  final String source;
  final String section;
  final int order;
  final List<String> capabilities;
  final List<String> globalFilters;

  /// فیلترهای «مخصوص همین ویت» که رجیستری اعلام کرده؛ خالی یعنی ویت
  /// هیچ فیلتری قبول نمی‌کند.
  final List<WidgetFilterDef> filters;

  /// مقصد «مشاهده همه» از رجیستری سرور؛ null یعنی پیوند نشان داده نشود.
  final String? route;

  /// پیش‌تنظیم تحلیلی همین ویت از رجیستری (dataset/x/series/metric).
  /// null یعنی کاوشگر است و ترکیب را کاربر/پیش‌فرض کاتالوگ تعیین می‌کند.
  final Map<String, String>? analyticsPreset;

  /// گزینه‌های نرخی که رجیستری برای این کارت اعلام کرده (مثلاً
  /// success_rate,failure_rate). خالی یعنی کارت تک‌معیاره و انتخابگری
  /// لازم نیست؛ برچسب هر کلید از کاتالوگ `/context/` خوانده می‌شود.
  final List<String> metricOptions;

  bool get hasDateFilter => globalFilters.contains('date_range');
  bool get hasCenterFilter => globalFilters.contains('center');
  bool get hasRegionFilter => globalFilters.contains('region');

  WidgetFilterDef? filter(String key) {
    for (final f in filters) {
      if (f.key == key) return f;
    }
    return null;
  }

  factory DashboardWidgetDef.fromJson(Map<String, dynamic> json) =>
      DashboardWidgetDef(
        key: json['key'] as String? ?? '',
        title: json['title'] as String? ?? '',
        kind: json['kind'] as String? ?? 'list',
        source: json['source'] as String? ?? '',
        section: json['section'] as String? ?? 'main',
        order: (json['order'] as num?)?.toInt() ?? 100,
        capabilities: (json['capabilities'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(growable: false),
        globalFilters: (json['global_filters'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(growable: false),
        filters: (json['filters'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => WidgetFilterDef.fromJson(e.cast<String, dynamic>()))
            .toList(growable: false),
        route: (json['route'] as String?)?.trim().isEmpty ?? true
            ? null
            : json['route'] as String,
        analyticsPreset: _preset(json['analytics']),
        metricOptions: _metrics(json['analytics']),
      );

  static Map<String, String>? _preset(dynamic raw) {
    final map = (raw as Map?)?.cast<String, dynamic>();
    if (map == null) return null;
    final result = <String, String>{};
    for (final key in const ['dataset', 'x', 'series', 'metric']) {
      final value = map[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) result[key] = value;
    }
    return result.isEmpty ? null : result;
  }

  /// «metrics» رجیستری: رشته‌ای ویرگول‌جدا از کلیدهای معیار که روی همین کارت
  /// قابل انتخاب‌اند. هیچ کلید تازه‌ای ساخته نمی‌شود؛ فقط همان لیست سرور.
  static List<String> _metrics(dynamic raw) {
    final value = (raw as Map?)?['metrics']?.toString().trim() ?? '';
    if (value.isEmpty) return const [];
    return value
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);
  }
}

/// یک گزینهٔ whitelist شدهٔ سرور برای فیلتر انتخابی.
class WidgetFilterOption {
  const WidgetFilterOption({required this.value, required this.label});

  final String value;
  final String label;

  factory WidgetFilterOption.fromJson(Map<String, dynamic> json) =>
      WidgetFilterOption(
        value: json['value']?.toString() ?? '',
        label: json['label']?.toString() ?? '',
      );
}

/// حلقهٔ سوم Effective Query: Security Scope + Global Filter + Widget Filter.
/// گزینه‌ها را سرور می‌فرستد، پس کلاینت مقداری خارج از whitelist نمی‌سازد.
class WidgetFilterDef {
  const WidgetFilterDef({
    required this.key,
    required this.label,
    required this.kind,
    required this.options,
  });

  final String key;
  final String label;

  /// choice | text
  final String kind;
  final List<WidgetFilterOption> options;

  bool get isText => kind == 'text';
  bool get isChoice => kind != 'text' && options.isNotEmpty;

  factory WidgetFilterDef.fromJson(Map<String, dynamic> json) =>
      WidgetFilterDef(
        key: json['key']?.toString() ?? '',
        label: json['label']?.toString() ?? '',
        kind: json['kind']?.toString() ?? 'choice',
        options: (json['options'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => WidgetFilterOption.fromJson(e.cast<String, dynamic>()))
            .toList(growable: false),
      );
}

class DashboardScopeOption {
  const DashboardScopeOption({
    required this.id,
    required this.name,
    this.regionId,
    this.regionName,
    this.centerId,
    this.centerCount,
    this.customerCount,
    this.caseCount,
  });

  final int id;
  final String name;
  final int? regionId;
  final String? regionName;
  final int? centerId;
  final int? centerCount;

  /// شمارش‌های واقعی `/map/` — نقشهٔ ایران همین‌ها را در Tooltip می‌گذارد.
  final int? customerCount;
  final int? caseCount;

  factory DashboardScopeOption.fromJson(Map<String, dynamic> json) =>
      DashboardScopeOption(
        id: (json['id'] as num?)?.toInt() ?? -1,
        name: json['name'] as String? ?? notRecorded,
        regionId: (json['region_id'] as num?)?.toInt(),
        regionName: json['region_name'] as String?,
        centerId: (json['center_id'] as num?)?.toInt(),
        centerCount: (json['center_count'] as num?)?.toInt(),
        customerCount: (json['customer_count'] as num?)?.toInt(),
        caseCount: (json['case_count'] as num?)?.toInt(),
      );
}

/// یک دامنهٔ قابل‌انتخاب (global / region / center) از available_contexts.
class DashboardContextOption {
  const DashboardContextOption({
    required this.centerId,
    required this.regionId,
    required this.label,
    required this.scope,
  });

  final int centerId;
  final int regionId;
  final String label;
  final String scope;

  factory DashboardContextOption.fromJson(Map<String, dynamic> json) =>
      DashboardContextOption(
        centerId: (json['center_id'] as num?)?.toInt() ?? -1,
        regionId: (json['region_id'] as num?)?.toInt() ?? -1,
        label: json['label'] as String? ?? notRecorded,
        scope: json['scope'] as String? ?? '',
      );

  Map<String, String> get queryParams => {
    'center_id': '$centerId',
    'region_id': '$regionId',
  };
}

class DashboardActiveContext {
  const DashboardActiveContext({
    required this.centerId,
    required this.regionId,
    required this.scope,
    required this.label,
  });

  final int centerId;
  final int regionId;

  /// global | region | center | self
  final String scope;
  final String label;

  factory DashboardActiveContext.fromJson(Map<String, dynamic> json) =>
      DashboardActiveContext(
        centerId: (json['center_id'] as num?)?.toInt() ?? -1,
        regionId: (json['region_id'] as num?)?.toInt() ?? -1,
        scope: json['scope'] as String? ?? '',
        label: json['label'] as String? ?? notRecorded,
      );

  Map<String, String> get queryParams => {
    'center_id': '$centerId',
    'region_id': '$regionId',
  };
}

/// فیلترهای مجاز: سرور می‌گوید کدام انتخاب‌پذیرند و گزینه‌ها کدام‌اند.
class DashboardFilters {
  const DashboardFilters({
    required this.dateRange,
    required this.regionSelectable,
    required this.centerSelectable,
    required this.regions,
    required this.centers,
  });

  final bool dateRange;
  final bool regionSelectable;
  final bool centerSelectable;
  final List<DashboardScopeOption> regions;
  final List<DashboardScopeOption> centers;

  static const empty = DashboardFilters(
    dateRange: false,
    regionSelectable: false,
    centerSelectable: false,
    regions: [],
    centers: [],
  );

  factory DashboardFilters.fromJson(Map<String, dynamic>? json) {
    if (json == null) return empty;
    return DashboardFilters(
      dateRange: json['date_range'] == true,
      regionSelectable: json['region_selectable'] == true,
      centerSelectable: json['center_selectable'] == true,
      regions: _list(json['regions'], DashboardScopeOption.fromJson),
      centers: _list(json['centers'], DashboardScopeOption.fromJson),
    );
  }
}

/// یک دیتاست تحلیلی با ابعاد/معیارهای مجازش (Semantic Layer).
class AnalyticsDataset {
  const AnalyticsDataset({
    required this.key,
    required this.label,
    required this.dimensions,
    required this.metrics,
    required this.defaultMetric,
    required this.defaultX,
  });

  final String key;
  final String label;
  final List<AnalyticsDimension> dimensions;
  final List<AnalyticsMetric> metrics;
  final String defaultMetric;
  final String defaultX;

  AnalyticsDimension? dimension(String k) {
    for (final d in dimensions) {
      if (d.key == k) return d;
    }
    return null;
  }

  /// گزینه‌های سریِ مجاز برای یک بعد محوری — آینهٔ ماتریسی که سرور با آن رد می‌کند.
  /// اگر سرور برای این محور چیزی اعلام نکرده، همهٔ ابعاد غیرزمانی به‌جز خود محور.
  List<AnalyticsDimension> seriesFor(String xKey) {
    final axis = dimension(xKey);
    final allowed = axis?.allowedSeries;
    if (allowed == null) {
      return [
        for (final d in dimensions)
          if (d.kind != 'time' && d.key != xKey) d,
      ];
    }
    return [
      for (final d in dimensions)
        if (allowed.contains(d.key)) d,
    ];
  }

  /// محورهایی که سری فعلی روی آن‌ها همچنان سازگار است.
  bool allowsSeries(String xKey, String seriesKey) {
    if (seriesKey.isEmpty) return true;
    final axis = dimension(xKey);
    if (axis == null) return false;
    final allowed = axis.allowedSeries;
    if (allowed == null) return xKey != seriesKey;
    return allowed.contains(seriesKey);
  }

  factory AnalyticsDataset.fromJson(Map<String, dynamic> json) =>
      AnalyticsDataset(
        key: json['key'] as String? ?? '',
        label: json['label'] as String? ?? '',
        dimensions: _list(json['dimensions'], AnalyticsDimension.fromJson),
        metrics: _list(json['metrics'], AnalyticsMetric.fromJson),
        defaultMetric: json['default_metric'] as String? ?? '',
        defaultX: json['default_x'] as String? ?? '',
      );
}

class AnalyticsDimension {
  const AnalyticsDimension({
    required this.key,
    required this.label,
    required this.kind,
    this.allowedSeries,
  });

  final String key;
  final String label;
  final String kind;

  /// سری‌های سازگار با این بعد محوری (از ماتریس ناسازگاری سرور).
  /// null یعنی سرور اعلام نکرده (کاتالوگ قدیمی)؛ در این حالت فقط خودِ بعد
  /// محوری و ابعاد زمانی از سری حذف می‌شوند. فهرست خالیِ اعلام‌شده یعنی
  /// این محور هیچ سریِ سازگاری ندارد.
  final List<String>? allowedSeries;

  factory AnalyticsDimension.fromJson(Map<String, dynamic> json) =>
      AnalyticsDimension(
        key: json['key'] as String? ?? '',
        label: json['label'] as String? ?? '',
        kind: json['kind'] as String? ?? 'categorical',
        allowedSeries: (json['allowed_series'] as List?)
            ?.map((e) => e.toString())
            .toList(growable: false),
      );
}

class AnalyticsMetric {
  const AnalyticsMetric({required this.key, required this.label});

  final String key;
  final String label;

  factory AnalyticsMetric.fromJson(Map<String, dynamic> json) =>
      AnalyticsMetric(
        key: json['key'] as String? ?? '',
        label: json['label'] as String? ?? '',
      );
}

/// خروجی /context/ — فقط راهنمای رندر است؛ authority همان endpoint ها هستند.
class DashboardContextModel {
  const DashboardContextModel({
    required this.userType,
    required this.contextKind,
    required this.activeContext,
    required this.availableContexts,
    required this.scopeMode,
    required this.capabilities,
    required this.widgets,
    required this.filters,
    required this.analytics,
  });

  final String userType;
  final String contextKind;
  final DashboardActiveContext activeContext;
  final List<DashboardContextOption> availableContexts;
  final String scopeMode;
  final List<String> capabilities;
  final List<DashboardWidgetDef> widgets;
  final DashboardFilters filters;
  final List<AnalyticsDataset> analytics;

  bool get customerScope => userType == 'customer';

  static DashboardContextModel fromJson(Map<String, dynamic> json) {
    final widgets = _list(
      json['available_widgets'],
      DashboardWidgetDef.fromJson,
    )..sort((a, b) => a.order.compareTo(b.order));
    final scope = (json['effective_scope'] as Map?)?.cast<String, dynamic>();
    return DashboardContextModel(
      userType: json['user_type'] as String? ?? 'staff',
      contextKind: json['context_kind'] as String? ?? '',
      activeContext: DashboardActiveContext.fromJson(
        (json['active_context'] as Map?)?.cast<String, dynamic>() ?? const {},
      ),
      availableContexts: _list(
        json['available_contexts'],
        DashboardContextOption.fromJson,
      ),
      scopeMode: scope?['mode'] as String? ?? '',
      capabilities: (json['capabilities'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(growable: false),
      widgets: widgets,
      filters: DashboardFilters.fromJson(
        (json['available_filters'] as Map?)?.cast<String, dynamic>(),
      ),
      analytics: _list(json['available_analytics'], AnalyticsDataset.fromJson),
    );
  }

  /// ویت‌های یک سکشن، مرتب بر اساس order.
  List<DashboardWidgetDef> inSection(String section) =>
      widgets.where((w) => w.section == section).toList(growable: false);
}

class KpiItem {
  const KpiItem({
    required this.key,
    required this.label,
    required this.value,
    this.previousValue,
    this.changePercent,
    this.periodLabel,
  });

  final String key;
  final String label;
  final num value;

  /// مقدار در دورهٔ قبلی — null یعنی سرور مقایسه‌ای نداده.
  final num? previousValue;

  /// درصد تغییر (می‌تونه منفی باشه) — null یعنی سرور مقایسه‌ای نداده.
  final int? changePercent;

  /// متنِ برچسب دوره — «در مقایسه با ماه گذشته» یا «در مقایسه با روز قبل».
  final String? periodLabel;

  factory KpiItem.fromJson(Map<String, dynamic> json) => KpiItem(
    key: json['key'] as String? ?? '',
    label: json['label'] as String? ?? '',
    value: (json['value'] as num?) ?? 0,
    previousValue: (json['previous_value'] as num?),
    changePercent: (json['change_percent'] as num?)?.toInt(),
    periodLabel: json['period_label'] as String?,
  );
}

class TableColumn {
  const TableColumn({
    required this.key,
    required this.label,
    required this.flex,
  });

  final String key;
  final String label;
  final int flex;

  factory TableColumn.fromJson(Map<String, dynamic> json) => TableColumn(
    key: json['key'] as String? ?? '',
    label: json['label'] as String? ?? '',
    flex: (json['flex'] as num?)?.toInt() ?? 1,
  );
}

class TablePayload {
  const TablePayload({
    required this.columns,
    required this.rows,
    required this.page,
    required this.pages,
    required this.total,
    this.avatarGenders = const [],
    this.avatarColumns = const [],
  });

  final List<TableColumn> columns;

  /// هر ردیف دقیقاً به شکل {"cells": [...]} است (قرارداد AdminTableBox).
  final List<List<Object?>> rows;
  final int page;
  final int pages;
  final int total;

  /// متای اختیاری ردیفِ آدم: جنسیت ('female'/'male') و شمارهٔ ستونش.
  /// سرور جنسیت ناشناکه را هرگز نمی‌فرستد ⇒ جای آن null (واژگان null).
  final List<String?> avatarGenders;
  final List<int> avatarColumns;

  bool get isEmpty => rows.isEmpty;

  static TablePayload fromJson(Map<String, dynamic> json) {
    final rowsJson = (json['rows'] as List? ?? const []);
    return TablePayload(
      columns: _list(json['columns'], TableColumn.fromJson),
      rows: rowsJson
          .map((r) => ((r as Map?)?['cells'] as List? ?? const []).toList())
          .toList(growable: false),
      avatarGenders: [
        for (final r in rowsJson)
          switch (r is Map ? r['avatar_gender'] : null) {
            'female' => 'female',
            'male' => 'male',
            _ => null,
          },
      ],
      avatarColumns: [
        for (final r in rowsJson)
          (r is Map ? (r['avatar_column'] as num?) : null)?.toInt() ?? 1,
      ],
      page: (json['page'] as num?)?.toInt() ?? 1,
      pages: (json['pages'] as num?)?.toInt() ?? 1,
      total: (json['total'] as num?)?.toInt() ?? 0,
    );
  }
}

/// رویداد جلسه/دیدار از feed تقویم.
class DashboardEvent {
  const DashboardEvent({
    required this.id,
    required this.source,
    required this.title,
    required this.caseNumber,
    required this.start,
    required this.status,
    required this.location,
    required this.holder,
  });

  final int id;
  final String source;
  final String title;
  final String caseNumber;
  final DateTime? start;
  final String status;
  final String location;
  final String holder;

  static DashboardEvent fromJson(Map<String, dynamic> json) {
    final raw = json['start'] as String?;
    return DashboardEvent(
      id: (json['id'] as num?)?.toInt() ?? 0,
      source: json['source'] as String? ?? '',
      title: json['title'] as String? ?? notRecorded,
      caseNumber: json['case_number'] as String? ?? notRecorded,
      start: raw == null ? null : DateTime.tryParse(raw)?.toLocal(),
      status: json['status'] as String? ?? '',
      location: json['location'] as String? ?? '',
      holder: json['holder'] as String? ?? '',
    );
  }
}

/// یک ردیف ممیزی. جملهٔ فارسی را بک‌اند می‌سازد (`system_core/services/
/// activity_text.py`): `headline` «چه کسی چه چیزی را چه کرد»، `detail` توضیح
/// دومِ لاگ و `kind` کلید ثابتِ آیکن/رنگ است. `title`/`description` خامِ لاگ
/// فقط برای سازگاری با سرورِ قدیمی می‌مانند؛ رندرکننده متنِ پاک‌سازی‌شده را
/// می‌خواهد، نه `sub:110:best` یا نام کلاسِ پایتون.
class ActivityItem {
  const ActivityItem({
    required this.id,
    required this.user,
    required this.action,
    required this.status,
    required this.title,
    required this.description,
    required this.date,
    this.headline = '',
    this.detail = '',
    this.kind = '',
  });

  final int id;
  final String user;
  final String action;
  final String status;
  final String title;
  final String description;
  final DateTime? date;
  final String headline;
  final String detail;

  /// create | update | delete | view | login | logout | export | import |
  /// approve | reject | archive | restore — مقادیرِ اعلام‌شدهٔ سرور.
  final String kind;

  /// جملهٔ اصلی؛ اگر سرورِ قدیمی headline نداد، همان عنوانِ خام (پاک‌سازی‌شده).
  String get mainText => headline.isNotEmpty ? headline : title;

  static ActivityItem fromJson(Map<String, dynamic> json) {
    final raw = json['date'] as String?;
    return ActivityItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      user: json['user'] as String? ?? notRecorded,
      action: json['action'] as String? ?? '',
      status: json['status'] as String? ?? '',
      title: json['title'] as String? ?? notRecorded,
      description: json['description'] as String? ?? '',
      headline: json['headline'] as String? ?? '',
      detail: json['detail'] as String? ?? '',
      kind: json['kind'] as String? ?? '',
      date: raw == null ? null : DateTime.tryParse(raw)?.toLocal(),
    );
  }
}

class ActivityPayload {
  const ActivityPayload({
    required this.items,
    required this.page,
    required this.pages,
    required this.total,
  });

  final List<ActivityItem> items;
  final int page;
  final int pages;
  final int total;

  bool get isEmpty => items.isEmpty;

  static ActivityPayload fromJson(Map<String, dynamic> json) => ActivityPayload(
    items: _list(json['items'], ActivityItem.fromJson),
    page: (json['page'] as num?)?.toInt() ?? 1,
    pages: (json['pages'] as num?)?.toInt() ?? 1,
    total: (json['total'] as num?)?.toInt() ?? 0,
  );
}

class MapProvince {
  const MapProvince({required this.name, required this.value});

  final String name;
  final int value;

  factory MapProvince.fromJson(Map<String, dynamic> json) => MapProvince(
    name: json['name'] as String? ?? notRecorded,
    value: (json['value'] as num?)?.toInt() ?? 0,
  );
}

class MapGeoMode {
  const MapGeoMode({required this.value, required this.label});

  final String value;
  final String label;

  factory MapGeoMode.fromJson(Map<String, dynamic> json) => MapGeoMode(
    value: json['value']?.toString() ?? 'residence',
    label: json['label']?.toString() ?? '',
  );
}

class MapPayload {
  const MapPayload({
    required this.provinces,
    required this.regions,
    required this.centers,
    required this.coveragePercent,
    this.geoMode = 'residence',
    this.geoLabel = 'محل سکونت',
    this.geoModes = const [],
  });

  final List<MapProvince> provinces;
  final List<DashboardScopeOption> regions;
  final List<DashboardScopeOption> centers;
  final int coveragePercent;
  final String geoMode;
  final String geoLabel;
  final List<MapGeoMode> geoModes;

  bool get isEmpty => provinces.isEmpty && regions.isEmpty && centers.isEmpty;

  static MapPayload fromJson(Map<String, dynamic> json) => MapPayload(
    provinces: _list(json['provinces'], MapProvince.fromJson),
    regions: _list(json['regions'], DashboardScopeOption.fromJson),
    centers: _list(json['centers'], DashboardScopeOption.fromJson),
    coveragePercent: (json['data_coverage_percent'] as num?)?.toInt() ?? 0,
    geoMode: json['geo_mode']?.toString() ?? 'residence',
    geoLabel: json['geo_label']?.toString() ?? 'محل سکونت',
    geoModes: _list(json['geo_modes'], MapGeoMode.fromJson),
  );
}

/// خروجی /analytics/ — نوع نمودار را بک‌اند تعیین می‌کند، نه کلاینت.
class AnalyticsBucket {
  const AnalyticsBucket({
    required this.x,
    required this.value,
    required this.values,
  });

  final String x;
  final num value;
  final Map<String, num> values;

  factory AnalyticsBucket.fromJson(Map<String, dynamic> json) {
    final nested = (json['values'] as Map?)?.cast<String, dynamic>();
    return AnalyticsBucket(
      x: json['x'] as String? ?? notRecorded,
      value: (json['value'] as num?) ?? 0,
      values: nested?.map((k, v) => MapEntry(k, (v as num?) ?? 0)) ?? const {},
    );
  }
}

class AnalyticsOutcome {
  const AnalyticsOutcome({
    required this.success,
    required this.failure,
    required this.successLabel,
    required this.failureLabel,
    required this.successPct,
    required this.failurePct,
  });

  final num success;
  final num failure;
  final String successLabel;
  final String failureLabel;
  final num successPct;
  final num failurePct;

  bool get hasData => success > 0 || failure > 0;

  static AnalyticsOutcome? fromJson(Object? raw) {
    if (raw is! Map) return null;
    return AnalyticsOutcome(
      success: (raw['success'] as num?) ?? 0,
      failure: (raw['failure'] as num?) ?? 0,
      successLabel: (raw['success_label'] as String?) ?? 'موفقیت',
      failureLabel: (raw['failure_label'] as String?) ?? 'شکست',
      successPct: (raw['success_pct'] as num?) ?? 0,
      failurePct: (raw['failure_pct'] as num?) ?? 0,
    );
  }
}

class AnalyticsResult {
  const AnalyticsResult({
    required this.datasetLabel,
    required this.xLabel,
    required this.seriesLabel,
    required this.metricLabel,
    required this.chartType,
    required this.columns,
    required this.buckets,
    required this.hasUnknown,
    required this.coveragePercent,
    this.metricPercent = false,
    this.insight,
    this.outcome,
  });

  final String datasetLabel;
  final String xLabel;
  final String? seriesLabel;
  final String metricLabel;

  /// area | bar | line | pie | donut | ranking | heatmap — از _chart_type بک‌اند
  final String chartType;
  final List<TableColumn> columns;
  final List<AnalyticsBucket> buckets;
  final bool hasUnknown;
  final int coveragePercent;

  /// معیار درصدی است (مثل «نرخ موفقیت (٪)») — محور و tooltip همان ٪ را
  /// می‌گیرند، نه جمع بی‌معنیِ درصدها.
  final bool metricPercent;

  /// جملهٔ دانش‌محور اختیاری (مثلاً از نظرسنجی آشنایی).
  final String? insight;

  /// خلاصهٔ موفقیت/شکست برای کارت نرخ موفقیت آشنایی.
  final AnalyticsOutcome? outcome;

  bool get isStacked => seriesLabel != null;
  bool get isEmpty => buckets.isEmpty;

  List<String> get seriesKeys =>
      columns.map((c) => c.key).toList(growable: false);

  static AnalyticsResult fromJson(Map<String, dynamic> json) => AnalyticsResult(
    datasetLabel: (json['dataset'] as Map?)?['label'] as String? ?? '',
    xLabel: (json['x'] as Map?)?['label'] as String? ?? '',
    seriesLabel: (json['series'] as Map?)?['label'] as String?,
    metricLabel: (json['metric'] as Map?)?['label'] as String? ?? '',
    chartType: json['chart_type'] as String? ?? 'bar',
    columns: _list(json['columns'], TableColumn.fromJson),
    buckets: _list(json['buckets'], AnalyticsBucket.fromJson),
    hasUnknown: json['has_unknown'] == true,
    coveragePercent: (json['data_coverage_percent'] as num?)?.toInt() ?? 0,
    metricPercent: (json['metric'] as Map?)?['percent'] == true,
    insight: (json['insight'] as String?)?.trim().isEmpty ?? true
        ? null
        : (json['insight'] as String).trim(),
    outcome: AnalyticsOutcome.fromJson(json['outcome']),
  );
}

/// آیتم ویت‌های متقاضی (source: customer).
///
/// هر بیلدر بک‌اند کلید خودش را دارد (دوره/آزمون/خبر/درخواست/استاف/فعالیت)،
/// پس اینجا همان کلیدهای واقعی خوانده می‌شوند و UI فقط title/subtitle/trailing
/// می‌بیند.
class CustomerListItem {
  const CustomerListItem({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.imagePath,
    required this.data,
    this.route,
  });

  final String key;
  final String title;
  final String subtitle;
  final String trailing;
  final String? imagePath;

  /// JSON خام همان رکورد — رندرکنندهٔ اختصاصی فیلد دامنه‌ای (قیمت، پیشرفت،
  /// رایگان بودن، نقش کادر) را از اینجا می‌خواند، نه از حدس روی متن.
  final Map<String, dynamic> data;

  /// مسیر واقعی GoRouter که سرور برای همین رکورد اعلام کرده؛ null یعنی کلیک ندارد.
  final String? route;

  static String _first(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value == null) continue;
      final text = value.toString();
      if (text.isEmpty) continue;
      // بک‌اند شمسی را ASCII می‌فرستد («1405/06/28»); نمایش سراسر برنامه فارسی است.
      return NumberHelper.toPersian(text);
    }
    return '';
  }

  static CustomerListItem fromJson(Map<String, dynamic> json) {
    final progress = (json['progress'] as num?)?.toDouble() ?? 0;
    // فقط کلیدهایی که بک‌اند مقدار انسانی‌شان را می‌سازد. status/kind/direction
    // کد دامنه‌اند (frontend حدس نمی‌زند) پس هرگز در عنوان فرعی نمی‌آیند.
    var subtitle = _first(json, const [
      'summary',
      'status_label',
      'role',
      'category',
      'description',
      'cta',
    ]);
    if (progress > 0) {
      final pct = '${NumberHelper.toPersian(progress.round())}٪';
      subtitle = subtitle.isEmpty ? pct : '$subtitle · $pct';
    }
    final title = _first(json, const ['title', 'name', 'label', 'other_name']);
    return CustomerListItem(
      key: (json['key'] ?? '').toString(),
      data: json,
      title: title.isEmpty ? notRecorded : title,
      subtitle: subtitle,
      trailing: _first(json, const [
        'jalali',
        'date',
        'deadline',
        'enrolled_at',
        'other_code',
        'case_number',
        'value',
        'cta',
      ]),
      imagePath:
          json['cover'] as String? ??
          json['image'] as String? ??
          json['avatar'] as String?,
      // مسیر باید عیناً push شود؛ تبدیل به رقم فارسی آن را می‌شکند.
      route: (json['route'] as String?)?.trim().isEmpty ?? true
          ? null
          : (json['route'] as String).trim(),
    );
  }
}

/// خروجی /customer/<key>/ — چهار شکل ممکن است: cards/items/staff/events.
/// رویدادها همان DashboardEvent اند تا رندرکنندهٔ تقویم و لیست جلسات دوباره
/// استفاده شود.
class CustomerPayload {
  const CustomerPayload({
    required this.rows,
    required this.events,
    required this.caseNumber,
    this.quickActions = const [],
    this.workflow,
    this.total,
    this.limit,
  });

  final List<CustomerListItem> rows;
  final List<DashboardEvent> events;
  final String caseNumber;

  /// میان‌برهای پایین کارت‌های KPI (پروفایل/کیف‌پول/پشتیبانی) — کارت نیستند.
  final List<CustomerListItem> quickActions;

  /// باکس «مسیر آشنایی شما» (ویت customer_workflow)؛ بی‌workflow
  /// یعنی سرور این ویت را اعلام نکرده — باکس ساخته نمی‌شود.
  final CustomerWorkflowStatus? workflow;

  /// «total/limit» ویت آزمون: کل رکورد در برابر تعداد نمایش‌داده‌شده.
  final int? total;
  final int? limit;

  /// سرور بیش از سقف را بریده است ⇒ «مشاهده همه» معنا دارد.
  bool get hasMore => total != null && limit != null && total! > limit!;

  bool get isEmpty => rows.isEmpty && events.isEmpty;

  static CustomerPayload fromJson(Map<String, dynamic> json) {
    final caseNumber = (json['case_number'] ?? '').toString();
    final raw = json['items'] ?? json['cards'] ?? json['staff'] ?? const [];
    final workflow = json['workflow'];
    return CustomerPayload(
      rows: _list(raw, CustomerListItem.fromJson),
      events: _list(json['events'], DashboardEvent.fromJson),
      caseNumber: caseNumber,
      quickActions: _list(json['quick_actions'], CustomerListItem.fromJson),
      workflow: workflow is Map
          ? CustomerWorkflowStatus.fromJson(workflow.cast<String, dynamic>())
          : null,
      total: (json['total'] as num?)?.toInt(),
      limit: (json['limit'] as num?)?.toInt(),
    );
  }
}

/// یک مرحله از فرآیند همسان‌گزینی — حالت فقط done/current/locked است؛
/// «تکمیل‌شدهٔ» ساختگی نمی‌آید، سرور گیت واقعی گردش‌کار را می‌فرستد.
class CustomerWorkflowStage {
  const CustomerWorkflowStage({
    required this.key,
    required this.title,
    required this.detail,
    required this.state,
    this.route,
    this.cta,
  });

  final String key;
  final String title;
  final String detail;
  final String state;
  final String? route;
  final String? cta;

  bool get isDone => state == 'done';
  bool get isCurrent => state == 'current';
  bool get isLocked => state == 'locked';

  factory CustomerWorkflowStage.fromJson(Map<String, dynamic> json) =>
      CustomerWorkflowStage(
        key: json['key'] as String? ?? '',
        title: (json['title'] as String? ?? '').toString(),
        detail: (json['detail'] as String? ?? '').toString(),
        state: json['state'] as String? ?? 'locked',
        route: (json['route'] as String?)?.trim().isEmpty ?? true
            ? null
            : (json['route'] as String).trim(),
        cta: (json['cta'] as String?)?.trim().isEmpty ?? true
            ? null
            : (json['cta'] as String).trim(),
      );
}

/// وضعیت کلی مسیر — درصد و شمارش و قدم بعدی را سرویس می‌فرستد؛ کلاینت
/// عدد نمی‌سازد و هیچ متنی روی مرحله‌ای که سرور نگفته نمی‌چسباند.
class CustomerWorkflowStatus {
  const CustomerWorkflowStatus({
    required this.percent,
    required this.doneCount,
    required this.totalCount,
    required this.stages,
    this.nextStep,
  });

  final int percent;
  final int doneCount;
  final int totalCount;
  final List<CustomerWorkflowStage> stages;

  /// نوار «قدم بعدی» — None یعنی همهٔ مراحلِ مسیرِ این پرونده تمام شده است.
  final CustomerWorkflowNextStep? nextStep;

  factory CustomerWorkflowStatus.fromJson(Map<String, dynamic> json) {
    final next = json['next_step'];
    return CustomerWorkflowStatus(
      percent: (json['percent'] as num?)?.toInt() ?? 0,
      doneCount: (json['done_count'] as num?)?.toInt() ?? 0,
      totalCount: (json['total_count'] as num?)?.toInt() ?? 0,
      stages: _list(json['stages'], CustomerWorkflowStage.fromJson),
      nextStep: next is Map
          ? CustomerWorkflowNextStep.fromJson(next.cast<String, dynamic>())
          : null,
    );
  }
}

/// قدم بعدیِ اعلام‌شدهٔ سرور: عنوانِ مرحلهٔ جاری + راهنمایش + اقدام.
/// بی‌route یعنی این مرحله برای متقاضی دکمه ندارد (کارِ کارکنان است).
class CustomerWorkflowNextStep {
  const CustomerWorkflowNextStep({
    required this.key,
    required this.title,
    required this.hint,
    this.actionLabel,
    this.actionRoute,
  });

  final String key;
  final String title;
  final String hint;
  final String? actionLabel;
  final String? actionRoute;

  bool get hasAction => (actionRoute ?? '').isNotEmpty;

  factory CustomerWorkflowNextStep.fromJson(Map<String, dynamic> json) {
    String? text(String field) {
      final value = (json[field] as String?)?.trim() ?? '';
      return value.isEmpty ? null : value;
    }

    return CustomerWorkflowNextStep(
      key: json['key'] as String? ?? '',
      title: (json['title'] as String? ?? '').toString(),
      hint: (json['hint'] as String? ?? '').toString(),
      actionLabel: text('action_label'),
      actionRoute: text('action_route'),
    );
  }
}

List<T> _list<T>(dynamic raw, T Function(Map<String, dynamic>) fromJson) =>
    (raw as List? ?? const [])
        .whereType<Map>()
        .map((e) => fromJson(e.cast<String, dynamic>()))
        .toList(growable: true);

/// آیتم «جمع‌بندی سریع» — کاشی جمله‌ای با عدد و رنگ هشدار.
class QuickInsightItem {
  const QuickInsightItem({
    required this.key,
    required this.title,
    required this.value,
    required this.valueKind,
    required this.detail,
    required this.tone,
    required this.periodLabel,
  });

  final String key;
  final String title;
  final int value;
  final String valueKind; // 'count' | 'percent'
  final String detail; // بدون رقم — اعداد فارسی کار کلاینت است
  final String tone; // 'info' | 'warning'
  final String periodLabel; // "در ماه جاری" یا "در بازهٔ انتخابی"

  factory QuickInsightItem.fromJson(Map<String, dynamic> json) =>
      QuickInsightItem(
        key: json['key'] as String? ?? '',
        title: json['title'] as String? ?? '',
        value: (json['value'] as num?)?.toInt() ?? 0,
        valueKind: json['value_kind'] as String? ?? 'count',
        detail: json['detail'] as String? ?? '',
        tone: json['tone'] as String? ?? 'info',
        periodLabel: json['period_label'] as String? ?? '',
      );
}

/// خروجی /insights/ — فقط قلم‌هایی که دادهٔشان واقعاً هست.
class QuickInsightsPayload {
  const QuickInsightsPayload({required this.items, required this.periodLabel});

  final List<QuickInsightItem> items;
  final String periodLabel;

  bool get isEmpty => items.isEmpty;

  factory QuickInsightsPayload.fromJson(Map<String, dynamic> json) =>
      QuickInsightsPayload(
        items: _list(json['items'], QuickInsightItem.fromJson),
        periodLabel: json['period_label'] as String? ?? '',
      );
}
