// lib/app/providers/dashboard_provider.dart
//
// وضعیت داشبورد داینامیک.
//
// قاعدهٔ معماری: /context/ فقط می‌گوید «چه رندر شود»؛ authority واقعی همان
// endpoint هر ویت است. پس هر ویت مستقل بارگذاری (lazy) می‌شود و با تغییر
// فیلترها فقط همان‌ها دوباره بارگذاری می‌شوند — نه یک درخواست بزرگ.
//
// «دامنهٔ مؤثر» = سازمانی ∩ Permission ∩ Capability ∩ Assignment و همین‌جا
// ساخته نمی‌شود؛ سرور می‌سازد. Provider فقط ادعای دامنه (center_id/region_id)
// را از گزینه‌هایی که سرور خودش در context اعلام کرده برمی‌دارد.

import 'package:flutter/foundation.dart';

import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/dashboard_service.dart';

enum SlotStatus { idle, loading, ready, error }

class WidgetSlot {
  const WidgetSlot({
    this.status = SlotStatus.idle,
    this.data,
    this.error = '',
    this.allowed = const {},
  });

  final SlotStatus status;
  final Object? data;
  final String error;

  /// برای خطای «ترکیب مجاز نیست»: {"dimensions": [...]} / {"metrics": [...]}
  final Map<String, dynamic> allowed;

  bool get isLoading => status == SlotStatus.loading;
  bool get hasError => status == SlotStatus.error;

  T? as<T>() => data is T ? data as T : null;
}

class DashboardProvider extends ChangeNotifier {
  DashboardProvider({DashboardService? service})
    : _service = service ?? DashboardService();

  final DashboardService _service;

  DashboardContextModel? _context;
  SlotStatus _contextStatus = SlotStatus.idle;
  String _contextError = '';

  final Map<String, WidgetSlot> _slots = {};
  final Map<String, int> _pages = {};
  final Map<String, String> _searches = {};
  final Map<String, Map<String, String>> _widgetFilters = {};
  final Map<String, AnalyticsSelection> _analytics = {};

  /// دامنهٔ اختصاصی هر widget تحلیلی — طبق درخواست: «برای هر نمودار باید یک
  /// فیلتر مرکز و منطقه باشه نه یکی اون بالا که کل نمودارها رو تغییر بده».
  /// کلید = widget key، مقدار = (regionId, centerId) مختص همون widget.
  final Map<String, ({int? regionId, int? centerId})> _chartScopes = {};

  /// بارگذاری جاری هر ویت و «یک بار دیگر» — تا انتخابِ تازه هرگز پشت یک
  /// درخواست در جریان گم نشود.
  final Map<String, bool> _loading = {};
  final Map<String, bool> _again = {};

  String _dateFrom = '';
  String _dateTo = '';

  /// تنگ‌کردن نمایشی داخل دامنهٔ فعال (هیچ‌وقت گسترش دامنه نمی‌دهد).
  int? _viewCenterId;
  String _viewCenterName = '';
  int? _viewRegionId;
  String _viewRegionName = '';

  /// بعد از تغییر منطقه، گزینه‌های مرکز از /centers/ همان دامنه خوانده می‌شود؛
  /// null یعنی هنوز فهرست خودِ context معتبر است.
  List<DashboardScopeOption>? _cascadeCenters;

  /// حالت پراکندگی نقشه: residence | birth — فقط روی ویت map_regions اثر دارد.
  String _mapGeoMode = 'residence';

  DashboardContextModel? get context => _context;
  String get mapGeoMode => _mapGeoMode;
  bool get contextLoading => _contextStatus == SlotStatus.loading;
  String get contextError => _contextError;
  bool get hasContext => _context != null;

  int get centerId => _viewCenterId ?? _context?.activeContext.centerId ?? -1;
  int get regionId => _viewRegionId ?? _context?.activeContext.regionId ?? -1;
  String get scopeLabel {
    if (_viewCenterId != null) return _viewCenterName;
    if (_viewRegionId != null) return _viewRegionName;
    return _context?.activeContext.label ?? '—';
  }

