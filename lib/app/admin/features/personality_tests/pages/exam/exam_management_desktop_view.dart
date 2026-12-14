// lib/app/pages/exam/exam_management_desktop_view.dart
//
// «مدیریت آزمون‌ها» — همان استایل موزاییک کاتالوگ مشتری، با اکشن‌های
// ادمین (ویرایش / مشاهده فرم / جزئیات / آزمون‌دهندگان) و فیلترهای
// وضعیت/نوع/جستجو. اتصال: GET admin/exams/ + PATCH؛ کلیک ردیف
// آزمون‌دهندگان همان گزارش کامل (PersonalityTestResultView) را باز می‌کند.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/course/models/course_models.dart';
import 'package:smart_admin_app/shared/personality_tests/models/exam/exam_admin_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/personality_tests/services/exam/exam_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam_art.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam_details_dialog.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam_store_tokens.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam_style.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam_purchase_gate.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/personality_test_result_view.dart';

class ExamManagementDesktopView extends StatefulWidget {
  const ExamManagementDesktopView({super.key});

  @override
  State<ExamManagementDesktopView> createState() =>
      _ExamManagementDesktopViewState();
}

class _ExamManagementDesktopViewState
    extends State<ExamManagementDesktopView> {
  final ExamAdminService _service = ExamAdminService();

  CoursePaginated<ExamAdminModel> _pageData = const CoursePaginated(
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

  final TextEditingController _searchCtrl = TextEditingController();
  String _fStatus = 'all';
  String _fType = '';
  Timer? _debounce;

  int? _activeCount;
  int? _inactiveCount;

  CenterProvider? _centerScope;
  int get _centerId => _centerScope?.centerId ?? -1;
  int get _regionId => _centerScope?.regionId ?? -1;

  @override
  void initState() {
    super.initState();
    _load();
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

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    final res = await _service.getExams(
      page: _page,
      search: _searchCtrl.text,
      status: _fStatus,
      examType: _fType,
      pageSize: 40,
      centerId: _centerId,
      regionId: _regionId,
    );
    if (!mounted) return;
    if (res['success'] == true) {
      setState(() {
        _pageData = res['data'] as CoursePaginated<ExamAdminModel>;
        _loading = false;
      });
      _loadCounts();
    } else {
      setState(() {
        _error = (res['error'] ?? 'خطا در دریافت آزمون‌ها').toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadCounts() async {
    final results = await Future.wait([
      _service.getExams(
        status: 'active',
        pageSize: 1,
        centerId: _centerId,
        regionId: _regionId,
      ),
      _service.getExams(
        status: 'inactive',
        pageSize: 1,
        centerId: _centerId,
        regionId: _regionId,
      ),
    ]);
    if (!mounted) return;
    int countOf(Map<String, dynamic> r) =>
        r['data'] is CoursePaginated<ExamAdminModel>
            ? (r['data'] as CoursePaginated<ExamAdminModel>).count
            : 0;
    setState(() {
      _activeCount = countOf(results[0]);
      _inactiveCount = countOf(results[1]);
    });
  }

  void _applyFilters() {
    setState(() => _page = 1);
    _load();
  }

  void _clearFilters() {
    _searchCtrl.clear();
    _fStatus = 'all';
    _fType = '';
    _applyFilters();
  }

  Future<void> _openEdit(ExamAdminModel exam) async {
    final saved = await showExamEditDialog(context, exam);
    if (saved == true) _load();
  }

  void _openView(ExamAdminModel exam) {
    final route = examWizardRoute(exam.examType);
    if (route == null) {
      ToastService().showInfoGlobal('فرم این نوع آزمون بعداً وصل می‌شود.');
      return;
    }
    context.push(route);
  }

  void _openDetails(ExamAdminModel exam) {
    showExamDetailsDialog(
      context,
      exam: _toExam(exam),
      primaryLabel: 'ویرایش',
      onPrimary: () => _openEdit(exam),
    );
  }

  void _openTakers(ExamAdminModel exam) {
    showExamTakersDialog(context, exam);
  }

  @override
  Widget build(BuildContext context) {
    final totalTakers = _pageData.results.fold<int>(
      0,
      (sum, e) => sum + e.takersCount,
    );

    if (_loading && _pageData.results.isEmpty) {
      return Scaffold(
        backgroundColor: context.scaffoldBackground,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error.isNotEmpty && _pageData.results.isEmpty) {
      return Scaffold(
        backgroundColor: context.scaffoldBackground,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error, style: ExamStoreTy.bodyMedium(context)),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('تلاش مجدد')),
            ],
          ),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: context.scaffoldBackground,
        body: DefaultTextStyle(
          style: TextStyle(
            fontFamily: AppTypeScale.family,
            color: context.onSurface,
          ),
          child: CustomScrollView(
            slivers: [
             SliverToBoxAdapter(
                child: _AdminMosaicHeader(
                  controller: _searchCtrl,
                  status: _fStatus,
                  type: _fType,
                  total: _pageData.count,
                  visible: _pageData.results.length,
                  active: _activeCount,
                  inactive: _inactiveCount,
                  takers: totalTakers,
                  onStatus: (v) {
                    _fStatus = v;
                    _applyFilters();
                  },
                  onType: (v) {
                    _fType = v;
                    _applyFilters();
                  },
                  onSearch: (_) {
                    _debounce?.cancel();
                    _debounce = Timer(
                      const Duration(milliseconds: 350),
                      _applyFilters,
                    );
                  },
                  onClear: _clearFilters,
                ),
              ),
              if (_pageData.results.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Text(
                      'آزمونی با این فیلتر یافت نشد',
                      style: ExamStoreTy.bodyMedium(context),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                  sliver: SliverToBoxAdapter(
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final columns = ExamSizes.storeColumns(box.maxWidth);
                        return _AdminMosaicGrid(
                          exams: _pageData.results,
                          columns: columns,
                          onEdit: _openEdit,
                          onView: _openView,
                          onDetails: _openDetails,
                          onTakers: _openTakers,
                        );
                      },
                    ),
                  ),
                ),
              if (_pageData.totalPages > 1)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          onPressed: _pageData.hasPrevious
                              ? () {
                                  setState(() => _page = _page - 1);
                                  _load();
                                }
                              : null,
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                        Text(
                          '${NumberHelper.fa(_pageData.currentPage)} / '
                          '${NumberHelper.fa(_pageData.totalPages)}',
                          style: ExamStoreTy.label(context),
                        ),
                        IconButton(
                          onPressed: _pageData.hasNext
                              ? () {
                                  setState(() => _page = _page + 1);
                                  _load();
                                }
                              : null,
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                      ],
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

Exam _toExam(ExamAdminModel e) => Exam(
      id: '${e.id}',
      title: e.name,
      subtitle: e.description ?? '',
      status: ExamStatus.ready,
      purchased: false,
      progress: 0,
      reportReady: false,
      lastActivityAt: e.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0),
      illustration: e.image ?? '',
      artGradient: examGradientForType(e.examType),
      kind: ExamKind.store,
      examType: e.examType,
      typeLabel: e.examTypeDisplay.isNotEmpty
          ? e.examTypeDisplay
          : examTypeLabel(e.examType),
      price: e.price.toInt(),
      isFree: e.isFree,
      questionCount: e.questionCount,
    );

// ============================================================
// هدر موزاییک + فیلترها
// ============================================================

class _AdminMosaicHeader extends StatelessWidget {
  const _AdminMosaicHeader({
    required this.controller,
    required this.status,
    required this.type,
    required this.total,
    required this.visible,
    required this.active,
    required this.inactive,
    required this.takers,
    required this.onStatus,
    required this.onType,
    required this.onSearch,
    required this.onClear,
  });

  final TextEditingController controller;
  final String status;
  final String type;
  final int total;
  final int visible;
  final int? active;
  final int? inactive;
  final int takers;
  final ValueChanged<String> onStatus;
  final ValueChanged<String> onType;
  final ValueChanged<String> onSearch;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
        decoration: BoxDecoration(
          color: context.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: context.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, headerBox) {
                final stackStats = headerBox.maxWidth < 720;
                final title = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'مدیریت ارزیابی',
                      style: ExamStoreTy.eyebrow(context),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'مدیریت آزمون‌ها',
                      style: ExamStoreTy.titleLarge(context).copyWith(
                        fontSize: stackStats ? 22 : 26,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'ویرایش، مشاهده فرم، جزئیات و آزمون‌دهندگان',
                      style: ExamStoreTy.bodySmall(context),
                    ),
                  ],
                );
                final stats = Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _StatPill(
                      label: 'نمایش',
                      value: NumberHelper.fa(visible),
                    ),
                    _StatPill(
                      label: 'کل',
                      value: NumberHelper.fa(total),
                    ),
                    _StatPill(
                      label: 'فعال',
                      value: active == null ? '—' : NumberHelper.fa(active!),
                      accent: true,
                    ),
                    _StatPill(
                      label: 'غیرفعال',
                      value:
                          inactive == null ? '—' : NumberHelper.fa(inactive!),
                    ),
                    _StatPill(
                      label: 'آزمون‌دهندگان',
                      value: NumberHelper.fa(takers),
                    ),
                  ],
                );
                if (stackStats) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      title,
                      const SizedBox(height: 12),
                      stats,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: title),
                    const SizedBox(width: 12),
                    Flexible(child: stats),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, c) {
                final narrow = c.maxWidth < 820;
                final statusField = SizedBox(
                  width: narrow ? double.infinity : 160,
                  child: _FilterDropdown<String>(
                    value: status,
                    items: const [
                      ('all', 'همه وضعیت‌ها'),
                      ('active', 'فقط فعال'),
                      ('inactive', 'فقط غیرفعال'),
                    ],
                    onChanged: onStatus,
                  ),
                );
                final typeField = SizedBox(
                  width: narrow ? double.infinity : 180,
                  child: _FilterDropdown<String>(
                    value: type,
                    items: [
                      const ('', 'همه انواع آزمون'),
                      for (final (code, label) in kExamTypeChoices)
                        (code, label),
                    ],
                    onChanged: onType,
                  ),
                );
                final search = Expanded(
                  child: _SearchField(
                    controller: controller,
                    onChanged: onSearch,
                  ),
                );
                final clear = TextButton.icon(
                  onPressed: onClear,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text('پاک کردن', style: ExamStoreTy.label(context)),
                );
                if (narrow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      statusField,
                      const SizedBox(height: 10),
                      typeField,
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 48,
                        child: _SearchField(
                          controller: controller,
                          onChanged: onSearch,
                        ),
                      ),
                      Align(alignment: AlignmentDirectional.centerStart, child: clear),
                    ],
                  );
                }
                return Row(
                  children: [
                    statusField,
                    const SizedBox(width: 10),
                    typeField,
                    const SizedBox(width: 10),
                    search,
                    const SizedBox(width: 8),
                    clear,
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.value,
    this.accent = false,
  });

  final String label;
  final String value;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: accent
            ? Color.alphaBlend(
                context.primary.withValues(alpha: 0.10),
                context.mintTile,
              )
            : context.mintTile,
        borderRadius: BorderRadius.circular(ExamStoreH.radiusMd),
        border: Border.all(
          color: accent
              ? context.primary.withValues(alpha: 0.28)
              : context.outlineVariant,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: ExamStoreTy.bodySmall(context)),
          const SizedBox(width: 8),
          Text(
            value,
            style: ExamStoreTy.titleMedium(context).copyWith(
              color: accent ? context.primary : context.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: context.scaffoldBackground,
        borderRadius: BorderRadius.circular(ExamStoreH.radiusMd),
        border: Border.all(color: context.outlineVariant),
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: ExamStoreTy.bodyMedium(context).copyWith(
          color: context.onSurface,
          fontWeight: FontWeight.w500,
        ),
        cursorColor: context.primary,
        textAlignVertical: TextAlignVertical.center,
        decoration: InputDecoration(
          hintText: 'جستجو بر اساس نام یا توضیحات آزمون',
          hintStyle: ExamStoreTy.bodyMedium(context),
          prefixIcon: Icon(
            Icons.search_rounded,
            size: 20,
            color: context.primary,
          ),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
        ),
      ),
    );
  }
}

