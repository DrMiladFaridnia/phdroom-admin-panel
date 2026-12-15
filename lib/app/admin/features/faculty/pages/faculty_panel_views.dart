// GHX-03 / GHX-FIX2 · پنل مدرس — الگوی AdminPage + دیالوگ ایجاد تخفیف.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/ghadir_shared/ghadir_option_loaders.dart';
import 'package:smart_admin_app/app/services/services/ghadir_faculty/ghadir_faculty_service.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

class _FacultyListPage extends StatefulWidget {
  const _FacultyListPage({
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.loader,
    required this.columns,
    required this.rowBuilder,
    this.searchHint = 'جستجو…',
  });

  final String emptyTitle;
  final String emptySubtitle;
  final Future<List<Map<String, dynamic>>> Function(
    int centerId,
    int regionId,
  ) loader;
  final List<AdminColumn> columns;
  final AdminRowData Function(Map<String, dynamic> row) rowBuilder;
  final String searchHint;

  @override
  State<_FacultyListPage> createState() => _FacultyListPageState();
}

class _FacultyListPageState extends State<_FacultyListPage> {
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
      final rows = await widget.loader(s.centerId, s.regionId);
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
    return _rows.where((row) => '$row'.contains(q)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final rows = _filtered;
    final kpis = [
      AdminKpiData(
        label: 'کل موارد',
        value: CommerceFormat.qty(_rows.length),
        icon: Icons.list_alt_outlined,
        tone: KpiTone.blue,
      ),
      AdminKpiData(
        label: 'نمایش فیلتر',
        value: CommerceFormat.qty(rows.length),
        icon: Icons.search_rounded,
        tone: KpiTone.purple,
      ),
    ];
    return AdminPage(
      loading: _loading,
      error: _error,
      empty: !_loading && _error.isEmpty && rows.isEmpty,
      emptyTitle: widget.emptyTitle,
      emptySubtitle: widget.emptySubtitle,
      onRetry: _reload,
      kpis: kpis,
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: widget.searchHint,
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
          return AdminFilterBar(
            narrow: narrow,
            children: narrow
                ? [search, reset]
                : [Expanded(child: search), reset],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 800,
        columns: widget.columns,
        rows: [for (final row in rows) widget.rowBuilder(row)],
      ),
    );
  }
}

class FacultyCoursesView extends StatelessWidget {
  const FacultyCoursesView({super.key});

  @override
  Widget build(BuildContext context) {
    final service = GhadirFacultyService();
    return _FacultyListPage(
      emptyTitle: 'دوره‌ای به شما تخصیص داده نشده',
      emptySubtitle: 'پس از تخصیص مدرس، دوره‌ها اینجا دیده می‌شوند',
      searchHint: 'جستجو بر اساس عنوان دوره…',
      loader: (c, r) => service.facultyCourses(centerId: c, regionId: r),
      columns: const [
        AdminColumn('عنوان', flex: 3),
        AdminColumn('نقش', flex: 2),
        AdminColumn('وضعیت', flex: 2),
      ],
      rowBuilder: (row) => AdminRowData(
        mobile: [
          AdminMobileField('عنوان', '${row['title'] ?? ''}'),
          AdminMobileField('نقش', ghadirStatusFa('${row['role'] ?? ''}')),
          AdminMobileField('وضعیت', ghadirStatusFa('${row['status'] ?? ''}')),
        ],
        cells: [
          Text('${row['title'] ?? ''}', style: adminCellStyle(bold: true)),
          Text(ghadirStatusFa('${row['role'] ?? ''}'), style: adminCellStyle()),
          Text(
            ghadirStatusFa('${row['status'] ?? ''}'),
            style: adminCellStyle(),
          ),
        ],
      ),
    );
  }
}

class FacultyScheduleView extends StatelessWidget {
  const FacultyScheduleView({super.key});

