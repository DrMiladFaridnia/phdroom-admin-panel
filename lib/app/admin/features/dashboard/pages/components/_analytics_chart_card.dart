// lib/app/pages/dashboard/pages/_ecommerce_admin_dashboard/components/_analytics_chart_card.dart
//
// نمودار تحلیلی روی Semantic Layer بک‌اند.
//
// کلید دیتاست/بعد/سری/معیار هرگز در این فایل سخت‌کد نمی‌شود: فهرست گزینه‌ها
// از available_analytics (وایت‌لیست همان کاربر) می‌آید و خودِ ترکیب هم در
// سرور اعتبارسنجی می‌شود. نوع نمودار (line/bar/pie) را بک‌اند اعلام می‌کند.
//
// رسم نمودار به المان‌های خودِ همین داشبورد سپرده شده است (UserStatisticsPiChart
// و EarningReportChart تمپلیت)؛ این فایل فقط دادهٔ سرور را به ورودی آن‌ها
// تبدیل می‌کند و برای حالت «bar» همان آرای ظاهری را با BarChart می‌سازد.

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/dashboard_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_atmosphere.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_format.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_earning_report_chart.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_region_map_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_user_statistics_pi_chart.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_widget_states.dart';

/// پالت نمودار از تم داینامیک — با عوض‌شدن primary عوض می‌شود.
List<Color> chartPaletteOf(BuildContext context) {
  final p = context.palette;
  return [
    p.primary500,
    p.brandSecondary,
    p.cyan,
    p.orange,
    p.purple,
    p.feat,
    p.success,
    p.info,
    p.warning,
    p.pairActionColor,
  ];
}

/// سازگاری با فراخوانی‌های قدیمی — ترجیحاً `chartPaletteOf` استفاده شود.
List<Color> get chartPalette => const [
      AcnooAppColors.kPrimary600,
      AcnooAppColors.kWarning,
      AcnooAppColors.kSuccess,
      Color(0xFF6D3CE8),
      Color(0xFFF04444),
      Color(0xFF0FA9A9),
      Color(0xFFE300CD),
    ];

class DashboardAnalyticsChart extends StatelessWidget {
  const DashboardAnalyticsChart({
    super.key,
    required this.def,
    required this.result,
    this.forceHorizontal = false,
    this.showInsightStrip = true,
  });

  final DashboardWidgetDef def;
  final AnalyticsResult? result;
  final bool forceHorizontal;
  final bool showInsightStrip;

  @override
  Widget build(BuildContext context) {
    final data = result;
    if (data != null &&
        !data.isEmpty &&
        (data.chartType == 'pie' || data.chartType == 'donut') &&
        !_isProvinceAxis(data)) {
      // دو باکس جدا کنار هم — دونات | رتبهٔ میله‌ای (دیگر تو‌در‌تو نیست)
      return _SplitPieAndRank(def: def, result: data);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showInsightStrip && data != null && !data.isEmpty) ...[
          _ModernInsightStrip(result: data),
          const SizedBox(height: 12),
        ],
        Expanded(child: _buildChart(context, data)),
        if (data != null && !data.isEmpty) ...[
          const SizedBox(height: 10),
          _Footnote(result: data),
        ],
      ],
    );
  }

  Widget _buildChart(BuildContext context, AnalyticsResult? result) {
    final data = result;
    if (data == null) return const WidgetLoadingState();
    if (data.isEmpty) return WidgetEmptyState(
      title: def.title);
    if (_isProvinceAxis(data)) {
      return _ProvinceMapChart(result: data);
    }
    final palette = chartPalette;
    final type = data.chartType;
    final longLabels = data.buckets.any((b) => b.x.trim().length > 10);
    final manyBuckets = data.buckets.length >= 6;

    if (type == 'line' && !forceHorizontal) {
      return EarningReportChart(
        labels: [for (final b in data.buckets) b.x],
        series: _series(data, palette),
        curved: true,
        showDots: true,
        percent: data.metricPercent,
      );
    }
    // برچسب بلند / زیاد / اجباری → میلهٔ افقی (نه میلهٔ کج شلوغ)
    if (forceHorizontal || longLabels || (manyBuckets && !data.isStacked)) {
      return _HorizontalBarChart(result: data);
    }
    return _BarChart(result: data, palette: palette);
  }

  static bool _isProvinceAxis(AnalyticsResult data) {
    final x = data.xLabel;
    return x.contains('استان') ||
        x.contains('محل تولد') ||
        x.contains('محل سکونت');
  }

  static num _total(AnalyticsResult data) {
    var sum = 0;
    for (final b in data.buckets) {
      sum += b.value.round();
    }
    return sum;
  }
}

