import 'dart:math' as math;

import 'package:centers/centers.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;
import 'package:reporting/reporting.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/app/admin/features/accounting/pages/accounting_print_templates.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

class IndicatorsView extends ConsumerStatefulWidget {
  const IndicatorsView({
    super.key,
    this.embedded = false,
  });

  final bool embedded;

  @override
  ConsumerState<IndicatorsView> createState() => _IndicatorsViewState();
}

class _IndicatorsViewState extends ConsumerState<IndicatorsView> {
  bool _loading = true;
  bool _exporting = false;
  String? _error;
  AnalyticsDashboardData _data = const AnalyticsDashboardData();
  String _centerName = '';
  String _centerLogo = '';
  List<BranchData> _branches = const [];
  int? _branchId;

  late final TextEditingController _fromCtrl;
  late final TextEditingController _toCtrl;

  @override
  void initState() {
    super.initState();
    final now = Jalali.now();
    final start = Jalali(now.year, now.month, 1);
    _fromCtrl = TextEditingController(text: _jalaliLabel(start));
    _toCtrl = TextEditingController(text: _jalaliLabel(now));
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _fromCtrl.dispose();
    _toCtrl.dispose();
    super.dispose();
  }

  static String _jalaliLabel(Jalali j) {
    final y = NumberHelper.toPersian(j.year);
    final m = NumberHelper.toPersian(j.month.toString().padLeft(2, '0'));
    final d = NumberHelper.toPersian(j.day.toString().padLeft(2, '0'));
    return '$y/$m/$d';
  }

  static String _westernDigits(String raw) {
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    const ar = '٠١٢٣٤٥٦٧٨٩';
    final buf = StringBuffer();
    for (final rune in raw.runes) {
      final ch = String.fromCharCode(rune);
      final fi = fa.indexOf(ch);
      if (fi >= 0) {
        buf.write(fi);
        continue;
      }
      final ai = ar.indexOf(ch);
      if (ai >= 0) {
        buf.write(ai);
        continue;
      }
      buf.write(ch);
    }
    return buf.toString();
  }

  static String? _jalaliToIso(String raw) {
    final text = _westernDigits(raw.trim())
        .replaceAll('-', '/')
        .replaceAll('.', '/')
        .replaceAll(' ', '');
    final parts = text.split('/');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    try {
      final g = Jalali(y, m, d).toDateTime();
      final yy = g.year.toString().padLeft(4, '0');
      final mm = g.month.toString().padLeft(2, '0');
      final dd = g.day.toString().padLeft(2, '0');
      return '$yy-$mm-$dd';
    } catch (_) {
      return null;
    }
  }

  String get _periodLabel =>
      '${_fromCtrl.text.trim()} تا ${_toCtrl.text.trim()}';

