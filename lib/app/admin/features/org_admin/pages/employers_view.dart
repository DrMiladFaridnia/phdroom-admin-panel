// GHX-02 / GHX-FIX2 · کارفرمایان — الگوی AdminPage + دیالوگ ایجاد تخفیف.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/ghadir_shared/ghadir_option_loaders.dart';
import 'package:smart_admin_app/app/services/services/ghadir_employers/ghadir_employers_service.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

class EmployersView extends StatefulWidget {
  const EmployersView({super.key});

  @override
  State<EmployersView> createState() => _EmployersViewState();
}

class _EmployersViewState extends State<EmployersView> {
  final _service = GhadirEmployersService();
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _rows = const [];
  bool _loading = true;
  String _error = '';
  String _filter = '';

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
      final rows = await _service.listEmployers(
        centerId: s.centerId,
        regionId: s.regionId,
        approvalStatus: _filter,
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
    return _rows.where((row) => '${row['name'] ?? ''}'.contains(q)).toList();
  }

  Future<void> _approve(Map<String, dynamic> row) async {
    final s = _scope;
    await _service.approve(
      id: row['id'] as int,
      centerId: s.centerId,
      regionId: s.regionId,
    );
    await _reload();
  }

  Future<void> _reject(Map<String, dynamic> row) async {
    final s = _scope;
    await _service.reject(
      id: row['id'] as int,
      centerId: s.centerId,
      regionId: s.regionId,
    );
    await _reload();
  }

  Future<void> _showOpportunities(Map<String, dynamic> row) async {
    final s = _scope;
    List<Map<String, dynamic>> opps = const [];
    var err = '';
    try {
      opps = await _service.listOpportunities(
        id: row['id'] as int,
        centerId: s.centerId,
        regionId: s.regionId,
      );
    } catch (e) {
      err = e.toString();
    }
    if (!mounted) return;
    await showAdminDialog<void>(
      context,
      title: 'آگهی‌های ${row['name'] ?? ''}',
      icon: Icons.work_outline,
      width: 660,
      height: 520,
      body: err.isNotEmpty
          ? SingleChildScrollView(child: Text(err))
          : opps.isEmpty
              ? const Center(child: Text('آگهی‌ای ثبت نشده است'))
              : ListView.separated(
                  itemCount: opps.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final o = opps[i];
                    return ListTile(
                      title: Text('${o['title'] ?? ''}'),
                      subtitle: Text(
                        '${o['category'] ?? ''} · ${ghadirStatusFa('${o['status'] ?? ''}')}',
                      ),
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

  @override
  Widget build(BuildContext context) {
    final rows = _filtered;
    final pending =
        _rows.where((r) => '${r['approval_status']}' == 'pending').length;
    final approved =
        _rows.where((r) => '${r['approval_status']}' == 'approved').length;
    return AdminPage(
      loading: _loading,
      error: _error,
      empty: !_loading && _error.isEmpty && rows.isEmpty,
      emptyTitle: 'کارفرمایی ثبت نشده',
      emptySubtitle: 'پس از ثبت سازمان کارفرما اینجا دیده می‌شود',
      onRetry: _reload,
      kpis: [
        AdminKpiData(
          label: 'کل کارفرمایان',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.apartment_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'در انتظار',
          value: CommerceFormat.qty(pending),
          icon: Icons.hourglass_empty,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'تأییدشده',
          value: CommerceFormat.qty(approved),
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
          final status = SizedBox(
            width: 160,
            child: AdminDropdown<String>(
              value: _filter.isEmpty ? 'همه' : _filter,
              items: const [
                ('همه', 'همه وضعیت‌ها'),
                ('pending', 'در انتظار'),
                ('approved', 'تأییدشده'),
                ('rejected', 'ردشده'),
              ],
              onChanged: (v) {
                setState(() => _filter = (v == null || v == 'همه') ? '' : v);
                _reload();
              },
            ),
          );
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجو بر اساس نام کارفرما…',
            width: narrow ? 280 : null,
            onChanged: (_) => setState(() {}),
          );
          final reset = AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              _searchCtrl.clear();
              setState(() => _filter = '');
              _reload();
            },
          );
          return AdminFilterBar(
            narrow: narrow,
            children: narrow
                ? [status, search, reset]
                : [status, Expanded(child: search), reset],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 900,
        columns: const [
          AdminColumn('نام', flex: 3),
          AdminColumn('وضعیت', flex: 2),
          AdminColumn('عملیات', flex: 3),
        ],
        rows: [
          for (final row in rows)
            AdminRowData(
              mobile: [
                AdminMobileField('نام', '${row['name'] ?? ''}'),
                AdminMobileField(
                  'وضعیت',
                  ghadirStatusFa('${row['approval_status'] ?? ''}'),
                ),
              ],
              cells: [
                Text(
                  '${row['name'] ?? ''}',
                  style: adminCellStyle(bold: true),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  ghadirStatusFa('${row['approval_status'] ?? ''}'),
                  style: adminCellStyle(),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: Icons.work_outline,
                      tooltip: 'آگهی‌ها',
                      onTap: () => _showOpportunities(row),
                    ),
                    if ('${row['approval_status']}' != 'approved') ...[
                      const SizedBox(width: 6),
                      AdminRowActionIcon(
                        icon: Icons.check_circle_outline,
                        tooltip: 'تأیید',
                        onTap: () => _approve(row),
                      ),
                    ],
                    if ('${row['approval_status']}' != 'rejected') ...[
                      const SizedBox(width: 6),
                      AdminRowActionIcon(
                        icon: Icons.cancel_outlined,
                        tooltip: 'رد',
                        onTap: () => _reject(row),
                      ),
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
