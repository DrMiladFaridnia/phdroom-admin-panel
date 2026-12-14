// گزارش‌های پیشرفته — بوم یاسی، کارت شیشه‌ای، راست‌به‌چپ.
// داده از DashboardService.fetchAdvancedReports و AdvancedReportsData.fromJson.
// فیلتر موسسه/مرکز با تغییر دراپ‌داون و دکمهٔ «نمایش گزارش» هر دو ریلود می‌کنند.

import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:persian_number_utility/persian_number_utility.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/dashboard_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/dashboard_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/mobile_states/hatef_empty_art.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_region_map_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/_advanced_reports_dashboard/advanced_reports_models.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

part 'advanced_reports_data_explorer.dart';

const _tabs = <String>[
  'تحلیل جامع',
  'گزارش مالی',
  'شاخص عملکرد مرکز',
  'عملکرد کارکنان',
];

const _tabIcons = <IconData>[
  Icons.bar_chart_rounded,
  Icons.payments_outlined,
  Icons.workspace_premium_rounded,
  Icons.badge_outlined,
];

const _gap = 14.0;

String _fa(dynamic value) {
  if (value is num) {
    final d = value.toDouble();
    if (d.isNaN || d.isInfinite) return '۰';
    final nearest = (d * 10).round() / 10;
    final whole = (nearest - nearest.roundToDouble()).abs() < 0.05;
    final text = whole ? nearest.round().toString() : nearest.toStringAsFixed(1);
    return text.toPersianDigit();
  }
  return value.toString().toPersianDigit();
}

String _faGrouped(num value) {
  final n = value.round();
  final neg = n < 0;
  final digits = n.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
    buf.write(digits[i]);
  }
  return '${neg ? '-' : ''}$buf'.toPersianDigit();
}

String _compact(num value) {
  final abs = value.abs();
  if (abs >= 1000000) {
    final v = value / 1000000;
    final text = v.abs() >= 10 ? v.round().toString() : v.toStringAsFixed(1);
    return '${text}M'.toPersianDigit();
  }
  if (abs >= 1000) {
    final v = value / 1000;
    final text = (v - v.roundToDouble()).abs() < 0.05
        ? v.round().toString()
        : v.toStringAsFixed(1);
    return '${text}K'.toPersianDigit();
  }
  return _fa(value.round());
}

num _asNum(dynamic value) {
  if (value is num) return value;
  final text = (value ?? '').toString().toEnglishDigit().replaceAll(',', '').trim();
  return num.tryParse(text) ?? 0;
}

String _show(dynamic value) {
  if (value == null) return '—';
  if (value is num) return _fa(value);
  final text = value.toString();
  if (text.isEmpty) return '—';
  return text.toPersianDigit();
}

TextStyle _ts(
  BuildContext context,
  double size,
  FontWeight weight, [
  Color? color,
  double height = 1.35,
]) {
  return TextStyle(
    fontFamily: 'Vazirmatn',
    fontSize: size,
    fontWeight: weight,
    color: color ?? context.onSurface,
    height: height,
  );
}

List<Color> _seriesPalette(BuildContext context) => [
      context.primary,
      context.info,
      context.success,
      context.warning,
      context.feat,
      context.brandSecondary,
      context.purpleColor,
      context.cyan,
    ];

/// نقش «صورتی» ماکت. `feat` در این پالت طلایی است و با `warning` یکی دیده می‌شود.
Color _pinkTone(BuildContext context) {
  return Color.lerp(context.purpleColor, context.redColor, 0.4)!;
}

Color _tone(BuildContext context, String tone) {
  switch (tone) {
    case 'gold':
    case 'warning':
      return context.warning;
    case 'info':
      return context.info;
    case 'success':
    case 'teal':
      return context.success;
    case 'pink':
      return _pinkTone(context);
    case 'feat':
      return context.feat;
    case 'purple':
      return context.purpleColor;
    case 'cyan':
      return context.cyan;
    case 'primary':
    default:
      return context.primary;
  }
}

Color _kpiTone(BuildContext context, AdvKpi kpi) {
  switch (kpi.key) {
    case 'revenue':
      return context.warning;
    case 'sessions':
      return context.primary;
    case 'active_cases':
      return context.info;
    case 'users':
      return context.success;
    case 'marriages':
      return _pinkTone(context);
    default:
      return _tone(context, kpi.tone);
  }
}

IconData _kpiIconFor(AdvKpi kpi) {
  switch (kpi.key) {
    case 'revenue':
      return Icons.payments_rounded;
    case 'sessions':
      return Icons.calendar_month_rounded;
    case 'active_cases':
      return Icons.work_rounded;
    case 'users':
      return Icons.groups_rounded;
    case 'marriages':
      return Icons.favorite_rounded;
    default:
      return _kpiIcon(kpi.icon);
  }
}

Color _inkOn(Color tone, BuildContext context) {
  return tone.computeLuminance() > 0.62 ? context.onSurface : context.onPrimary;
}

IconData _kpiIcon(String icon) {
  switch (icon) {
    case 'coins':
      return Icons.payments_rounded;
    case 'calendar':
      return Icons.calendar_month_rounded;
    case 'briefcase':
      return Icons.work_rounded;
    case 'users':
      return Icons.groups_rounded;
    case 'heart':
      return Icons.favorite_rounded;
    default:
      return Icons.insights_rounded;
  }
}

List<AdvFilterScope> _centersFor(List<AdvFilterScope> centers, int? regionId) {
  if (regionId == null) return centers;
  return centers.where((c) => c.regionId == regionId).toList(growable: false);
}

Color _sliceColor(BuildContext context, String key, int index, [String label = '']) {
  final blob = '$key $label';
  if (key == 'female' || blob.contains('خانم') || blob.contains('زن')) {
    return _pinkTone(context);
  }
  if (key == 'male' || blob.contains('آقا') || blob.contains('مرد')) {
    return context.info;
  }
  if (key == 'other' || blob.contains('سایر')) {
    return context.warning;
  }
  if (key.isEmpty) {
    const cycle = ['purple', 'info', 'success', 'warning'];
    return _tone(context, cycle[index % cycle.length]);
  }
  final palette = _seriesPalette(context);
  return palette[index % palette.length];
}

Color _seriesColor(BuildContext context, String key, int index) {
  switch (key) {
    case 'cases':
      return context.primary;
    case 'sessions':
    case 'consultation':
      return context.success;
    case 'marriages':
    case 'marriage':
      return context.info;
    case 'meeting':
      return context.warning;
    case 'income':
      return context.success;
    case 'expense':
      return context.primary;
    case 'searches':
    case 'smart_search':
      return context.purpleColor;
    default:
      final palette = _seriesPalette(context);
      return palette[index % palette.length];
  }
}

Color _funnelColor(BuildContext context, String tone, int index) {
  switch (tone) {
    case 'gold':
    case 'warning':
      return context.warning;
    case 'info':
      return context.info;
    case 'success':
    case 'teal':
      return context.success;
    case 'pink':
    case 'feat':
      return context.feat;
    case 'purple':
      return context.purpleColor;
    case 'cyan':
      return context.cyan;
    case 'primary':
    case '':
    default:
      final cycle = _seriesPalette(context);
      return cycle[index % cycle.length];
  }
}

List<_Series> _trendSeries(BuildContext context, AdvNamedTrend data) {
  return [
    for (var i = 0; i < data.series.length; i++)
      _Series(
        label: data.series[i].label,
        color: _seriesColor(context, data.series[i].key, i),
        values: [
          for (final point in data.points) point.numOf(data.series[i].key),
        ],
      ),
  ];
}

String _marriageLine(AdvOverview data) {
  final change = data.conversion.changePercent;
  if (change != null) {
    final dir = change >= 0 ? 'افزایش' : 'کاهش';
    return 'روند ازدواج‌ها نسبت به ماه گذشته ${_fa(change.abs())}٪ $dir داشته است.';
  }
  final percent = data.conversion.percent;
  if (percent != null) {
    return 'نرخ تبدیل پرونده‌ها به ازدواج ${_fa(percent)}٪ است.';
  }
  return 'روند ازدواج‌ها در این بازه از داده‌های پرونده محاسبه شده است.';
}

Color _canvas(BuildContext context) {
  // ماکت: بوم یاسی/خاکستری خیلی روشن — نه سفید تخت و نه فیروزهٔ غلیظ
  return Color.alphaBlend(
    context.primary50.withValues(alpha: 0.55),
    Color.alphaBlend(
      context.surfaceContainerLow.withValues(alpha: 0.65),
      context.scaffoldBackground,
    ),
  );
}

class _Series {
  const _Series({
    required this.label,
    required this.color,
    required this.values,
  });

  final String label;
  final Color color;
  final List<double> values;
}

class _PaintSlice {
  const _PaintSlice(this.label, this.value, this.percent, this.color);

  final String label;
  final double value;
  final double percent;
  final Color color;
}

class AdvancedReportsDashboardView extends StatefulWidget {
  const AdvancedReportsDashboardView({super.key});

  @override
  State<AdvancedReportsDashboardView> createState() =>
      _AdvancedReportsDashboardViewState();
}