  String get scopeMode {
    if (_viewCenterId != null) return 'center';
    if (_viewRegionId != null) return 'region';
    return _context?.activeContext.scope ?? '';
  }

  String get dateFrom => _dateFrom;
  String get dateTo => _dateTo;
  bool get isNarrowedToCenter => _viewCenterId != null;
  bool get isNarrowedToRegion => _viewRegionId != null;
  int? get viewRegionId => _viewRegionId;

  /// فهرست مرکزِ قابل‌انتخاب: بعد از تغییر منطقه همان چیزی که سرور برمی‌گرداند.
  List<DashboardScopeOption> get centerOptions =>
      _cascadeCenters ?? _context?.filters.centers ?? const [];

  List<DashboardWidgetDef> widgetsIn(String section) =>
      _context?.inSection(section) ?? const [];

  // ------------------------------------------------------------------ context

  Future<void> load({
    int centerId = -1,
    int regionId = -1,
    bool force = false,
  }) async {
    if (_contextStatus == SlotStatus.loading) return;
    final sameClaim =
        _context != null &&
        _context!.activeContext.centerId == centerId &&
        _context!.activeContext.regionId == regionId;
    if (_context != null && sameClaim && !force) {
      await refreshAll();
      return;
    }
    _contextStatus = SlotStatus.loading;
    _contextError = '';
    notifyListeners();
    try {
      _context = await _service.fetchContext(
        centerId: centerId,
        regionId: regionId,
      );
      _cascadeCenters = null;
      _contextStatus = SlotStatus.ready;
    } on DashboardApiException catch (e) {
      _contextStatus = SlotStatus.error;
      _contextError = e.message;
    }
    notifyListeners();
    if (_contextStatus == SlotStatus.ready) {
      await _loadAllWidgets();
    }
  }

  /// برای گزارش‌گیری پیشرفته: فقط زمینه + کاوشگر «تحلیل داده‌ها»
  /// (بدون بارگذاری همهٔ ویت‌های داشبورد قدیمی).
  Future<void> ensureAnalyticsExplorer({
    int centerId = -1,
    int regionId = -1,
  }) async {
    const key = 'analytics_explorer';
    final sameClaim =
        _context != null &&
        _context!.activeContext.centerId == centerId &&
        _context!.activeContext.regionId == regionId;
    if (!sameClaim) {
      if (_contextStatus == SlotStatus.loading) return;
      _contextStatus = SlotStatus.loading;
      _contextError = '';
      notifyListeners();
      try {
        _context = await _service.fetchContext(
          centerId: centerId,
          regionId: regionId,
        );
        _cascadeCenters = null;
        _slots.clear();
        _analytics.clear();
        _chartScopes.clear();
        _contextStatus = SlotStatus.ready;
      } on DashboardApiException catch (e) {
        _contextStatus = SlotStatus.error;
        _contextError = e.message;
        notifyListeners();
        return;
      }
      notifyListeners();
    }
    if (_defFor(key) == null) {
      notifyListeners();
      return;
    }
    await loadWidget(key);
  }

  /// جابه‌جایی بین دامنه‌های اعلام‌شده توسط سرور (global/region/center).
  Future<void> switchContext(DashboardContextOption option) async {
    _context = null;
    _slots.clear();
    _pages.clear();
    _searches.clear();
    _widgetFilters.clear();
    _analytics.clear();
    _chartScopes.clear();
    _viewCenterId = null;
    _viewCenterName = '';
    _viewRegionId = null;
    _viewRegionName = '';
    _cascadeCenters = null;
    _mapGeoMode = 'residence';
    notifyListeners();
    await load(centerId: option.centerId, regionId: option.regionId);
  }

  /// تغییر حالت جغرافیایی نقشه (محل سکونت / محل تولد).
  Future<void> setMapGeoMode(String mode) async {
    final next = mode == 'birth' ? 'birth' : 'residence';
    if (_mapGeoMode == next) return;
    _mapGeoMode = next;
    notifyListeners();
    await loadWidget('map_regions');
  }