  @override
  Widget build(BuildContext context) {
    final service = GhadirFacultyService();
    return _FacultyListPage(
      emptyTitle: 'برنامه تدریسی ثبت نشده',
      emptySubtitle: 'اسلات‌های تدریس شما اینجا نمایش داده می‌شود',
      searchHint: 'جستجو در برنامه تدریس…',
      loader: (c, r) => service.facultySchedule(centerId: c, regionId: r),
      columns: const [
        AdminColumn('عنوان', flex: 3),
        AdminColumn('زمان', flex: 3),
        AdminColumn('وضعیت', flex: 2),
      ],
      rowBuilder: (row) {
        final day = row['weekday'];
        final start = row['start_time'] ?? '';
        final end = row['end_time'] ?? '';
        final when = day == null
            ? 'بدون اسلات هفتگی'
            : 'روز $day · $start–$end · ${row['room_label'] ?? ''}';
        return AdminRowData(
          mobile: [
            AdminMobileField(
              'عنوان',
              '${row['title_fa'] ?? ''} ${row['section_code'] ?? ''}'.trim(),
            ),
            AdminMobileField('زمان', when),
            AdminMobileField(
              'وضعیت',
              ghadirStatusFa('${row['status'] ?? ''}'),
            ),
          ],
          cells: [
            Text(
              '${row['title_fa'] ?? ''} ${row['section_code'] ?? ''}'.trim(),
              style: adminCellStyle(bold: true),
            ),
            Text(when, style: adminCellStyle()),
            Text(
              ghadirStatusFa('${row['status'] ?? ''}'),
              style: adminCellStyle(),
            ),
          ],
        );
      },
    );
  }
}

class FacultyStudentsView extends StatelessWidget {
  const FacultyStudentsView({super.key});

  @override
  Widget build(BuildContext context) {
    final service = GhadirFacultyService();
    return _FacultyListPage(
      emptyTitle: 'دانشجویی در دوره‌های شما نیست',
      emptySubtitle: 'دانشجویان ثبت‌نام‌شده در دوره‌های شما',
      searchHint: 'جستجو بر اساس نام دانشجو…',
      loader: (c, r) => service.facultyStudents(centerId: c, regionId: r),
      columns: const [
        AdminColumn('دانشجو', flex: 3),
        AdminColumn('دوره', flex: 3),
        AdminColumn('وضعیت', flex: 2),
      ],
      rowBuilder: (row) => AdminRowData(
        mobile: [
          AdminMobileField('دانشجو', '${row['display_name'] ?? ''}'),
          AdminMobileField('دوره', '${row['course_title'] ?? ''}'),
          AdminMobileField(
            'وضعیت',
            ghadirStatusFa('${row['status'] ?? ''}'),
          ),
        ],
        cells: [
          Text(
            '${row['display_name'] ?? ''}',
            style: adminCellStyle(bold: true),
          ),
          Text('${row['course_title'] ?? ''}', style: adminCellStyle()),
          Text(
            ghadirStatusFa('${row['status'] ?? ''}'),
            style: adminCellStyle(),
          ),
        ],
      ),
    );
  }
}

class FacultyGradesView extends StatefulWidget {
  const FacultyGradesView({super.key});

  @override
  State<FacultyGradesView> createState() => _FacultyGradesViewState();
}

class _FacultyGradesViewState extends State<FacultyGradesView> {
  final _service = GhadirFacultyService();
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
      final rows = await _service.facultySubmissions(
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
    return _rows
        .where((row) => '${row['assignment_title'] ?? ''}'.contains(q))
        .toList();
  }

