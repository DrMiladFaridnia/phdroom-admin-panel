// lib/app/pages/exam/exam_result_management_desktop_view.dart
//
// «نتایج آزمون‌ها / آزمون‌دهندگان» — صفحهٔ ادمین (Admin UI Kit؛
// همان ساختار ثبت‌نام‌ها). اتصال: GET /personality-tests/admin/results/
// با فیلتر ?exam= (از صفحه مدیریت آزمون) + جستجو/نوع/تفسیر.
//
// دیالوگ نتیجه: showAdminDialog + کارت‌های خلاصه (الگوی
// showEnrollmentDetailsDialog) و کارت‌های اطلاعاتی کنار هم با
// KitDetailRow — همان استایل دیالوگ‌های اینفورمیشن (showDiscountDetailsDialog).
// برای شاکله (EPI) نتیجه فقط همان سوال/گزینه است؛ برای بقیه
// نمرات خام/استاندارد هم نمایش داده می‌شود.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/course/models/course_models.dart';
import 'package:smart_admin_app/shared/personality_tests/models/exam/exam_admin_models.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/epi_test_questions.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/personality_test_result_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/personality_tests/services/exam/exam_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

class ExamResultManagementDesktopView extends StatefulWidget {
  const ExamResultManagementDesktopView({super.key, this.initialExamId});

  /// فیلتر اولیهٔ آزمون — از query منیجر (?exam=ID) یا کلیک روی ردیف
  /// صفحهٔ مدیریت آزمون‌ها.
  final int? initialExamId;

  @override
  State<ExamResultManagementDesktopView> createState() =>
      _ExamResultManagementDesktopViewState();
}

