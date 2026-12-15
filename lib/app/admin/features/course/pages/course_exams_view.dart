// GHX-05 / GHX-FIX2 · ساخت آزمون از بانک سؤال — الگوی AdminPage + دیالوگ ایجاد تخفیف.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/ghadir_shared/ghadir_option_loaders.dart';
import 'package:smart_admin_app/app/services/services/ghadir_education/ghadir_question_exam_service.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

class CourseExamsView extends StatefulWidget {
  const CourseExamsView({super.key});

  @override
  State<CourseExamsView> createState() => _CourseExamsViewState();
}

class _CourseExamsViewState extends State<CourseExamsView> {
  final _service = GhadirQuestionExamService();
  final _loaders = GhadirOptionLoaders();
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _rows = const [];
  bool _loading = true;
  String _error = '';

  ({int centerId, int regionId}) get _scope {
    final c = context.read<CenterProvider>();
    return (centerId: c.centerId, regionId: c.regionId);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final s = _scope;
      final rows = await _service.listExamSessions(
        centerId: s.centerId,
        regionId: s.regionId,
      );
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filtered {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return _rows;
    return _rows.where((row) {
      final hay =
          '${row['course_title'] ?? ''} ${row['syllabus_title'] ?? ''} ${row['question_bank_name'] ?? ''}';
      return hay.contains(q);
    }).toList();
  }

  Future<void> _create() async {
    final durationCtrl = TextEditingController(text: '۳۰');
    final busy = ValueNotifier<bool>(false);
    var course = <TaxonomyOption>[];
    var syllabus = <TaxonomyOption>[];
    var bank = <TaxonomyOption>[];
    var questions = <TaxonomyOption>[];
    Map<String, dynamic>? bankRow;

    final ok = await showAdminDialog<bool>(
      context,
      title: 'ساخت آزمون',
      subtitle: 'انتخاب دوره، سرفصل آزمون و بانک سؤال',
      icon: Icons.assignment_outlined,
      width: 660,
      height: 720,
      body: StatefulBuilder(
        builder: (context, setLocal) {
          final s = _scope;
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminOptionPicker(
                  label: 'دوره',
                  hint: 'جستجو و انتخاب دوره',
                  searchHint: 'نام دوره…',
                  multiple: false,
                  required: true,
                  icon: Icons.school_outlined,
                  selected: course,
                  load: (q) => _loaders.courses(
                    centerId: s.centerId,
                    regionId: s.regionId,
                    query: q,
                  ),
                  onChanged: (v) async {
                    course = v;
                    syllabus = const [];
                    setLocal(() {});
                  },
                ),
                const SizedBox(height: 14),
                AdminOptionPicker(
                  label: 'سرفصل آزمون',
                  hint: course.isEmpty
                      ? 'ابتدا دوره را انتخاب کنید'
                      : 'جستجو و انتخاب سرفصل آزمون',
                  searchHint: 'عنوان سرفصل…',
                  multiple: false,
                  required: true,
                  enabled: course.isNotEmpty,
                  icon: Icons.list_alt_outlined,
                  selected: syllabus,
                  load: (q) {
                    final courseId =
                        int.tryParse('${course.first.value}') ?? 0;
                    return _loaders.quizSyllabus(
                      courseId: courseId,
                      centerId: s.centerId,
                      regionId: s.regionId,
                      query: q,
                    );
                  },
                  onChanged: (v) => setLocal(() => syllabus = v),
                ),
                const SizedBox(height: 14),
                AdminOptionPicker(
                  label: 'بانک سؤال',
                  hint: 'جستجو و انتخاب بانک',
                  searchHint: 'نام بانک…',
                  multiple: false,
                  required: true,
                  icon: Icons.library_books_outlined,
                  selected: bank,
                  load: (q) => _loaders.questionBanks(
                    centerId: s.centerId,
                    regionId: s.regionId,
                    query: q,
                  ),
                  onChanged: (v) async {
                    bank = v;
                    questions = const [];
                    bankRow = null;
                    if (v.isNotEmpty) {
                      final banks = await _service.listBanks(
                        centerId: s.centerId,
                        regionId: s.regionId,
                      );
                      for (final b in banks) {
                        if ('${b['id']}' == '${v.first.value}') {
                          bankRow = b;
                          break;
                        }
                      }
                    }
                    setLocal(() {});
                  },
                ),
                const SizedBox(height: 14),
                AdminOptionPicker(
                  label: 'سؤال‌های انتخابی (اختیاری)',
                  hint: bank.isEmpty
                      ? 'ابتدا بانک را انتخاب کنید'
                      : 'خالی = همهٔ سؤال‌های بانک',
                  searchHint: 'متن سؤال…',
                  multiple: true,
                  enabled: bank.isNotEmpty && bankRow != null,
                  icon: Icons.filter_list_outlined,
                  selected: questions,
                  load: (q) => _loaders.bankQuestions(
                    bank: bankRow ?? const {},
                    query: q,
                  ),
                  onChanged: (v) => setLocal(() => questions = v),
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: durationCtrl,
                  label: 'مدت (دقیقه)',
                  icon: Icons.timer_outlined,
                ),
              ],
            ),
          );
        },
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'ایجاد',
          onPressed: () async {
            final courseId = int.tryParse(
              course.isEmpty ? '' : '${course.first.value}',
            );
            final syllabusId = int.tryParse(
              syllabus.isEmpty ? '' : '${syllabus.first.value}',
            );
            final bankId = int.tryParse(
              bank.isEmpty ? '' : '${bank.first.value}',
            );
            if (courseId == null || syllabusId == null || bankId == null) {
              return;
            }
            final durationRaw = durationCtrl.text
                .trim()
                .replaceAll('۰', '0')
                .replaceAll('۱', '1')
                .replaceAll('۲', '2')
                .replaceAll('۳', '3')
                .replaceAll('۴', '4')
                .replaceAll('۵', '5')
                .replaceAll('۶', '6')
                .replaceAll('۷', '7')
                .replaceAll('۸', '8')
                .replaceAll('۹', '9');
            busy.value = true;
            final nav = Navigator.of(context, rootNavigator: true);
            try {
              final s = _scope;
              await _service.createExamSession(
                centerId: s.centerId,
                regionId: s.regionId,
                courseId: courseId,
                syllabusId: syllabusId,
                questionBankId: bankId,
                selectedQuestionIds: [
                  for (final q in questions) '${q.value}',
                ],
                durationMinutes: int.tryParse(durationRaw) ?? 30,
              );
              nav.pop(true);
            } finally {
              busy.value = false;
            }
          },
        ),
      ],
    );
    durationCtrl.dispose();
    if (ok == true) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final rows = _filtered;
    final withQuestions = _rows.where((r) {
      final selected = r['selected_question_ids'];
      return selected is List && selected.isNotEmpty;
    }).length;
    return AdminPage(
      loading: _loading,
      error: _error,
      empty: !_loading && _error.isEmpty && rows.isEmpty,
      emptyTitle: 'آزمونی ساخته نشده',
      emptySubtitle: 'با دکمهٔ «آزمون جدید» از بانک سؤال بسازید',
      onRetry: _reload,
      kpis: [
        AdminKpiData(
          label: 'کل آزمون‌ها',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.assignment_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'با سؤال انتخابی',
          value: CommerceFormat.qty(withQuestions),
          icon: Icons.filter_list_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'از کل بانک',
          value: CommerceFormat.qty(_rows.length - withQuestions),
          icon: Icons.library_books_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'نمایش فیلتر',
          value: CommerceFormat.qty(rows.length),
          icon: Icons.search_rounded,
          tone: KpiTone.orange,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجو بر اساس دوره، سرفصل یا بانک…',
            width: narrow ? 280 : null,
            onChanged: (_) => setState(() {}),
          );
          final reset = AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              _searchCtrl.clear();
              _reload();
            },
          );
          final create = AdminButton(
            label: 'آزمون جدید',
            icon: Icons.add_rounded,
            onPressed: _create,
          );
          return AdminFilterBar(
            narrow: narrow,
            children: narrow
                ? [search, reset, create]
                : [Expanded(child: search), reset, create],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 900,
        columns: const [
          AdminColumn('دوره', flex: 3),
          AdminColumn('سرفصل', flex: 3),
          AdminColumn('بانک سؤال', flex: 2),
          AdminColumn('مدت', flex: 1),
          AdminColumn('سؤال‌ها', flex: 2),
        ],
        rows: [
          for (final row in rows)
            AdminRowData(
              mobile: [
                AdminMobileField('دوره', '${row['course_title'] ?? '—'}'),
                AdminMobileField('سرفصل', '${row['syllabus_title'] ?? '—'}'),
                AdminMobileField(
                  'بانک',
                  '${row['question_bank_name'] ?? '—'}',
                ),
                AdminMobileField(
                  'مدت',
                  '${row['duration_minutes'] ?? '—'} دقیقه',
                ),
              ],
              cells: [
                Text(
                  '${row['course_title'] ?? '—'}',
                  style: adminCellStyle(bold: true),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${row['syllabus_title'] ?? '—'}',
                  style: adminCellStyle(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${row['question_bank_name'] ?? '—'}',
                  style: adminCellStyle(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${row['duration_minutes'] ?? '—'} دقیقه',
                  style: adminCellStyle(),
                ),
                Text(
                  () {
                    final selected = row['selected_question_ids'];
                    final count = selected is List ? selected.length : 0;
                    return count > 0 ? '$count سؤال انتخابی' : 'کل بانک';
                  }(),
                  style: adminCellStyle(),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