/// سری‌های نمودار: در حالت بدون سری یک خط، وگرنه به ازای هر ستونِ اعلام‌شده.
List<ChartSeries> _series(AnalyticsResult result, [List<Color>? palette]) {
  final colors = palette ?? chartPalette;
  if (!result.isStacked || result.columns.isEmpty) {
    return [
      ChartSeries(
        label: result.metricLabel,
        color: colors.first,
        values: [for (final b in result.buckets) b.value.toDouble()],
      ),
    ];
  }
  return [
    for (var i = 0; i < result.columns.length; i++)
      ChartSeries(
        label: result.columns[i].label,
        color: colors[i % colors.length],
        values: [
          for (final b in result.buckets)
            (b.values[result.columns[i].key] ?? 0).toDouble(),
        ],
      ),
  ];
}

// ============================================================
// 📌 انتخابگرها — سرِ کارت، فقط گزینه‌های اعلام‌شده توسط سرور
// ============================================================

/// ردیف درراپ‌های تمپلیت که در trailing هدر ShadowContainer نشانده می‌شود.
/// ارتفاع هدر ثابت است، پس گزینه‌ها افقی اسکرول می‌شوند.
class AnalyticsSelectors extends StatelessWidget {
  const AnalyticsSelectors({super.key, required this.def});

  final DashboardWidgetDef def;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final dataset = provider.datasetFor(def.key);
    if (dataset == null) return const SizedBox.shrink();
    final selection = provider.analyticsOf(def.key);
    final catalog = provider.context?.analytics ?? const <AnalyticsDataset>[];

    return SizedBox(
      height: 36,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (catalog.length > 1)
              _Dropdown(
                part: 'dataset',
                widgetKey: def.key,
                width: 150,
                value: selection.dataset,
                items: [for (final d in catalog) (d.key, d.label)],
                onChanged: (value) =>
                    provider.setAnalytics(def.key, dataset: value),
              ),
            _Dropdown(
              part: 'x',
              widgetKey: def.key,
              width: 140,
              value: selection.x,
              // بعدی که سری فعلی روی‌اش سازگار نیست پیشنهاد نمی‌شود (سرور
              // همان ترکیب را ۴۰۰ می‌کند)؛ سریِ فعلی هم که خودش محور است حذف.
              items: [
                for (final d in dataset.dimensions)
                  if (d.key != selection.series &&
                      dataset.allowsSeries(d.key, selection.series))
                    (d.key, d.label),
              ],
              onChanged: (value) => provider.setAnalytics(def.key, x: value),
            ),
            _Dropdown(
              part: 'series',
              widgetKey: def.key,
              width: 140,
              value: selection.series,
              emptyLabel: 'بدون سری',
              // فقط سری‌های سازگار با محورِ فعلی — همان ماتریسِ بک‌اند.
              items: [
                for (final d in dataset.seriesFor(selection.x))
                  (d.key, d.label),
              ],
              onChanged: (value) =>
                  provider.setAnalytics(def.key, series: value ?? ''),
            ),
            _Dropdown(
              part: 'metric',
              widgetKey: def.key,
              width: 140,
              value: selection.metric,
              items: [for (final m in dataset.metrics) (m.key, m.label)],
              onChanged: (value) =>
                  provider.setAnalytics(def.key, metric: value),
            ),
          ],
        ),
      ),
    );
  }
}

/// فیلتر تمپلیت (FilterDropdownButton) — همان دکمهٔ کشویی «گزارش درآمد».
class _Dropdown extends StatelessWidget {
  const _Dropdown({
    required this.part,
    required this.widgetKey,
    required this.width,
    required this.value,
    required this.items,
    required this.onChanged,
    this.emptyLabel,
  });