  // ------------------------------------------------------------------ filters

  Future<void> setDateRange({required String from, required String to}) async {
    if (_dateFrom == from && _dateTo == to) return;
    _dateFrom = from;
    _dateTo = to;
    notifyListeners();
    await refreshAll();
  }

  /// فقط مراکزی که سرور در دامنهٔ فعلی مجاز دانسته انتخاب می‌شوند.
  Future<void> narrowToCenter(int id) async {
    final options = centerOptions;
    final match = options.where((c) => c.id == id);
    if (match.isEmpty) return;
    if (_viewCenterId == id) return;
    _viewCenterId = id;
    _viewCenterName = match.first.name;
    notifyListeners();
    await refreshAll();
  }

  Future<void> clearCenterNarrowing() async {
    if (_viewCenterId == null) return;
    _viewCenterId = null;
    _viewCenterName = '';
    notifyListeners();
    await refreshAll();
  }

  /// بازگشت به دامنهٔ کاملِ فعال؛ حذف منطقه، انتخاب مرکز را هم با خود می‌برد.
  Future<void> clearNarrowing() async {
    if (_viewRegionId != null) {
      await selectRegion(null);
      return;
    }
    await clearCenterNarrowing();
  }

  /// فیلتر منطقه، داخل همان دامنهٔ اعلام‌شده؛ `null` یعنی بازگشت به منطقهٔ دامنه.
  /// Cascade: انتخاب مرکز بی‌اعتبار می‌شود و فهرست مراکز از سرور تازه خوانده
  /// می‌شود — کلاینت مرکز را حدس نمی‌زند.
  Future<void> selectRegion(int? id) async {
    if (_viewRegionId == id) return;
    final declared =
        _context?.filters.regions ?? const <DashboardScopeOption>[];
    if (id != null && !declared.any((r) => r.id == id)) return;

    _viewRegionId = id;
    _viewRegionName = id == null
        ? ''
        : declared.firstWhere((r) => r.id == id).name;
    _viewCenterId = null;
    _viewCenterName = '';
    if (id == null) {
      _cascadeCenters = null;
    } else {
      try {
        _cascadeCenters = await _service.fetchCenters(globalQuery);
      } on DashboardApiException {
        // سرور فهرست تازه نداد ⇒ هیچ مرکزی پیشنهاد نمی‌شود، فهرست کهنه نه.
        _cascadeCenters = const [];
      }
    }
    notifyListeners();
    await refreshAll();
  }

  Map<String, String> get globalQuery => {
    'center_id': '$centerId',
    'region_id': '$regionId',
    if (_dateFrom.isNotEmpty) 'date_from': _dateFrom,
    if (_dateTo.isNotEmpty) 'date_to': _dateTo,
  };

  // ---------------------------------------------------- per-chart scope

  /// دامنهٔ فعلی یک widget خاص. مقدار null یعنی از دامنهٔ سراسری provider
  /// استفاده کن (globalQuery).
  ({int? regionId, int? centerId}) chartScope(String widgetKey) =>
      _chartScopes[widgetKey] ?? (regionId: null, centerId: null);

  /// تنظیم دامنهٔ یک widget خاص.
  /// برای پاک‌کردن صریح از `clearRegion` / `clearCenter` استفاده کن
  /// (چون `null` به‌معنی «همان مقدار قبلی» است تا API قبلی نشکند).
  /// با تغییر منطقه، مرکز ریست می‌شود.
  Future<void> setChartScope(
    String widgetKey, {
    int? regionId,
    int? centerId,
    bool clearRegion = false,
    bool clearCenter = false,
  }) async {
    final current = chartScope(widgetKey);
    final nextRegion =
        clearRegion ? null : (regionId ?? current.regionId);
    final nextCenter = clearRegion
        ? null
        : (clearCenter ? null : (centerId ?? current.centerId));
    if (nextRegion == current.regionId && nextCenter == current.centerId) {
      return;
    }
    if (nextRegion == null && nextCenter == null) {
      _chartScopes.remove(widgetKey);
    } else {
      _chartScopes[widgetKey] = (regionId: nextRegion, centerId: nextCenter);
    }
    notifyListeners();
    await loadWidget(widgetKey);
  }

