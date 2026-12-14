part of 'advanced_reports_dashboard_view.dart';

/// کاوشگر «تحلیل داده‌ها» — جدا از گزارش‌های بالا، با فیلترهای خودش بالای نمودار.
class _DataExplorerSection extends StatefulWidget {
  const _DataExplorerSection({
    this.regionId,
    this.centerId,
  });

  final int? regionId;
  final int? centerId;

  @override
  State<_DataExplorerSection> createState() => _DataExplorerSectionState();
}

class _DataExplorerSectionState extends State<_DataExplorerSection> {
  static const _key = 'analytics_explorer';

  CenterProvider? _center;
  int _loadGen = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final center = context.read<CenterProvider>();
    if (!identical(_center, center)) {
      _center?.removeListener(_ensure);
      _center = center;
      center.addListener(_ensure);
      WidgetsBinding.instance.addPostFrameCallback((_) => _ensure());
    }
  }

  @override
  void dispose() {
    _center?.removeListener(_ensure);
    super.dispose();
  }

  Future<void> _ensure() async {
    final center = _center;
    if (center == null || !mounted) return;
    final gen = ++_loadGen;
    await context.read<DashboardProvider>().ensureAnalyticsExplorer(
      centerId: center.centerId,
      regionId: center.regionId,
    );
    if (!mounted || gen != _loadGen) return;
  }

  DashboardWidgetDef? _defOf(DashboardProvider provider) {
    for (final w in provider.context?.widgets ?? const <DashboardWidgetDef>[]) {
      if (w.key == _key) return w;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final def = _defOf(provider);
    if (provider.contextLoading && !provider.hasContext) {
      return _GlassCard(
        child: SizedBox(
          height: 220,
          child: Center(
            child: CircularProgressIndicator(color: context.primary),
          ),
        ),
      );
    }
    if (def == null) {
      return const _LockedCard(
        title: 'تحلیل داده‌ها',
        message: 'کاوشگر تحلیلی برای این دسترسی فعال نیست.',
      );
    }

    final slot = provider.slot(_key);
    final filters = provider.context?.filters;
    final scope = provider.chartScope(_key);
    final catalog = provider.context?.analytics ?? const <AnalyticsDataset>[];
    final dataset = provider.datasetFor(_key);
    final selection = provider.analyticsOf(_key);
    final result = slot.as<AnalyticsResult>();
    // عین ChartFilterBar داشبورد: بر اساس regionSelectable/centerSelectable
    final showScopeFilters = filters != null &&
        (filters.regionSelectable || filters.centerSelectable);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.surface.withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.purpleColor.withValues(alpha: 0.16)),
        boxShadow: [
          BoxShadow(
            color: context.purpleColor.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardTitle(
              def.title.isEmpty ? 'تحلیل داده‌ها' : def.title,
              icon: Icons.insights_rounded,
              iconColor: context.purpleColor,
            ),
            const SizedBox(height: 4),
            Text(
              'برش دلخواه از داده‌های عملیاتی — مستقل از فیلتر گزارش‌های بالا',
              style: _ts(
                context,
                12.5,
                FontWeight.w600,
                context.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            _ExplorerFilterBar(
              widgetKey: _key,
              filters: filters,
              scope: scope,
              centers: _centersForExplorer(
                provider.centerOptions,
                scope.regionId,
              ),
              catalog: catalog,
              dataset: dataset,
              selection: selection,
              showScopeFilters: showScopeFilters,
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: _chartHeight(result),
              child: _explorerBody(provider, slot, result),
            ),
          ],
        ),
      ),
    );
  }

  double _chartHeight(AnalyticsResult? result) {
    if (result == null || result.isEmpty) return 300;
    // استان و هر ترکیب سری‌دار روی استان → همیشه نقشه
    if (_isProvinceAxis(result)) {
      return result.isStacked ? 480.0 : 420.0;
    }
    if (result.isStacked && result.buckets.length > 8) {
      return (120.0 + result.buckets.length * 36.0).clamp(360.0, 720.0);
    }
    if (result.chartType == 'pie' || result.chartType == 'donut') return 320;
    return 300;
  }

  Widget _explorerBody(
    DashboardProvider provider,
    WidgetSlot slot,
    AnalyticsResult? result,
  ) {
    if (slot.isLoading || slot.status == SlotStatus.idle) {
      return Center(child: CircularProgressIndicator(color: context.primary));
    }
    if (slot.hasError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              slot.error.isEmpty ? 'بارگذاری نمودار ناموفق بود.' : slot.error,
              textAlign: TextAlign.center,
              style: _ts(context, 13, FontWeight.w700),
            ),
            TextButton(
              onPressed: () => provider.retry(_key),
              child: Text(
                'تلاش دوباره',
                style: _ts(context, 13, FontWeight.w800, context.primary),
              ),
            ),
          ],
        ),
      );
    }
    if (result == null || result.isEmpty) {
      return const _EmptyNote('داده‌ای برای این ترکیب نیست');
    }
    return _AnalyticsBody(
      result: result,
      colors: _seriesPalette(context),
    );
  }
}