class _ExamResultManagementDesktopViewState
    extends State<ExamResultManagementDesktopView> {
  final ExamAdminService _service = ExamAdminService();

  CoursePaginated<ExamResultRow> _pageData = const CoursePaginated(
    results: [],
    count: 0,
    totalPages: 1,
    currentPage: 1,
    hasNext: false,
    hasPrevious: false,
  );
  int _page = 1;
  bool _loading = true;
  String _error = '';

  /// گزینه‌های درراپ آزمون — از فهرست ادمین آزمون‌ها (انتخاب، نه تایپ).
  List<ExamAdminModel> _exams = const [];
  int? _fExamId;

  final TextEditingController _searchCtrl = TextEditingController();
  String _fInterpreted = '';
  Timer? _debounce;

  int? _interpretedCount;
  int? _draftCount;

  /// اسکوپ center/region — بک‌اند نتایج را در دامنهٔ درخواست فیلتر می‌کند
  /// (مثل صفحهٔ دوره‌ها)؛ بی آن، مدیر یک مرکز فهرست دیگری می‌بیند.
  CenterProvider? _centerScope;
  int get _centerId => _centerScope?.centerId ?? -1;
  int get _regionId => _centerScope?.regionId ?? -1;

  @override
  void initState() {
    super.initState();
    _fExamId = widget.initialExamId;
    // بعد از build — خواندن Provider در initState مجاز نیست
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadExams();
      _load();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _centerScope = Provider.of<CenterProvider>(context, listen: false);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadExams() async {
    final res = await _service.getExams(
      pageSize: 100,
      centerId: _centerId,
      regionId: _regionId,
    );
    if (!mounted || res['success'] != true) return;
    setState(() {
      _exams = (res['data'] as CoursePaginated<ExamAdminModel>).results;
    });
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    final res = await _service.getResults(
      page: _page,
      examId: _fExamId,
      search: _searchCtrl.text,
      interpreted: _fInterpreted.isEmpty ? null : _fInterpreted,
      centerId: _centerId,
      regionId: _regionId,
    );
    if (!mounted) return;
    if (res['success'] == true) {
      setState(() {
        _pageData = res['data'] as CoursePaginated<ExamResultRow>;
        _loading = false;
      });
      _loadCounts();
    } else {
      setState(() {
        _error = (res['error'] ?? 'خطا در دریافت نتایج').toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadCounts() async {
    final results = await Future.wait([
      _service.getResults(
          examId: _fExamId, interpreted: 'true', pageSize: 1,
          centerId: _centerId, regionId: _regionId),
      _service.getResults(
          examId: _fExamId, interpreted: 'false', pageSize: 1,
          centerId: _centerId, regionId: _regionId),
    ]);
    if (!mounted) return;
    int countOf(Map<String, dynamic> r) =>
        r['data'] is CoursePaginated<ExamResultRow>
            ? (r['data'] as CoursePaginated<ExamResultRow>).count
            : 0;
    setState(() {
      _interpretedCount = countOf(results[0]);
      _draftCount = countOf(results[1]);
    });
  }

  void _applyFilters() {
    setState(() => _page = 1);
    _load();
  }

  void _clearFilters() {
    _searchCtrl.clear();
    _fInterpreted = '';
    _fExamId = null;
    _applyFilters();
  }

  /// گزارش کامل نتیجه — همان ویوی مشتری (PersonalityTestResultView).
  void _openReport(ExamResultRow r) {
    PersonalityTestResultView.show(
      context,
      resultId: r.id,
      testType: r.examType,
    );
  }

  String _rangeLabel() {
    final t = _pageData.count;
    if (t == 0) return 'مواردی یافت نشد';
    final size = _pageData.results.length;
    final from = (_pageData.currentPage - 1) * 20 + 1;
    final to = (_pageData.currentPage - 1) * 20 + size;
    return 'نمایش ${CommerceFormat.qty(from)} تا ${CommerceFormat.qty(to)} '
        'از ${CommerceFormat.qty(t)} مورد';
  }

  String _examLabel(int? id) {
    if (id == null) return 'همه آزمون‌ها';
    for (final e in _exams) {
      if (e.id == id) return e.name;
    }
    return 'آزمون ${DialogKit.fa(id)}';
  }

  @override
  Widget build(BuildContext context) {
    final examItems = <(int, String)>[
      for (final e in _exams) (e.id, e.name),
    ];
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _pageData.results.isEmpty,
      emptyTitle: 'نتیجه‌ای یافت نشد',
      emptySubtitle: 'آزمون یا کاربر دیگری را انتخاب کنید',
      kpis: [
        AdminKpiData(
          label: 'کل نتایج',
          value: CommerceFormat.qty(_pageData.count),
          icon: IconsaxPlusLinear.document,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'تفسیرشده',
          value: _interpretedCount == null
              ? '—'
              : CommerceFormat.qty(_interpretedCount!),
          icon: Icons.check_circle_outline_rounded,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'در حال انجام/تفسیرنشده',
          value: _draftCount == null ? '—' : CommerceFormat.qty(_draftCount!),
          icon: Icons.pending_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'آزمون انتخابی',
          value: _examLabel(_fExamId),
          icon: Icons.quiz_outlined,
          tone: KpiTone.purple,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final exam = SizedBox(
            width: 220,
            child: AdminDropdown<int?>(
              value: _fExamId,
              items: [
                (null, 'همه آزمون‌ها'),
                ...examItems,
              ],
              onChanged: (v) {
                _fExamId = v;
                _applyFilters();
              },
            ),
          );
          final interpreted = SizedBox(
            width: 170,
            child: AdminDropdown<String>(
              value: _fInterpreted,
              items: const [
                ('', 'همه وضعیت‌ها'),
                ('true', 'تفسیرشده'),
                ('false', 'تفسیرنشده'),
              ],
              onChanged: (v) {
                _fInterpreted = v ?? '';
                _applyFilters();
              },
            ),
          );
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجو بر اساس نام کاربر یا آزمون ...',
            onChanged: (_) {
              _debounce?.cancel();
              _debounce =
                  Timer(const Duration(milliseconds: 350), _applyFilters);
            },
            width: narrow ? 260 : null,
          );
          final clear = AdminButton(
            label: 'پاک کردن',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _clearFilters,
          );
          return AdminFilterBar(
            narrow: narrow,
            children: narrow
                ? [exam, interpreted, search, clear]
                : [exam, interpreted, Expanded(child: search), clear],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 1080,
        page: _pageData.currentPage,
        pages: _pageData.totalPages,
        rangeText: _rangeLabel(),
        onPage: (p) {
          setState(() => _page = p);
          _load();
        },
        columns: const [
          AdminColumn('کاربر', flex: 3),
          AdminColumn('آزمون', flex: 3),
          AdminColumn('تاریخ', flex: 2),
          AdminColumn('وضعیت', flex: 2,
              alignment: AlignmentDirectional.center),
          AdminColumn('خلاصه نتیجه', flex: 3),
          AdminColumn('عملیات', flex: 2,
              alignment: AlignmentDirectional.center),
        ],
        rows: [
          for (final r in _pageData.results)
            AdminRowData(
              onTap: () => _openReport(r),
              mobile: [
                AdminMobileField('کاربر', r.customerFullName),
                AdminMobileField('آزمون', r.examName),
                AdminMobileField('وضعیت', _InterpretBadge(interpreted: r.isInterpreted)),
                AdminMobileField('تاریخ', CommerceFormat.date(r.testDate)),
              ],
              cells: [
                _UserCell(name: r.customerFullName, username: r.customerUsername),
                Text(r.examName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: adminCellStyle(bold: true)),
                Text(CommerceFormat.dateTime(r.testDate),
                    style: adminCellStyle()),
                _InterpretBadge(interpreted: r.isInterpreted),
                Text(
                  displayResultSummary(
                    r.resultSummary,
                    interpreted: r.isInterpreted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: adminCellStyle(),
                ),
                AdminRowActionIcon(
                  icon: IconsaxPlusLinear.eye,
                  tooltip: 'مشاهده گزارش نتیجه',
                  onTap: () => _openReport(r),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _UserCell extends StatelessWidget {
  const _UserCell({required this.name, required this.username});
  final String name;
  final String username;

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty ? name.substring(0, 1) : '؟';
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AdminTokens.purplePale,
          ),
          child: Text(initial,
              style: AdminText.ts(12, FontWeight.w800, AdminTokens.purple)),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: adminCellStyle(bold: true)),
              Text(username, style: adminSoftCellStyle()),
            ],
          ),
        ),
      ],
    );
  }
}

class _InterpretBadge extends StatelessWidget {
  const _InterpretBadge({required this.interpreted});
  final bool interpreted;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: interpreted ? AdminTokens.greenPale : AdminTokens.orangePale,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          interpreted ? 'تفسیرشده' : 'تفسیرنشده',
          style: AdminText.ts(
            AdminText.caption,
            FontWeight.w700,
            interpreted ? AdminTokens.green : AdminTokens.orange,
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 🪟 دیالوگ نتیجه آزمون کاربر — الگوی showEnrollmentDetailsDialog
// (showAdminDialog + کارت‌های خلاصه + کارت اطلاعاتی) و برای جدول
// «سوال ← گزینه» استایل تب مشخصات پرونده (CaseDetailFieldTable).
// بدنه بلافاصله با اطلاعات ردیف باز می‌شود و جزئیات کامل را از
// GET admin/results/{id}/ می‌خواند (merge روی ردیف).
// ============================================================

Future<void> showExamResultDetailsDialog(
  BuildContext context,
  ExamResultRow row,
) async {
  // دامنه از همان context صفحه خوانده می‌شود (زیر MultiProvider است).
  final center = Provider.of<CenterProvider>(context, listen: false);
  await showAdminDialog<void>(
    context,
    title: row.examName.isNotEmpty ? row.examName : 'نتیجه آزمون',
    subtitle: '${row.customerFullName} — ${examTypeLabel(row.examType)}',
    icon: IconsaxPlusLinear.bag,
    width: 980,
    height: 820,
    body: _ExamResultDetailsBody(
      row: row,
      centerId: center.centerId,
      regionId: center.regionId,
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

class _ExamResultDetailsBody extends StatefulWidget {
  const _ExamResultDetailsBody({
    required this.row,
    this.centerId = -1,
    this.regionId = -1,
  });
  final ExamResultRow row;

  /// دامنهٔ درخواست جزئیات — نتیجهٔ مرکز دیگر برای مدیر مرکز دیگر ۴۰۴ است.
  final int centerId;
  final int regionId;

  @override
  State<_ExamResultDetailsBody> createState() => _ExamResultDetailsBodyState();
}

class _ExamResultDetailsBodyState extends State<_ExamResultDetailsBody> {
  final ExamAdminService _service = ExamAdminService();
  ExamResultDetail? _detail;
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    try {
      final res = await _service.getResultDetail(
        widget.row.id,
        centerId: widget.centerId,
        regionId: widget.regionId,
      );
      if (!mounted) return;
      if (res['success'] == true) {
        _detail = res['data'] as ExamResultDetail;
      } else {
        _error = (res['error'] ?? 'خطا در دریافت جزئیات').toString();
      }
    } catch (e) {
      _error = e.toString();
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final base = ExamResultDetail.fromRow(widget.row);
    final d = base.mergedWith(_detail);
    final palette = context.palette;
    final isEpi = d.examType == 'EPI';

    return ListView(
      padding: const EdgeInsets.all(6),
      shrinkWrap: true,
      physics: const ClampingScrollPhysics(),
      children: [
        if (_loading)
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
            ),
          )
        else if (_error.isNotEmpty) ...[
          KitNotice(
            title: 'برخی از جزئیات بارگذاری نشد',
            message: _error,
            icon: Icons.error_outline_rounded,
          ),
          const SizedBox(height: 16),
        ],
        _summaryCards(d, palette),
        const SizedBox(height: 16),
        if (isEpi && d.demographics.isNotEmpty) ...[
          _demographicsCard(d, palette),
          const SizedBox(height: 16),
        ],
        if (!isEpi && (d.rawScores.isNotEmpty || d.standardizedScores.isNotEmpty)) ...[
          _scoresPair(d),
          const SizedBox(height: 16),
        ],
        if (d.interpretation?.trim().isNotEmpty == true) ...[
          _interpretationCard(d, palette),
          const SizedBox(height: 16),
        ],
        if (d.questionAnswers.isNotEmpty) _answersCard(d, isEpi),
      ],
    );
  }

  Widget _summaryCards(ExamResultDetail d, AppColorPalette palette) {
    final items = <KitSummaryItem>[
      KitSummaryItem(
        label: 'وضعیت',
        value: d.isInterpreted ? 'تفسیرشده' : 'تفسیرنشده',
        icon: d.isInterpreted
            ? Icons.check_circle_outline_rounded
            : Icons.pending_outlined,
        tint: d.isInterpreted
            ? palette.successContainer
            : AdminTokens.orangePale,
        iconBg: (d.isInterpreted ? palette.success : AdminTokens.orange)
            .withValues(alpha: 0.16),
        iconColor: d.isInterpreted ? palette.success : AdminTokens.orange,
        dot: d.isInterpreted ? palette.success : AdminTokens.orange,
      ),
      KitSummaryItem(
        label: 'کاربر',
        value: widget.row.customerFullName.isNotEmpty
            ? widget.row.customerFullName
            : d.customerUsername,
        icon: Icons.person_outline_rounded,
        tint: palette.purpleContainer,
        iconBg: palette.purple.withValues(alpha: 0.16),
        iconColor: palette.purple,
      ),
      KitSummaryItem(
        label: 'آزمون',
        value: examTypeLabel(d.examType),
        icon: Icons.quiz_outlined,
        tint: palette.infoContainer,
        iconBg: palette.info.withValues(alpha: 0.16),
        iconColor: palette.info,
      ),
      KitSummaryItem(
        label: 'تاریخ آزمون',
        value: CommerceFormat.date(d.testDate),
        icon: Icons.event_outlined,
        tint: palette.warningContainer,
        iconBg: palette.warning.withValues(alpha: 0.16),
        iconColor: palette.warning,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 680) {
          return Row(
            children: [
              for (int i = 0; i < items.length; i++) ...[
                Expanded(child: KitSummaryCard(item: items[i])),
                if (i < items.length - 1) const SizedBox(width: 14),
              ],
            ],
          );
        }
        final double half = (constraints.maxWidth - 14) / 2;
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            for (final item in items)
              SizedBox(width: half, child: KitSummaryCard(item: item)),
          ],
        );
      },
    );
  }

  Widget _demographicsCard(ExamResultDetail d, AppColorPalette palette) {
    return KitSectionCard(
      icon: Icons.badge_outlined,
      title: 'مشخصات',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final e in d.demographics.entries)
              KitDetailRow(
                label: e.key,
                value: KitValueText(e.value),
                last: e.key == d.demographics.keys.last,
              ),
          ],
        ),
      ),
    );
  }

  /// دو کارت «نمرات خام» | «نمرات استاندارد» کنار هم — همان چیدمان
  /// کارت‌های اطلاعاتی دیالوگ اینفورمیشن (showDiscountDetailsDialog).
  Widget _scoresPair(ExamResultDetail d) {
    final raw = _scoresCard('نمرات خام', Icons.query_stats_outlined, d.rawScores);
    final std =
        _scoresCard('نمرات استاندارد', Icons.speed_outlined, d.standardizedScores);
    if (raw == null) return std ?? const SizedBox.shrink();
    if (std == null) return raw;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 760) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: raw),
              const SizedBox(width: 16),
              Expanded(child: std),
            ],
          );
        }
        return Column(children: [raw, const SizedBox(height: 16), std]);
      },
    );
  }

  /// هر کلید نمره یک ردیف «فاکتور ← سطح/مقدار» با KitDetailRow.
  Widget? _scoresCard(
      String title, IconData icon, Map<String, dynamic> scores) {
    if (scores.isEmpty) return null;
    final entries = scores.entries.toList();
    return KitSectionCard(
      icon: icon,
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < entries.length; i++)
            KitDetailRow(
              label: entries[i].key,
              value: KitValueText(_scoreText(entries[i]), maxLines: 2),
              last: i == entries.length - 1,
            ),
        ],
      ),
    );
  }

  String _scoreText(MapEntry<String, dynamic> e) {
    final v = e.value;
    if (v is Map) {
      final name = v['name']?.toString();
      final level = v['level']?.toString();
      final answer = v['answer']?.toString();
      return [
        if (name != null && name != e.key) name,
        if (answer != null) 'نمره: ${DialogKit.fa(answer)}',
        if (level != null) level,
      ].join(' — ');
    }
    return DialogKit.fa(v?.toString() ?? '—');
  }

  Widget _interpretationCard(ExamResultDetail d, AppColorPalette palette) {
    return KitSectionCard(
      icon: Icons.auto_awesome_outlined,
      title: 'تفسیر',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Text(
          d.interpretation!.trim(),
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 13.5,
            height: 1.9,
            color: palette.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  /// جدول «سوال ← گزینه انتخابی» با ردیف‌های اطلاعاتی (KitDetailRow).
  /// شاکله: متن گزینهٔ انتخابی از بانک سوال؛ بقیه: مقدار خام پاسخ.
  Widget _answersCard(ExamResultDetail d, bool isEpi) {
    final bank = <int, EpiQuestion>{
      for (final q in epiQuestions) q.id: q,
    };
    final entries = d.questionAnswers;
    return KitSectionCard(
      icon: Icons.list_alt_rounded,
      title: 'پاسخ‌ها به تفکیک سوال (${DialogKit.fa(entries.length)})',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < entries.length; i++)
            KitDetailRow(
              label: 'سوال ${DialogKit.fa(entries[i].key)}',
              value: KitValueText(
                _answerText(entries[i], isEpi, bank),
                maxLines: 2,
              ),
              last: i == entries.length - 1,
            ),
        ],
      ),
    );
  }

  String _answerText(
    MapEntry<String, dynamic> e,
    bool isEpi,
    Map<int, EpiQuestion> bank,
  ) {
    final answer = e.value?.toString() ?? '—';
    if (isEpi) {
      final q = bank[int.tryParse(e.key) ?? -1];
      if (q != null) {
        return switch (answer) {
          'الف' || 'A' || 'a' => 'گزینه الف — ${q.optionA}',
          'ب' || 'B' || 'b' => 'گزینه ب — ${q.optionB}',
          _ => answer,
        };
      }
    }
    return 'گزینه: ${DialogKit.fa(answer)}';
  }
}
