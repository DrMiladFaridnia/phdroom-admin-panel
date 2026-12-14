// lib/app/pages/dashboard/pages/_ecommerce_admin_dashboard/components/_staff_map_section.dart
//
// بخش تحلیل مناطق (بازنگری کاربر):
//   ردیف ۱: نقشه ایران + نمودار وضعیت معرفی‌ها (دونات)
//   ردیف ۲: نرخ موفقیت آشنایی تمام‌عرض (رتبهٔ سوال‌های نظرسنجی)
//
// «آخرین فعالیت‌ها» از این بخش حذف شد. کلید `center_performance` = دیتاست
// feedback (۱۰ سوال ثابت + اولویت‌ها).
//
// نقشه از DashboardRegionMapCard (Syncfusion SfMaps)، داده از /dashboard/map/.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/dashboard_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_analytics_chart_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_atmosphere.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_format.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_per_chart_filter.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_region_map_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_widget_states.dart';

/// تعریف خالی برای orElseهای firstWhere.
const DashboardWidgetDef _emptyDef = DashboardWidgetDef(
  key: '',
  title: '',
  kind: '',
  source: '',
  section: '',
  order: 0,
  capabilities: [],
  globalFilters: [],
);

class StaffMapSection extends StatelessWidget {
  const StaffMapSection({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final mapDef =
        _findDef(provider, 'map_regions') ?? _findDefByKind(provider, 'map');
    // کارت‌های رجیستریِ این کاربر — نبودِ داده یا نبودِ باکس در رجیستری
    // یعنی همان کارت ساخته نمی‌شود (قاعدهٔ null)، و بقیه تمام عرض می‌گیرند.
    final statusDef = _findDef(provider, 'introduction_status_mix');
    final successDef = _findDef(provider, 'center_performance');
    // «آخرین فعالیت‌ها» از این بخش حذف شد (درخواست UI).

    final mapSlot = mapDef == null ? null : provider.slot(mapDef.key);
    final mapPayload = mapSlot?.as<MapPayload>();
    final mapVisible =
        mapDef != null &&
        mapSlot != null &&
        (mapSlot.status != SlotStatus.ready ||
            (mapPayload != null && !mapPayload.isEmpty));
    final statusVisible =
        statusDef != null && !dashboardWidgetIsEmpty(provider, statusDef);
    final successVisible =
        successDef != null && !dashboardWidgetIsEmpty(provider, successDef);

    if (!mapVisible && !statusVisible && !successVisible) {
      return const SizedBox.shrink();
    }

    final mapWidget = mapVisible
        ? _buildMapCard(provider, mapDef!, mapSlot!)
        : null;
    final statusWidget = statusVisible
        ? const _IntroductionsStatusCard()
        : null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 1000;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ردیف ۱: نقشه خلاقانه + وضعیت معرفی‌ها (دو باکس جدا)
            if (mapWidget != null || statusWidget != null)
              SizedBox(
                height: narrow ? null : 500,
                child: narrow
                    ? Column(
                        children: [
                          if (mapWidget != null)
                            SizedBox(height: 440, child: mapWidget),
                          if (statusWidget != null) ...[
                            if (mapWidget != null) const SizedBox(height: 14),
                            SizedBox(height: 340, child: statusWidget),
                          ],
                        ],
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (mapWidget != null)
                            Expanded(
                              flex: statusWidget != null ? 6 : 1,
                              child: mapWidget,
                            ),
                          if (mapWidget != null && statusWidget != null)
                            const SizedBox(width: 14),
                          if (statusWidget != null)
                            Expanded(
                              flex: mapWidget != null ? 4 : 1,
                              child: statusWidget,
                            ),
                        ],
                      ),
              ),

            // ردیف ۲: نتیجهٔ کلی + رتبهٔ سوال‌ها — دو باکس جدا کنار هم
            if (successVisible) ...[
              const SizedBox(height: 14),
              _CentersSuccessSplit(
                def: successDef!,
                narrow: narrow,
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildMapCard(
    DashboardProvider provider,
    DashboardWidgetDef def,
    WidgetSlot slot,
  ) {
    if (slot.isLoading || slot.status == SlotStatus.idle) {
      return _MapStateCard(
        title: def.title,
        child: const WidgetLoadingState(),
      );
    }
    if (slot.hasError) {
      return _MapStateCard(
        title: def.title,
        child: WidgetErrorState(
          message: slot.error,
          onRetry: () => provider.retry(def.key),
        ),
      );
    }
    final payload = slot.as<MapPayload>();
    if (payload == null) return const SizedBox.shrink();
    return _MapCard(payload: payload, provider: provider, title: def.title);
  }

  DashboardWidgetDef? _findDef(DashboardProvider p, String key) {
    for (final w in p.context?.widgets ?? const <DashboardWidgetDef>[]) {
      if (w.key == key) return w;
    }
    return null;
  }

  DashboardWidgetDef? _findDefByKind(DashboardProvider p, String kind) {
    for (final w in p.context?.widgets ?? const <DashboardWidgetDef>[]) {
      if (w.kind == kind) return w;
    }
    return null;
  }
}

/// قابِ سفیدِ نقشه در حالِ بارگذاری/خطا — بدون payload نقشه‌ای رندر نمی‌شود.
class _MapStateCard extends StatelessWidget {
  const _MapStateCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DashPanel(
      accent: AdminTokens.blue,
      padding: const EdgeInsetsDirectional.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DashSectionHeader(
            icon: Icons.map_rounded,
            title: title,
            subtitle: 'پراکندگی جغرافیایی پرونده‌ها و مراکز',
            accent: AdminTokens.blue,
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _MapCard extends StatelessWidget {
  const _MapCard({
    required this.payload,
    required this.provider,
    required this.title,
  });

  final MapPayload payload;
  final DashboardProvider provider;

  /// عنوان از رجیستری (`map_regions`) — کارت ساختگی «توزیع مناطق و مراکز»
  /// حذف شده و این تنها نقشهٔ واقعی صفحه است، پس تیترش هم همان رجیستری است.
  final String title;

  @override
  Widget build(BuildContext context) {
    return DashPanel(
      accent: const Color(0xFF818CF8),
      padding: const EdgeInsetsDirectional.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DashSectionHeader(
            icon: Icons.radar_rounded,
            title: title,
            subtitle: 'رادار زنده · رقابت استان‌ها · فیلتر منطقه/مرکز',
            accent: const Color(0xFF06B6D4),
          ),
          Expanded(
            child: DashboardRegionMapCard(
              payload: payload,
              onRegion: provider.selectRegion,
              onCenter: provider.narrowToCenter,
              onClear: provider.clearNarrowing,
              selectedRegionId: provider.regionId,
              selectedCenterId: provider.centerId,
              geoMode: provider.mapGeoMode,
              onGeoMode: provider.setMapGeoMode,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// عملکرد مراکز — نرخ موفقیت معرفی‌ها سال‌به‌سال (خطی)
// ============================================================

/// نرخ موفقیت → دو باکس جدا: نتیجهٔ کلی | رتبهٔ سوال‌ها (دیگر تو‌در‌تو نیست).
class _CentersSuccessSplit extends StatelessWidget {
  const _CentersSuccessSplit({required this.def, required this.narrow});

  final DashboardWidgetDef def;
  final bool narrow;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final slot = provider.slot(def.key);
    final result = slot.as<AnalyticsResult>();

    final filters = _SuccessFilters(def: def);
    final outcomeBox = DashPanel(
      accent: AdminTokens.green,
      padding: const EdgeInsetsDirectional.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DashSectionHeader(
            icon: Icons.emoji_events_rounded,
            title: 'نتیجهٔ کلی آشنایی',
            subtitle: 'موفقیت در برابر انصراف — جدا از رتبهٔ سوال‌ها',
            accent: AdminTokens.green,
          ),
          filters,
          const SizedBox(height: 12),
          Expanded(child: _outcomeBody(provider, slot, result)),
        ],
      ),
    );

    final rankingBox = DashPanel(
      accent: AdminTokens.orange,
      padding: const EdgeInsetsDirectional.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DashSectionHeader(
            icon: Icons.bar_chart_rounded,
            title: def.title,
            subtitle: 'رتبهٔ سوال‌های نظرسنجی با میلهٔ افقی خوانا',
            accent: AdminTokens.orange,
          ),
          if (result?.insight != null && result!.insight!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 10),
              decoration: BoxDecoration(
                color: AdminTokens.orangePale.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AdminTokens.orange.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 18,
                    color: AdminTokens.orange,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      result.insight!,
                      style: AdminText.ts(12, FontWeight.w600, AdminTokens.ink),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          Expanded(child: _rankingBody(provider, slot, result)),
        ],
      ),
    );

    if (narrow) {
      return Column(
        children: [
          SizedBox(height: 320, child: outcomeBox),
          const SizedBox(height: 14),
          SizedBox(height: 480, child: rankingBox),
        ],
      );
    }
    return SizedBox(
      height: 460,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 4, child: outcomeBox),
          const SizedBox(width: 14),
          Expanded(flex: 6, child: rankingBox),
        ],
      ),
    );
  }

  Widget _outcomeBody(
    DashboardProvider provider,
    WidgetSlot slot,
    AnalyticsResult? result,
  ) {
    if (slot.isLoading || slot.status == SlotStatus.idle) {
      return const WidgetLoadingState();
    }
    if (slot.hasError) {
      return WidgetErrorState(
        message: slot.error,
        onRetry: () => provider.retry(def.key),
      );
    }
    final outcome = result?.outcome;
    if (outcome == null || !outcome.hasData) {
      return const WidgetEmptyState(
        title: 'هنوز نتیجهٔ کلی ثبت نشده');
    }
    return _OutcomeSuccessFailureChart(outcome: outcome);
  }

  Widget _rankingBody(
    DashboardProvider provider,
    WidgetSlot slot,
    AnalyticsResult? result,
  ) {
    if (slot.isLoading || slot.status == SlotStatus.idle) {
      return const WidgetLoadingState();
    }
    if (slot.hasError) {
      return WidgetErrorState(
        message: slot.error,
        onRetry: () => provider.retry(def.key),
      );
    }
    if (result == null || result.isEmpty) {
      return const WidgetEmptyState(
        title: 'هنوز پاسخ نظرسنجی ثبت نشده');
    }
    // میلهٔ افقی — برچسب‌های بلند سوال‌ها دیگر کج و شلوغ نیستند
    return DashboardAnalyticsChart(
      def: def,
      result: result,
      forceHorizontal: true,
      showInsightStrip: false,
    );
  }
}

class _SuccessFilters extends StatelessWidget {
  const _SuccessFilters({required this.def});
  final DashboardWidgetDef def;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final f in def.filters)
            if (f.isChoice) _WidgetChoiceFilter(def: def, filter: f),
          _MetricSelector(def: def),
          ChartFilterBar(widgetKey: def.key),
        ],
      ),
    );
  }
}