  final String part;
  final String widgetKey;
  final double width;
  final String value;
  final List<(String, String)> items;
  final void Function(String?) onChanged;
  final String? emptyLabel;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      // کلید با خودِ مقدار: اگر سرور یا انتخاب دیتاستِ تازه مقدار را عوض کرد،
      // درراپ همان را نشان می‌دهد، نه انتخاب کهنهٔ درونی خودش را.
      key: ValueKey('analytics-$part/$widgetKey=$value'),
      width: width,
      child: FilterDropdownButton<String>(
        value: value.isEmpty ? null : value,
        onChanged: onChanged,
        items: [
          if (emptyLabel != null)
            DropdownMenuItem<String>(value: null, child: Text(emptyLabel!)),
          for (final option in items)
            DropdownMenuItem(value: option.$1, child: Text(option.$2)),
        ],
      ),
    );
  }
}

// ============================================================
// 📌 کاوشگر «تحلیل داده‌ها» — فیلتر اول درراپ، بقیه انتخاب پایین نمودار
// ============================================================

/// فقط درراپ دیتاست (فیلتر اول) — بالای کارت می‌نشیند. بقیهٔ انتخاب‌گرها
/// (محور/سری/معیار) دیگر درراپ نیستند؛ پایین نمودار به‌صورت گزینهٔ انتخابی
/// نمایش داده می‌شوند (`AnalyticsOptionPills`).
class ExplorerDatasetSelector extends StatelessWidget {
  const ExplorerDatasetSelector({super.key, required this.def});

  final DashboardWidgetDef def;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final catalog = provider.context?.analytics ?? const <AnalyticsDataset>[];
    if (provider.datasetFor(def.key) == null || catalog.length <= 1) {
      return const SizedBox.shrink();
    }
    final selection = provider.analyticsOf(def.key);
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 10),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: _Dropdown(
          part: 'dataset',
          widgetKey: def.key,
          width: 150,
          value: selection.dataset,
          items: [for (final d in catalog) (d.key, d.label)],
          onChanged: (value) => provider.setAnalytics(def.key, dataset: value),
        ),
      ),
    );
  }
}

/// گزینه‌های محور/سری/معیار — پایین نمودار، با یک لمس عوض می‌شوند.
/// فهرست همان وایت‌لیست سرور است (کاتالوگ `/context/`)؛ پذیرش ترکیب نهایی
/// همچنان با سرور است و کلاینت هیچ کلید خامی نمی‌سازد.
class AnalyticsOptionPills extends StatelessWidget {
  const AnalyticsOptionPills({super.key, required this.def});

  final DashboardWidgetDef def;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final dataset = provider.datasetFor(def.key);
    if (dataset == null) return const SizedBox.shrink();
    final selection = provider.analyticsOf(def.key);

    // سریِ فعلی نمی‌تواند محور باشد و بالعکس (همان قاعدهٔ درراپ‌های قبلی)؛
    // محوری که سری فعلی روی‌اش سازگار نیست هم حذف می‌شود — سرور آن ترکیب را
    // ۴۰۰ می‌کند و کاتالوگ همان ماتریس را اعلام کرده است.
    final xItems = <(String, String)>[
      for (final d in dataset.dimensions)
        if (d.key != selection.series &&
            dataset.allowsSeries(d.key, selection.series))
          (d.key, d.label),
    ];
    final seriesItems = <(String, String)>[
      for (final d in dataset.dimensions)
        if (d.kind != 'time' &&
            d.key != selection.x &&
            dataset.allowsSeries(selection.x, d.key))
          (d.key, d.label),
    ];
    final metricItems = <(String, String)>[
      for (final m in dataset.metrics) (m.key, m.label),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // فیلتر خالی اصلاً ساخته نمی‌شود (قاعدهٔ UI).
        if (xItems.isNotEmpty)
          _PillGroup(
            label: 'محور نمودار',
            options: xItems,
            selected: selection.x,
            onSelected: (value) => provider.setAnalytics(def.key, x: value),
          ),
        if (seriesItems.isNotEmpty || selection.series.isNotEmpty)
          _PillGroup(
            label: 'سری',
            options: seriesItems,
            selected: selection.series,
            noneLabel: 'بدون سری',
            onSelected: (value) =>
                provider.setAnalytics(def.key, series: value),
          ),
        if (metricItems.length > 1)
          _PillGroup(
            label: 'معیار',
            options: metricItems,
            selected: selection.metric,
            onSelected: (value) =>
                provider.setAnalytics(def.key, metric: value),
          ),
      ],
    );
  }
}