  Future<void> _grade(Map<String, dynamic> row) async {
    final scoreCtrl = TextEditingController(
      text: row['score']?.toString() ?? '',
    );
    final busy = ValueNotifier<bool>(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'ثبت نمره',
      subtitle: '${row['assignment_title'] ?? ''}',
      icon: Icons.grade_outlined,
      width: 660,
      height: 360,
      body: SingleChildScrollView(
        child: KitTextField(
          controller: scoreCtrl,
          label: 'نمره',
          icon: Icons.score_outlined,
          required: true,
        ),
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
          label: 'ثبت',
          onPressed: () async {
            final score = num.tryParse(scoreCtrl.text.trim());
            if (score == null) return;
            busy.value = true;
            final nav = Navigator.of(context, rootNavigator: true);
            try {
              final s = _scope;
              await _service.gradeSubmission(
                submissionId: row['id'] as int,
                score: score,
                centerId: s.centerId,
                regionId: s.regionId,
              );
              nav.pop(true);
            } finally {
              busy.value = false;
            }
          },
        ),
      ],
    );
    scoreCtrl.dispose();
    if (ok == true) await _reload();
  }

  Future<void> _attendancePrompt() async {
    var selected = <TaxonomyOption>[];
    final busy = ValueNotifier<bool>(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'ثبت حضور',
      subtitle: 'انتخاب دانشجو از دوره‌های شما',
      icon: Icons.how_to_reg_outlined,
      width: 660,
      height: 420,
      body: StatefulBuilder(
        builder: (context, setLocal) {
          final s = _scope;
          return SingleChildScrollView(
            child: AdminOptionPicker(
              label: 'دانشجو',
              hint: 'جستجو و انتخاب دانشجو',
              searchHint: 'نام دانشجو…',
              multiple: false,
              required: true,
              icon: Icons.person_search_outlined,
              selected: selected,
              load: (q) async {
                final students = await _service.facultyStudents(
                  centerId: s.centerId,
                  regionId: s.regionId,
                );
                final query = q.trim();
                return [
                  for (final st in students)
                    if (query.isEmpty ||
                        '${st['display_name'] ?? ''}'.contains(query) ||
                        '${st['course_title'] ?? ''}'.contains(query))
                      TaxonomyOption(
                        value:
                            '${st['enrollment_id'] ?? st['id'] ?? ''}',
                        label:
                            '${st['display_name'] ?? 'دانشجو'} · ${st['course_title'] ?? ''}',
                      ),
                ].where((o) => o.value.toString().isNotEmpty).toList();
              },
              onChanged: (v) => setLocal(() => selected = v),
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
          label: 'حاضر',
          onPressed: () async {
            final enId = int.tryParse(
              selected.isEmpty ? '' : '${selected.first.value}',
            );
            if (enId == null) return;
            busy.value = true;
            final nav = Navigator.of(context, rootNavigator: true);
            try {
              final s = _scope;
              await _service.markAttendance(
                enrollmentId: enId,
                status: 'present',
                centerId: s.centerId,
                regionId: s.regionId,
              );
              nav.pop(true);
            } finally {
              busy.value = false;
            }
          },
        ),
      ],
    );
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('حضور ثبت شد')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = _filtered;
    final graded = _rows.where((r) => r['score'] != null).length;
    return AdminPage(
      loading: _loading,
      error: _error,
      empty: !_loading && _error.isEmpty && rows.isEmpty,
      emptyTitle: 'تکلیفی برای نمره‌دهی نیست',
      emptySubtitle: 'تکالیف دانشجویان دوره‌های شما اینجا می‌آید',
      onRetry: _reload,
      kpis: [
        AdminKpiData(
          label: 'تکالیف',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.assignment_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'نمره‌داده‌شده',
          value: CommerceFormat.qty(graded),
          icon: Icons.grade_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'بدون نمره',
          value: CommerceFormat.qty(_rows.length - graded),
          icon: Icons.pending_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'نمایش فیلتر',
          value: CommerceFormat.qty(rows.length),
          icon: Icons.search_rounded,
          tone: KpiTone.purple,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجو بر اساس عنوان تکلیف…',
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
          final attendance = AdminButton(
            label: 'ثبت حضور',
            icon: Icons.how_to_reg_outlined,
            onPressed: _attendancePrompt,
          );
          return AdminFilterBar(
            narrow: narrow,
            children: narrow
                ? [search, reset, attendance]
                : [Expanded(child: search), reset, attendance],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 860,
        columns: const [
          AdminColumn('تکلیف', flex: 3),
          AdminColumn('وضعیت', flex: 2),
          AdminColumn('نمره', flex: 1),
          AdminColumn('عملیات', flex: 1),
        ],
        rows: [
          for (final row in rows)
            AdminRowData(
              mobile: [
                AdminMobileField(
                  'تکلیف',
                  '${row['assignment_title'] ?? ''}',
                ),
                AdminMobileField(
                  'وضعیت',
                  ghadirStatusFa('${row['status'] ?? ''}'),
                ),
                AdminMobileField('نمره', '${row['score'] ?? '—'}'),
              ],
              cells: [
                Text(
                  '${row['assignment_title'] ?? ''}',
                  style: adminCellStyle(bold: true),
                ),
                Text(
                  ghadirStatusFa('${row['status'] ?? ''}'),
                  style: adminCellStyle(),
                ),
                Text('${row['score'] ?? '—'}', style: adminCellStyle()),
                AdminRowActionIcon(
                  icon: Icons.grade_outlined,
                  tooltip: 'نمره',
                  onTap: () => _grade(row),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class FacultyProfileView extends StatefulWidget {
  const FacultyProfileView({super.key});

  @override
  State<FacultyProfileView> createState() => _FacultyProfileViewState();
}

class _FacultyProfileViewState extends State<FacultyProfileView> {
  final _service = GhadirFacultyService();
  Map<String, dynamic> _me = {};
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

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final s = _scope;
      final me = await _service.facultyMe(
        centerId: s.centerId,
        regionId: s.regionId,
      );
      if (!mounted) return;
      setState(() {
        _me = me;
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

  @override
  Widget build(BuildContext context) {
    final fields = _me['fields'] is List
        ? (_me['fields'] as List).map((e) => '$e').join('، ')
        : '';
    final items = _me['items'] is List
        ? (_me['items'] as List).whereType<Map>().toList()
        : const <Map>[];
    return AdminPage(
      loading: _loading,
      error: _error,
      empty: !_loading && _error.isEmpty && _me.isEmpty,
      emptyTitle: 'پروفایل مدرس یافت نشد',
      emptySubtitle: 'پس از ثبت در بانک اساتید اینجا دیده می‌شود',
      onRetry: _reload,
      kpis: [
        AdminKpiData(
          label: 'سوابق',
          value: CommerceFormat.qty(items.length),
          icon: Icons.badge_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'تخصص‌ها',
          value: CommerceFormat.qty(
            _me['fields'] is List ? (_me['fields'] as List).length : 0,
          ),
          icon: Icons.category_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'امتیاز ارزیابی',
          value: '${_me['evaluation_score'] ?? '—'}',
          icon: Icons.star_outline,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'وضعیت',
          value: ghadirStatusFa('${_me['status'] ?? ''}'),
          icon: Icons.verified_outlined,
          tone: KpiTone.green,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _reload,
          ),
        ],
      ),
      child: ListView(
        children: [
          ListTile(
            title: Text(
              '${_me['full_name'] ?? ''}',
              style: adminCellStyle(bold: true),
            ),
            subtitle: Text('${_me['bio'] ?? '—'}'),
          ),
          ListTile(
            title: const Text('تخصص‌ها'),
            subtitle: Text(fields.isEmpty ? '—' : fields),
          ),
          const Divider(),
          const ListTile(title: Text('سوابق و مدارک')),
          if (items.isEmpty)
            const ListTile(title: Text('آیتمی ثبت نشده')),
          for (final it in items)
            ListTile(
              dense: true,
              title: Text('${it['title'] ?? ''}'),
              subtitle: Text(ghadirStatusFa('${it['kind'] ?? ''}')),
            ),
        ],
      ),
    );
  }
}