/// خلاصهٔ موفقیت/شکست — گیج دونیم‌دایره + نوارها (باکس مستقل).
class _OutcomeSuccessFailureChart extends StatelessWidget {
  const _OutcomeSuccessFailureChart({required this.outcome});

  final AnalyticsOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final total = (outcome.success + outcome.failure).toDouble();
    final successPct = outcome.successPct.toDouble().clamp(0, 100);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1.35,
              child: CustomPaint(
                painter: _OutcomeGaugePainter(
                  successRatio: total <= 0 ? 0 : outcome.success / total,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${faNumber(successPct.round())}٪',
                        style: AdminText.ts(
                          28,
                          FontWeight.w800,
                          AdminTokens.green,
                        ),
                      ),
                      Text(
                        'نرخ موفقیت',
                        style: AdminText.ts(
                          12,
                          FontWeight.w600,
                          AdminTokens.muted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${faNumber(total.round())} پاسخ',
                        style: AdminText.ts(
                          11,
                          FontWeight.w500,
                          AdminTokens.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _OutcomeBarRow(
          color: AdminTokens.green,
          label: outcome.successLabel,
          value: outcome.success,
          pct: outcome.successPct,
          maxPct: 100,
        ),
        const SizedBox(height: 10),
        _OutcomeBarRow(
          color: AdminTokens.red,
          label: outcome.failureLabel,
          value: outcome.failure,
          pct: outcome.failurePct,
          maxPct: 100,
        ),
      ],
    );
  }
}

class _OutcomeGaugePainter extends CustomPainter {
  _OutcomeGaugePainter({required this.successRatio});
  final double successRatio;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.72);
    final radius = size.width * 0.38;
    final rect = Rect.fromCircle(center: center, radius: radius);
    const start = 3.1416; // 180°
    const sweep = 3.1416;