class _PillGroup extends StatelessWidget {
  const _PillGroup({
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.noneLabel,
  });

  final String label;
  final List<(String, String)> options;
  final String selected;
  final void Function(String value) onSelected;
  final String? noneLabel;

  @override
  Widget build(BuildContext context) {
    if (options.isEmpty && noneLabel == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AdminText.ts(12, FontWeight.w700, AdminTokens.muted),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (noneLabel != null)
                _Pill(
                  label: noneLabel!,
                  selected: selected.isEmpty,
                  onTap: () => onSelected(''),
                ),
              for (final option in options)
                _Pill(
                  label: option.$2,
                  selected: option.$1 == selected,
                  onTap: () => onSelected(option.$1),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 14,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: selected ? AdminTokens.tealPale : AdminTokens.headerBg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AdminTokens.teal : AdminTokens.border,
            ),
          ),
          child: Text(
            label,
            style: AdminText.ts(
              12.5,
              selected ? FontWeight.w700 : FontWeight.w500,
              selected ? AdminTokens.teal : AdminTokens.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _Footnote extends StatelessWidget {
  const _Footnote({required this.result});

  final AnalyticsResult result;

  @override
  Widget build(BuildContext context) {
    final bits = <String>[
      result.datasetLabel,
      result.xLabel,
      if (result.seriesLabel != null) 'سری ${result.seriesLabel}',
      result.metricLabel,
    ];
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AdminTokens.headerBg.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AdminTokens.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, size: 14, color: AdminTokens.muted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              bits.join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AdminText.ts(11, FontWeight.w600, AdminTokens.muted),
            ),
          ),
        ],
      ),
    );
  }
}

/// دونات و رتبه — دو باکس مستقل کنار هم.
class _SplitPieAndRank extends StatelessWidget {
  const _SplitPieAndRank({required this.def, required this.result});

  final DashboardWidgetDef def;
  final AnalyticsResult result;

  @override
  Widget build(BuildContext context) {
    final palette = chartPalette;
    final pal = DashPalette.of(context);
    final donut = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: pal.hairline),
        boxShadow: DashTokens.softLift(context, palette.first),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [pal.wash(palette.first, 0.08), pal.card],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'ترکیب ${result.metricLabel}',
            style: AdminText.ts(13.5, FontWeight.w800, AdminTokens.ink),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: UserStatisticsPiChart(
              data: [
                for (var i = 0; i < result.buckets.length; i++)
                  PiChartData(
                    color: palette[i % palette.length],
                    label: result.buckets[i].x,
                    value: result.buckets[i].value.toDouble(),
                    sliceTitle: '',
                  ),
              ],
              centerValue: faNumber(
                result.buckets.fold<num>(0, (a, b) => a + b.value),
              ),
              centerLabel: result.metricLabel,
              showLegend: false,
            ),
          ),
        ],
      ),
    );

    final rank = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: pal.hairline),
        boxShadow: DashTokens.softLift(context, AdminTokens.orange),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [pal.wash(AdminTokens.orange, 0.08), pal.card],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'رتبه‌بندی جزئی',
            style: AdminText.ts(13.5, FontWeight.w800, AdminTokens.ink),
          ),
          const SizedBox(height: 8),
          _ModernInsightStrip(result: result),
          const SizedBox(height: 10),
          Expanded(child: _HorizontalBarChart(result: result)),
          const SizedBox(height: 6),
          _Footnote(result: result),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 640) {
          return Column(
            children: [
              SizedBox(height: 280, child: donut),
              const SizedBox(height: 12),
              SizedBox(height: 320, child: rank),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 5, child: donut),
            const SizedBox(width: 12),
            Expanded(flex: 5, child: rank),
          ],
        );
      },
    );
  }
}

