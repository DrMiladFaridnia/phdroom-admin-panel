// GHX-05 / GHX-FIX2 · نظرسنجی آموزشی — الگوی AdminPage + دیالوگ ایجاد تخفیف.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/ghadir_shared/ghadir_option_loaders.dart';
import 'package:smart_admin_app/app/services/services/ghadir_education/ghadir_question_exam_service.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

class CourseSurveysView extends StatefulWidget {
  const CourseSurveysView({super.key});

  @override
  State<CourseSurveysView> createState() => _CourseSurveysViewState();
}

class _CourseSurveysViewState extends State<CourseSurveysView> {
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
      final rows = await _service.listSurveys(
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
      final status = ghadirStatusFa('${row['status'] ?? ''}');
      final hay = '${row['title_fa'] ?? ''} $status';
      return hay.contains(q);
    }).toList();
  }

  Future<void> _create() async {
    final titleCtrl = TextEditingController();
    final busy = ValueNotifier<bool>(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'نظرسنجی جدید',
      subtitle: 'عنوان نظرسنجی آموزشی',
      icon: Icons.poll_outlined,
      width: 660,
      height: 660,
      body: SingleChildScrollView(
        child: KitTextField(
          controller: titleCtrl,
          label: 'عنوان',
          icon: Icons.title_outlined,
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
          label: 'ایجاد',
          onPressed: () async {
            final title = titleCtrl.text.trim();
            if (title.isEmpty) return;
            busy.value = true;
            final nav = Navigator.of(context, rootNavigator: true);
            try {
              final s = _scope;
              final code = 'srv_${DateTime.now().millisecondsSinceEpoch}';
              await _service.createSurvey(
                centerId: s.centerId,
                regionId: s.regionId,
                code: code,
                titleFa: title,
              );
              nav.pop(true);
            } finally {
              busy.value = false;
            }
          },
        ),
      ],
    );
    titleCtrl.dispose();
    if (ok == true) await _reload();
  }

  Future<void> _publish(Map<String, dynamic> row) async {
    final s = _scope;
    await _service.publishSurvey(
      id: row['id'] as int,
      centerId: s.centerId,
      regionId: s.regionId,
    );
    await _reload();
  }

  Future<void> _showResults(Map<String, dynamic> row) async {
    final s = _scope;
    Map<String, dynamic> data = {};
    var err = '';
    try {
      data = await _service.surveyResults(
        id: row['id'] as int,
        centerId: s.centerId,
        regionId: s.regionId,
      );
    } catch (e) {
      err = e.toString();
    }
    if (!mounted) return;
    final fields = (data['fields'] is List)
        ? (data['fields'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];
    await showAdminDialog<void>(
      context,
      title: 'نتایج ${row['title_fa'] ?? ''}',
      subtitle: 'خلاصهٔ پاسخ‌های ثبت‌شده',
      icon: Icons.insights_outlined,
      width: 660,
      height: 720,
      body: err.isNotEmpty
          ? SingleChildScrollView(child: Text(err))
          : LayoutBuilder(
              builder: (context, constraints) {
                final header = Text(
                  'تعداد پاسخ: ${data['response_count'] ?? 0}',
                  style: adminCellStyle(bold: true),
                );
                final tiles = [
                  for (final f in fields)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        _fieldLabel(f),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(_countsLine(f)),
                    ),
                ];
                if (!constraints.maxHeight.isFinite) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      header,
                      const SizedBox(height: 12),
                      if (tiles.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 28),
                          child: Center(child: Text('نتیجه‌ای نیست')),
                        )
                      else
                        ...tiles,
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    header,
                    const SizedBox(height: 12),
                    Expanded(
                      child: tiles.isEmpty
                          ? const Center(child: Text('نتیجه‌ای نیست'))
                          : ListView.separated(
                              itemCount: tiles.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (_, i) => tiles[i],
                            ),
                    ),
                  ],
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
  }

  String _fieldLabel(Map<String, dynamic> field) {
    final label = '${field['label'] ?? ''}'.trim();
    return label.isEmpty ? 'سؤال' : label;
  }

  String _countsLine(Map<String, dynamic> field) {
    final raw = field['counts'];
    if (raw is! List || raw.isEmpty) return '—';
    final parts = <String>[];
    for (final c in raw) {
      if (c is! Map) continue;
      final value = '${c['value'] ?? ''}'.trim();
      final count = c['count'] ?? 0;
      if (value.isEmpty) continue;
      parts.add('$value: $count');
    }
    return parts.isEmpty ? '—' : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final rows = _filtered;
    final published = _rows.where((r) => '${r['status']}' == 'published').length;
    final drafts = _rows.where((r) => '${r['status']}' == 'draft').length;
    return AdminPage(
      loading: _loading,
      error: _error,
      empty: !_loading && _error.isEmpty && rows.isEmpty,
      emptyTitle: 'نظرسنجی ثبت نشده',
      emptySubtitle: 'با «نظرسنجی جدید» شروع کنید',
      onRetry: _reload,
      kpis: [
        AdminKpiData(
          label: 'کل نظرسنجی‌ها',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.poll_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'منتشرشده',
          value: CommerceFormat.qty(published),
          icon: Icons.verified_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'پیش‌نویس',
          value: CommerceFormat.qty(drafts),
          icon: Icons.edit_note_outlined,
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
          return AdminFilterBar(
            narrow: narrow,
            children: [
              AdminSearchField(
                controller: _searchCtrl,
                hint: 'جستجو بر اساس عنوان…',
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
                label: 'نظرسنجی جدید',
                icon: Icons.add_rounded,
                onPressed: _create,
              ),
            ],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 820,
        columns: const [
          AdminColumn('عنوان', flex: 4),
          AdminColumn('وضعیت', flex: 2),
          AdminColumn('عملیات', flex: 2),
        ],
        rows: [
          for (final row in rows)
            AdminRowData(
              mobile: [
                AdminMobileField('عنوان', '${row['title_fa'] ?? '—'}'),
                AdminMobileField(
                  'وضعیت',
                  ghadirStatusFa('${row['status'] ?? ''}'),
                ),
              ],
              cells: [
                Text(
                  '${row['title_fa'] ?? '—'}',
                  style: adminCellStyle(bold: true),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  ghadirStatusFa('${row['status'] ?? ''}'),
                  style: adminCellStyle(),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if ('${row['status']}' != 'published') ...[
                      AdminRowActionIcon(
                        icon: Icons.publish_outlined,
                        tooltip: 'انتشار',
                        onTap: () => _publish(row),
                      ),
                      const SizedBox(width: 6),
                    ],
                    AdminRowActionIcon(
                      icon: Icons.insights_outlined,
                      tooltip: 'نتایج',
                      onTap: () => _showResults(row),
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