    final bg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFE2E8F0);
    canvas.drawArc(rect, start, sweep, false, bg);

    final fail = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round
      ..color = AdminTokens.red.withValues(alpha: 0.85);
    canvas.drawArc(rect, start, sweep, false, fail);

    final ok = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round
      ..color = AdminTokens.green;
    canvas.drawArc(
      rect,
      start,
      sweep * successRatio.clamp(0.0, 1.0),
      false,
      ok,
    );
  }

  @override
  bool shouldRepaint(_OutcomeGaugePainter old) =>
      old.successRatio != successRatio;
}

class _OutcomeBarRow extends StatelessWidget {
  const _OutcomeBarRow({
    required this.color,
    required this.label,
    required this.value,
    required this.pct,
    required this.maxPct,
  });

  final Color color;
  final String label;
  final num value;
  final num pct;
  final num maxPct;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AdminText.ts(12.5, FontWeight.w700, AdminTokens.ink),
              ),
            ),
            Text(
              '${faNumber(value)} · ${faNumber(pct)}٪',
              style: AdminText.ts(12.5, FontWeight.w800, color),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: (pct / maxPct).clamp(0.0, 1.0).toDouble(),
            minHeight: 10,
            backgroundColor: Colors.white,
            color: color,
          ),
        ),
      ],
    );
  }
}