/// نوار آماری مدرن بالای نمودار — جمع، اوج، میانگین.
class _ModernInsightStrip extends StatelessWidget {
  const _ModernInsightStrip({required this.result});

  final AnalyticsResult result;

  @override
  Widget build(BuildContext context) {
    final values = [for (final b in result.buckets) b.value.toDouble()];
    if (values.isEmpty) return const SizedBox.shrink();
    final sum = values.fold<double>(0, (a, b) => a + b);
    final maxV = values.reduce((a, b) => a > b ? a : b);
    final avg = sum / values.length;
    final peakLabel = result.buckets
        .firstWhere((b) => b.value.toDouble() == maxV)
        .x;
    final fmt = result.metricPercent
        ? (num v) => '${faNumber(v.round())}٪'
        : (num v) => faNumber(v.round());

    Widget cell(String label, String value, Color color, IconData icon) {
      return Container(
        padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 10, 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              color.withValues(alpha: 0.14),
              color.withValues(alpha: 0.04),
            ],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.28)),
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 14, color: Colors.white),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AdminText.ts(10.5, FontWeight.w600, AdminTokens.muted),
                  ),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AdminText.ts(13, FontWeight.w800, AdminTokens.ink),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, c) {
        final tight = c.maxWidth < 520;
        final kids = [
          cell('جمع', fmt(sum), AdminTokens.teal, Icons.functions_rounded),
          cell('میانگین', fmt(avg), AdminTokens.blue, Icons.ssid_chart_rounded),
          cell(
            'اوج · $peakLabel',
            fmt(maxV),
            AdminTokens.orange,
            Icons.trending_up_rounded,
          ),
        ];
        if (tight) {
          return Column(
            children: [
              for (var i = 0; i < kids.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                kids[i],
              ],
            ],
          );
        }
        return Row(
          children: [
            for (var i = 0; i < kids.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: kids[i]),
            ],
          ],
        );
      },
    );
  }
}

// ============================================================
// 📌 میله‌ای — همان آرای تمپلیت (خط‌چینی افقی + راهنمای Indicator)
// ============================================================

class _BarChart extends StatelessWidget {
  const _BarChart({required this.result, required this.palette});

  final AnalyticsResult result;
  final List<Color> palette;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final groups = _series(result, palette);
    final labels = [for (final b in result.buckets) b.x];
    final maxY = _maxY(groups);
    // عرض ثابت هر گروه تا میله‌ها پخش و لاغر نشوند.
    final rodWidth = groups.length > 4
        ? 14.0
        : (groups.length > 1 ? 20.0 : 36.0);
    final groupWidth = 36.0 + groups.length * (rodWidth + 4);
    // حداقل عرض هر دسته تا برچسب‌ها خوانا بمانند.
    final perLabel = groupWidth.clamp(72.0, 140.0);
    final neededWidth = labels.length * perLabel + 56;
    final chart = BarChart(
      BarChartData(
        maxY: maxY <= 0 ? 1 : maxY,
        groupsSpace: 14,
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final label = labels[group.x.toInt()];
              final seriesLabel = groups.length > 1
                  ? groups[rodIndex].label
                  : result.metricLabel;
              final value = result.metricPercent
                  ? '${faNumber(rod.toY)}٪'
                  : faNumber(rod.toY);
              return BarTooltipItem(
                '$label\n$seriesLabel: $value',
                AdminText.ts(11, FontWeight.w600, Colors.white),
              );
            },
          ),
        ),
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => FlLine(
            color: theme.colorScheme.outline.withValues(alpha: 0.45),
            dashArray: const [8, 4],
          ),
        ),
        titlesData: _chartTitles(
          labels,
          percent: result.metricPercent,
          // هرگز برچسب کج — اگر جا نشود اسکرول افقی کافی است
          rotate: false,
        ),
        // spaceAround بهتر از spaceEvenly برای تعداد کم دسته است.
        alignment: labels.length <= 3
            ? BarChartAlignment.spaceAround
            : BarChartAlignment.spaceEvenly,
        barGroups: [
          for (var i = 0; i < result.buckets.length; i++)
            BarChartGroupData(
              x: i,
              barsSpace: 3,
              barRods: [
                for (var s = 0; s < groups.length; s++)
                  BarChartRodData(
                    toY: groups[s].values[i],
                    width: rodWidth,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(10),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        groups[s].color.withValues(alpha: 0.55),
                        groups[s].color,
                      ],
                    ),
                    backDrawRodData: BackgroundBarChartRodData(
                      show: true,
                      toY: maxY <= 0 ? 1 : maxY,
                      color: groups[s].color.withValues(alpha: 0.08),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (groups.length > 1)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 10),
            child: Wrap(
              spacing: 14,
              runSpacing: 4,
              children: [
                for (final g in groups) Indicator(color: g.color, text: g.label),
              ],
            ),
          ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // اگر دسته کم است، عرض را به اندازهٔ لازم محدود کن تا میله‌ها
              // وسط بوم خالی پخش نشوند؛ اگر زیاد است اسکرول افقی.
              final width = neededWidth < constraints.maxWidth
                  ? (labels.length <= 4
                      ? neededWidth.clamp(220.0, constraints.maxWidth)
                      : constraints.maxWidth)
                  : neededWidth.clamp(constraints.maxWidth, 2800.0);
              final body = SizedBox(width: width, child: chart);
              if (width <= constraints.maxWidth) {
                return Align(
                  alignment: AlignmentDirectional.center,
                  child: body,
                );
              }
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: body,
              );
            },
          ),
        ),
      ],
    );
  }
}