class _AdvancedReportsDashboardViewState
    extends State<AdvancedReportsDashboardView> {
  final _service = DashboardService();
  final _tabsKey = GlobalKey();

  AdvancedReportsData? _data;
  String _error = '';
  bool _loading = true;
  CenterProvider? _center;
  AuthProvider? _auth;
  int _loadGen = 0;
  int _tab = 0;

  String _status = '';
  int? _filterRegionId;
  int? _filterCenterId;
  String _datePreset = '6m';
  String _geoMode = 'residence';

  Map<String, String> _query(CenterProvider center) {
    final q = <String, String>{
      'center_id': '${center.centerId}',
      'region_id': '${center.regionId}',
    };
    if (_status.isNotEmpty) q['status'] = _status;
    if (_filterRegionId != null && _filterRegionId! > 0) {
      q['filter_region_id'] = '$_filterRegionId';
    }
    if (_filterCenterId != null && _filterCenterId! > 0) {
      q['filter_center_id'] = '$_filterCenterId';
    }
    if (_datePreset.isNotEmpty) q['date_preset'] = _datePreset;
    if (_geoMode.isNotEmpty) q['geo_mode'] = _geoMode;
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
    final auth = context.read<AuthProvider>();
    if (!identical(_auth, auth)) {
      _auth?.removeListener(_reload);
      _auth = auth;
      auth.addListener(_reload);
    }
  }

  @override
  void dispose() {
    _center?.removeListener(_reload);
    _auth?.removeListener(_reload);
    super.dispose();
  }

  bool get _managerial {
    final auth = _auth;
    if (auth == null) return false;
    if (auth.user?.isSuperuser == true) return true;
    return auth.roles.any((role) => role.code == 'manager');
  }

  Future<void> _reload() async {
    final center = _center;
    final auth = _auth;
    if (center == null || auth == null || !mounted) return;
    final roleKnown = auth.user?.isSuperuser == true || auth.roles.isNotEmpty;
    if (!roleKnown) {
      setState(() {
        _loading = true;
        _error = '';
        _data = null;
      });
      return;
    }
    if (!_managerial) {
      setState(() {
        _loading = false;
        _data = null;
        _error = 'دسترسی این بخش برای نقش شما فعال نیست.';
      });
      return;
    }
    final gen = ++_loadGen;
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final raw = await _service.fetchAdvancedReports(_query(center));
      if (!mounted || gen != _loadGen) return;
      final parsed = AdvancedReportsData.fromJson(raw);
      setState(() {
        _data = parsed;
        _reconcile(parsed);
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
        _error = 'بارگذاری گزارش‌های پیشرفته ناموفق بود.';
        _loading = false;
      });
    }
  }

  void _reconcile(AdvancedReportsData data) {
    final filters = data.filters;
    final applied = filters.applied;
    // بعد از پاسخ سرور، همان مقدار sanitize‌شده را نمایش بده
    _status = applied.status;
    _filterRegionId = applied.regionId;
    _filterCenterId = applied.centerId;
    if (applied.datePreset.isNotEmpty) {
      _datePreset = applied.datePreset;
    } else if (filters.datePresets.isNotEmpty &&
        !filters.datePresets.any((p) => p.value == _datePreset)) {
      _datePreset = filters.datePresets.first.value;
    }
    if (!filters.regionSelectable) {
      _filterRegionId = null;
    }
    if (!filters.centerSelectable) {
      _filterCenterId = null;
    }
  }

  Future<void> _switchMembership(AdvContextOption option) async {
    final center = _center;
    if (center == null) return;
    if (center.centerId == option.centerId &&
        center.regionId == option.regionId) {
      return;
    }
    setState(() {
      _filterRegionId = null;
      _filterCenterId = null;
      _status = '';
      _geoMode = 'residence';
    });
    center.setCenter(
      centerId: option.centerId,
      regionId: option.regionId,
      token: center.token,
    );
    // ensureAnalyticsExplorer با دامنهٔ جدید از listener/_reload هم می‌آید
    await context.read<DashboardProvider>().ensureAnalyticsExplorer(
      centerId: option.centerId,
      regionId: option.regionId,
    );
  }

  void _clearScopeFilters() {
    setState(() {
      _filterRegionId = null;
      _filterCenterId = null;
    });
    _reload();
  }

  void _openComprehensive() {
    setState(() => _tab = 0);
    final target = _tabsKey.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 280),
        alignment: 0.05,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _data == null) {
      return _page(
        context,
        const Center(child: CircularProgressIndicator()),
      );
    }
    if (_data == null) {
      final isError = _error.isNotEmpty;
      return _page(
        context,
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isError ? _error : 'داده‌ای برای نمایش نیست',
                    textAlign: TextAlign.center,
                    style: _ts(context, 18, FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isError
                        ? 'اتصال را بررسی کنید و دوباره تلاش کنید.'
                        : 'با تغییر فیلتر یا بارگذاری مجدد امتحان کنید.',
                    textAlign: TextAlign.center,
                    style: _ts(
                      context,
                      13,
                      FontWeight.w500,
                      context.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: _reload,
                    style: TextButton.styleFrom(
                      foregroundColor: context.primary,
                    ),
                    child: Text(
                      'تلاش دوباره',
                      style: _ts(context, 14, FontWeight.w800, context.primary),
                    ),
                  ),
                  const SizedBox(height: 28),
                  SmartImage.asset(
                    HatefEmptyArt.asset(
                      isError ? HatefEmptyKind.error : HatefEmptyKind.generic,
                    ),
                    width: 260,
                    height: 260,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                    errorBuilder: (_, _, _) => Icon(
                      Icons.cloud_off_outlined,
                      size: 64,
                      color: context.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final data = _data!;
    final sections = <Widget>[
      if (_loading)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              color: context.primary,
              backgroundColor: context.primaryContainer,
              minHeight: 3,
            ),
          ),
        ),
      if (_error.isNotEmpty) ...[
        _ErrorBanner(message: _error, onRetry: _reload),
        const SizedBox(height: 12),
      ],
      RepaintBoundary(child: _KpiRow(items: data.kpis)),
      const SizedBox(height: 16),
      RepaintBoundary(
        child: _Overview(data: data.overview, onDetails: _openComprehensive),
      ),
      const SizedBox(height: 22),
      Row(
        key: _tabsKey,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: context.purpleColor,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: context.purpleColor.withValues(alpha: 0.22),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(
              Icons.insert_chart_outlined_rounded,
              color: context.onPrimary,
              size: 22,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'گزارش‌های تحلیلی چندبعدی',
              style: _ts(context, 20, FontWeight.w900, context.primary),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      _FilterBar(
        filters: data.filters,
        scopeLabel: data.header.scopeLabel,
        activeCenterId: _center?.centerId ?? -1,
        activeRegionId: _center?.regionId ?? -1,
        status: _status,
        regionId: _filterRegionId,
        centerId: _filterCenterId,
        datePreset: _datePreset,
        onStatus: (v) {
          setState(() => _status = v);
          _reload();
        },
        onRegion: (v) {
          if (v != null &&
              !data.filters.regions.any((r) => r.id == v)) {
            return;
          }
          setState(() {
            _filterRegionId = v;
            final centers = _centersFor(data.filters.centers, v);
            if (_filterCenterId != null &&
                !centers.any((c) => c.id == _filterCenterId)) {
              _filterCenterId = null;
            }
          });
          _reload();
        },
        onCenter: (v) {
          if (v != null) {
            final centers =
                _centersFor(data.filters.centers, _filterRegionId);
            if (!centers.any((c) => c.id == v)) return;
          }
          setState(() => _filterCenterId = v);
          _reload();
        },
        onPreset: (v) {
          setState(() => _datePreset = v);
          _reload();
        },
        onApply: _reload,
        onClearScope: (_filterRegionId != null || _filterCenterId != null)
            ? _clearScopeFilters
            : null,
        onSwitchContext: _switchMembership,
      ),
      const SizedBox(height: 12),
      _ReportTabs(
        index: _tab,
        onChanged: (i) => setState(() => _tab = i),
      ),
      const SizedBox(height: _gap),
      RepaintBoundary(child: _tabBody(data)),
      const SizedBox(height: 28),
      _ExplorerDivider(),
      const SizedBox(height: 16),
      RepaintBoundary(
        child: _DataExplorerSection(
          regionId: _filterRegionId,
          centerId: _filterCenterId,
        ),
      ),
    ];
    return _page(
      context,
      RefreshIndicator(
        color: context.primary,
        onRefresh: _reload,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(22, 16, 22, 28),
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
    );
  }

  Widget _tabBody(AdvancedReportsData data) {
    switch (_tab) {
      case 1:
        return _FinancialPanel(data: data.financial);
      case 2:
        return _CentersPanel(data: data.centers);
      case 3:
        return _StaffDetailsPanel(staff: data.users.staff);
      default:
        return _ComprehensivePanel(
          data: data.comprehensive,
          geoMode: _geoMode,
          filterRegionId: _filterRegionId,
          filterCenterId: _filterCenterId,
          onGeoMode: (mode) {
            if (_geoMode == mode) return;
            setState(() => _geoMode = mode);
            _reload();
          },
          onRegion: (id) {
            setState(() {
              _filterRegionId = id;
              if (id != null) {
                final centers = _centersFor(data.filters.centers, id);
                if (_filterCenterId != null &&
                    !centers.any((c) => c.id == _filterCenterId)) {
                  _filterCenterId = null;
                }
              }
            });
            _reload();
          },
          onCenter: (id) {
            setState(() => _filterCenterId = id);
            _reload();
          },
          onClearScope: () {
            setState(() {
              _filterRegionId = null;
              _filterCenterId = null;
            });
            _reload();
          },
        );
    }
  }

  Widget _page(BuildContext context, Widget body) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _canvas(context),
        body: body,
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: context.warningContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.warning.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: context.warning, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: _ts(context, 13, FontWeight.w700),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: Text(
              'تلاش دوباره',
              style: _ts(context, 12.5, FontWeight.w800, context.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassCard extends StatelessWidget {
  const _GlassCard({
    required this.child,
    this.tint,
  });

  final Widget child;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final tone = tint ?? context.primary;
    // ماکت: کارت سفید تمیز روی بوم یاسی
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.surface.withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tone.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: tone.withValues(alpha: 0.10),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          child: child,
        ),
      ),
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle(
    this.title, {
    this.icon,
    this.iconColor,
    this.trailing,
  });

  final String title;
  final IconData? icon;
  final Color? iconColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final mark = iconColor ?? context.primary;
    return Row(
      children: [
        if (icon != null) ...[
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: Color.alphaBlend(
                mark.withValues(alpha: 0.14),
                context.surface,
              ),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: mark),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.start,
            style: _ts(context, 15, FontWeight.w800),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class _Pair extends StatelessWidget {
  const _Pair({
    required this.a,
    required this.b,
    this.aFlex = 1,
    this.bFlex = 1,
  });

  final Widget a;
  final Widget b;
  final int aFlex;
  final int bFlex;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 960) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              a,
              const SizedBox(height: _gap),
              b,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: aFlex, child: a),
            const SizedBox(width: _gap),
            Expanded(flex: bFlex, child: b),
          ],
        );
      },
    );
  }
}

class _Triple extends StatelessWidget {
  const _Triple({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 1100) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                children[i],
                if (i < children.length - 1) const SizedBox(height: _gap),
              ],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              Expanded(child: children[i]),
              if (i < children.length - 1) const SizedBox(width: _gap),
            ],
          ],
        );
      },
    );
  }
}

class _KpiRow extends StatelessWidget {
  const _KpiRow({required this.items});