/// درراپِ یک فیلتر انتخابیِ رجیستری (مثلاً «ردکننده»: آقا/خانم) — گزینه‌ها
/// دقیقاً همان whitelist سرورند؛ مقداری خارج از فهرست ساخته نمی‌شود.
class _WidgetChoiceFilter extends StatelessWidget {
  const _WidgetChoiceFilter({required this.def, required this.filter});

  final DashboardWidgetDef def;
  final WidgetFilterDef filter;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final current = provider.widgetFilter(def.key, filter.key);
    return SizedBox(
      // کلید با خودِ مقدار: اگر رجیستری/سرور مقدار را عوض کرد، درراپ همان
      // را نشان می‌دهد نه انتخاب کهنهٔ درونی خودش را.
      key: ValueKey('widget-filter-${def.key}-${filter.key}-$current'),
      width: 150,
      child: FilterDropdownButton<String>(
        value: current.isEmpty ? null : current,
        items: [
          DropdownMenuItem<String>(value: null, child: Text(filter.label)),
          for (final option in filter.options)
            DropdownMenuItem<String>(
              value: option.value,
              child: Text(option.label),
            ),
        ],
        onChanged: (value) =>
            provider.setWidgetFilter(def.key, filter.key, value ?? ''),
      ),
    );
  }
}

/// انتخابگر نرخِ همین کارت: رجیستری در `analytics.metrics` اعلام می‌کند کدام
/// معیارها (نرخ موفقیت / نرخ شکست) روی این نمودار قابل انتخاب‌اند و برچسب
/// هر کلید از کاتالوگ `/context/` همان کاربر خوانده می‌شود. یک معیار یا
/// کمتر ⇒ هیچ دکمه‌ای ساخته نمی‌شود (کارت تک‌معیاره دست‌نخورده می‌ماند).
class _MetricSelector extends StatelessWidget {
  const _MetricSelector({required this.def});

  final DashboardWidgetDef def;

