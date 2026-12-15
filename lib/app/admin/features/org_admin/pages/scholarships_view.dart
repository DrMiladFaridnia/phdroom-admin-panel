// GHX-04 / GHX-FIX2 · بورسیه‌ها — الگوی AdminPage + دیالوگ ایجاد تخفیف.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/ghadir_shared/ghadir_option_loaders.dart';
import 'package:smart_admin_app/app/services/services/ghadir_scholarships/ghadir_scholarships_service.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

class ScholarshipsView extends StatefulWidget {
  const ScholarshipsView({super.key});

  @override
  State<ScholarshipsView> createState() => _ScholarshipsViewState();
}

class _ScholarshipsViewState extends State<ScholarshipsView> {
  final _service = GhadirScholarshipsService();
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
      final rows = await _service.listCalls(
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
          '${row['title'] ?? ''} ${row['organization'] ?? ''} ${row['kind'] ?? ''}';
      return hay.contains(q);
    }).toList();
  }

  Future<void> _create() async {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    var kind = 'academic';
    var status = 'draft';
    var org = <TaxonomyOption>[];
    final busy = ValueNotifier<bool>(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'فراخوان بورسیه',
      subtitle: 'عنوان، سازمان حامی و مبلغ',
      icon: Icons.workspace_premium_outlined,
      width: 660,
      height: 720,
      body: StatefulBuilder(
        builder: (context, setLocal) {
          final s = _scope;
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KitTextField(
                  controller: titleCtrl,
                  label: 'عنوان',
                  icon: Icons.title_outlined,
                  required: true,
                ),
                const SizedBox(height: 14),
                AdminOptionPicker(
                  label: 'سازمان حامی',
                  hint: 'جستجو و انتخاب سازمان',
                  searchHint: 'نام سازمان…',
                  multiple: false,
                  required: true,
                  icon: Icons.business_outlined,
                  selected: org,
                  load: (q) => _loaders.organizations(
                    centerId: s.centerId,
                    regionId: s.regionId,
                    query: q,
                  ),
                  onChanged: (v) => setLocal(() => org = v),
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: amountCtrl,
                  label: 'مبلغ (اختیاری)',
                  icon: Icons.payments_outlined,
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: descCtrl,
                  label: 'توضیح',
                  icon: Icons.notes_outlined,
                  maxLines: 2,
                ),
                const SizedBox(height: 14),
                AdminDropdown<String>(
                  value: kind,
                  items: const [
                    ('academic', 'تحصیلی'),
                    ('stipend', 'کمک‌هزینه'),
                    ('tuition', 'شهریه'),
                    ('equipment', 'تجهیزات'),
                    ('other', 'سایر'),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setLocal(() => kind = v);
                  },
                ),
                const SizedBox(height: 14),
                AdminDropdown<String>(
                  value: status,
                  items: const [
                    ('draft', 'پیش‌نویس'),
                    ('open', 'باز'),
                    ('closed', 'بسته'),
                    ('archived', 'بایگانی'),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setLocal(() => status = v);
                  },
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
            final title = titleCtrl.text.trim();
            final orgId = int.tryParse(
              org.isEmpty ? '' : '${org.first.value}',
            );
            if (title.isEmpty || orgId == null) return;
            busy.value = true;
            try {
              final s = _scope;
              await _service.createCall(
                centerId: s.centerId,
                regionId: s.regionId,
                organizationId: orgId,
                title: title,
                description: descCtrl.text.trim(),
                kind: kind,
                status: status,
                amount: num.tryParse(amountCtrl.text.trim()),
              );
              if (context.mounted) {
                Navigator.of(context, rootNavigator: true).pop(true);
              }
            } finally {
              busy.value = false;
            }
          },
        ),
      ],
    );
    titleCtrl.dispose();
    descCtrl.dispose();
    amountCtrl.dispose();
    if (ok == true) await _reload();
  }

  Future<void> _setCallStatus(Map<String, dynamic> row, String status) async {
    final s = _scope;
    await _service.patchCall(
      id: row['id'] as int,
      centerId: s.centerId,
      regionId: s.regionId,
      data: {'status': status},
    );
    await _reload();
  }

  Future<void> _showApplications(Map<String, dynamic> row) async {
    final s = _scope;
    List<Map<String, dynamic>> apps = const [];
    var err = '';
    try {
      apps = await _service.listApplications(
        callId: row['id'] as int,
        centerId: s.centerId,
        regionId: s.regionId,
      );
    } catch (e) {
      err = e.toString();
    }
    if (!mounted) return;
    await showAdminDialog<void>(
      context,
      title: 'درخواست‌های ${row['title'] ?? ''}',
      icon: Icons.inbox_outlined,
      width: 660,
      height: 560,
      body: err.isNotEmpty
          ? SingleChildScrollView(child: Text(err))
          : apps.isEmpty
              ? const Center(child: Text('درخواستی نیست'))
              : ListView.separated(
                  itemCount: apps.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final a = apps[i];
                    final name =
                        '${a['applicant_name'] ?? a['customer_name'] ?? 'متقاضی'}';
                    return ListTile(
                      title: Text(name),
                      subtitle: Text(
                        '${ghadirStatusFa('${a['status']}')} · ${a['applicant_field'] ?? ''}',
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (st) async {
                          await _service.setApplicationStatus(
                            applicationId: a['id'] as int,
                            centerId: s.centerId,
                            regionId: s.regionId,
                            status: st,
                          );
                          if (context.mounted) {
                            Navigator.of(context, rootNavigator: true).pop();
                          }
                          await _showApplications(row);
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'submitted',
                            child: Text('ثبت‌شده'),
                          ),
                          PopupMenuItem(
                            value: 'approved',
                            child: Text('تأیید'),
                          ),
                          PopupMenuItem(
                            value: 'rejected',
                            child: Text('رد'),
                          ),
                          PopupMenuItem(
                            value: 'paid',
                            child: Text('پرداخت‌شده'),
                          ),
                        ],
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
    final open = _rows.where((r) => '${r['status']}' == 'open').length;
    final drafts = _rows.where((r) => '${r['status']}' == 'draft').length;
    return AdminPage(
      loading: _loading,
      error: _error,
      empty: !_loading && _error.isEmpty && rows.isEmpty,
      emptyTitle: 'فراخوانی ثبت نشده',
      emptySubtitle: 'با «فراخوان جدید» شروع کنید',
      onRetry: _reload,
      kpis: [
        AdminKpiData(
          label: 'کل فراخوان‌ها',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.workspace_premium_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'باز',
          value: CommerceFormat.qty(open),
          icon: Icons.lock_open_outlined,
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
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجو بر اساس عنوان یا سازمان…',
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
            label: 'فراخوان جدید',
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
        minRowWidth: 960,
        columns: const [
          AdminColumn('عنوان', flex: 3),
          AdminColumn('سازمان', flex: 2),
          AdminColumn('نوع', flex: 1),
          AdminColumn('وضعیت', flex: 1),
          AdminColumn('عملیات', flex: 2),
        ],
        rows: [
          for (final row in rows)
            AdminRowData(
              mobile: [
                AdminMobileField('عنوان', '${row['title'] ?? ''}'),
                AdminMobileField('سازمان', '${row['organization'] ?? '—'}'),
                AdminMobileField('نوع', ghadirStatusFa('${row['kind'] ?? ''}')),
                AdminMobileField(
                  'وضعیت',
                  ghadirStatusFa('${row['status'] ?? ''}'),
                ),
              ],
              cells: [
                Text(
                  '${row['title'] ?? ''}',
                  style: adminCellStyle(bold: true),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${row['organization'] ?? '—'}',
                  style: adminCellStyle(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  ghadirStatusFa('${row['kind'] ?? ''}'),
                  style: adminCellStyle(),
                ),
                Text(
                  ghadirStatusFa('${row['status'] ?? ''}'),
                  style: adminCellStyle(),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: Icons.inbox_outlined,
                      tooltip: 'درخواست‌ها',
                      onTap: () => _showApplications(row),
                    ),
                    const SizedBox(width: 6),
                    PopupMenuButton<String>(
                      onSelected: (v) => _setCallStatus(row, v),
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'open',
                          child: Text('باز کردن'),
                        ),
                        PopupMenuItem(
                          value: 'closed',
                          child: Text('بستن'),
                        ),
                        PopupMenuItem(
                          value: 'archived',
                          child: Text('بایگانی'),
                        ),
                      ],
                      child: const Icon(Icons.more_vert, size: 20),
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