  final List<AdvKpi> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1100 && items.length <= 5;
        final cols = constraints.maxWidth < 640
            ? 1
            : constraints.maxWidth < 1100
                ? 2
                : math.min(items.length, 5);
        if (wide) {
          return SizedBox(
            height: 178,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < items.length && i < 5; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(child: _KpiCard(kpi: items[i])),
                ],
              ],
            ),
          );
        }
        final width = (constraints.maxWidth - (cols - 1) * 12) / cols;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final kpi in items)
              SizedBox(width: width, height: 178, child: _KpiCard(kpi: kpi)),
          ],
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.kpi});

  final AdvKpi kpi;

  @override
  Widget build(BuildContext context) {
    final tone = _kpiTone(context, kpi);
    final change = kpi.changePercent;
    // ماکت: شستشوی پاستلی نرم — برچسب راست، آیکن دایره‌ای چپ، اسپارک تمام‌عرض پایین
    final wash = Color.alphaBlend(tone.withValues(alpha: 0.15), context.surface);
    final washDeep =
        Color.alphaBlend(tone.withValues(alpha: 0.06), context.surface);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [wash, washDeep],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tone.withValues(alpha: 0.16)),
        boxShadow: [
          BoxShadow(
            color: tone.withValues(alpha: 0.14),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          kpi.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _ts(
                            context,
                            12.5,
                            FontWeight.w700,
                            context.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Color.alphaBlend(
                            tone.withValues(alpha: 0.20),
                            context.surface,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(_kpiIconFor(kpi), color: tone, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    kpi.display.isEmpty
                        ? _faGrouped(kpi.value)
                        : kpi.display.toPersianDigit(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _ts(context, 24, FontWeight.w900, null, 1.05),
                  ),
                  if (change != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      '${change >= 0 ? '↑' : '↓'} ${_fa(change.abs())}٪',
                      style: _ts(
                        context,
                        12,
                        FontWeight.w800,
                        change >= 0 ? context.success : context.warning,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Spacer(),
            SizedBox(
              height: 46,
              child: _Sparkline(values: kpi.sparkline, color: tone),
            ),
          ],
        ),
      ),
    );
  }
}

class _Sparkline extends StatelessWidget {
  const _Sparkline({required this.values, required this.color});

  final List<num> values;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return const SizedBox.shrink();
    final src = values.length == 1 ? [values.first, values.first] : values;
    final nums = [for (final v in src) v.toDouble()];
    final minV = nums.reduce(math.min);
    final maxV = nums.reduce(math.max);
    // خط تخت بی‌معنی (صفر مطلق یا بدون نوسان) را نشان نده
    if (maxV <= 0 || (maxV - minV).abs() < 0.0001) {
      return const SizedBox.shrink();
    }
    final spots = [
      for (var i = 0; i < nums.length; i++) FlSpot(i.toDouble(), nums[i]),
    ];
    final pad = (maxV - minV) * 0.18;
    final minY = math.max(0.0, minV - pad);
    final maxY = maxV + pad;
    return ClipRect(
      child: LineChart(
        LineChartData(
          clipData: const FlClipData.all(),
          minX: 0,
          maxX: (spots.length - 1).toDouble(),
          minY: minY,
          maxY: maxY <= minY ? minY + 1.0 : maxY,
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          lineTouchData: const LineTouchData(enabled: false),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              curveSmoothness: 0.28,
              preventCurveOverShooting: true,
              color: color,
              barWidth: 2.2,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    color.withValues(alpha: 0.34),
                    color.withValues(alpha: 0.02),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.data, required this.onDetails});

  final AdvOverview data;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    // ماکت: دونات تبدیل سمت راست (کنار سایدبار)، روند پهن سمت چپ.
    // پایین: AI راست بنفش، مراکز وسط، جنسیت چپ.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Pair(
          aFlex: 7,
          bFlex: 13,
          a: _DonutCard(
            data: data.conversion,
            height: 380,
            gauge: true,
            fallback: 'نرخ تبدیل به ازدواج',
            icon: Icons.favorite_rounded,
            iconColor: context.feat,
          ),
          b: _TrendCard(
            data: data.performanceTrend,
            height: 380,
            fallback: 'روند کلی عملکرد سامانه',
            icon: Icons.show_chart_rounded,
          ),
        ),
        const SizedBox(height: _gap),
        _Triple(
          children: [
            _AiCard(
              data: data.aiInsight,
              height: 330,
              onDetails: onDetails,
              fallbackText: _marriageLine(data),
            ),
            _BarsCard(
              data: data.topCenters,
              height: 330,
              color: context.primary,
              icon: Icons.favorite_rounded,
              iconColor: context.feat,
              fallback: 'به ازدواج رسیده',
              metricFilters: true,
            ),
            _DonutCard(
              data: data.gender,
              height: 330,
              fallback: 'توزیع کاربران بر اساس جنسیت',
              icon: Icons.groups_rounded,
              iconColor: context.feat,
            ),
          ],
        ),
      ],
    );
  }
}

class _TrendCard extends StatelessWidget {
  const _TrendCard({
    required this.data,
    required this.height,
    required this.fallback,
    this.icon,
  });