List<DashboardScopeOption> _centersForExplorer(
  List<DashboardScopeOption> centers,
  int? regionId,
) {
  if (regionId == null || regionId <= 0) return centers;
  // اگر برای این موسسه مرکزی نباشد، لیست خالی برگردان تا فیلتر مخفی شود
  return [
    for (final c in centers)
      if (c.regionId == regionId) c,
  ];
}

/// فیلتر کاوشگر — همان استایل دراپ‌داون ردیفی فیلتر گزارش‌های بالا.
class _ExplorerFilterBar extends StatelessWidget {
  const _ExplorerFilterBar({
    required this.widgetKey,
    required this.filters,
    required this.scope,
    required this.centers,
    required this.catalog,
    required this.dataset,
    required this.selection,
    required this.showScopeFilters,
  });

  final String widgetKey;
  final DashboardFilters? filters;
  final ({int? regionId, int? centerId}) scope;
  final List<DashboardScopeOption> centers;
  final List<AnalyticsDataset> catalog;
  final AnalyticsDataset? dataset;
  final AnalyticsSelection selection;
  final bool showScopeFilters;

  @override
  Widget build(BuildContext context) {
    final provider = context.read<DashboardProvider>();
    final regions = filters?.regions ?? const <DashboardScopeOption>[];
    final showRegion =
        showScopeFilters && (filters?.regionSelectable ?? false) && regions.isNotEmpty;
    final showCenter =
        showScopeFilters && (filters?.centerSelectable ?? false) && centers.isNotEmpty;

    final xItems = <(String, String)>[];
    final seriesItems = <(String, String)>[];
    final metricItems = <(String, String)>[];
    final ds = dataset;
    if (ds != null) {
      for (final d in ds.dimensions) {
        if (d.key != selection.series &&
            ds.allowsSeries(d.key, selection.series)) {
          xItems.add((d.key, d.label));
        }
      }
      // همان whitelist سرور (seriesFor) — نه فیلتر دستی ناقص
      for (final d in ds.seriesFor(selection.x)) {
        seriesItems.add((d.key, d.label));
      }
      for (final m in ds.metrics) {
        metricItems.add((m.key, m.label));
      }
    }

    // Dropdown با value خالی مشکل‌ساز است؛ برای «بدون سری» sentinel می‌گذاریم.
    const noneSeries = '__none__';

    final fields = <Widget>[
      if (showRegion)
        _FilterField<int>(
          label: 'موسسه',
          value: scope.regionId ?? 0,
          items: [
            (0, 'همه موسسه‌ها'),
            for (final r in regions) (r.id, r.name),
          ],
          onChanged: (v) {
            if (v == null || v <= 0) {
              provider.setChartScope(
                widgetKey,
                clearRegion: true,
                clearCenter: true,
              );
            } else if (regions.any((r) => r.id == v)) {
              provider.setChartScope(
                widgetKey,
                regionId: v,
                clearCenter: true,
              );
            }
          },
        ),
      if (showCenter)
        _FilterField<int>(
          label: 'مرکز',
          value: scope.centerId ?? 0,
          items: [
            (0, 'بدون فیلتر مرکز'),
            for (final c in centers) (c.id, c.name),
          ],
          onChanged: (v) {
            if (v == null || v <= 0) {
              provider.setChartScope(widgetKey, clearCenter: true);
            } else if (centers.any((c) => c.id == v)) {
              provider.setChartScope(widgetKey, centerId: v);
            }
          },
        ),
      if (catalog.length > 1)
        _FilterField<String>(
          label: 'مجموعه داده',
          value: selection.dataset,
          items: [for (final d in catalog) (d.key, d.label)],
          onChanged: (value) {
            if (value != null) {
              provider.setAnalytics(widgetKey, dataset: value);
            }
          },
        ),
      if (xItems.isNotEmpty)
        _FilterField<String>(
          label: 'محور نمودار',
          value: selection.x,
          items: xItems,
          onChanged: (value) {
            if (value != null && value.isNotEmpty) {
              provider.setAnalytics(widgetKey, x: value);
            }
          },
        ),
      if (seriesItems.isNotEmpty || selection.series.isNotEmpty)
        _FilterField<String>(
          label: 'سری',
          value: selection.series.isEmpty ? noneSeries : selection.series,
          items: [
            (noneSeries, 'بدون سری'),
            ...seriesItems,
          ],
          onChanged: (value) {
            final series =
                (value == null || value == noneSeries) ? '' : value;
            provider.setAnalytics(widgetKey, series: series);
          },
        ),
      if (metricItems.length > 1)
        _FilterField<String>(
          label: 'معیار',
          value: selection.metric,
          items: metricItems,
          onChanged: (value) {
            if (value != null && value.isNotEmpty) {
              provider.setAnalytics(widgetKey, metric: value);
            }
          },
        ),
    ];

    if (fields.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 980) {
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              for (final field in fields.reversed)
                SizedBox(width: 200, child: field),
            ],
          );
        }
        final shown = fields.reversed.toList(growable: false);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < shown.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(child: shown[i]),
            ],
          ],
        );
      },
    );
  }
}