  @override
  Widget build(BuildContext context) {
    if (def.metricOptions.length < 2) return const SizedBox.shrink();
    final provider = context.watch<DashboardProvider>();
    final dataset = provider.datasetFor(def.key);
    if (dataset == null) return const SizedBox.shrink();
    final current = provider.analyticsOf(def.key).metric;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final key in def.metricOptions)
          if (dataset.metrics.any((m) => m.key == key))
            _MetricPill(
              label: dataset.metrics
                  .firstWhere((m) => m.key == key)
                  .label
                  .replaceAll(' (٪)', ''),
              selected: key == current,
              onTap: () => provider.setAnalytics(def.key, metric: key),
            ),
      ],
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({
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
            color: selected ? AdminTokens.bluePale : AdminTokens.headerBg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AdminTokens.blue : AdminTokens.border,
            ),
          ),
          child: Text(
            label,
            style: AdminText.ts(
              12.5,
              selected ? FontWeight.w700 : FontWeight.w500,
              selected ? AdminTokens.blue : AdminTokens.ink,
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// وضعیت معرفی‌ها — donut
// ============================================================

class _IntroductionsStatusCard extends StatelessWidget {
  const _IntroductionsStatusCard();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final chartDef = provider.context?.widgets.firstWhere(
      (w) => w.key == 'introduction_status_mix',
      orElse: () => _emptyDef,
    );
    // کارت در رجیستری نبود ⇒ ساخته نمی‌شود (قاعدهٔ null؛ اسپینر بی‌پایان نه).
    if (chartDef == null || chartDef.key.isEmpty) {
      return const SizedBox.shrink();
    }
    final slot = provider.slot(chartDef.key);
    final result = slot.as<AnalyticsResult>();

    final pal = DashPalette.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.all(20),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(DashTokens.radiusLg),
        border: Border.all(color: pal.hairline),
        boxShadow: DashTokens.softLift(context, const Color(0xFF818CF8)),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            pal.wash(const Color(0xFF818CF8), 0.10),
            pal.wash(const Color(0xFF14B8A6), 0.06),
            pal.card,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF14B8A6), Color(0xFF818CF8)],
                  ),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.donut_large_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'وضعیت معرفی‌ها',
                      style: AdminText.ts(15, FontWeight.w800, AdminTokens.ink),
                    ),
                    Text(
                      'ترکیب زندهٔ وضعیت‌ها با دونات تعاملی',
                      style: AdminText.ts(11.5, FontWeight.w500, pal.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (slot.isLoading || slot.status == SlotStatus.idle)
            const Expanded(child: WidgetLoadingState())
          else if (slot.hasError)
            Expanded(
              child: WidgetErrorState(
                message: slot.error,
                onRetry: () => provider.retry(chartDef.key),
              ),
            )
          else if (result == null || result.isEmpty)
            const Expanded(child: SizedBox.shrink())
          else
            Expanded(child: _DonutChart(result: result)),
        ],
      ),
    );
  }
}

class _DonutChart extends StatelessWidget {
  const _DonutChart({required this.result});

  final AnalyticsResult result;

  static const List<Color> _colors = [
    Color(0xFF14B8A6),
    Color(0xFF818CF8),
    Color(0xFFF59E0B),
    Color(0xFFF472B6),
    Color(0xFF38BDF8),
    Color(0xFFEF4444),
  ];

  @override
  Widget build(BuildContext context) {
    // محاسبه جمع کل
    num total = 0;
    for (final b in result.buckets) {
      total += b.value;
    }
    // دونات بالا، رتبهٔ افقی پایین — دیگر فشرده و تو‌در‌تو نیست
    return LayoutBuilder(
      builder: (context, constraints) {
        final diameter = (constraints.maxHeight * 0.48)
            .clamp(120.0, 200.0)
            .toDouble();
        return Column(
          children: [
            SizedBox.square(
              dimension: diameter,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: Size.square(diameter),
                    painter: _DonutPainter(
                      buckets: result.buckets,
                      colors: _colors,
                      total: total,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        faNumber(total),
                        style: AdminText.ts(
                          20,
                          FontWeight.w800,
                          AdminTokens.ink,
                        ),
                      ),
                      Text(
                        result.metricLabel,
                        style: AdminText.ts(
                          11,
                          FontWeight.w500,
                          AdminTokens.muted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                itemCount: result.buckets.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final b = result.buckets[i];
                  final ratio =
                      total <= 0 ? 0.0 : (b.value / total).clamp(0.0, 1.0);
                  final color = _colors[i % _colors.length];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: color,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              b.x,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AdminText.ts(
                                12,
                                FontWeight.w600,
                                AdminTokens.ink,
                              ),
                            ),
                          ),
                          Text(
                            faNumber(b.value),
                            style: AdminText.ts(
                              12.5,
                              FontWeight.w800,
                              color,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: ratio.toDouble(),
                          minHeight: 7,
                          backgroundColor: color.withValues(alpha: 0.12),
                          color: color,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.buckets,
    required this.colors,
    required this.total,
  });

  final List<AnalyticsBucket> buckets;
  final List<Color> colors;
  final num total;

  @override
  void paint(Canvas canvas, Size size) {
    if (total <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 10;
    const strokeWidth = 22.0;
    final rect = Rect.fromCircle(center: center, radius: radius);
    // حلقهٔ پس‌زمینه
    canvas.drawArc(
      rect,
      0,
      6.2832,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = const Color(0xFFE2E8F0)
        ..strokeCap = StrokeCap.round,
    );
    var startAngle = -1.5708;
    for (var i = 0; i < buckets.length; i++) {
      final sweep = (buckets[i].value / total) * 6.2832;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..color = colors[i % colors.length];
      canvas.drawArc(
        rect,
        startAngle,
        (sweep - 0.05).clamp(0.0, 6.28),
        false,
        paint,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.total != total;
}