const _provinceNames = [
  'آذربایجان شرقی', 'آذربایجان غربی', 'اردبیل', 'اصفهان', 'البرز', 'ایلام',
  'بوشهر', 'تهران', 'چهارمحال و بختیاری', 'خراسان جنوبی', 'خراسان رضوی',
  'خراسان شمالی', 'خوزستان', 'زنجان', 'سمنان', 'سیستان و بلوچستان', 'فارس',
  'قزوین', 'قم', 'کردستان', 'کرمان', 'کرمانشاه', 'کهگیلویه و بویراحمد',
  'گلستان', 'گیلان', 'لرستان', 'مازندران', 'مرکزی', 'هرمزگان', 'همدان', 'یزد',
];

/// نام سطل را به `name_fa` فایل نقشه نزدیک می‌کند (محل سکونت و تولد هر دو).
String _provinceShapeName(String raw) {
  var text = raw.trim();
  text = text.replaceAll('استان', '').replaceAll('، ایران', '').trim();
  for (final name in _provinceNames) {
    if (text == name || text.contains(name)) return name;
  }
  return text;
}

/// نقشهٔ ایران وقتی محور استان / محل سکونت / محل تولد است.
class _ProvinceMapChart extends StatelessWidget {
  const _ProvinceMapChart({required this.result});

  final AnalyticsResult result;

  @override
  Widget build(BuildContext context) {
    return IranProvinceChoropleth(
      metricLabel: result.metricLabel,
      provinces: [
        for (final b in result.buckets)
          MapProvince(
            name: _provinceShapeName(b.x),
            value: (b.values.isEmpty
                    ? b.value
                    : b.values.values.fold<num>(0, (a, v) => a + v))
                .round(),
          ),
      ],
    );
  }
}

/// میلهٔ افقی واقعی — برچسب کوتاه کنار میله، نه چیپ عددی.
class _HorizontalBarChart extends StatelessWidget {
  const _HorizontalBarChart({required this.result});

  final AnalyticsResult result;