class _FilterDropdown<T> extends StatelessWidget {
  const _FilterDropdown({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final T value;
  final List<(T, String)> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: context.scaffoldBackground,
        borderRadius: BorderRadius.circular(ExamStoreH.radiusMd),
        border: Border.all(color: context.outlineVariant),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          borderRadius: BorderRadius.circular(ExamStoreH.radiusMd),
          style: ExamStoreTy.label(context),
          items: [
            for (final (v, label) in items)
              DropdownMenuItem(value: v, child: Text(label)),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}

// ============================================================
// شبکه کارت‌ها
// ============================================================

class _AdminMosaicGrid extends StatelessWidget {
  const _AdminMosaicGrid({
    required this.exams,
    required this.columns,
    required this.onEdit,
    required this.onView,
    required this.onDetails,
    required this.onTakers,
  });

  final List<ExamAdminModel> exams;
  final int columns;
  final void Function(ExamAdminModel) onEdit;
  final void Function(ExamAdminModel) onView;
  final void Function(ExamAdminModel) onDetails;
  final void Function(ExamAdminModel) onTakers;

  @override
  Widget build(BuildContext context) {
    const gap = 16.0;
    return Column(
      children: [
        for (var start = 0; start < exams.length; start += columns)
          Padding(
            padding: EdgeInsets.only(
              bottom: start + columns < exams.length ? gap : 0,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < columns; i++) ...[
                  if (i > 0) const SizedBox(width: gap),
                  Expanded(
                    child: start + i < exams.length
                        ? _AdminExamCard(
                            exam: exams[start + i],
                            indexLabel: NumberHelper.fa(start + i + 1)
                                .padLeft(2, '۰'),
                            onEdit: () => onEdit(exams[start + i]),
                            onView: () => onView(exams[start + i]),
                            onDetails: () => onDetails(exams[start + i]),
                            onTakers: () => onTakers(exams[start + i]),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _AdminExamCard extends StatefulWidget {
  const _AdminExamCard({
    required this.exam,
    required this.onEdit,
    required this.onView,
    required this.onDetails,
    required this.onTakers,
    this.indexLabel,
  });

  final ExamAdminModel exam;
  final VoidCallback onEdit;
  final VoidCallback onView;
  final VoidCallback onDetails;
  final VoidCallback onTakers;
  final String? indexLabel;

  @override
  State<_AdminExamCard> createState() => _AdminExamCardState();
}

class _AdminExamCardState extends State<_AdminExamCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final exam = widget.exam;
    final catalog = _toExam(exam);
    final signal = examStoreSignal(context, exam.examType);

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        height: 500,
        transformAlignment: Alignment.center,
        transform: Matrix4.translationValues(0, _hover ? -8 : 0, 0),
        decoration: BoxDecoration(
          color: context.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _hover
                ? signal.withValues(alpha: 0.45)
                : context.outlineVariant,
          ),
          boxShadow: [
            if (_hover)
              BoxShadow(
                color: signal.withValues(alpha: 0.14),
                blurRadius: 22,
                offset: const Offset(0, 12),
              ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 148,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ExamArt(
                    illustration: catalog.illustration,
                    gradient: examStoreWash(context, catalog),
                    rounded: false,
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 4,
                    child: ColoredBox(color: signal),
                  ),
                  PositionedDirectional(
                    start: 10,
                    top: 10,
                    child: _Chip(
                      text: catalog.typeLabel.isEmpty
                          ? catalog.examType
                          : catalog.typeLabel,
                      color: signal,
                    ),
                  ),
                  PositionedDirectional(
                    end: 10,
                    top: 10,
                    child: _Chip(
                      text: exam.isActive ? 'فعال' : 'غیرفعال',
                      color: exam.isActive ? context.success : context.warning,
                    ),
                  ),
                  if (widget.indexLabel != null)
                    PositionedDirectional(
                      start: 10,
                      bottom: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: context.surfaceContainerLowest
                              .withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          widget.indexLabel!,
                          style: ExamStoreTy.label(context).copyWith(
                            color: signal,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 44,
                      child: Align(
                        alignment: AlignmentDirectional.topStart,
                        child: Text(
                          exam.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: ExamStoreTy.titleSmall(context).copyWith(
                            fontSize: 15,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      catalog.priceLabel,
                      style: ExamStoreTy.price(context).copyWith(fontSize: 16),
                    ),
                    const SizedBox(height: 2),
                    if (catalog.questionsLabel.isNotEmpty)
                      Text(
                        catalog.questionsLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ExamStoreTy.bodySmall(context),
                      ),
                    Text(
                      '${NumberHelper.fa(exam.takersCount)} آزمون‌دهنده',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ExamStoreTy.bodySmall(context).copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    _AdminActionButton(
                      label: 'ویرایش',
                      filled: true,
                      onPressed: widget.onEdit,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: _AdminActionButton(
                            label: 'مشاهده آزمون',
                            onPressed: widget.onView,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _AdminActionButton(
                            label: 'جزئیات',
                            onPressed: widget.onDetails,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    _AdminActionButton(
                      label: 'آزمون‌دهندگان',
                      onPressed: widget.onTakers,
                    ),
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

class _AdminActionButton extends StatelessWidget {
  const _AdminActionButton({
    required this.label,
    required this.onPressed,
    this.filled = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ExamStoreH.radiusSm),
    );
    if (filled) {
      return SizedBox(
        height: 38,
        width: double.infinity,
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: context.primary,
            foregroundColor: context.onPrimary,
            padding: EdgeInsets.zero,
            shape: shape,
          ),
          child: Text(
            label,
            style: ExamStoreTy.label(context).copyWith(
              color: context.onPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }
    return SizedBox(
      height: 36,
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: context.onSurface,
          padding: EdgeInsets.zero,
          side: BorderSide(color: context.outlineVariant),
          shape: shape,
        ),
        child: Text(label, style: ExamStoreTy.label(context)),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          color.withValues(alpha: 0.14),
          context.surfaceContainerLowest,
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        text,
        style: ExamStoreTy.label(context).copyWith(
          color: color,
          fontSize: 11,
        ),
      ),
    );
  }
}

// ============================================================
// دیالوگ آزمون‌دهندگان این آزمون
// ============================================================

Future<void> showExamTakersDialog(
  BuildContext context,
  ExamAdminModel exam,
) {
  return showAdminDialog<void>(
    context,
    title: 'آزمون‌دهندگان',
    subtitle: exam.name,
    icon: IconsaxPlusLinear.people,
    width: 760,
    height: 720,
    body: _ExamTakersBody(exam: exam),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

class _ExamTakersBody extends StatefulWidget {
  const _ExamTakersBody({required this.exam});
  final ExamAdminModel exam;

  @override
  State<_ExamTakersBody> createState() => _ExamTakersBodyState();
}

class _ExamTakersBodyState extends State<_ExamTakersBody> {
  final ExamAdminService _service = ExamAdminService();
  final TextEditingController _search = TextEditingController();
  Timer? _debounce;

  List<ExamResultRow> _rows = const [];
  bool _loading = true;
  String _error = '';
  String _interpreted = '';

  int get _centerId =>
      Provider.of<CenterProvider>(context, listen: false).centerId;
  int get _regionId =>
      Provider.of<CenterProvider>(context, listen: false).regionId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    final res = await _service.getResults(
      examId: widget.exam.id,
      search: _search.text,
      interpreted: _interpreted.isEmpty ? null : _interpreted,
      pageSize: 50,
      centerId: _centerId,
      regionId: _regionId,
    );
    if (!mounted) return;
    if (res['success'] == true) {
      final page = res['data'] as CoursePaginated<ExamResultRow>;
      setState(() {
        _rows = page.results;
        _loading = false;
      });
    } else {
      setState(() {
        _error = (res['error'] ?? 'خطا در دریافت آزمون‌دهندگان').toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 44,
                child: TextField(
                  controller: _search,
                  onChanged: (_) {
                    _debounce?.cancel();
                    _debounce = Timer(
                      const Duration(milliseconds: 350),
                      _load,
                    );
                  },
                  decoration: InputDecoration(
                    hintText: 'جستجو بر اساس نام کاربر',
                    prefixIcon: const Icon(Icons.search_rounded, size: 18),
                    border: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(ExamStoreH.radiusMd),
                    ),
                    isDense: true,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 160,
              height: 44,
              child: DropdownButtonFormField<String>(
                value: _interpreted,
                icon: const SizedBox.shrink(),
                isExpanded: true,
                decoration: InputDecoration(
                  hintText: 'وضعیت',
                  border: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(ExamStoreH.radiusMd),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(ExamStoreH.radiusMd),
                    borderSide: BorderSide(color: context.outlineVariant),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(ExamStoreH.radiusMd),
                    borderSide: BorderSide(color: context.primary),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12),
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem(value: '', child: Text('همه وضعیت‌ها')),
                  DropdownMenuItem(value: 'true', child: Text('تفسیرشده')),
                  DropdownMenuItem(value: 'false', child: Text('تفسیرنشده')),
                ],
                onChanged: (v) {
                  _interpreted = v ?? '';
                  _load();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error.isNotEmpty
                  ? Center(child: Text(_error))
                  : _rows.isEmpty
                      ? const Center(child: Text('آزمون‌دهنده‌ای ثبت نشده'))
                      : ListView.separated(
                          itemCount: _rows.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, i) {
                            final r = _rows[i];
                            return Material(
                              color: context.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => PersonalityTestResultView.show(
                                  context,
                                  resultId: r.id,
                                  testType: r.examType,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: context.outlineVariant,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 18,
                                        backgroundColor: context.primary
                                            .withValues(alpha: 0.12),
                                        child: Text(
                                          r.customerFullName.isNotEmpty
                                              ? r.customerFullName
                                                  .substring(0, 1)
                                              : '؟',
                                          style: TextStyle(
                                            color: context.primary,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              r.customerFullName,
                                              style: ExamStoreTy.titleSmall(
                                                context,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              [
                                                r.customerUsername,
                                                CommerceFormat.date(
                                                  r.testDate,
                                                ),
                                                displayResultSummary(
                                                  r.resultSummary,
                                                  interpreted:
                                                      r.isInterpreted,
                                                ),
                                              ].where((s) => s.isNotEmpty)
                                                  .join(' · '),
                                              style: ExamStoreTy.bodySmall(
                                                context,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: r.isInterpreted
                                              ? context.success
                                                  .withValues(alpha: 0.12)
                                              : context.warning
                                                  .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          r.isInterpreted
                                              ? 'تفسیرشده'
                                              : 'تفسیرنشده',
                                          style: ExamStoreTy.label(context)
                                              .copyWith(
                                            color: r.isInterpreted
                                                ? context.success
                                                : context.warning,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
        ),
      ],
    );
  }
}

// ============================================================
// 🪟 دیالوگ ویرایش آزمون — قیمت/رایگان/فعال/نام/توضیحات/تعداد سوال
// ============================================================

/// خروجی: true = ذخیره شد (صفحه باید فهرست را تازه‌سازی کند).
Future<bool?> showExamEditDialog(BuildContext context, ExamAdminModel exam) {
  final busy = ValueNotifier<bool>(false);
  final key = GlobalKey<_ExamEditFormState>();
  return showAdminDialog<bool>(
    context,
    title: 'ویرایش آزمون',
    subtitle: exam.name,
    icon: IconsaxPlusLinear.edit,
    width: 640,
    height: 680,
    body: _ExamEditForm(key: key, exam: exam, busy: busy),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ذخیره تغییرات',
        icon: Icons.check_rounded,
        onPressed: () => key.currentState?.save(),
      ),
    ],
  );
}

class _ExamEditForm extends StatefulWidget {
  const _ExamEditForm({
    super.key,
    required this.exam,
    required this.busy,
  });
  final ExamAdminModel exam;

  /// همان ValueNotifier شل — دکمهٔ «ذخیره» وضعیت loading را از این می‌خواند.
  final ValueNotifier<bool> busy;

  @override
  State<_ExamEditForm> createState() => _ExamEditFormState();
}

class _ExamEditFormState extends State<_ExamEditForm> {
  final ExamAdminService _service = ExamAdminService();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _questionsCtrl;
  late final TextEditingController _priceCtrl;
  late String _type;
  late bool _isFree;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    final e = widget.exam;
    _nameCtrl = TextEditingController(text: e.name);
    _descCtrl = TextEditingController(text: e.description ?? '');
    _questionsCtrl =
        TextEditingController(text: e.questionCount.toString());
    _priceCtrl =
        TextEditingController(text: e.price.toInt().toString());
    _type = e.examType;
    _isFree = e.isFree;
    _isActive = e.isActive;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _questionsCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ToastService().showErrorGlobal('نام آزمون را وارد کنید.');
      return;
    }
    final price = int.tryParse(_priceCtrl.text.trim().replaceAll(',', ''));
    if (!_isFree && (price == null || price < 0)) {
      ToastService().showErrorGlobal('قیمت باید یک عدد صحیح غیرمنفی باشد.');
      return;
    }
    final questions = int.tryParse(_questionsCtrl.text.trim());

    setState(() => widget.busy.value = true);
    final res = await _service.updateExam(
      widget.exam.id,
      {
        'name': name,
        'description': _descCtrl.text.trim(),
        'exam_type': _type,
        if (questions != null) 'question_count': questions,
        'is_free': _isFree,
        'price': _isFree ? 0 : price,
        'is_active': _isActive,
      },
    );
    if (!mounted) return;
    setState(() => widget.busy.value = false);
    if (res['success'] == true) {
      ToastService().showSuccessGlobal('آزمون با موفقیت به‌روزرسانی شد');
      Navigator.of(context, rootNavigator: true).pop(true);
    } else {
      ToastService().showErrorGlobal(
        (res['error'] ?? 'خطا در ویرایش آزمون').toString(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ListView(
      padding: const EdgeInsets.all(6),
      children: [
        KitTextField(
          controller: _nameCtrl,
          label: 'نام آزمون',
          required: true,
          icon: Icons.title_rounded,
        ),
        const SizedBox(height: 14),
        KitFieldLabel('نوع آزمون'),
        AdminDropdown<String>(
          value: _type,
          width: double.infinity,
          items: [
            for (final (code, label) in kExamTypeChoices) (code, label),
          ],
          onChanged: (v) => setState(() => _type = v ?? _type),
        ),
        const SizedBox(height: 14),
        KitTextField(
          controller: _questionsCtrl,
          label: 'تعداد سوالات',
          icon: Icons.help_outline_rounded,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        const SizedBox(height: 14),
        KitTextField(
          controller: _descCtrl,
          label: 'توضیحات',
          maxLines: 3,
        ),
        const SizedBox(height: 18),
        _switchRow(
          palette,
          icon: Icons.confirmation_number_outlined,
          title: 'رایگان',
          subtitle: 'با روشن‌کردن، قیمت نادیده گرفته می‌شود',
          value: _isFree,
          onChanged: (v) => setState(() => _isFree = v),
        ),
        const SizedBox(height: 12),
        _switchRow(
          palette,
          icon: Icons.visibility_outlined,
          title: 'فعال',
          subtitle: 'آزمون‌های غیرفعال در فروشگاه نمایش داده نمی‌شوند',
          value: _isActive,
          onChanged: (v) => setState(() => _isActive = v),
        ),
        const SizedBox(height: 16),
        Opacity(
          opacity: _isFree ? 0.45 : 1,
          child: KitTextField(
            controller: _priceCtrl,
            label: 'قیمت (تومان)',
            icon: Icons.payments_outlined,
            enabled: !_isFree,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
        ),
      ],
    );
  }

  Widget _switchRow(
    AppColorPalette palette, {
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: AdminTokens.box(),
      child: Row(
        children: [
          Icon(icon, size: 18, color: palette.primary500),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: palette.onSurface,
                    )),
                Text(subtitle,
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 11.5,
                      color: palette.onSurfaceVariant,
                    )),
              ],
            ),
          ),
          KitToggle(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