  /// پاک کردن دامنهٔ اختصاصی این widget (برگشت به دامنهٔ سراسری).
  Future<void> clearChartScope(String widgetKey) async {
    if (!_chartScopes.containsKey(widgetKey)) return;
    _chartScopes.remove(widgetKey);
    notifyListeners();
    await loadWidget(widgetKey);
  }

  // ------------------------------------------------------------------- widgets

  WidgetSlot slot(String key) => _slots[key] ?? const WidgetSlot();

  Future<void> loadWidget(String key) async {
    final def = _defFor(key);
    if (def == null || !_hasEndpoint(def)) return;
    // درخواستِ در جریان را با درخواست تازه جایگزین نمی‌کنیم (دو درخواست هم‌زمان
    // بی‌مورد است) ولی آن را دور هم نمی‌ریزیم: تازه‌ترین انتخاب باید برنده شود،
    // وگرنه کارت روی خطای درخواست قبلی می‌ماند در حالی که درراپ‌ها عوض شده‌اند.
    if (_loading.containsKey(key)) {
      _again[key] = true;
      return;
    }
    _loading[key] = true;
    try {
      do {
        _again.remove(key);
        // بدون notify روی loading — هر ویت دو بار کل داشبورد را
        // (چارت‌ها + جداول) دوباره نمی‌چیند؛ فقط نتیجه را اعلام می‌کنیم.
        _slots[key] = const WidgetSlot(status: SlotStatus.loading);
        try {
          _slots[key] = WidgetSlot(
            status: SlotStatus.ready,
            data: await _fetchFor(def),
          );
        } on DashboardApiException catch (e) {
          _slots[key] = WidgetSlot(
            status: SlotStatus.error,
            error: e.message,
            allowed: e.allowed,
          );
        } catch (e) {
          _slots[key] = WidgetSlot(
            status: SlotStatus.error,
            error: e.toString(),
          );
        }
        notifyListeners();
      } while (_again[key] == true);
    } finally {
      _loading.remove(key);
      _again.remove(key);
    }
  }

  Future<void> retry(String key) => loadWidget(key);

  Future<void> refreshAll() async {
    final keys = _slots.keys.toList(growable: false);
    await Future.wait(keys.map(loadWidget));
  }

  Future<void> _loadAllWidgets() async {
    final defs = (_context?.widgets ?? const <DashboardWidgetDef>[]).where(
      _hasEndpoint,
    );
    await Future.wait(defs.map((d) => loadWidget(d.key)));
  }

  /// ویت‌های بدون endpoint (hero/quick actions) از خود context رندر می‌شوند.
  static bool _hasEndpoint(DashboardWidgetDef def) => const {
    'summary',
    'table',
    'analytics',
    'calendar',
    'activity',
    'map',
    'customer',
    'insights',
  }.contains(def.source);

  Future<Object?> _fetchFor(DashboardWidgetDef def) {
    final query = _queryFor(def);
    switch (def.source) {
      // ویت متقاضی: بی‌کوئری؛ هویت فقط از توکن مشتری است و فیلترهای سراسری
      // (دامنه/تاریخ) ابزار کارمندند.
      case 'customer':
        return _service.fetchCustomerWidget(def.key);
      case 'summary':
        return _service.fetchKpis(def.key, query);
      case 'table':
        return _service.fetchTable(
          def.key,
          query,
          page: _pages[def.key] ?? 1,
          search: def.filter('search') == null ? null : _searches[def.key],
        );
      case 'calendar':
        return _service.fetchSessions(def.key, query);
      case 'activity':
        return _service.fetchActivity(
          def.key,
          query,
          page: _pages[def.key] ?? 1,
        );
      case 'map':
        return _service.fetchMap({...query, 'geo': _mapGeoMode});
      case 'insights':
        return _service.fetchInsights(query);
      case 'analytics':
        final s = analyticsOf(def.key);
        // `widget` لازم است: فیلترهای همین ویت (مثلاً «جانب ردکننده») در
        // رجیستری به همان کلید بسته شده‌اند؛ بی‌کلید، سرور آن‌ها را فیلترِ
        // کاوشگر می‌داند و ۴۰۰ می‌دهد.
        return _service.fetchAnalytics(
          dataset: s.dataset,
          x: s.x,
          series: s.series.isEmpty ? null : s.series,
          metric: s.metric.isEmpty ? null : s.metric,
          query: {...query, 'widget': def.key},
        );
      default:
        return Future.value(null);
    }
  }