  @override
  Widget build(BuildContext context) {
    final groups = _series(result);
    final maxY = _maxY(groups);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (groups.length > 1)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 10),
            child: Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                for (final g in groups) Indicator(color: g.color, text: g.label),
              ],
            ),
          ),
        Expanded(
          child: ListView.separated(
            itemCount: result.buckets.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 132,
                    child: Text(
                      result.buckets[i].x,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AdminText.ts(12, FontWeight.w700, AdminTokens.ink),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      children: [
                        for (var s = 0; s < groups.length; s++)
                          Padding(
                            padding: EdgeInsets.only(
                              bottom: s == groups.length - 1 ? 0 : 4,
                            ),
                            child: _HBar(
                              value: groups[s].values[i],
                              max: maxY,
                              color: groups[s].color,
                              percent: result.metricPercent,
                              thick: groups.length == 1,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _HBar extends StatelessWidget {
  const _HBar({
    required this.value,
    required this.max,
    required this.color,
    required this.percent,
    required this.thick,
  });

  final double value;
  final double max;
  final Color color;
  final bool percent;
  final bool thick;

  @override
  Widget build(BuildContext context) {
    final factor = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    final shown = percent ? '${faNumber(value)}٪' : faNumber(value);
    return Row(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = (constraints.maxWidth * factor).clamp(
                value > 0 ? 4.0 : 0.0,
                constraints.maxWidth,
              );
              return Align(
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  width: width,
                  height: thick ? 18 : 12,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 52,
          child: Text(
            shown,
            textAlign: TextAlign.end,
            style: AdminText.ts(12, FontWeight.w800, AdminTokens.ink),
          ),
        ),
      ],
    );
  }
}

/// نمودار رتبه‌ای — برای سری جنسیت، مقدار دختر/پسر جدا و برچسب‌دار است.
class _RankingChart extends StatelessWidget {
  const _RankingChart({required this.result});

  final AnalyticsResult result;

  num _bucketValue(AnalyticsBucket b) {
    if (b.values.isNotEmpty) {
      final nums = b.values.values;
      if (result.metricPercent) {
        return nums.fold<num>(0, (a, v) => a + v) / nums.length;
      }
      return nums.fold<num>(0, (a, v) => a + v);
    }
    return b.value;
  }

  bool get _isGenderSeries {
    final label = (result.seriesLabel ?? '').toLowerCase();
    if (label.contains('جنسیت')) return true;
    final keys = result.columns.map((c) => c.label).join(' ');
    return keys.contains('دختر') || keys.contains('پسر');
  }

  @override
  Widget build(BuildContext context) {
    final rows = [...result.buckets]
      ..sort((a, b) => _bucketValue(b).compareTo(_bucketValue(a)));
    final maxV = rows.isEmpty
        ? 1.0
        : rows
            .map((b) => _bucketValue(b).toDouble())
            .fold<double>(1.0, (a, v) => v > a ? v : a);
    final scaleMax = result.metricPercent
        ? (maxV < 20 ? 40.0 : (maxV < 60 ? 80.0 : 100.0))
        : (maxV <= 0 ? 1.0 : maxV);
    final seriesCols = result.isStacked
        ? result.columns
        : const <TableColumn>[];
    // راهنمای کلی فقط برای سری کم؛ سری زیاد (استان‌ها) در هر ردیف می‌آید.
    final showTopLegend = seriesCols.isNotEmpty && seriesCols.length <= 6;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showTopLegend)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 10),
            child: Wrap(
              spacing: 10,
              runSpacing: 6,
              children: [
                for (var i = 0; i < seriesCols.length; i++)
                  _SeriesLegendChip(
                    color: _seriesColor(seriesCols[i].label, i),
                    label: seriesCols[i].label,
                  ),
              ],
            ),
          ),
        Expanded(
          child: ListView.separated(
            itemCount: rows.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final b = rows[index];
              final total = _bucketValue(b).toDouble();
              final color = chartPalette[index % chartPalette.length];
              return Container(
                padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 12, 12),
                decoration: BoxDecoration(
                  color: AdminTokens.headerBg.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AdminTokens.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            faNumber(index + 1),
                            style: AdminText.ts(11, FontWeight.w800, color),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            b.x,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AdminText.ts(
                              13,
                              FontWeight.w700,
                              AdminTokens.ink,
                            ),
                          ),
                        ),
                        if (seriesCols.isEmpty)
                          Text(
                            result.metricPercent
                                ? '${faNumber(total)}٪'
                                : faNumber(total),
                            style: AdminText.ts(
                              13,
                              FontWeight.w800,
                              AdminTokens.ink,
                            ),
                          ),
                      ],
                    ),
                    if (seriesCols.isEmpty) ...[
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: scaleMax <= 0
                              ? 0
                              : (total / scaleMax).clamp(0.0, 1.0),
                          minHeight: 12,
                          backgroundColor: Colors.white,
                          color: color,
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 10),
                      // چیپ جدا برای هر سری — معلوم است کدام دختر/پسر است.
                      // سری زیاد (مثلاً استان‌ها): فقط موارد غیرصفر، حداکثر ۸ تا.
                      Builder(
                        builder: (context) {
                          final entries = <(int, TableColumn, num)>[
                            for (var i = 0; i < seriesCols.length; i++)
                              (i, seriesCols[i], b.values[seriesCols[i].key] ?? 0),
                          ];
                          var shown = entries;
                          if (!_isGenderSeries && seriesCols.length > 6) {
                            shown = [
                              for (final e in entries)
                                if (e.$3 > 0) e,
                            ]..sort((a, b) => b.$3.compareTo(a.$3));
                            if (shown.length > 8) {
                              shown = shown.take(8).toList();
                            }
                          }
                          return Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final (i, col, value) in shown)
                                if (value > 0 ||
                                    _isGenderSeries ||
                                    seriesCols.length <= 4)
                                  _SeriesValueChip(
                                    color: _seriesColor(col.label, i),
                                    label: col.label,
                                    value: value,
                                    percent: result.metricPercent,
                                  ),
                            ],
                          );
                        },
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Color _seriesColor(String label, int index) {
    if (label.contains('دختر')) return const Color(0xFFD946A8);
    if (label.contains('پسر')) return AdminTokens.blue;
    if (label.contains('موفق') || label.contains('ادامه')) {
      return AdminTokens.green;
    }
    if (label.contains('شکست') || label.contains('رد')) return AdminTokens.red;
    return chartPalette[index % chartPalette.length];
  }
}

