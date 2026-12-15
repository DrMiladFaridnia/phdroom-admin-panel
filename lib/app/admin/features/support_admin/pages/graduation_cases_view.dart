// GW5-01 / GHX-FIX2 · فارغ‌التحصیلی — الگوی AdminPage.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/ghadir_shared/ghadir_option_loaders.dart';
import 'package:smart_admin_app/app/services/services/ghadir_graduation/ghadir_graduation_service.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

class GraduationCasesView extends StatefulWidget {
  const GraduationCasesView({super.key});

  @override
  State<GraduationCasesView> createState() => _GraduationCasesViewState();
}

class _GraduationCasesViewState extends State<GraduationCasesView> {
  final _service = GhadirGraduationService();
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
          '${row['subject'] ?? ''} ${row['customer_name'] ?? ''} ${row['status'] ?? ''}';
      return hay.contains(q);
    }).toList();
  }

  Future<void> _advance(
    int id,
    String toStatus, {
    bool? financeCleared,
    String staffNote = '',
  }) async {
    final s = _scope;
    await _service.advance(
      id: id,
      centerId: s.centerId,
      regionId: s.regionId,
      toStatus: toStatus,
      financeCleared: financeCleared,
      staffNote: staffNote,
    );
    await _reload();
  }

  List<AdminRowActionIcon> _actionsFor(Map<String, dynamic> row) {
    final id = int.tryParse('${row['id']}') ?? 0;
    final status = '${row['status'] ?? ''}';
    final cleared = row['finance_cleared'] == true;
    final buttons = <AdminRowActionIcon>[];
    void add(String tip, IconData icon, String next, {bool? financeCleared}) {
      buttons.add(
        AdminRowActionIcon(
          icon: icon,
          tooltip: tip,
          onTap: () => _advance(id, next, financeCleared: financeCleared),
        ),
      );
    }

    switch (status) {
      case 'requested':
        add('شروع تسویه', Icons.payments_outlined, 'finance_check');
        break;
      case 'finance_check':
        add(
          'تأیید تسویه و مدارک',
          Icons.folder_outlined,
          'docs',
          financeCleared: true,
        );
        if (!cleared) {
          // نشان در سلول وضعیت است
        }
        break;
      case 'docs':
        add('مراحل بیرونی', Icons.public_outlined, 'external_steps');
        break;
      case 'external_steps':
        add('بررسی', Icons.rate_review_outlined, 'review');
        break;
      case 'review':
        add('نواقص', Icons.warning_amber_outlined, 'deficiencies');
        add('دانش‌آموخته', Icons.school_outlined, 'done');
        break;
      case 'deficiencies':
        add('بازگشت به بررسی', Icons.undo_outlined, 'review');
        break;
    }
    return buttons;
  }

  @override
  Widget build(BuildContext context) {
    final rows = _filtered;
    final done = _rows.where((r) => '${r['status']}' == 'done').length;
    final review = _rows.where((r) => '${r['status']}' == 'review').length;
    return AdminPage(
      loading: _loading,
      error: _error,
      empty: !_loading && _error.isEmpty && rows.isEmpty,
      emptyTitle: 'پرونده فارغ‌التحصیلی نیست',
      emptySubtitle: 'پرونده‌های دانشجویان اینجا دیده می‌شود',
      onRetry: _reload,
      kpis: [
        AdminKpiData(
          label: 'کل پرونده‌ها',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.school_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'در بررسی',
          value: CommerceFormat.qty(review),
          icon: Icons.rate_review_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'دانش‌آموخته',
          value: CommerceFormat.qty(done),
          icon: Icons.verified_outlined,
          tone: KpiTone.green,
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
            hint: 'جستجو بر اساس موضوع یا نام…',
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
        minRowWidth: 1000,
        columns: const [
          AdminColumn('موضوع', flex: 3),
          AdminColumn('دانشجو', flex: 2),
          AdminColumn('وضعیت', flex: 2),
          AdminColumn('تسویه', flex: 1),
          AdminColumn('عملیات', flex: 2),
        ],
        rows: [
          for (final row in rows)
            AdminRowData(
              mobile: [
                AdminMobileField('موضوع', '${row['subject'] ?? ''}'),
                AdminMobileField('دانشجو', '${row['customer_name'] ?? ''}'),
                AdminMobileField(
                  'وضعیت',
                  '${row['status_label'] ?? ghadirStatusFa('${row['status']}')}',
                ),
              ],
              cells: [
                Text(
                  '${row['subject'] ?? ''}',
                  style: adminCellStyle(bold: true),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${row['customer_name'] ?? '—'}',
                  style: adminCellStyle(),
                ),
                Text(
                  '${row['status_label'] ?? ghadirStatusFa('${row['status']}')}',
                  style: adminCellStyle(),
                ),
                Text(
                  row['finance_cleared'] == true ? 'تسویه شد' : 'بدون تسویه',
                  style: adminCellStyle(),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final a in _actionsFor(row)) ...[
                      a,
                      const SizedBox(width: 4),
                    ],
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}