  final AdvNamedTrend data;
  final double height;
  final String fallback;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final series = _trendSeries(context, data);
    return SizedBox(
      height: height,
      child: _GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardTitle(
              data.title.isEmpty ? fallback : data.title,
              icon: icon ?? Icons.show_chart_rounded,
              trailing: data.locked
                  ? Icon(Icons.lock_outline, size: 18, color: context.primary)
                  : null,
            ),
            if (series.isNotEmpty && !data.locked) ...[
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 14,
                runSpacing: 6,
                children: [
                  for (final item in series)
                    _Legend(color: item.color, label: item.label),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Expanded(
              child: data.locked
                  ? const _LockedNote()
                  : data.points.isEmpty
                      ? const _EmptyNote('داده‌ای در این بازه نیست')
                      : _LineChartBox(
                          labels: [for (final p in data.points) p.x],
                          series: series,
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LineChartBox extends StatelessWidget {
  const _LineChartBox({
    required this.labels,
    required this.series,
    this.fill = false,
    this.percent = false,
  });

  final List<String> labels;
  final List<_Series> series;
  final bool fill;
  final bool percent;

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty || series.isEmpty) {
      return const _EmptyNote('داده‌ای برای نمودار نیست');
    }
    var maxY = 1.0;
    for (final item in series) {
      for (final value in item.values) {
        if (value > maxY) maxY = value;
      }
    }
    if (maxY <= 0) maxY = 1;
    final step = math.max(1, (labels.length / 6).ceil());
    return LineChart(
      LineChartData(
        minX: 0,
        maxX: math.max(0, labels.length - 1).toDouble(),
        minY: 0,
        maxY: maxY * 1.22,
        clipData: const FlClipData.all(),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(
            color: context.outlineVariant.withValues(alpha: 0.7),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => context.onSurface,
            getTooltipItems: (spots) {
              return [
                for (final spot in spots)
                  spot.barIndex >= 0 && spot.barIndex < series.length
                      ? LineTooltipItem(
                          '${series[spot.barIndex].label}: ${_fa(percent ? spot.y : spot.y.round())}${percent ? '٪' : ''}',
                          TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: context.surface,
                          ),
                        )
                      : null,
              ];
            },
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                if (value < 0 || value > maxY * 1.22) {
                  return const SizedBox.shrink();
                }
                return Text(
                  percent ? '${_fa(value.round())}٪' : _compact(value),
                  style: _ts(
                    context,
                    10,
                    FontWeight.w600,
                    context.onSurfaceVariant,
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              reservedSize: 28,
              getTitlesWidget: (value, _) {
                final i = value.round();
                if ((value - i).abs() > 0.01 || i < 0 || i >= labels.length) {
                  return const SizedBox.shrink();
                }
                if (i % step != 0 && i != labels.length - 1) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    labels[i],
                    style: _ts(
                      context,
                      10,
                      FontWeight.w600,
                      context.onSurfaceVariant,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          for (final item in series)
            LineChartBarData(
              spots: [
                for (var i = 0; i < labels.length; i++)
                  FlSpot(
                    i.toDouble(),
                    i < item.values.length ? item.values[i] : 0,
                  ),
              ],
              isCurved: true,
              curveSmoothness: 0.32,
              preventCurveOverShooting: true,
              color: item.color,
              barWidth: 2.6,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: labels.length <= 16,
                getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
                  radius: 3.2,
                  color: item.color,
                  strokeWidth: 1.6,
                  strokeColor: context.surface,
                ),
              ),
              belowBarData: BarAreaData(
                show: fill,
                color: item.color.withValues(alpha: 0.10),
              ),
            ),
        ],
      ),
    );
  }
}

class _DonutCard extends StatelessWidget {
  const _DonutCard({
    required this.data,
    required this.height,
    required this.fallback,
    this.gauge = false,
    this.icon,
    this.iconColor,
  });

  final AdvDonut data;
  final double height;
  final String fallback;
  final bool gauge;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final painted = <_PaintSlice>[];
    if (gauge) {
      final percent = (data.percent ?? 0).toDouble().clamp(0, 100).toDouble();
      if (percent > 0) {
        painted.add(_PaintSlice('', percent, percent, context.primary));
      }
      if (percent < 100) {
        painted.add(
          _PaintSlice(
            '',
            math.max(100 - percent, 0.001),
            100 - percent,
            Color.alphaBlend(
              context.primary.withValues(alpha: 0.16),
              context.surface,
            ),
          ),
        );
      }
    } else {
      for (var i = 0; i < data.slices.length; i++) {
        final slice = data.slices[i];
        painted.add(
          _PaintSlice(
            slice.label,
            slice.value.toDouble(),
            slice.percent.toDouble(),
            _sliceColor(context, slice.key, i, slice.label),
          ),
        );
      }
    }

    final total = data.total == 0
        ? data.slices.fold<num>(0, (sum, slice) => sum + slice.value)
        : data.total;
    final centerTop = gauge
        ? '${_fa(data.percent ?? 0)}٪'
        : _faGrouped(total);
    final centerBottom = gauge
        ? (data.centerLabel.isNotEmpty ? data.centerLabel : 'از پرونده‌ها')
        : (data.totalLabel.isNotEmpty
            ? data.totalLabel
            : '${_faGrouped(total)} کاربر');
    final insight = data.insight.trim();
    final down = insight.contains('↓') ||
        insight.contains('-') ||
        (data.changePercent ?? 0) < 0;

    return SizedBox(
      height: height,
      child: _GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardTitle(
              data.title.isEmpty ? fallback : data.title,
              icon: icon ?? Icons.pie_chart_rounded,
              iconColor: iconColor,
            ),
            const SizedBox(height: 6),
            Expanded(
              child: painted.isEmpty
                  ? const _EmptyNote('داده‌ای برای این نمودار نیست')
                  : gauge
                      ? Column(
                          children: [
                            Expanded(
                              child: _DonutChart(
                                slices: painted,
                                centerTop: centerTop,
                                centerBottom: centerBottom,
                                big: true,
                                gap: 0,
                                progressGradient: [
                                  context.purpleColor,
                                  context.primary,
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            SizedBox(
                              height: 28,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (data.changePercent != null ||
                                      insight.isNotEmpty)
                                    _ChangeChip(
                                      text: insight.isNotEmpty
                                          ? insight
                                          : '${(data.changePercent ?? 0) >= 0 ? '↑' : '↓'} ${_fa((data.changePercent ?? 0).abs())}٪',
                                      down: down,
                                    ),
                                  if (data.sparkline.isNotEmpty) ...[
                                    const SizedBox(width: 8),
                                    SizedBox(
                                      width: 80,
                                      height: 22,
                                      child: _Sparkline(
                                        values: data.sparkline,
                                        color: context.primary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(
                              flex: 5,
                              child: _SliceLegend(slices: painted),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 6,
                              child: _DonutChart(
                                slices: painted,
                                centerTop: centerTop,
                                centerBottom: centerBottom,
                              ),
                            ),
                          ],
                        ),
            ),
            if (!gauge && insight.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                insight,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _ts(
                  context,
                  12,
                  FontWeight.w600,
                  context.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ChangeChip extends StatelessWidget {
  const _ChangeChip({required this.text, required this.down});

  final String text;
  final bool down;

  @override
  Widget build(BuildContext context) {
    final tone = down ? context.warning : context.success;
    final bg = down ? context.warningContainer : context.successContainer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text.toPersianDigit(),
        style: _ts(context, 12, FontWeight.w800, tone),
      ),
    );
  }
}

class _SliceLegend extends StatelessWidget {
  const _SliceLegend({required this.slices});

  final List<_PaintSlice> slices;

  @override
  Widget build(BuildContext context) {
    final total = slices.fold<double>(0, (sum, slice) => sum + slice.value);
    final visible = slices.where((s) => s.label.isNotEmpty).toList();
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final slice in visible)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: slice.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    slice.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _ts(context, 12, FontWeight.w700),
                  ),
                ),
                Text(
                  '${_fa(slice.percent > 0 ? slice.percent : (total <= 0 ? 0 : slice.value * 100 / total))}٪',
                  style: _ts(
                    context,
                    12,
                    FontWeight.w800,
                    context.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DonutChart extends StatelessWidget {
  const _DonutChart({
    required this.slices,
    required this.centerTop,
    required this.centerBottom,
    this.big = false,
    this.gap = 2,
    this.progressGradient,
  });

  final List<_PaintSlice> slices;
  final String centerTop;
  final String centerBottom;
  final bool big;
  final double gap;
  final List<Color>? progressGradient;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = math.min(
          constraints.maxWidth.isFinite ? constraints.maxWidth : 180,
          constraints.maxHeight.isFinite ? constraints.maxHeight : 180,
        );
        final outer = math.max(40.0, side / 2 - 4);
        final thickness = outer * (big ? 0.42 : 0.34);
        final holeR = math.max(28.0, outer - thickness);
        final alive = slices.where((s) => s.value > 0).toList(growable: false);
        final gradient = progressGradient;
        final sections = alive.isEmpty
            ? [
                PieChartSectionData(
                  value: 1,
                  color: context.primary100,
                  radius: thickness,
                  showTitle: false,
                ),
              ]
            : [
                for (var i = 0; i < alive.length; i++)
                  PieChartSectionData(
                    value: math.max(alive[i].value, 0.001),
                    color: alive[i].color,
                    gradient: gradient != null && i == 0
                        ? LinearGradient(colors: gradient)
                        : null,
                    radius: thickness,
                    showTitle: false,
                  ),
              ];
        return Stack(
          alignment: Alignment.center,
          children: [
            PieChart(
              PieChartData(
                sectionsSpace: gap,
                centerSpaceRadius: holeR,
                startDegreeOffset: -90,
                sections: sections,
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  centerTop,
                  textAlign: TextAlign.center,
                  style: _ts(
                    context,
                    big ? 34 : 20,
                    FontWeight.w900,
                    null,
                    1.0,
                  ),
                ),
                if (centerBottom.isNotEmpty)
                  Text(
                    centerBottom,
                    textAlign: TextAlign.center,
                    style: _ts(
                      context,
                      big ? 13 : 11,
                      FontWeight.w600,
                      context.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _BarsCard extends StatefulWidget {
  const _BarsCard({
    required this.data,
    required this.height,
    required this.color,
    this.icon,
    this.iconColor,
    this.fallback = 'مقایسه',
    this.metricFilters = false,
  });

  final AdvBars data;
  final double height;
  final Color color;
  final IconData? icon;
  final Color? iconColor;
  final String fallback;
  final bool metricFilters;

  @override
  State<_BarsCard> createState() => _BarsCardState();
}

class _BarsCardState extends State<_BarsCard> {
  late String _metric;

  @override
  void initState() {
    super.initState();
    _metric = widget.data.defaultMetric;
  }

  @override
  void didUpdateWidget(covariant _BarsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.defaultMetric != widget.data.defaultMetric ||
        oldWidget.data.metrics != widget.data.metrics) {
      _metric = widget.data.defaultMetric;
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final metrics = data.metrics;
    final showFilters = widget.metricFilters && metrics.isNotEmpty;
    return SizedBox(
      height: widget.height,
      child: _GlassCard(
        tint: widget.color,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardTitle(
              data.title.isEmpty ? widget.fallback : data.title,
              icon: widget.icon ?? Icons.bar_chart_rounded,
              iconColor: widget.iconColor ?? widget.color,
            ),
            if (showFilters) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final item in metrics)
                    _MetricPill(
                      label: item.label,
                      selected: _metric == item.value,
                      onTap: () => setState(() => _metric = item.value),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Expanded(
              child: data.bars.isEmpty
                  ? const _EmptyNote('موردی برای مقایسه نیست')
                  : _HBars(
                      bars: data.bars,
                      color: widget.color,
                      metric: showFilters ? _metric : '',
                    ),
            ),
          ],
        ),
      ),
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
    final tone = context.primary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 14,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: selected
                ? tone.withValues(alpha: 0.14)
                : context.surfaceContainerLow,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? tone.withValues(alpha: 0.55)
                  : context.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
          child: Text(
            label,
            style: _ts(
              context,
              12.5,
              selected ? FontWeight.w800 : FontWeight.w600,
              selected ? tone : context.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _HBars extends StatelessWidget {
  const _HBars({
    required this.bars,
    required this.color,
    this.metric = '',
  });

  final List<AdvBar> bars;
  final Color color;
  final String metric;

  @override
  Widget build(BuildContext context) {
    var maxValue = 1.0;
    for (final bar in bars) {
      final v = bar.metric(metric).toDouble();
      if (v > maxValue) maxValue = v;
    }
    return ListView.separated(
      primary: false,
      padding: EdgeInsets.zero,
      itemCount: bars.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final bar = bars[i];
        final value = bar.metric(metric);
        final factor = (value.toDouble() / maxValue).clamp(0.04, 1.0);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    bar.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _ts(context, 12.5, FontWeight.w700),
                  ),
                ),
                Text(
                  _faGrouped(value),
                  style: _ts(context, 12.5, FontWeight.w800, color),
                ),
              ],
            ),
            const SizedBox(height: 5),
            LayoutBuilder(
              builder: (context, constraints) {
                return Stack(
                  alignment: AlignmentDirectional.centerStart,
                  children: [
                    Container(
                      height: 12,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    Container(
                      height: 12,
                      width: constraints.maxWidth * factor,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }
}

/// میلهٔ افقی گروهی برای نتیجهٔ دارای سری (غیرجغرافیایی).
class _StackedHBars extends StatelessWidget {
  const _StackedHBars({
    required this.labels,
    required this.series,
    required this.percent,
  });

  final List<String> labels;
  final List<_Series> series;
  final bool percent;

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty || series.isEmpty) {
      return const _EmptyNote('داده‌ای برای نمودار نیست');
    }
    var maxTotal = 1.0;
    for (var i = 0; i < labels.length; i++) {
      var sum = 0.0;
      for (final s in series) {
        if (i < s.values.length) sum += s.values[i];
      }
      if (sum > maxTotal) maxTotal = sum;
    }
    return ListView.separated(
      primary: false,
      padding: EdgeInsets.zero,
      itemCount: labels.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        var rowTotal = 0.0;
        for (final s in series) {
          if (i < s.values.length) rowTotal += s.values[i];
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _ts(context, 12.5, FontWeight.w700),
                  ),
                ),
                Text(
                  percent
                      ? '${_fa(rowTotal.round())}٪'
                      : _faGrouped(rowTotal.round()),
                  style: _ts(context, 12.5, FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                height: 12,
                child: Row(
                  children: [
                    for (final s in series)
                      if (i < s.values.length && s.values[i] > 0)
                        Flexible(
                          flex: (s.values[i] * 1000).round().clamp(1, 1000000),
                          child: ColoredBox(color: s.color),
                        ),
                    if (rowTotal < maxTotal)
                      Flexible(
                        flex: ((maxTotal - rowTotal) * 1000)
                            .round()
                            .clamp(1, 1000000),
                        child: ColoredBox(
                          color: context.outlineVariant.withValues(alpha: 0.25),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AiCard extends StatelessWidget {
  const _AiCard({
    required this.data,
    required this.height,
    required this.onDetails,
    this.fallbackText = '',
  });

  final AdvInsight data;
  final double height;
  final VoidCallback onDetails;
  final String fallbackText;

  @override
  Widget build(BuildContext context) {
    final today = data.todayText.trim().isEmpty
        ? (data.text.trim().isEmpty ? fallbackText.trim() : data.text.trim())
        : data.todayText.trim();
    final general = data.generalText.trim().isEmpty
        ? data.suggestion.trim()
        : data.generalText.trim();
    final fill = Color.alphaBlend(
      context.primary.withValues(alpha: 0.22),
      context.primaryContainer,
    );
    final fillDeep = Color.alphaBlend(
      context.purpleColor.withValues(alpha: 0.18),
      context.primary50,
    );
    return SizedBox(
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [fill, fillDeep],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: context.primary.withValues(alpha: 0.22)),
          boxShadow: [
            BoxShadow(
              color: context.primary.withValues(alpha: 0.16),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [context.primary, context.purpleColor],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      color: context.onPrimary,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      data.title.isEmpty ? 'گزارش هوشمند' : data.title,
                      style: _ts(context, 15, FontWeight.w900),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: context.surface.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'AI',
                      style: _ts(context, 11, FontWeight.w900, context.primary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _AiSection(
                        title:
                            data.todayTitle.isEmpty ? 'امروز' : data.todayTitle,
                        body: today.isEmpty
                            ? 'هنوز رویدادی برای امروز ثبت نشده است.'
                            : today,
                        tone: context.info,
                      ),
                      const SizedBox(height: 10),
                      _AiSection(
                        title: data.generalTitle.isEmpty
                            ? 'گزارش کلی'
                            : data.generalTitle,
                        body: general.isEmpty
                            ? 'گزارش کلی پس از جمع‌آوری داده آماده می‌شود.'
                            : general,
                        tone: context.purpleColor,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: onDetails,
                  icon: Icon(
                    Icons.chevron_left_rounded,
                    size: 18,
                    color: context.primary,
                  ),
                  label: Text(
                    data.ctaLabel.isEmpty ? 'مشاهده جزئیات' : data.ctaLabel,
                    style: _ts(context, 12.5, FontWeight.w800, context.primary),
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

class _AiSection extends StatelessWidget {
  const _AiSection({
    required this.title,
    required this.body,
    required this.tone,
  });

  final String title;
  final String body;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: context.surface.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tone.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(title, style: _ts(context, 12.5, FontWeight.w900, tone)),
            ],
          ),
          const SizedBox(height: 6),
          Text(body, style: _ts(context, 12.5, FontWeight.w600, null, 1.65)),
        ],
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.filters,
    required this.scopeLabel,
    required this.activeCenterId,
    required this.activeRegionId,
    required this.status,
    required this.regionId,
    required this.centerId,
    required this.datePreset,
    required this.onStatus,
    required this.onRegion,
    required this.onCenter,
    required this.onPreset,
    required this.onApply,
    required this.onSwitchContext,
    this.onClearScope,
  });

  final AdvFilters filters;
  final String scopeLabel;
  final int activeCenterId;
  final int activeRegionId;
  final String status;
  final int? regionId;
  final int? centerId;
  final String datePreset;
  final ValueChanged<String> onStatus;
  final ValueChanged<int?> onRegion;
  final ValueChanged<int?> onCenter;
  final ValueChanged<String> onPreset;
  final VoidCallback onApply;
  final Future<void> Function(AdvContextOption option) onSwitchContext;
  final VoidCallback? onClearScope;

  String _scopeName(String scope) => switch (scope) {
        'global' => 'سراسری',
        'region' => 'موسسه‌ای',
        'center' => 'مرکزی',
        _ => scope,
      };

  @override
  Widget build(BuildContext context) {
    final showRegion =
        filters.regionSelectable && filters.regions.isNotEmpty;
    final centers = filters.centerSelectable
        ? _centersFor(filters.centers, regionId)
        : const <AdvFilterScope>[];
    final showCenter =
        filters.centerSelectable && centers.isNotEmpty;
    final contexts = filters.availableContexts;

    final fields = <Widget>[
      if (scopeLabel.trim().isNotEmpty)
        _ScopeLabelChip(label: scopeLabel.trim()),
      if (contexts.length > 1)
        _FilterField<String>(
          label: 'دامنهٔ عضویت',
          value: '$activeRegionId/$activeCenterId',
          items: [
            for (final c in contexts)
              (
                '${c.regionId}/${c.centerId}',
                '${c.label} — ${_scopeName(c.scope)}',
              ),
          ],
          onChanged: (key) async {
            if (key == null) return;
            for (final c in contexts) {
              if ('${c.regionId}/${c.centerId}' == key) {
                await onSwitchContext(c);
                return;
              }
            }
          },
        ),
      if (filters.statuses.isNotEmpty)
        _FilterField<String>(
          label: 'وضعیت',
          value: status,
          items: [
            for (final item in filters.statuses) (item.value, item.label),
          ],
          onChanged: (v) => onStatus(v ?? ''),
        ),
      if (showRegion)
        _FilterField<int>(
          label: 'موسسه',
          value: regionId ?? 0,
          items: [
            (0, 'همه موسسه‌ها'),
            for (final item in filters.regions) (item.id, item.name),
          ],
          onChanged: (v) => onRegion(v == null || v <= 0 ? null : v),
        ),
      if (showCenter)
        _FilterField<int>(
          label: 'مرکز',
          value: centerId ?? 0,
          items: [
            (0, 'بدون فیلتر مرکز'),
            for (final item in centers) (item.id, item.name),
          ],
          onChanged: (v) => onCenter(v == null || v <= 0 ? null : v),
        ),
      if (filters.datePresets.isNotEmpty)
        _FilterField<String>(
          label: 'بازه',
          value: datePreset,
          items: [
            for (final item in filters.datePresets) (item.value, item.label),
          ],
          onChanged: (v) {
            if (v != null && v.isNotEmpty) onPreset(v);
          },
        ),
    ];

    if (fields.isEmpty) return const SizedBox.shrink();

    final button = FilledButton.icon(
      onPressed: onApply,
      style: FilledButton.styleFrom(
        backgroundColor: context.primary,
        foregroundColor: context.onPrimary,
        elevation: 6,
        shadowColor: context.primary.withValues(alpha: 0.40),
        minimumSize: const Size(156, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: Icon(Icons.bar_chart_rounded, size: 18, color: context.onPrimary),
      label: Text(
        'نمایش گزارش',
        style: _ts(context, 13.5, FontWeight.w800, context.onPrimary),
      ),
    );

    final clear = onClearScope == null
        ? null
        : OutlinedButton.icon(
            onPressed: onClearScope,
            style: OutlinedButton.styleFrom(
              foregroundColor: context.primary,
              side: BorderSide(color: context.primary.withValues(alpha: 0.35)),
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
            label: Text(
              'دامنهٔ کامل',
              style: _ts(context, 13, FontWeight.w800, context.primary),
            ),
          );

    return _GlassCard(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final actions = <Widget>[
            if (clear != null) clear,
            button,
          ];
          if (constraints.maxWidth < 980) {
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                for (final field in fields.reversed)
                  SizedBox(width: 200, child: field),
                ...actions,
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
              const SizedBox(width: 12),
              if (clear != null) ...[
                clear,
                const SizedBox(width: 8),
              ],
              button,
            ],
          );
        },
      ),
    );
  }
}

class _ScopeLabelChip extends StatelessWidget {
  const _ScopeLabelChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'دامنهٔ فعال',
          style: _ts(context, 11.5, FontWeight.w700, context.onSurfaceVariant),
        ),
        const SizedBox(height: 6),
        Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Color.alphaBlend(
              context.primary.withValues(alpha: 0.10),
              context.surface,
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: context.primary.withValues(alpha: 0.18)),
          ),
          child: Row(
            children: [
              Icon(Icons.public_rounded, size: 16, color: context.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label.replaceAll('منطقه', 'موسسه'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _ts(context, 13, FontWeight.w800, context.primary),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FilterField<T> extends StatelessWidget {
  const _FilterField({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<(T, String)> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    // خالی یا فقط یک گزینهٔ بی‌معنا → اصلاً نشان نده
    if (items.isEmpty) return const SizedBox.shrink();
    final selected = items.any((e) => e.$1 == value) ? value : items.first.$1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: _ts(context, 11.5, FontWeight.w700, context.onSurfaceVariant),
        ),
        const SizedBox(height: 6),
        Container(
          height: 46,
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: context.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: context.outlineVariant),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              key: ValueKey('adv-filter-$label-$selected'),
              isExpanded: true,
              value: selected,
              borderRadius: BorderRadius.circular(10),
              dropdownColor: context.surface,
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: context.primary,
              ),
              style: _ts(context, 13, FontWeight.w700),
              items: [
                for (final item in items)
                  DropdownMenuItem<T>(
                    value: item.$1,
                    child: Text(
                      item.$2,
                      overflow: TextOverflow.ellipsis,
                      style: _ts(context, 13, FontWeight.w600),
                    ),
                  ),
              ],
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

class _ReportTabs extends StatelessWidget {
  const _ReportTabs({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 720;
        if (!narrow) {
          return Row(
            children: [
              for (var i = 0; i < _tabs.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _chip(i)),
              ],
            ],
          );
        }
        return Column(
          children: [
            Row(
              children: [
                for (var i = 0; i < 2; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: _chip(i)),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 2; i < _tabs.length; i++) ...[
                  if (i > 2) const SizedBox(width: 8),
                  Expanded(child: _chip(i)),
                ],
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _chip(int i) {
    return _TabChip(
      label: _tabs[i],
      icon: _tabIcons[i],
      selected: index == i,
      onTap: () => onChanged(i),
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? context.onPrimary : context.onSurface;
    final bg = selected
        ? context.primary
        : Color.alphaBlend(
            context.surface.withValues(alpha: 0.88),
            context.primary50,
          );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Ink(
          height: 48,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? context.primary : context.outlineVariant,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: context.primary.withValues(alpha: 0.28),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: fg),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _ts(context, 13.5, FontWeight.w800, fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ComprehensivePanel extends StatelessWidget {
  const _ComprehensivePanel({
    required this.data,
    required this.geoMode,
    required this.filterRegionId,
    required this.filterCenterId,
    required this.onGeoMode,
    required this.onRegion,
    required this.onCenter,
    required this.onClearScope,
  });

  final AdvComprehensive data;
  final String geoMode;
  final int? filterRegionId;
  final int? filterCenterId;
  final ValueChanged<String> onGeoMode;
  final ValueChanged<int?> onRegion;
  final ValueChanged<int?> onCenter;
  final VoidCallback onClearScope;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _OlapCard(
          data: data.olap,
          geoMode: geoMode,
          selectedRegionId: filterRegionId ?? -1,
          selectedCenterId: filterCenterId ?? -1,
          onGeoMode: onGeoMode,
          onRegion: onRegion,
          onCenter: onCenter,
          onClearScope: onClearScope,
        ),
        const SizedBox(height: _gap),
        _GroupedBarsCard(data: data.monthlyByService, height: 400),
        const SizedBox(height: _gap),
        _Pair(
          a: _TrendCard(
            data: data.incomeExpense,
            height: 340,
            fallback: 'روند درآمد و هزینه‌ها',
            icon: Icons.account_balance_wallet_outlined,
          ),
          b: _DonutCard(
            data: data.ageDistribution,
            height: 340,
            fallback: 'توزیع پرونده‌ها به تفکیک سن',
            icon: Icons.pie_chart_outline_rounded,
          ),
        ),
        const SizedBox(height: _gap),
        _Pair(
          a: _FunnelCard(data: data.marriageFunnel),
          b: _TrendCard(
            data: data.smartSearchTrend,
            height: 340,
            fallback: 'تعداد جستجوی هوشمند',
            icon: Icons.travel_explore_rounded,
          ),
        ),
      ],
    );
  }
}

class _GroupedBarsCard extends StatelessWidget {
  const _GroupedBarsCard({required this.data, required this.height});

  final AdvNamedTrend data;
  final double height;

  @override
  Widget build(BuildContext context) {
    final series = _trendSeries(context, data);
    return SizedBox(
      height: height,
      child: _GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardTitle(
              data.title.isEmpty ? 'آمار ماهانه به تفکیک نوع خدمت' : data.title,
              icon: Icons.bar_chart_rounded,
            ),
            if (series.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 14,
                runSpacing: 6,
                children: [
                  for (final item in series)
                    _Legend(color: item.color, label: item.label),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Expanded(
              child: data.points.isEmpty
                  ? const _EmptyNote('داده‌ای در این بازه نیست')
                  : _VBarChart(
                      labels: [for (final p in data.points) p.x],
                      series: series,
                      percent: false,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OlapCard extends StatelessWidget {
  const _OlapCard({
    required this.data,
    required this.geoMode,
    required this.selectedRegionId,
    required this.selectedCenterId,
    required this.onGeoMode,
    required this.onRegion,
    required this.onCenter,
    required this.onClearScope,
  });

  final AdvOlap data;
  final String geoMode;
  final int selectedRegionId;
  final int selectedCenterId;
  final ValueChanged<String> onGeoMode;
  final ValueChanged<int?> onRegion;
  final ValueChanged<int?> onCenter;
  final VoidCallback onClearScope;

  @override
  Widget build(BuildContext context) {
    // همان کارت نقشهٔ /dashboard: نقشه تاریک + رقابت استان‌ها + چیپ فیلتر
    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(
            data.title.isEmpty ? 'تراکم جغرافیایی متقاضیان' : data.title,
            icon: Icons.map_rounded,
            iconColor: context.info,
          ),
          const SizedBox(height: 4),
          Text(
            'رادار زنده · رقابت استان‌ها · فیلتر موسسه/مرکز',
            style: _ts(context, 12, FontWeight.w600, context.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 500,
            child: data.map.isEmpty
                ? const _EmptyNote('نقشه‌ای برای این دامنه نیست')
                : DashboardRegionMapCard(
                    payload: data.map,
                    onRegion: onRegion,
                    onCenter: (id) => onCenter(id),
                    onClear: onClearScope,
                    selectedRegionId: selectedRegionId,
                    selectedCenterId: selectedCenterId,
                    geoMode: geoMode.isEmpty ? data.map.geoMode : geoMode,
                    onGeoMode: onGeoMode,
                  ),
          ),
        ],
      ),
    );
  }
}

class _FunnelCard extends StatelessWidget {
  const _FunnelCard({required this.data});

  final AdvFunnel data;

  @override
  Widget build(BuildContext context) {
    final layers = data.layers;
    final top = layers.isEmpty ? 1 : layers.first.value;
    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(
            data.title.isEmpty ? 'تحلیل قیف ازدواج' : data.title,
            icon: Icons.filter_alt_rounded,
            iconColor: context.purpleColor,
          ),
          const SizedBox(height: 14),
          if (layers.isEmpty)
            const _EmptyNote('لایه‌ای برای قیف نیست')
          else
            for (var i = 0; i < layers.length; i++) ...[
              _TrapezoidLayer(
                layer: layers[i],
                index: i,
                count: layers.length,
                top: top <= 0 ? 1 : top,
              ),
              if (i < layers.length - 1) const SizedBox(height: 6),
            ],
        ],
      ),
    );
  }
}

class _TrapezoidLayer extends StatelessWidget {
  const _TrapezoidLayer({
    required this.layer,
    required this.index,
    required this.count,
    required this.top,
  });

  final AdvFunnelLayer layer;
  final int index;
  final int count;
  final num top;

  @override
  Widget build(BuildContext context) {
    final color = _funnelColor(context, layer.tone, index);
    final span = math.max(count - 1, 1);
    final factor = (1 - index * (0.40 / span)).clamp(0.48, 1.0);
    final pct = index == 0 ? null : (layer.value * 100 / top).round();
    final caption = pct == null
        ? '${layer.label}   ${_faGrouped(layer.value)}'
        : '${layer.label}   ${_faGrouped(layer.value)}   (${_fa(pct)}٪)';
    return Align(
      child: FractionallySizedBox(
        widthFactor: factor,
        child: ClipPath(
          clipper: const _FunnelClipper(),
          child: Container(
            height: 52,
            alignment: Alignment.center,
            color: color,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              caption,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: _ts(context, 12, FontWeight.w800, _inkOn(color, context)),
            ),
          ),
        ),
      ),
    );
  }
}

class _FunnelClipper extends CustomClipper<Path> {
  const _FunnelClipper();

  @override
  Path getClip(Size size) {
    final inset = size.width * 0.045;
    return Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width - inset, size.height)
      ..lineTo(inset, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant _FunnelClipper oldClipper) => false;
}

class _FinanceTable extends StatelessWidget {
  const _FinanceTable({required this.data});

  final AdvFinanceTable data;

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(
            data.title.isEmpty ? 'گزارش مالی تفصیلی' : data.title,
            icon: Icons.account_balance_outlined,
            trailing: data.locked
                ? Icon(Icons.lock_outline, size: 18, color: context.primary)
                : null,
          ),
          const SizedBox(height: 10),
          if (data.locked)
            const _LockedNote()
          else if (data.rows.isEmpty)
            const _EmptyNote('ردیف مالی ثبت نشده')
          else ...[
            const _FinanceHead(),
            for (final row in data.rows) _FinanceRowTile(row: row),
          ],
        ],
      ),
    );
  }
}

class _FinanceHead extends StatelessWidget {
  const _FinanceHead();

  @override
  Widget build(BuildContext context) {
    final style = _ts(context, 11.5, FontWeight.w700, context.onSurfaceVariant);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: context.primaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          SizedBox(width: 36, child: Text('ردیف', style: style)),
          Expanded(flex: 4, child: Text('شرح', style: style)),
          Expanded(flex: 3, child: Text('مبلغ (تومان)', style: style)),
          Expanded(flex: 2, child: Text('درصد', style: style)),
        ],
      ),
    );
  }
}

class _PercentChip extends StatelessWidget {
  const _PercentChip({required this.percent, required this.tone});

  final num percent;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Color.alphaBlend(tone.withValues(alpha: 0.16), context.surface),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '${_fa(percent)}٪',
        style: _ts(context, 12, FontWeight.w800, tone),
      ),
    );
  }
}

class _FinanceRowTile extends StatelessWidget {
  const _FinanceRowTile({required this.row});

  final AdvFinanceRow row;

  @override
  Widget build(BuildContext context) {
    final weight = row.isTotal ? FontWeight.w900 : FontWeight.w700;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: row.isTotal ? context.primaryContainer : null,
        border: Border(
          bottom: BorderSide(
            color: context.outlineVariant.withValues(alpha: 0.8),
          ),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text(
              row.isTotal ? '' : _fa(row.index),
              style: _ts(context, 12, weight),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(row.label, style: _ts(context, 13, weight)),
          ),
          Expanded(
            flex: 3,
            child: Text(
              row.amountDisplay.isEmpty
                  ? _faGrouped(row.amount)
                  : row.amountDisplay.toPersianDigit(),
              style: _ts(context, 13, weight),
            ),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: _PercentChip(
                percent: row.percent,
                tone: row.isTotal
                    ? context.primary
                    : _seriesPalette(context)[row.index % _seriesPalette(context).length],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FinancialPanel extends StatelessWidget {
  const _FinancialPanel({required this.data});

  final AdvFinancial data;

  @override
  Widget build(BuildContext context) {
    if (data.locked) {
      return const _LockedCard(
        title: 'گزارش مالی',
        message: 'گزارش مالی برای این نقش در دسترس نیست.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (data.kpis.isNotEmpty) ...[
          _FinanceKpiRow(items: data.kpis),
          const SizedBox(height: _gap),
        ],
        _Pair(
          aFlex: 3,
          bFlex: 2,
          a: _TrendCard(
            data: data.incomeTrend,
            height: 320,
            fallback: 'روند درآمد',
            icon: Icons.show_chart_rounded,
          ),
          b: _DonutCard(
            data: data.byType,
            height: 320,
            fallback: 'تفکیک درآمد',
            icon: Icons.donut_large_rounded,
          ),
        ),
        const SizedBox(height: _gap),
        _FinanceTable(data: data.table),
      ],
    );
  }
}

class _FinanceKpiRow extends StatelessWidget {
  const _FinanceKpiRow({required this.items});

  final List<KpiItem> items;

  @override
  Widget build(BuildContext context) {
    const tones = ['warning', 'primary', 'info', 'success', 'feat'];
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth < 700 ? 2 : math.min(items.length, 5);
        final width = (constraints.maxWidth - (cols - 1) * 12) / cols;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (var i = 0; i < items.length; i++)
              SizedBox(
                width: width,
                child: _FinanceChip(
                  item: items[i],
                  tone: _tone(context, tones[i % tones.length]),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _FinanceChip extends StatelessWidget {
  const _FinanceChip({required this.item, required this.tone});

  final KpiItem item;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final change = item.changePercent;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Color.alphaBlend(tone.withValues(alpha: 0.14), context.surface),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tone.withValues(alpha: 0.22)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _ts(context, 12, FontWeight.w700, context.onSurfaceVariant),
            ),
            const SizedBox(height: 4),
            Text(
              _faGrouped(item.value),
              style: _ts(context, 18, FontWeight.w900, tone),
            ),
            if (change != null)
              Text(
                '${change >= 0 ? '↑' : '↓'} ${_fa(change.abs())}٪',
                style: _ts(
                  context,
                  11.5,
                  FontWeight.w800,
                  change >= 0 ? context.success : context.warning,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CentersPanel extends StatelessWidget {
  const _CentersPanel({required this.data});

  final AdvCenters data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CenterScorecardCard(data: data.scorecard),
        const SizedBox(height: _gap),
        _CenterScoreSectionsGrid(sections: data.scorecard.sections),
      ],
    );
  }
}

class _CenterScorecardCard extends StatelessWidget {
  const _CenterScorecardCard({required this.data});

  final AdvScorecard data;

  @override
  Widget build(BuildContext context) {
    final score = data.score.round().clamp(0, 100);
    final tone = score >= 85
        ? context.success
        : score >= 70
            ? context.info
            : score >= 50
                ? context.warning
                : context.redColor;
    return _GlassCard(
      tint: tone,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final narrow = constraints.maxWidth < 720;
          final gauge = SizedBox(
            width: narrow ? double.infinity : 180,
            height: 148,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 120,
                  height: 120,
                  child: CircularProgressIndicator(
                    value: score / 100.0,
                    strokeWidth: 10,
                    backgroundColor: tone.withValues(alpha: 0.12),
                    color: tone,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _fa(score),
                      style: _ts(context, 34, FontWeight.w900, tone, 1),
                    ),
                    Text(
                      data.grade.isEmpty ? '—' : data.grade,
                      style: _ts(context, 13, FontWeight.w800, tone),
                    ),
                  ],
                ),
              ],
            ),
          );
          final body = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                data.title.isEmpty ? 'شاخص عملکرد خودِ مرکز' : data.title,
                style: _ts(context, 22, FontWeight.w900),
              ),
              const SizedBox(height: 6),
              Text(
                data.templateName.isEmpty
                    ? (data.subtitle.isEmpty
                        ? 'کارنامهٔ عملیاتی مرکز — مستقل از کارکنان'
                        : data.subtitle)
                    : data.templateName,
                style: _ts(
                  context,
                  15,
                  FontWeight.w800,
                  context.primary,
                ),
              ),
              if (data.templateNote.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  data.templateNote,
                  style: _ts(
                    context,
                    13.5,
                    FontWeight.w600,
                    context.onSurfaceVariant,
                    1.55,
                  ),
                ),
              ] else if (data.subtitle.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  data.subtitle,
                  style: _ts(
                    context,
                    13.5,
                    FontWeight.w600,
                    context.onSurfaceVariant,
                    1.55,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final metric in data.metrics)
                    _ScoreMetricChip(
                      label: metric.label,
                      value: _faGrouped(metric.value),
                      tone: tone,
                    ),
                ],
              ),
            ],
          );
          if (narrow) {
            return Column(
              children: [
                gauge,
                const SizedBox(height: 12),
                body,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              gauge,
              const SizedBox(width: 18),
              Expanded(child: body),
            ],
          );
        },
      ),
    );
  }
}

class _CenterScoreSectionsGrid extends StatelessWidget {
  const _CenterScoreSectionsGrid({required this.sections});

  final List<AdvScoreSection> sections;

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(
            'ابعاد کارنامهٔ خودِ مرکز',
            icon: Icons.fact_check_rounded,
            iconColor: context.info,
          ),
          const SizedBox(height: 8),
          Text(
            'هر کارت یک بُعد جدا برای خود مرکز است (نه کارکنان). '
            'بالای کارت نوشته شده برای کجاست؛ زیرش معیار و عدد واقعی آمده. '
            'جزئیات افراد را در تب «عملکرد کارکنان» ببینید.',
            style: _ts(
              context,
              14,
              FontWeight.w600,
              context.onSurfaceVariant,
              1.55,
            ),
          ),
          const SizedBox(height: 12),
          if (sections.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: _EmptyNote('داده‌ای برای امتیاز مرکز نیست'),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final cols = constraints.maxWidth < 700
                    ? 1
                    : constraints.maxWidth < 1100
                        ? 2
                        : 3;
                final width =
                    (constraints.maxWidth - (cols - 1) * 12) / cols;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final section in sections)
                      SizedBox(
                        width: width,
                        child: _CenterScoreSectionCard(section: section),
                      ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _CenterScoreSectionCard extends StatelessWidget {
  const _CenterScoreSectionCard({required this.section});

  final AdvScoreSection section;

  @override
  Widget build(BuildContext context) {
    final score = section.score.round().clamp(0, 100);
    final tone = score >= 85
        ? context.success
        : score >= 70
            ? context.info
            : score >= 50
                ? context.warning
                : context.redColor;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: Color.alphaBlend(tone.withValues(alpha: 0.08), context.surface),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tone.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  section.label,
                  style: _ts(context, 16.5, FontWeight.w900),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: tone.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'وزن ${_fa(section.weight)}٪',
                  style: _ts(context, 12, FontWeight.w800, tone),
                ),
              ),
            ],
          ),
          if (section.scope.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              section.scope,
              style: _ts(context, 13, FontWeight.w800, context.primary),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 58,
                height: 58,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: score / 100.0,
                      strokeWidth: 5.5,
                      backgroundColor: tone.withValues(alpha: 0.12),
                      color: tone,
                    ),
                    Text(
                      _fa(score),
                      style: _ts(context, 15, FontWeight.w900, tone),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  section.grade.isEmpty ? '—' : section.grade,
                  style: _ts(context, 15, FontWeight.w800, tone),
                ),
              ),
            ],
          ),
          if (section.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              section.description,
              style: _ts(
                context,
                13.5,
                FontWeight.w600,
                context.onSurfaceVariant,
                1.55,
              ),
            ),
          ],
          if (section.criteria.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final c in section.criteria) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.label,
                          style: _ts(context, 13.5, FontWeight.w800),
                        ),
                        if (c.hint.isNotEmpty)
                          Text(
                            c.hint,
                            style: _ts(
                              context,
                              12,
                              FontWeight.w600,
                              context.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    _faGrouped(c.value),
                    style: _ts(context, 13, FontWeight.w900, tone),
                  ),
                ],
              ),
              const SizedBox(height: 6),
            ],
          ],
        ],
      ),
    );
  }
}

class _ScoreMetricChip extends StatelessWidget {
  const _ScoreMetricChip({
    required this.label,
    required this.value,
    required this.tone,
  });

  final String label;
  final String value;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Color.alphaBlend(tone.withValues(alpha: 0.10), context.surface),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tone.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: _ts(context, 11.5, FontWeight.w700, context.onSurfaceVariant),
          ),
          const SizedBox(height: 2),
          Text(value, style: _ts(context, 16, FontWeight.w900, tone)),
        ],
      ),
    );
  }
}

class _StaffScoreGrid extends StatelessWidget {
  const _StaffScoreGrid({required this.data});

  final ManagerMediatorsLike data;

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(
            data.title.trim().isEmpty
                ? 'کارنامهٔ جامع کارکنان'
                : data.title,
            icon: Icons.workspace_premium_rounded,
            iconColor: context.warning,
          ),
          const SizedBox(height: 8),
          Text(
            data.subtitle.trim().isEmpty
                ? 'نمره از پرونده، ازدواج، جلسات، ارجاع/تفسیر آزمون و تدریس دوره در دامنهٔ فیلتر فعلی ساخته می‌شود.'
                : data.subtitle,
            style: _ts(
              context,
              13.5,
              FontWeight.w600,
              context.onSurfaceVariant,
              1.55,
            ),
          ),
          const SizedBox(height: 14),
          if (data.rows.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: _EmptyNote('کارکنی با فعالیت در این دامنه نیست'),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final cols = constraints.maxWidth < 760
                    ? 1
                    : constraints.maxWidth < 1180
                        ? 2
                        : 3;
                final width =
                    (constraints.maxWidth - (cols - 1) * 12) / cols;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final row in data.rows)
                      SizedBox(
                        width: width,
                        child: _StaffScoreCard(row: row),
                      ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _StaffScoreCard extends StatelessWidget {
  const _StaffScoreCard({required this.row});

  final Map<String, dynamic> row;

  @override
  Widget build(BuildContext context) {
    final score = _asNum(row['score']).round().clamp(0, 100);
    final tone = score >= 85
        ? context.success
        : score >= 70
            ? context.info
            : score >= 50
                ? context.warning
                : context.redColor;
    final metrics = <(String, String, String)>[
      (
        'پرونده فعال',
        _show(row['open_cases']),
        'پرونده‌های در جریان این فرد',
      ),
      (
        'ازدواج موفق',
        _show(row['married'] ?? row['introductions']),
        'پرونده‌های رسیده‌به ازدواج زیر مسئولیت',
      ),
      (
        'جلسات تکمیل‌شده',
        _show(row['sessions'] ?? row['visits']),
        'جلسات برگزار و تکمیل‌شده توسط فرد',
      ),
      (
        'آزمون ارجاعی',
        _show(row['exams_assigned']),
        'آزمون‌هایی که به متقاضی ارجاع داده',
      ),
      (
        'تفسیر آزمون',
        _show(row['exams_reviewed']),
        'نتایجی که تفسیر/بررسی کرده',
      ),
      (
        'تدریس دوره',
        _show(row['courses_taught']),
        'دوره‌هایی که به‌عنوان مدرس دارد',
      ),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: Color.alphaBlend(tone.withValues(alpha: 0.07), context.surface),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tone.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _show(row['name']),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _ts(context, 16, FontWeight.w900),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _show(row['role']),
                      style: _ts(
                        context,
                        12.5,
                        FontWeight.w700,
                        context.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: tone.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _fa(score),
                      style: _ts(context, 18, FontWeight.w900, tone, 1),
                    ),
                    Text(
                      _show(row['grade']),
                      style: _ts(context, 10.5, FontWeight.w800, tone),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'معیارهای نمره — همهٔ فعالیت‌های فرد در سامانه',
            style: _ts(context, 12.5, FontWeight.w800, context.primary),
          ),
          const SizedBox(height: 10),
          for (final m in metrics) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.$1, style: _ts(context, 13, FontWeight.w800)),
                      Text(
                        m.$3,
                        style: _ts(
                          context,
                          11.5,
                          FontWeight.w600,
                          context.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(m.$2, style: _ts(context, 15, FontWeight.w900, tone)),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _StaffDetailsPanel extends StatelessWidget {
  const _StaffDetailsPanel({required this.staff});

  final ManagerMediatorsLike staff;

  @override
  Widget build(BuildContext context) {
    return _StaffScoreGrid(data: staff);
  }
}

class _ExplorerDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          context.purpleColor.withValues(alpha: 0.08),
          context.surface,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.purpleColor.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Icon(Icons.insights_rounded, color: context.purpleColor, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'کاوشگر تحلیل داده',
                  style: _ts(context, 16, FontWeight.w900),
                ),
                const SizedBox(height: 2),
                Text(
                  'این بخش جدا از گزارش‌های بالاست و فیلترهای خودش را دارد',
                  style: _ts(
                    context,
                    12,
                    FontWeight.w600,
                    context.onSurfaceVariant,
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

const _provinceNames = [
  'آذربایجان شرقی',
  'آذربایجان غربی',
  'اردبیل',
  'اصفهان',
  'البرز',
  'ایلام',
  'بوشهر',
  'تهران',
  'چهارمحال و بختیاری',
  'خراسان جنوبی',
  'خراسان رضوی',
  'خراسان شمالی',
  'خوزستان',
  'زنجان',
  'سمنان',
  'سیستان و بلوچستان',
  'فارس',
  'قزوین',
  'قم',
  'کردستان',
  'کرمان',
  'کرمانشاه',
  'کهگیلویه و بویراحمد',
  'گلستان',
  'گیلان',
  'لرستان',
  'مازندران',
  'مرکزی',
  'هرمزگان',
  'همدان',
  'یزد',
];

bool _isProvinceAxis(AnalyticsResult data) {
  final x = data.xLabel;
  return x.contains('استان') ||
      x.contains('محل تولد') ||
      x.contains('محل سکونت');
}

String _provinceShapeName(String raw) {
  var text = raw.trim();
  text = text.replaceAll('استان', '').replaceAll('، ایران', '').trim();
  for (final name in _provinceNames) {
    if (text == name || text.contains(name)) return name;
  }
  return text;
}

/// هر ترکیب با محور استان → نقشه؛ با سری (مثلاً رشته) چیپ انتخاب روی نقشه.
class _ProvinceAnalyticsMap extends StatefulWidget {
  const _ProvinceAnalyticsMap({required this.result});

  final AnalyticsResult result;

  @override
  State<_ProvinceAnalyticsMap> createState() => _ProvinceAnalyticsMapState();
}

class _ProvinceAnalyticsMapState extends State<_ProvinceAnalyticsMap> {
  /// null = جمع همهٔ سری‌ها؛ وگرنه کلید ستون (مثلاً یک رشته تحصیلی).
  String? _seriesKey;

  @override
  void didUpdateWidget(covariant _ProvinceAnalyticsMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.result, widget.result)) {
      final keys = widget.result.seriesKeys;
      if (_seriesKey != null && !keys.contains(_seriesKey)) {
        _seriesKey = null;
      }
    }
  }

  num _valueOf(AnalyticsBucket bucket) {
    final key = _seriesKey;
    if (key != null && widget.result.isStacked) {
      return bucket.values[key] ?? 0;
    }
    // پاسخ سری‌دار معمولاً فقط `values` دارد و `value` صفر است —
    // برای «همه» جمع ستون‌های سری را بگذار.
    if (widget.result.isStacked && bucket.values.isNotEmpty) {
      return bucket.values.values.fold<num>(0, (a, b) => a + b);
    }
    return bucket.value;
  }

  String get _metricLabel {
    final base = widget.result.metricLabel.trim().isEmpty
        ? 'تعداد'
        : widget.result.metricLabel.trim();
    final key = _seriesKey;
    if (key == null || !widget.result.isStacked) return base;
    for (final col in widget.result.columns) {
      if (col.key == key) {
        final series = col.label.trim();
        return series.isEmpty ? base : '$base · $series';
      }
    }
    return base;
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final columns = result.columns;
    final showSeries = result.isStacked && columns.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showSeries) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _MetricPill(
                  label: 'همه',
                  selected: _seriesKey == null,
                  onTap: () => setState(() => _seriesKey = null),
                ),
                for (final col in columns) ...[
                  const SizedBox(width: 8),
                  _MetricPill(
                    label: col.label,
                    selected: _seriesKey == col.key,
                    onTap: () => setState(() => _seriesKey = col.key),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _seriesKey == null
                ? 'نقشه: مجموع ${result.seriesLabel ?? 'سری'} در هر استان'
                : 'نقشه: $_metricLabel در هر استان',
            style: _ts(
              context,
              12,
              FontWeight.w600,
              context.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
        ],
        Expanded(
          child: Builder(
            builder: (context) {
              final provinces = <MapProvince>[
                for (final bucket in result.buckets)
                  MapProvince(
                    name: _provinceShapeName(bucket.x),
                    value: _valueOf(bucket).round(),
                  ),
              ];
              final hasSignal = provinces.any((p) => p.value > 0);
              if (!hasSignal) {
                return Center(
                  child: Text(
                    showSeries && _seriesKey != null
                        ? 'برای «$_metricLabel» در استان‌ها عددی نیست — سری دیگری را انتخاب کنید'
                        : 'برای این ترکیب در استان‌ها عددی ثبت نشده',
                    textAlign: TextAlign.center,
                    style: _ts(
                      context,
                      13,
                      FontWeight.w700,
                      context.onSurfaceVariant,
                    ),
                  ),
                );
              }
              return IranProvinceChoropleth(
                metricLabel: _metricLabel,
                provinces: provinces,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _AnalyticsBody extends StatelessWidget {
  const _AnalyticsBody({required this.result, required this.colors});

  final AnalyticsResult result;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    // قانون: هر چیزی با محور استان/محل سکونت/محل تولد فقط روی نقشه
    // (حتی استان × رشته تحصیلی — نه میلهٔ گروهی).
    if (_isProvinceAxis(result)) {
      return _ProvinceAnalyticsMap(result: result);
    }
    final type = result.chartType;
    if (type == 'pie' || type == 'donut') {
      final slices = <_PaintSlice>[];
      var total = 0.0;
      for (final bucket in result.buckets) {
        total += bucket.value.toDouble();
      }
      for (var i = 0; i < result.buckets.length; i++) {
        final bucket = result.buckets[i];
        final value = bucket.value.toDouble();
        slices.add(
          _PaintSlice(
            bucket.x,
            value,
            total <= 0 ? 0 : value * 100 / total,
            _sliceColor(context, '', i, bucket.x),
          ),
        );
      }
      // همان چیدمان دونات‌های صفحه: راهنما راست، دونات چپ
      return Row(
        children: [
          Expanded(flex: 5, child: _SliceLegend(slices: slices)),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: _DonutChart(
              slices: slices,
              centerTop: _faGrouped(total),
              centerBottom: result.metricLabel,
            ),
          ),
        ],
      );
    }

    final series = _analyticsSeries(result, colors);
    final longLabels = result.buckets.any((b) => b.x.trim().length > 8);
    // رتبه/برچسب بلند بدون سری → میلهٔ افقی ساده
    if (!result.isStacked &&
        (type == 'ranking' || (longLabels && type != 'line'))) {
      return _HBars(
        bars: [
          for (final bucket in result.buckets)
            AdvBar(label: bucket.x, value: bucket.value),
        ],
        color: colors.first,
      );
    }
    // با سری غیرجغرافیایی همیشه میلهٔ گروهی
    if (result.isStacked &&
        (type == 'ranking' || longLabels || type == 'bar')) {
      return Column(
        children: [
          if (series.length > 1)
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 4,
              children: [
                for (final item in series)
                  _Legend(color: item.color, label: item.label),
              ],
            ),
          if (series.length > 1) const SizedBox(height: 8),
          Expanded(
            child: _StackedHBars(
              labels: [for (final b in result.buckets) b.x],
              series: series,
              percent: result.metricPercent,
            ),
          ),
        ],
      );
    }
    if (type == 'line' || type == 'area') {
      return Column(
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 4,
            children: [
              for (final item in series) _Legend(color: item.color, label: item.label),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _LineChartBox(
              labels: [for (final b in result.buckets) b.x],
              series: series,
              fill: type == 'area',
              percent: result.metricPercent,
            ),
          ),
        ],
      );
    }
    return Column(
      children: [
        if (series.length > 1)
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 4,
            children: [
              for (final item in series) _Legend(color: item.color, label: item.label),
            ],
          ),
        if (series.length > 1) const SizedBox(height: 8),
        Expanded(
          child: _VBarChart(
            labels: [for (final b in result.buckets) b.x],
            series: series,
            percent: result.metricPercent,
          ),
        ),
      ],
    );
  }

  List<_Series> _analyticsSeries(AnalyticsResult result, List<Color> colors) {
    if (!result.isStacked || result.columns.isEmpty) {
      return [
        _Series(
          label: result.metricLabel,
          color: colors.first,
          values: [for (final b in result.buckets) b.value.toDouble()],
        ),
      ];
    }
    return [
      for (var i = 0; i < result.columns.length; i++)
        _Series(
          label: result.columns[i].label,
          color: colors[i % colors.length],
          values: [
            for (final bucket in result.buckets)
              (bucket.values[result.columns[i].key] ?? 0).toDouble(),
          ],
        ),
    ];
  }
}

class _VBarChart extends StatelessWidget {
  const _VBarChart({
    required this.labels,
    required this.series,
    required this.percent,
  });

  final List<String> labels;
  final List<_Series> series;
  final bool percent;

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty || series.isEmpty) {
      return const _EmptyNote('داده‌ای برای نمودار نیست');
    }
    var maxY = 1.0;
    for (final item in series) {
      for (final value in item.values) {
        if (value > maxY) maxY = value;
      }
    }
    final rodWidth = labels.length > 10
        ? 8.0
        : series.length > 2
            ? 10.0
            : 16.0;
    return BarChart(
      BarChartData(
        maxY: maxY <= 0 ? 1 : maxY * 1.15,
        alignment: labels.length <= 3
            ? BarChartAlignment.spaceAround
            : BarChartAlignment.spaceEvenly,
        groupsSpace: 14,
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(
            color: context.outlineVariant.withValues(alpha: 0.7),
            strokeWidth: 1,
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => context.onSurface,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final label = group.x >= 0 && group.x < labels.length
                  ? labels[group.x]
                  : '';
              final seriesLabel = rodIndex >= 0 && rodIndex < series.length
                  ? series[rodIndex].label
                  : '';
              return BarTooltipItem(
                '$label\n$seriesLabel: ${_fa(rod.toY)}${percent ? '٪' : ''}',
                TextStyle(
                  fontFamily: 'Vazirmatn',
                  color: context.surface,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, _) => Text(
                percent ? '${_fa(value.round())}٪' : _compact(value),
                style: _ts(
                  context,
                  10,
                  FontWeight.w600,
                  context.onSurfaceVariant,
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              getTitlesWidget: (value, _) {
                final i = value.toInt();
                if (i < 0 || i >= labels.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _ts(
                      context,
                      10,
                      FontWeight.w600,
                      context.onSurfaceVariant,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < labels.length; i++)
            BarChartGroupData(
              x: i,
              barsSpace: 4,
              barRods: [
                for (final item in series)
                  BarChartRodData(
                    toY: i < item.values.length ? item.values[i] : 0,
                    width: rodWidth,
                    color: item.color,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(8),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _LockedCard extends StatelessWidget {
  const _LockedCard({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.primaryContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.primary.withValues(alpha: 0.16)),
        boxShadow: [
          BoxShadow(
            color: context.primary.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        child: Column(
          children: [
            Text(title, style: _ts(context, 16, FontWeight.w900)),
            const SizedBox(height: 16),
            const _LockedNote(),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: _ts(context, 13, FontWeight.w600, context.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _LockedNote extends StatelessWidget {
  const _LockedNote();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: context.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.lock_outline_rounded, color: context.primary),
          ),
          const SizedBox(height: 8),
          Text(
            'این بخش برای نقش شما قفل است',
            style: _ts(context, 12.5, FontWeight.w700, context.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: _ts(context, 13, FontWeight.w600, context.onSurfaceVariant),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    if (label.isEmpty) return const SizedBox.shrink();
    return Row(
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
          style: _ts(context, 12, FontWeight.w700, context.onSurfaceVariant),
        ),
      ],
    );
  }
}