class _SeriesLegendChip extends StatelessWidget {
  const _SeriesLegendChip({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(label, style: AdminText.ts(11.5, FontWeight.w700, color)),
        ],
      ),
    );
  }
}

class _SeriesValueChip extends StatelessWidget {
  const _SeriesValueChip({
    required this.color,
    required this.label,
    required this.value,
    required this.percent,
  });

  final Color color;
  final String label;
  final num value;
  final bool percent;

  @override
  Widget build(BuildContext context) {
    final shown = percent ? '${faNumber(value)}٪' : faNumber(value);
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: AdminText.ts(11.5, FontWeight.w700, color),
          ),
          const SizedBox(width: 6),
          Text(
            shown,
            style: AdminText.ts(12.5, FontWeight.w800, AdminTokens.ink),
          ),
        ],
      ),
    );
  }
}

double _maxY(List<ChartSeries> groups) {
  var max = 0.0;
  for (final g in groups) {
    for (final v in g.values) {
      if (v > max) max = v;
    }
  }
  if (max <= 0) return 1;
  return max * 1.15;
}

FlTitlesData _chartTitles(
  List<String> labels, {
  required bool percent,
  required bool rotate,
}) {
  return FlTitlesData(
    topTitles: const AxisTitles(),
    rightTitles: const AxisTitles(),
    leftTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 36,
        getTitlesWidget: (value, meta) {
          if (value == meta.max) return const SizedBox.shrink();
          final text = percent
              ? '${faNumber(value.round())}٪'
              : faNumber(value.round());
          return Text(
            text,
            style: AdminText.ts(10, FontWeight.w500, AdminTokens.muted),
          );
        },
      ),
    ),
    bottomTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: rotate ? 48 : 30,
        interval: 1,
        getTitlesWidget: (value, meta) {
          final index = value.round();
          if (index < 0 || index >= labels.length) {
            return const SizedBox.shrink();
          }
          // برای محور شلوغ، هر چند برچسب یکی را نشان بده
          final step = labels.length > 10 ? (labels.length / 8).ceil() : 1;
          if (index % step != 0 && index != labels.length - 1) {
            return const SizedBox.shrink();
          }
          final child = Text(
            labels[index],
            style: AdminText.ts(10, FontWeight.w500, AdminTokens.ink),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          );
          return Padding(
            padding: const EdgeInsetsDirectional.only(top: 4),
            child: rotate
                ? Transform.rotate(angle: -0.6, child: child)
                : child,
          );
        },
      ),
    ),
  );
}