  Future<void> _load() async {
    if (!ref.read(canViewReportingProvider)) {
      setState(() {
        _loading = false;
        _error = null;
        _data = const AnalyticsDashboardData();
      });
      return;
    }
    final fromIso = _jalaliToIso(_fromCtrl.text);
    final toIso = _jalaliToIso(_toCtrl.text);
    if (fromIso == null || toIso == null) {
      setState(() {
        _loading = false;
        _error = 'بازه شمسی را به صورت YYYY/MM/DD وارد کنید';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final filters = <String, dynamic>{
        'date_from': fromIso,
        'date_to': toIso,
      };
      if (_branchId != null && _branchId! > 0) {
        filters['branch_id'] = _branchId;
      }
      final data = await ref.read(reportingRepositoryProvider).analytics(
            centerId: center.centerId,
            regionId: center.regionId,
            filters: filters,
          );
      var centerName = '';
      var centerLogo = '';
      var branches = _branches;
      try {
        final repo = ref.read(centersRepositoryProvider);
        final me = await repo.getMe(
          centerId: center.centerId,
          regionId: center.regionId,
        );
        centerName = me.cloudCenterName;
        centerLogo = me.logo;
        branches = await repo.listBranches(
          centerId: center.centerId,
          regionId: center.regionId,
        );
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _data = data;
        _centerName = centerName;
        _centerLogo = centerLogo;
        _branches = branches;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت گزارش‌های مدیریتی';
      });
    }
  }

  num _kpiNum(String code) {
    for (final k in _data.kpis) {
      if (k.code == code) {
        return num.tryParse(k.value.replaceAll(',', '')) ?? 0;
      }
    }
    switch (code) {
      case 'revenue_sum':
        return _data.revenueByDay.fold<num>(0, (s, e) => s + e.value);
      case 'sessions_count':
        return _data.sessionsByDay.fold<num>(0, (s, e) => s + e.value);
      default:
        return 0;
    }
  }

  String _faPct(num v) {
    final text = v == v.roundToDouble()
        ? v.round().toString()
        : v.toStringAsFixed(1);
    return '${NumberHelper.toPersian(text)}٪';
  }

  Future<void> _exportExcel() async {
    if (!ref.read(canExportReportingProvider)) {
      ToastService().showError(context, 'مجوز خروجی گزارش را ندارید.');
      return;
    }
    setState(() => _exporting = true);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final repo = ref.read(reportingRepositoryProvider);
      final defs = await repo.listDefinitions(
        centerId: center.centerId,
        regionId: center.regionId,
      );
      ReportDefinitionData? def;
      for (final code in ['revenue_sum', 'sessions_count']) {
        for (final d in defs) {
          if (d.code == code) {
            def = d;
            break;
          }
        }
        if (def != null) break;
      }
      def ??= defs.isEmpty ? null : defs.first;
      if (def == null) {
        if (!mounted) return;
        ToastService().showError(context, 'تعریف گزارش خروجی یافت نشد');
        return;
      }
      final fromIso = _jalaliToIso(_fromCtrl.text);
      final toIso = _jalaliToIso(_toCtrl.text);
      final run = await repo.createRun(
        centerId: center.centerId,
        regionId: center.regionId,
        body: {
          'definition_id': def.id,
          'export_format': 'xlsx',
          'filters': {
            'date_from': ?fromIso,
            'date_to': ?toIso,
            if (_branchId != null && _branchId! > 0) 'branch_id': _branchId,
          },
        },
      );
      if (!mounted) return;
      if (run.hasFile) {
        ToastService().showSuccess(
          context,
          'خروجی اکسل آماده شد (شناسه اجرا: ${run.id})',
        );
      } else {
        ToastService().showSuccess(
          context,
          'اجرای گزارش ثبت شد — وضعیت: ${run.status}',
        );
      }
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'خروجی اکسل ناموفق بود');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _printSummary() async {
    final revenue = _kpiNum('revenue_sum');
    final sessions = _kpiNum('sessions_count');
    final topService = _data.sessionsByService.isEmpty
        ? '—'
        : _data.sessionsByService.first.label;
    final topCounselor = _data.sessionsByCounselor.isEmpty
        ? '—'
        : _data.sessionsByCounselor.first.label;
    final bytes = await AccountingPrintTemplates.managementReportSummary(
      centerName: _centerName,
      logoUrl: _centerLogo,
      periodLabel: _periodLabel,
      kpis: [
        ('درآمد', CommerceFormat.money(revenue)),
        ('جلسات', CommerceFormat.qty(sessions)),
        ('نرخ ماندگاری', _faPct(_data.retentionRate)),
        ('نرخ عدم حضور', _faPct(_data.noShowRate)),
      ],
      seriesHighlights: [
        (
          'روزهای درآمد',
          CommerceFormat.qty(_data.revenueByDay.length),
        ),
        ('خدمت پرطرفدار', topService),
        ('مشاور فعال', topCounselor),
      ],
    );
    if (!mounted) return;
    await AccountingPrintTemplates.savePdf(
      bytes,
      'management-report.pdf',
      context: context,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(canViewReportingProvider)) {
      return const Center(child: Text('مجوز مشاهده گزارش را ندارید.'));
    }

    final revenue = _kpiNum('revenue_sum');
    final sessions = _kpiNum('sessions_count');
    final canExport = ref.watch(canExportReportingProvider);
    final branchLabel = () {
      if (_branchId == null) return 'همه شعب';
      for (final b in _branches) {
        if (b.id == _branchId) return b.name;
      }
      return 'شعبه $_branchId';
    }();

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading &&
          _error == null &&
          _data.revenueByDay.isEmpty &&
          _data.sessionsByDay.isEmpty &&
          _data.sessionsByService.isEmpty &&
          _data.revenueByCounselor.isEmpty &&
          _data.peakHeatmap.isEmpty &&
          _data.referralSources.isEmpty &&
          _data.kpis.isEmpty,
      emptyTitle: ReportingStrings.emptyTitle,
      emptySubtitle: ReportingStrings.emptySubtitle,
      kpis: [
        AdminKpiData(
          label: 'درآمد',
          value: CommerceFormat.money(revenue),
          icon: Icons.payments_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'جلسات',
          value: CommerceFormat.qty(sessions),
          icon: Icons.event_available_outlined,
          tone: KpiTone.teal,
        ),
        AdminKpiData(
          label: 'ماندگاری',
          value: _faPct(_data.retentionRate),
          icon: Icons.favorite_outline,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'عدم حضور',
          value: _faPct(_data.noShowRate),
          icon: Icons.person_off_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'ثبت‌نام دوره‌ها',
          value: CommerceFormat.qty(_kpiNum('enrollments_count')),
          icon: Icons.school_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'حضور جلسات',
          value: CommerceFormat.qty(_kpiNum('attendance_present_count')),
          icon: Icons.how_to_reg_outlined,
          tone: KpiTone.pink,
        ),
        AdminKpiData(
          label: 'اتمام دوره‌ها',
          value: CommerceFormat.qty(_kpiNum('completions_count')),
          icon: Icons.workspace_premium_outlined,
          tone: KpiTone.red,
        ),
        AdminKpiData(
          label: 'دوره‌های منتشر',
          value: CommerceFormat.qty(_kpiNum('courses_published_count')),
          icon: Icons.menu_book_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'گواهی صادره',
          value: CommerceFormat.qty(_kpiNum('certificates_issued_count')),
          icon: Icons.verified_outlined,
          tone: KpiTone.teal,
        ),
        AdminKpiData(
          label: 'فرصت شغلی منتشر',
          value: CommerceFormat.qty(_kpiNum('job_opportunities_published_count')),
          icon: Icons.work_outline,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'درخواست اشتغال',
          value: CommerceFormat.qty(_kpiNum('job_applications_count')),
          icon: Icons.assignment_ind_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'پذیرش اشتغال',
          value: CommerceFormat.qty(_kpiNum('job_applications_accepted_count')),
          icon: Icons.handshake_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'دستگاه همکار',
          value: CommerceFormat.qty(_kpiNum('partner_orgs_approved_count')),
          icon: Icons.apartment_outlined,
          tone: KpiTone.pink,
        ),
        AdminKpiData(
          label: 'کارآموزی منتشر',
          value: CommerceFormat.qty(_kpiNum('internships_published_count')),
          icon: Icons.diversity_3_outlined,
          tone: KpiTone.red,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          SizedBox(
            width: 150,
            child: KitTextField(
              controller: _fromCtrl,
              label: 'از تاریخ',
              icon: Icons.event_outlined,
              ltr: true,
            ),
          ),
          SizedBox(
            width: 150,
            child: KitTextField(
              controller: _toCtrl,
              label: 'تا تاریخ',
              icon: Icons.event_available_outlined,
              ltr: true,
            ),
          ),
          PopupMenuButton<int?>(
            tooltip: 'فیلتر شعبه',
            onSelected: (v) {
              setState(() => _branchId = v);
              _load();
            },
            itemBuilder: (context) => [
              const PopupMenuItem<int?>(
                value: null,
                child: Text('همه شعب'),
              ),
              for (final b in _branches)
                PopupMenuItem<int?>(
                  value: b.id,
                  child: Text(b.name),
                ),
            ],
            child: Container(
              height: AdminTokens.inputHeight,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AdminTokens.card,
                borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
                border: Border.all(color: AdminTokens.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.apartment_outlined,
                    size: 18,
                    color: AdminTokens.muted,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    branchLabel,
                    style: const TextStyle(
                      fontFamily: AdminTokens.font,
                      fontSize: 13,
                      color: AdminTokens.ink,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.expand_more, size: 18, color: AdminTokens.muted),
                ],
              ),
            ),
          ),
          AdminButton(
            label: 'اعمال',
            icon: Icons.filter_alt_outlined,
            onPressed: _load,
          ),
          AdminButton(
            label: 'چاپ',
            icon: Icons.print_outlined,
            kind: AdminButtonKind.ghost,
            onPressed: _printSummary,
          ),
          if (canExport)
            AdminButton(
              label: _exporting ? 'در حال خروجی…' : 'اکسل',
              icon: Icons.table_view_outlined,
              kind: AdminButtonKind.ghost,
              onPressed: _exporting ? null : _exportExcel,
            ),
        ],
      ),
      child: _ChartsBody(data: _data),
    );
  }
}

