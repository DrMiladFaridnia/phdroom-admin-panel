// GW5-02 / GHX-FIX2 · فعالیت‌های دانشجویی — الگوی AdminPage.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/ghadir_shared/ghadir_option_loaders.dart';
import 'package:smart_admin_app/app/services/services/ghadir_student_activity/ghadir_student_activity_service.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

class StudentActivitiesView extends StatefulWidget {
  const StudentActivitiesView({super.key});

  @override
  State<StudentActivitiesView> createState() => _StudentActivitiesViewState();
}

class _StudentActivitiesViewState extends State<StudentActivitiesView> {
  final _service = GhadirStudentActivityService();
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
      final rows = await _service.listStaff(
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
          '${row['title'] ?? ''} ${row['domain_title'] ?? ''} ${row['customer_name'] ?? ''}';
      return hay.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final rows = _filtered;
    return AdminPage(
      loading: _loading,
      error: _error,
      empty: !_loading && _error.isEmpty && rows.isEmpty,
      emptyTitle: 'سابقه فعالیت ثبت نشده',
      emptySubtitle: 'فعالیت‌های فرهنگی و پژوهشی دانشجویان',
      onRetry: _reload,
      kpis: [
        AdminKpiData(
          label: 'کل فعالیت‌ها',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.emoji_events_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'نمایش فیلتر',
          value: CommerceFormat.qty(rows.length),
          icon: Icons.search_rounded,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'با پرونده',
          value: CommerceFormat.qty(
            _rows.where((r) => r['dossier_id'] != null).length,
          ),
          icon: Icons.folder_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'بدون پرونده',
          value: CommerceFormat.qty(
            _rows.where((r) => r['dossier_id'] == null).length,
          ),
          icon: Icons.folder_off_outlined,
          tone: KpiTone.orange,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجو بر اساس عنوان یا دانشجو…',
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
        minRowWidth: 900,
        columns: const [
          AdminColumn('عنوان', flex: 3),
          AdminColumn('حوزه', flex: 2),
          AdminColumn('وضعیت', flex: 2),
          AdminColumn('دانشجو', flex: 2),
        ],
        rows: [
          for (final row in rows)
            AdminRowData(
              mobile: [
                AdminMobileField('عنوان', '${row['title'] ?? ''}'),
                AdminMobileField(
                  'حوزه',
                  '${row['domain_title'] ?? row['domain_code'] ?? '—'}',
                ),
                AdminMobileField(
                  'وضعیت',
                  '${row['status_label'] ?? ghadirStatusFa('${row['status']}')}',
                ),
                AdminMobileField('دانشجو', '${row['customer_name'] ?? '—'}'),
              ],
              cells: [
                Text(
                  '${row['title'] ?? ''}',
                  style: adminCellStyle(bold: true),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${row['domain_title'] ?? row['domain_code'] ?? '—'}',
                  style: adminCellStyle(),
                ),
                Text(
                  '${row['status_label'] ?? ghadirStatusFa('${row['status']}')}',
                  style: adminCellStyle(),
                ),
                Text(
                  '${row['customer_name'] ?? '—'}',
                  style: adminCellStyle(),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
