// GHX-05 / GHX-FIX2 · بانک سؤال — الگوی AdminPage + دیالوگ ایجاد تخفیف.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/ghadir_shared/ghadir_option_loaders.dart';
import 'package:smart_admin_app/app/services/services/ghadir_education/ghadir_question_exam_service.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

class QuestionBankView extends StatefulWidget {
  const QuestionBankView({super.key});

  @override
  State<QuestionBankView> createState() => _QuestionBankViewState();
}

class _QuestionBankViewState extends State<QuestionBankView> {
  final _service = GhadirQuestionExamService();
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
      final rows = await _service.listBanks(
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
      final hay = '${row['name'] ?? ''} ${row['category'] ?? ''}';
      return hay.contains(q);
    }).toList();
  }

  int _questionCount(Map<String, dynamic> row) {
    final n = row['question_count'];
    if (n is num) return n.toInt();
    final qs = row['questions'];
    if (qs is List) return qs.length;
    return 0;
  }

  String _textOrDash(Object? raw) {
    final t = '${raw ?? ''}'.trim();
    return t.isEmpty ? '—' : t;
  }

  Future<void> _createBank() async {
    final nameCtrl = TextEditingController();
    final catCtrl = TextEditingController();
    final busy = ValueNotifier<bool>(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'بانک سؤال جدید',
      subtitle: 'نام و دسته‌بندی بانک',
      icon: Icons.library_books_outlined,
      width: 660,
      height: 660,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KitTextField(
              controller: nameCtrl,
              label: 'نام بانک',
              icon: Icons.title_outlined,
              required: true,
            ),
            const SizedBox(height: 14),
            KitTextField(
              controller: catCtrl,
              label: 'دسته‌بندی',
              icon: Icons.category_outlined,
            ),
          ],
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
          label: 'ایجاد',
          onPressed: () async {
            final name = nameCtrl.text.trim();
            if (name.isEmpty) return;
            busy.value = true;
            final nav = Navigator.of(context, rootNavigator: true);
            try {
              final s = _scope;
              await _service.createBank(
                centerId: s.centerId,
                regionId: s.regionId,
                name: name,
                category: catCtrl.text.trim(),
              );
              nav.pop(true);
            } finally {
              busy.value = false;
            }
          },
        ),
      ],
    );
    nameCtrl.dispose();
    catCtrl.dispose();
    if (ok == true) await _reload();
  }

  Future<void> _manageQuestions(Map<String, dynamic> bank) async {
    final promptCtrl = TextEditingController();
    var difficulty = 'medium';
    var qtype = 'mcq';
    final optA = TextEditingController(text: 'گزینه ۱');
    final optB = TextEditingController(text: 'گزینه ۲');
    final busy = ValueNotifier<bool>(false);
    await showAdminDialog<void>(
      context,
      title: 'سؤالات ${bank['name'] ?? ''}',
      subtitle: 'افزودن و مشاهده سؤال‌های این بانک',
      icon: Icons.list_alt_outlined,
      width: 660,
      height: 720,
      body: StatefulBuilder(
        builder: (context, setLocal) {
          final questions = (bank['questions'] is List)
              ? (bank['questions'] as List)
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList()
              : <Map<String, dynamic>>[];
          final form = _questionForm(
            promptCtrl: promptCtrl,
            optA: optA,
            optB: optB,
            difficulty: difficulty,
            qtype: qtype,
            busy: busy,
            onDifficulty: (v) => setLocal(() => difficulty = v),
            onType: (v) => setLocal(() => qtype = v),
            onAdd: () async {
              final prompt = promptCtrl.text.trim();
              if (prompt.isEmpty) return;
              busy.value = true;
              try {
                final s = _scope;
                final updated = await _service.addQuestion(
                  bankId: bank['id'] as int,
                  centerId: s.centerId,
                  regionId: s.regionId,
                  question: {
                    'prompt': prompt,
                    'difficulty': difficulty,
                    'type': qtype,
                    'category': '${bank['category'] ?? ''}',
                    'options': [optA.text.trim(), optB.text.trim()],
                    'correct_index': 0,
                  },
                );
                bank
                  ..clear()
                  ..addAll(updated);
                promptCtrl.clear();
                setLocal(() {});
                await _reload();
              } finally {
                busy.value = false;
              }
            },
          );
          final tiles = [
            for (final q in questions)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  _textOrDash(q['prompt']),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${ghadirStatusFa('${q['type']}')} · '
                  '${ghadirStatusFa('${q['difficulty']}')}'
                  '${_textOrDash(q['category']) == '—' ? '' : ' · ${_textOrDash(q['category'])}'}',
                ),
              ),
          ];
          // بدنهٔ KitModal ارتفاع محدود دارد؛ روی شیت موبایل همین بدنه داخل
          // اسکرول بیرونی می‌رود و ارتفاع نامحدود می‌گیرد. هر دو حالت بدون اورفلو.
          return LayoutBuilder(
            builder: (context, constraints) {
              final bounded = constraints.maxHeight.isFinite;
              if (!bounded) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (tiles.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Center(child: Text('سؤالی ثبت نشده')),
                      )
                    else
                      ...tiles,
                    const Divider(height: 20),
                    form,
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: tiles.isEmpty
                        ? const Center(child: Text('سؤالی ثبت نشده'))
                        : ListView.separated(
                            itemCount: tiles.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (_, i) => tiles[i],
                          ),
                  ),
                  const Divider(height: 20),
                  Flexible(
                    child: SingleChildScrollView(child: form),
                  ),
                ],
              );
            },
          );
        },
      ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
    promptCtrl.dispose();
    optA.dispose();
    optB.dispose();
  }

  Widget _questionForm({
    required TextEditingController promptCtrl,
    required TextEditingController optA,
    required TextEditingController optB,
    required String difficulty,
    required String qtype,
    required ValueNotifier<bool> busy,
    required ValueChanged<String> onDifficulty,
    required ValueChanged<String> onType,
    required VoidCallback onAdd,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitTextField(
          controller: promptCtrl,
          label: 'متن سؤال جدید',
          icon: Icons.edit_outlined,
          required: true,
        ),
        const SizedBox(height: 10),
        AdminDropdown<String>(
          value: difficulty,
          items: const [
            ('easy', 'آسان'),
            ('medium', 'متوسط'),
            ('hard', 'سخت'),
          ],
          onChanged: (v) {
            if (v == null) return;
            onDifficulty(v);
          },
        ),
        const SizedBox(height: 10),
        AdminDropdown<String>(
          value: qtype,
          items: const [
            ('mcq', 'چندگزینه‌ای'),
            ('true_false', 'صحیح/غلط'),
            ('short', 'تشریحی'),
          ],
          onChanged: (v) {
            if (v == null) return;
            onType(v);
          },
        ),
        const SizedBox(height: 10),
        KitTextField(
          controller: optA,
          label: 'گزینه ۱',
          icon: Icons.looks_one_outlined,
        ),
        const SizedBox(height: 10),
        KitTextField(
          controller: optB,
          label: 'گزینه ۲',
          icon: Icons.looks_two_outlined,
        ),
        const SizedBox(height: 12),
        AdminPrimaryButton(
          busy: busy,
          label: 'افزودن سؤال',
          onPressed: onAdd,
        ),
      ],
    );
  }

  Future<void> _delete(Map<String, dynamic> row) async {
    final s = _scope;
    await _service.deleteBank(
      id: row['id'] as int,
      centerId: s.centerId,
      regionId: s.regionId,
    );
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final rows = _filtered;
    final totalQuestions = _rows.fold<int>(
      0,
      (sum, r) => sum + _questionCount(r),
    );
    final active = _rows.where((r) => r['is_active'] != false).length;
    return AdminPage(
      loading: _loading,
      error: _error,
      empty: !_loading && _error.isEmpty && rows.isEmpty,
      emptyTitle: 'بانک سؤالی ثبت نشده',
      emptySubtitle: 'با «بانک جدید» اولین بانک را بسازید',
      onRetry: _reload,
      kpis: [
        AdminKpiData(
          label: 'کل بانک‌ها',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.library_books_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'کل سؤال‌ها',
          value: CommerceFormat.qty(totalQuestions),
          icon: Icons.help_outline,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'فعال',
          value: CommerceFormat.qty(active),
          icon: Icons.check_circle_outline,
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
          return AdminFilterBar(
            narrow: narrow,
            children: [
              AdminSearchField(
                controller: _searchCtrl,
                hint: 'جستجو بر اساس نام یا دسته…',
                width: narrow ? 280 : 360,
                onChanged: (_) => setState(() {}),
              ),
              if (!narrow) const Spacer(),
              AdminButton(
                label: 'بازنشانی',
                icon: Icons.refresh_rounded,
                kind: AdminButtonKind.ghost,
                onPressed: () {
                  _searchCtrl.clear();
                  _reload();
                },
              ),
              AdminButton(
                label: 'بانک جدید',
                icon: Icons.add_rounded,
                onPressed: _createBank,
              ),
            ],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 860,
        columns: const [
          AdminColumn('نام بانک', flex: 3),
          AdminColumn('دسته‌بندی', flex: 2),
          AdminColumn('تعداد سؤال', flex: 1),
          AdminColumn('عملیات', flex: 2),
        ],
        rows: [
          for (final row in rows)
            AdminRowData(
              mobile: [
                AdminMobileField('نام', _textOrDash(row['name'])),
                AdminMobileField('دسته', _textOrDash(row['category'])),
                AdminMobileField(
                  'سؤال',
                  CommerceFormat.qty(_questionCount(row)),
                ),
              ],
              cells: [
                Text(
                  _textOrDash(row['name']),
                  style: adminCellStyle(bold: true),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  _textOrDash(row['category']),
                  style: adminCellStyle(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  CommerceFormat.qty(_questionCount(row)),
                  style: adminCellStyle(),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: Icons.list_alt_outlined,
                      tooltip: 'سؤالات',
                      onTap: () => _manageQuestions(row),
                    ),
                    const SizedBox(width: 6),
                    AdminRowActionIcon(
                      icon: Icons.delete_outline,
                      tooltip: 'حذف',
                      isDelete: true,
                      onTap: () => _delete(row),
                    ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}
