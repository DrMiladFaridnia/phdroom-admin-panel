// lib/app/pages/matchmaking/widgets/course_exam_assign_dialog.dart
//
// DIALOG (SHARED SHELL: showAdminDialog → KitModal / Mobile Sheet) —
// تخصیص دوره/آزمون به متقاضی (شرط جستجوی هوشمند).
// دو تب: «دوره» (جستجوی زنده — لیست کامل لود نمی‌شود) و «آزمون» (لیست کامل).
// ساختار یکسان با discounts_admin_dialogs: kitInputDecoration + AdminPrimaryButton.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_provider.dart';

enum _AssignTab { course, exam }

Future<bool?> showCourseExamAssignDialog(
  BuildContext context, {
  required int caseId,
  required String customerName,
}) {
  final formKey = GlobalKey<_CourseExamAssignBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'افزودن دوره و آزمون',
    subtitle: customerName,
    icon: Icons.school_rounded,
    width: 620,
    height: 680,
    body: _CourseExamAssignBody(
      key: formKey,
      busy: busy,
      caseId: caseId,
      customerName: customerName,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        icon: Icons.add_rounded,
        label: 'افزودن',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _CourseExamAssignBody extends StatefulWidget {
  const _CourseExamAssignBody({
    super.key,
    required this.busy,
    required this.caseId,
    required this.customerName,
  });

  final ValueNotifier<bool> busy;
  final int caseId;
  final String customerName;

  @override
  State<_CourseExamAssignBody> createState() => _CourseExamAssignBodyState();
}

class _CourseExamAssignBodyState extends State<_CourseExamAssignBody>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  _AssignTab _tab = _AssignTab.course;

  // جستجوی دوره
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  List<Map<String, dynamic>> _courseResults = [];
  bool _coursesLoading = false;
  bool _coursesSearched = false;

  // آزمون‌ها
  List<Map<String, dynamic>> _exams = [];
  bool _examsLoading = false;

  // انتخاب‌ها
  final Set<int> _selectedCourseIds = {};
  final Set<int> _selectedExamIds = {};

  // تخصیص‌های فعلی (برای جلوگیری از تکرار)
  final Set<int> _assignedCourseIds = {};
  final Set<int> _assignedExamIds = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {
          _tab = _AssignTab.values[_tabController.index];
        });
        if (_tab == _AssignTab.exam && _exams.isEmpty && !_examsLoading) {
          _loadExams();
        }
      }
    });
    _loadExistingAssignments();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _loadExistingAssignments() async {
    final centerProvider =
        Provider.of<CenterProvider>(context, listen: false);
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);

    final result = await caseProvider.listCourseExamAssignments(
      caseId: widget.caseId,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      final data = result['data'] as Map<String, dynamic>?;
      final assignments = (data?['assignments'] as List?) ?? [];
      setState(() {
        for (final a in assignments) {
          final item = a as Map<String, dynamic>;
          if (item['item_type'] == 'course' && item['course_id'] != null) {
            _assignedCourseIds.add(item['course_id'] as int);
          } else if (item['item_type'] == 'exam' && item['exam_id'] != null) {
            _assignedExamIds.add(item['exam_id'] as int);
          }
        }
      });
    }
  }

  Future<void> _searchCourses() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      ToastService().showErrorGlobal('عبارت جستجو را وارد کنید');
      return;
    }

    setState(() {
      _coursesLoading = true;
      _coursesSearched = true;
    });

    final centerProvider =
        Provider.of<CenterProvider>(context, listen: false);
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);

    final result = await caseProvider.searchCoursesForAssignment(
      caseId: widget.caseId,
      query: query,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    if (!mounted) return;

    setState(() {
      _coursesLoading = false;
      if (result['success'] == true) {
        _courseResults =
            List<Map<String, dynamic>>.from(result['data'] as List? ?? []);
      } else {
        _courseResults = [];
        ToastService()
            .showErrorGlobal(result['error'] ?? 'خطا در جستجوی دوره‌ها');
      }
    });
  }

  Future<void> _loadExams() async {
    setState(() => _examsLoading = true);

    final centerProvider =
        Provider.of<CenterProvider>(context, listen: false);
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);

    final result = await caseProvider.listExamsForAssignment(
      caseId: widget.caseId,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    if (!mounted) return;

    setState(() {
      _examsLoading = false;
      if (result['success'] == true) {
        _exams = List<Map<String, dynamic>>.from(result['data'] as List? ?? []);
      } else {
        _exams = [];
        ToastService()
            .showErrorGlobal(result['error'] ?? 'خطا در دریافت آزمون‌ها');
      }
    });
  }

  Future<void> submit() async {
    if (widget.busy.value) return;

    final items = <Map<String, dynamic>>[];
    for (final id in _selectedCourseIds) {
      items.add({'type': 'course', 'id': id});
    }
    for (final id in _selectedExamIds) {
      items.add({'type': 'exam', 'id': id});
    }

    if (items.isEmpty) {
      ToastService().showErrorGlobal('حداقل یک دوره یا آزمون انتخاب کنید');
      return;
    }

    widget.busy.value = true;

    final centerProvider =
        Provider.of<CenterProvider>(context, listen: false);
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);

    final result = await caseProvider.assignCourseExam(
      caseId: widget.caseId,
      items: items,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    if (!mounted) return;

    widget.busy.value = false;

    if (result['success'] == true) {
      final data = result['data'] as Map<String, dynamic>? ?? {};
      final created = data['created_count'] ?? 0;
      final skipped = (data['skipped'] as List?) ?? [];
      if (created > 0) {
        ToastService().showSuccessGlobal(
            '$created مورد به متقاضی تخصیص داده شد');
      } else if (skipped.isNotEmpty) {
        ToastService()
            .showErrorGlobal('موارد انتخابی قبلاً تخصیص داده شده‌اند');
      }
      Navigator.of(context, rootNavigator: true).pop(true);
    } else {
      ToastService()
          .showErrorGlobal(result['error'] ?? 'خطا در تخصیص دوره/آزمون');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ===== تب‌ها =====
        _buildTabBar(),
        const SizedBox(height: 12),

        // ===== محتوا =====
        Expanded(
          child: _tab == _AssignTab.course
              ? _buildCourseTab()
              : _buildExamTab(),
        ),
      ],
    );
  }

  Widget _buildTabBar() {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: TabBar(
        controller: _tabController,
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          color: context.primary500,
          borderRadius: BorderRadius.circular(10),
        ),
        labelColor: Colors.white,
        unselectedLabelColor: context.onSurface,
        tabs: const [
          Tab(
            icon: Icon(Icons.menu_book_rounded, size: 17),
            text: 'دوره',
          ),
          Tab(
            icon: Icon(Icons.assignment_rounded, size: 17),
            text: 'آزمون',
          ),
        ],
      ),
    );
  }

  // ============================================================
  // تب دوره: جستجوی زنده
  // ============================================================

  Widget _buildCourseTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // سرچ باکس
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                focusNode: _searchFocus,
                onSubmitted: (_) => _searchCourses(),
                decoration: kitInputDecoration(
                  context,
                  hintText: 'جستجوی دوره (عنوان، توضیحات، مدرس، دسته‌بندی)...',
                ).copyWith(
                  prefixIcon:
                      const Icon(Icons.search_rounded, size: 19),
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: _coursesLoading ? null : _searchCourses,
              icon: const Icon(Icons.search_rounded, size: 17),
              label: const Text(
                'جستجو',
                style: TextStyle(fontFamily: DialogKit.font, fontSize: 13),
              ),
              style: FilledButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_selectedCourseIds.isNotEmpty) _buildSelectionChipBar('course'),
        const SizedBox(height: 6),
        Expanded(
          child: _coursesLoading
              ? const Center(child: CircularProgressIndicator())
              : _coursesSearched
                  ? _courseResults.isEmpty
                      ? _buildEmptyState(
'دوره‌ای با این عبارت یافت نشد',
                          'عبارت دیگری را جستجو کنید',
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          itemCount: _courseResults.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 6),
                          itemBuilder: (_, i) => _buildCourseItem(
                              _courseResults[i]),
                        )
                  : _buildEmptyState(
                      'برای جستجوی دوره عبارتی وارد کنید',
                      'لیست دوره‌ها فقط با جستجو نمایش داده می‌شود',
                      icon: Icons.search_rounded,
),
        ),
      ],
    );
  }

  Widget _buildCourseItem(Map<String, dynamic> course) {
    final id = course['id'] as int;
    final already = _assignedCourseIds.contains(id);
    final selected = _selectedCourseIds.contains(id);

    return Opacity(
      opacity: already ? 0.55 : 1,
      child: CheckboxListTile(
        value: selected,
        onChanged: already
            ? null
            : (v) => setState(() {
                  if (v == true) {
                    _selectedCourseIds.add(id);
                  } else {
                    _selectedCourseIds.remove(id);
                  }
                }),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        title: Row(
          children: [
            Expanded(
              child: Text(
                course['title']?.toString() ?? '—',
                style: const TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 17,
                    fontWeight: FontWeight.w800),
              ),
            ),
            if (already)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: context.success.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'تخصیص داده شده',
                  style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 10,
                      color: context.success),
                ),
              ),
          ],
        ),
        subtitle: Text(
          [
            if (course['category_title'] != null)
              course['category_title'].toString(),
            if (course['level_display'] != null)
              course['level_display'].toString(),
            if (course['is_free'] == true) 'رایگان'
          ].join(' · '),
          style: TextStyle(
              fontFamily: DialogKit.font, fontSize: 11, color: context.onSurfaceVariant),
        ),
      ),
    );
  }

  // ============================================================
  // تب آزمون: لیست کامل
  // ============================================================

  Widget _buildExamTab() {
    if (_examsLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_exams.isEmpty) {
      return _buildEmptyState(
'آزمونی برای نمایش وجود ندارد', '');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_selectedExamIds.isNotEmpty) _buildSelectionChipBar('exam'),
        const SizedBox(height: 6),
        Expanded(
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: _exams.length,
            separatorBuilder: (_, __) => const SizedBox(height: 6),
            itemBuilder: (_, i) => _buildExamItem(_exams[i]),
          ),
        ),
      ],
    );
  }

  Widget _buildExamItem(Map<String, dynamic> exam) {
    final id = exam['id'] as int;
    final already = _assignedExamIds.contains(id);
    final selected = _selectedExamIds.contains(id);

    return Opacity(
      opacity: already ? 0.55 : 1,
      child: CheckboxListTile(
        value: selected,
        onChanged: already
            ? null
            : (v) => setState(() {
                  if (v == true) {
                    _selectedExamIds.add(id);
                  } else {
                    _selectedExamIds.remove(id);
                  }
                }),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        title: Row(
          children: [
            Expanded(
              child: Text(
                exam['name']?.toString() ?? '—',
                style: const TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 17,
                    fontWeight: FontWeight.w800),
              ),
            ),
            if (already)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: context.success.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'تخصیص داده شده',
                  style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 10,
                      color: context.success),
                ),
              ),
          ],
        ),
        subtitle: Text(
          [
            if (exam['exam_type'] != null) exam['exam_type'].toString(),
            if (exam['question_count'] != null)
              '${exam['question_count']} سوال',
            if (exam['is_free'] == true) 'رایگان'
          ].join(' · '),
          style: TextStyle(
              fontFamily: DialogKit.font, fontSize: 11, color: context.onSurfaceVariant),
        ),
      ),
    );
  }

  // ============================================================
  // اجزای مشترک
  // ============================================================

  Widget _buildSelectionChipBar(String type) {
    final ids = type == 'course' ? _selectedCourseIds : _selectedExamIds;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: context.primary500.withOpacity(0.07),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.primary500.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle_rounded, size: 15, color: context.primary500),
          const SizedBox(width: 6),
          Text(
            '${ids.length} مورد انتخاب شده',
            style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                color: context.primary500,
                fontWeight: FontWeight.w600),
          ),
          const Spacer(),
          TextButton(
            onPressed: () => setState(ids.clear),
            child: Text(
              'پاک کردن انتخاب',
              style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 11,
                  color: context.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(
String title, String subtitle,
      {IconData icon = Icons.inbox_rounded}) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 42, color: context.onSurfaceVariant),
          const SizedBox(height: 10),
          Text(
            title,
            style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: context.onSurface),
            textAlign: TextAlign.center,
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                  fontFamily: DialogKit.font, fontSize: 11.5, color: context.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