  /// ادعای دامنه + بازهٔ تاریخ + فیلترهای همان ویت. فیلتری که رجیستری برای این
  /// ویت اعلام نکرده فرستاده نمی‌شود؛ کلاینت دامنه را گسترش نمی‌دهد.
  ///
  /// اگر این ویت scope اختصاصی (per-chart) داشته باشد، center_id/region_id
  /// سراسری با آن override می‌شود — بقیهٔ query paramها دست‌نخورده می‌مانند.
  Map<String, String> _queryFor(DashboardWidgetDef def) {
    final query = Map<String, String>.from(globalQuery);
    final scope = _chartScopes[def.key];
    if (scope != null) {
      if (scope.centerId != null) {
        query['center_id'] = '${scope.centerId}';
        query['region_id'] = '-1';
      } else if (scope.regionId != null) {
        query['region_id'] = '${scope.regionId}';
        query['center_id'] = '-1';
      }
    }
    for (final filter in def.filters) {
      final value = _widgetFilters[def.key]?[filter.key] ?? '';
      if (value.isNotEmpty) query[filter.key] = value;
    }
    return query;
  }

  // ------------------------------------------------------------------ tables

  Future<void> setPage(String key, int page) async {
    if ((_pages[key] ?? 1) == page) return;
    _pages[key] = page;
    await loadWidget(key);
  }

  Future<void> setSearch(String key, String term) async {
    if ((_searches[key] ?? '') == term) return;
    _searches[key] = term;
    _pages[key] = 1;
    await loadWidget(key);
  }

  String widgetFilter(String widgetKey, String filterKey) =>
      _widgetFilters[widgetKey]?[filterKey] ?? '';

  /// فیلتر مخصوص همان ویت؛ فقط با کلید/مقداری که رجیستری همان ویت اعلام
  /// کرده فراخوانی می‌شود (UI گزینه‌های تازه نمی‌سازد).
  Future<void> setWidgetFilter(
    String widgetKey,
    String filterKey,
    String value,
  ) async {
    final current = _widgetFilters[widgetKey] ?? const <String, String>{};
    if ((current[filterKey] ?? '') == value) return;
    final next = Map<String, String>.from(current);
    if (value.isEmpty) {
      next.remove(filterKey);
    } else {
      next[filterKey] = value;
    }
    if (next.isEmpty) {
      _widgetFilters.remove(widgetKey);
    } else {
      _widgetFilters[widgetKey] = next;
    }
    _pages[widgetKey] = 1;
    notifyListeners();
    await loadWidget(widgetKey);
  }

  // ------------------------------------------------- analytics (swap verified)

  AnalyticsSelection analyticsOf(String key) =>
      _analytics[key] ?? _resolveSelection(key, const {});

  /// تغییر ترکیب؛ پذیرش/رد آن را فقط سرور تعیین می‌کند.
  Future<void> setAnalytics(
    String key, {
    String? dataset,
    String? x,
    String? series,
    String? metric,
  }) async {
    final current = analyticsOf(key);
    final switchesDataset = dataset != null && dataset != current.dataset;
    final override = switchesDataset
        ? {
            // تغییر دیتاست = بازنشانی ابعاد؛ ترکیب دیتاست قبلی معتبر نیست.
            'dataset': dataset,
            if (x != null) 'x': x,
            if (series != null) 'series': series,
            if (metric != null) 'metric': metric,
          }
        : {
            'dataset': current.dataset,
            'x': x ?? current.x,
            'series': series ?? current.series,
            'metric': metric ?? current.metric,
          };
    final next = _resolveSelection(key, override);
    if (next == current) return;
    _analytics[key] = next;
    await loadWidget(key);
  }