class _ChartsBody extends StatelessWidget {
  const _ChartsBody({
    required this.data,
  });

  final AnalyticsDashboardData data;

  List<_Slice> _namedSlices(List<AnalyticsNamedValue> rows) {
    return [
      for (var i = 0; i < rows.length; i++)
        _Slice(
          label: rows[i].label.isEmpty ? 'مورد ${i + 1}' : rows[i].label,
          value: rows[i].value.toDouble(),
          color: _palette[i % _palette.length],
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final counselorRev = data.revenueByCounselor.isNotEmpty
        ? data.revenueByCounselor
        : data.sessionsByCounselor;
    final serviceRev = data.revenueByService.isNotEmpty
        ? data.revenueByService
        : data.sessionsByService;
    final share = data.revenueShare;

    return ListView(
      children: [
        const _SectionTitle(
          title: 'مالی',
          subtitle: 'درآمد مشاور / خدمت و سهم مرکز در برابر مشاور',
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth >= 960;
            final counselorCard = _ChartCard(
              title: 'درآمد بر اساس مشاور',
              child: SizedBox(
                height: 220,
                child: _BarChartBox(
                  labels: [
                    for (final p in counselorRev)
                      p.label.trim().isNotEmpty ? p.label : p.id,
                  ],
                  values: [for (final p in counselorRev) p.value.toDouble()],
                ),
              ),
            );
            final serviceCard = _ChartCard(
              title: 'درآمد / جلسات بر اساس خدمت',
              child: SizedBox(
                height: 220,
                child: _DonutChartBox(slices: _namedSlices(serviceRev)),
              ),
            );
            final shareCard = _ChartCard(
              title: 'سهم مرکز در برابر مشاور',
              child: SizedBox(
                height: 220,
                child: _DonutChartBox(
                  slices: [
                    _Slice(
                      label:
                          'مرکز (${NumberHelper.toPersian(share.centerPct)}٪)',
                      value: share.centerAmount.toDouble().clamp(0.001, 1e15),
                      color: AdminTokens.blue,
                    ),
                    _Slice(
                      label:
                          'مشاور (${NumberHelper.toPersian(share.counselorPct)}٪)',
                      value:
                          share.counselorAmount.toDouble().clamp(0.001, 1e15),
                      color: AdminTokens.teal,
                    ),
                  ],
                ),
              ),
            );
            if (wide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: counselorCard),
                  const SizedBox(width: 12),
                  Expanded(flex: 2, child: serviceCard),
                  const SizedBox(width: 12),
                  Expanded(flex: 2, child: shareCard),
                ],
              );
            }
            return Column(
              children: [
                counselorCard,
                const SizedBox(height: 12),
                serviceCard,
                const SizedBox(height: 12),
                shareCard,
              ],
            );
          },
        ),
        const SizedBox(height: 22),
        const _SectionTitle(
          title: 'ظرفیت و ساعات اوج',
          subtitle: 'نقشه حرارتی روز×ساعت و اشغال اتاق‌ها',
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth >= 900;
            final heat = _ChartCard(
              title: 'ساعات اوج (روز هفته × ساعت)',
              child: SizedBox(
                height: 240,
                child: _HeatmapBox(cells: data.peakHeatmap),
              ),
            );
            final rooms = _ChartCard(
              title: 'اشغال اتاق‌ها',
              child: SizedBox(
                height: 240,
                child: _OccupancyBarsBox(bars: data.roomOccupancy),
              ),
            );
            if (wide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: heat),
                  const SizedBox(width: 12),
                  Expanded(flex: 2, child: rooms),
                ],
              );
            }
            return Column(
              children: [
                heat,
                const SizedBox(height: 12),
                rooms,
              ],
            );
          },
        ),
        const SizedBox(height: 22),
        const _SectionTitle(
          title: 'ماندگاری مراجع و عدم حضور',
          subtitle: 'نرخ بازگشت و no-show در بازه انتخابی',
        ),
        const SizedBox(height: 10),
        _ChartCard(
          title: 'شاخص‌های رفتار مراجع',
          child: SizedBox(
            height: 160,
            child: Row(
              children: [
                Expanded(
                  child: _MetricBubble(
                    label: 'ماندگاری',
                    value:
                        '${NumberHelper.toPersian(data.retentionRate)}٪',
                    color: AdminTokens.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricBubble(
                    label: 'عدم حضور',
                    value: '${NumberHelper.toPersian(data.noShowRate)}٪',
                    color: AdminTokens.orange,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        const _SectionTitle(
          title: 'منبع ارجاع / جذب',
          subtitle: 'توزیع referral_source مراجعان مرکز',
        ),
        const SizedBox(height: 10),
        _ChartCard(
          title: 'منابع جذب',
          child: SizedBox(
            height: 240,
            child: data.referralSources.isEmpty
                ? const Center(child: Text('منبع ارجاعی ثبت نشده'))
                : _DonutChartBox(slices: _namedSlices(data.referralSources)),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: AdminTokens.font,
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AdminTokens.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            fontFamily: AdminTokens.font,
            fontSize: 12.5,
            color: AdminTokens.muted,
          ),
        ),
      ],
    );
  }
}

class _MetricBubble extends StatelessWidget {
  const _MetricBubble({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AdminTokens.radius),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: TextStyle(
              fontFamily: AdminTokens.font,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontFamily: AdminTokens.font,
              fontSize: 13,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeatmapBox extends StatelessWidget {
  const _HeatmapBox({required this.cells});

  final List<AnalyticsHeatCell> cells;

  static const _days = ['ی', 'د', 'س', 'چ', 'پ', 'ج', 'ش'];

  @override
  Widget build(BuildContext context) {
    if (cells.isEmpty) {
      return const Center(child: Text('داده‌ای برای نقشه حرارتی نیست'));
    }
    var maxV = 1.0;
    for (final c in cells) {
      if (c.value.toDouble() > maxV) maxV = c.value.toDouble();
    }
    final map = <String, num>{
      for (final c in cells) '${c.weekday}-${c.hour}': c.value,
    };
    const hours = [8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20];
    return Column(
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 22,
                child: Column(
                  children: [
                    const SizedBox(height: 18),
                    for (final d in _days)
                      Expanded(
                        child: Center(
                          child: Text(
                            d,
                            style: const TextStyle(
                              fontFamily: AdminTokens.font,
                              fontSize: 10,
                              color: AdminTokens.muted,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    Row(
                      children: [
                        for (final h in hours)
                          Expanded(
                            child: Text(
                              NumberHelper.toPersian(h),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: AdminTokens.font,
                                fontSize: 9,
                                color: AdminTokens.muted,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: Column(
                        children: [
                          for (var wd = 0; wd < 7; wd++)
                            Expanded(
                              child: Row(
                                children: [
                                  for (final h in hours)
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.all(1.5),
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            color: AdminTokens.blue.withValues(
                                              alpha: ((map['$wd-$h'] ?? 0)
                                                          .toDouble() /
                                                      maxV)
                                                  .clamp(0.08, 1.0),
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(3),
                                          ),
                                        ),
                                      ),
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
            ],
          ),
        ),
      ],
    );
  }
}

class _OccupancyBarsBox extends StatelessWidget {
  const _OccupancyBarsBox({required this.bars});

  final List<AnalyticsOccupancyBar> bars;

  @override
  Widget build(BuildContext context) {
    if (bars.isEmpty) {
      return const Center(child: Text('اشغال اتاقی ثبت نشده'));
    }
    return ListView.separated(
      itemCount: bars.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final bar = bars[i];
        final pct = (bar.pct / 100).clamp(0.0, 1.0).toDouble();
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
                    style: const TextStyle(
                      fontFamily: AdminTokens.font,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AdminTokens.ink,
                    ),
                  ),
                ),
                Text(
                  '${NumberHelper.toPersian(bar.pct.round())}٪',
                  style: const TextStyle(
                    fontFamily: AdminTokens.font,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AdminTokens.indigo,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 9,
                backgroundColor: AdminTokens.indigo.withValues(alpha: 0.12),
                color: AdminTokens.indigo,
              ),
            ),
          ],
        );
      },
    );
  }
}

const _palette = <Color>[
  AdminTokens.blue,
  AdminTokens.teal,
  AdminTokens.orange,
  AdminTokens.purple,
  AdminTokens.green,
  AdminTokens.pink,
  AdminTokens.indigo,
  AdminTokens.sky,
];

class _Slice {
  const _Slice({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AdminTokens.card,
        borderRadius: BorderRadius.circular(AdminTokens.radius),
        border: Border.all(color: AdminTokens.border),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontFamily: AdminTokens.font,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AdminTokens.ink,
              ),
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}

class _BarChartBox extends StatelessWidget {
  const _BarChartBox({required this.labels, required this.values});

  final List<String> labels;
  final List<double> values;

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty || values.isEmpty) {
      return const Center(child: Text('داده‌ای برای نمودار نیست'));
    }
    var maxY = 1.0;
    for (final v in values) {
      if (v > maxY) maxY = v;
    }
    return BarChart(
      BarChartData(
        maxY: maxY * 1.15,
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(
            color: AdminTokens.border.withValues(alpha: 0.8),
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              getTitlesWidget: (value, _) => Text(
                NumberHelper.toPersian(value.round()),
                style: const TextStyle(
                  fontFamily: AdminTokens.font,
                  fontSize: 10,
                  color: AdminTokens.muted,
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 34,
              getTitlesWidget: (value, _) {
                final i = value.toInt();
                if (i < 0 || i >= labels.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: AdminTokens.font,
                      fontSize: 10,
                      color: AdminTokens.muted,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < values.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: values[i],
                  width: labels.length > 10 ? 8 : 14,
                  color: AdminTokens.teal,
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

class _DonutChartBox extends StatelessWidget {
  const _DonutChartBox({required this.slices});

  final List<_Slice> slices;

  @override
  Widget build(BuildContext context) {
    if (slices.isEmpty) {
      return const Center(child: Text('داده‌ای برای نمودار نیست'));
    }
    final total = slices.fold<double>(0, (s, e) => s + e.value);
    return Row(
      children: [
        Expanded(
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 42,
              startDegreeOffset: -90,
              sections: [
                for (final s in slices)
                  PieChartSectionData(
                    value: math.max(s.value, 0.001),
                    color: s.color,
                    radius: 34,
                    showTitle: false,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final s in slices.take(6))
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: s.color,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          s.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: AdminTokens.font,
                            fontSize: 11,
                            color: AdminTokens.ink,
                          ),
                        ),
                      ),
                      Text(
                        total <= 0
                            ? '۰٪'
                            : '${NumberHelper.toPersian(((s.value * 100) / total).round())}٪',
                        style: const TextStyle(
                          fontFamily: AdminTokens.font,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AdminTokens.muted,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