  /// دیتاست فعلی یک ویت تحلیلی — UI فقط ابعاد/معیارهای مجازِ همان دیتاست
  /// را پیشنهاد می‌دهد؛ پذیرش نهایی با سرور است.
  AnalyticsDataset? datasetFor(String key) =>
      _datasetByKey(analyticsOf(key).dataset);

  AnalyticsDataset? _datasetByKey(String key) {
    final catalog = _context?.analytics ?? const <AnalyticsDataset>[];
    if (catalog.isEmpty) return null;
    for (final ds in catalog) {
      if (ds.key == key) return ds;
    }
    return catalog.first;
  }

  /// پایه، پیش‌تنظیم رجیستریِ همان ویت است و انتخاب کاربر رویش می‌نشیند.
  /// کلاینت هیچ مقدار اعلام‌شده‌ای را سانسور نمی‌کند (پذیرش/رد با سرور است)؛
  /// فقط جای جزءِ **گفته‌نشده** را با default خودِ دیتاست پر می‌کند تا هرگز
  /// درخواستی با `x=` خالی بیرون نرود.
  ///
  /// تنها استثنا سِری است: ماتریس سازگاری را خودِ کاتالوگ اعلام کرده، پس
  /// ترکیبی که سرور حتماً ۴۰۰ می‌کند (پیش‌تنظیم رجیستری یا سِریِ مانده از
  /// محور قبلی) همین‌جا بی‌سری می‌شود و نمودار به‌جای خطا، تک‌بعدی می‌شود.
  AnalyticsSelection _resolveSelection(
    String key,
    Map<String, String> override,
  ) {
    final preset = {...?_defFor(key)?.analyticsPreset, ...override};
    final ds = _datasetByKey(preset['dataset'] ?? '');
    final x = _orElse(preset['x'], ds?.defaultX ?? '');
    final series = _orElse(preset['series'], '');
    return AnalyticsSelection(
      dataset: preset['dataset']?.trim().isNotEmpty ?? false
          ? preset['dataset']!.trim()
          : ds?.key ?? '',
      x: x,
      series: (ds == null || ds.allowsSeries(x, series)) ? series : '',
      metric: _orElse(preset['metric'], ds?.defaultMetric ?? ''),
    );
  }

  static String _orElse(String? wanted, String fallback) {
    final value = wanted?.trim() ?? '';
    return value.isEmpty ? fallback : value;
  }

  DashboardWidgetDef? _defFor(String key) {
    for (final d in _context?.widgets ?? const <DashboardWidgetDef>[]) {
      if (d.key == key) return d;
    }
    return null;
  }

  void reset() {
    _context = null;
    _contextStatus = SlotStatus.idle;
    _contextError = '';
    _slots.clear();
    _pages.clear();
    _searches.clear();
    _widgetFilters.clear();
    _analytics.clear();
    _chartScopes.clear();
    _viewCenterId = null;
    _viewCenterName = '';
    _viewRegionId = null;
    _viewRegionName = '';
    _cascadeCenters = null;
    _dateFrom = '';
    _dateTo = '';
    notifyListeners();
  }

  /// فقط برای تست: یک اسلات آماده را مستقیم می‌نشاند تا ویجت بدون شبکه رندر شود.
  @visibleForTesting
  void seedSlotForTest(String key, Object data) {
    _slots[key] = WidgetSlot(status: SlotStatus.ready, data: data);
  }
}

class AnalyticsSelection {
  const AnalyticsSelection({
    required this.dataset,
    required this.x,
    required this.series,
    required this.metric,
  });

  final String dataset;
  final String x;
  final String series;
  final String metric;

  @override
  bool operator ==(Object other) =>
      other is AnalyticsSelection &&
      other.dataset == dataset &&
      other.x == x &&
      other.series == series &&
      other.metric == metric;

  @override
  int get hashCode => Object.hash(dataset, x, series, metric);
}
