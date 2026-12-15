// GHX-04 / GHX-FIX2 · پروژه‌های اجتماعی — الگوی AdminPage + دیالوگ ایجاد تخفیف.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/ghadir_shared/ghadir_option_loaders.dart';
import 'package:smart_admin_app/app/services/services/ghadir_projects/ghadir_projects_service.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

class SocialProjectsView extends StatefulWidget {
  const SocialProjectsView({super.key});

  @override
  State<SocialProjectsView> createState() => _SocialProjectsViewState();
}

class _SocialProjectsViewState extends State<SocialProjectsView> {
  final _service = GhadirProjectsService();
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
      final rows = await _service.listProjects(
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
          '${row['title'] ?? ''} ${row['organization'] ?? ''} ${row['status'] ?? ''}';
      return hay.contains(q);
    }).toList();
  }

  Future<void> _create() async {
    final titleCtrl = TextEditingController();
    final needCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var status = 'draft';
    var org = <TaxonomyOption>[];
    final busy = ValueNotifier<bool>(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'پروژه اجتماعی جدید',
      subtitle: 'عنوان، سازمان و تعریف نیاز',
      icon: Icons.diversity_3_outlined,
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
                  label: 'عنوان پروژه',
                  icon: Icons.title_outlined,
                  required: true,
                ),
                const SizedBox(height: 14),
                AdminOptionPicker(
                  label: 'سازمان',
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
                  controller: needCtrl,
                  label: 'تعریف نیاز',
                  icon: Icons.assignment_outlined,
                  maxLines: 2,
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
                  value: status,
                  items: const [
                    ('draft', 'پیش‌نویس'),
                    ('open', 'باز'),
                    ('assigned', 'واگذارشده'),
                    ('completed', 'تمام'),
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
              await _service.createProject(
                centerId: s.centerId,
                regionId: s.regionId,
                organizationId: orgId,
                title: title,
                description: descCtrl.text.trim(),
                needDefinition: needCtrl.text.trim(),
                status: status,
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
    needCtrl.dispose();
    descCtrl.dispose();
    if (ok == true) await _reload();
  }

  Future<void> _setStatus(Map<String, dynamic> row, String status) async {
    final s = _scope;
    await _service.patchProject(
      id: row['id'] as int,
      centerId: s.centerId,
      regionId: s.regionId,
      data: {'status': status},
    );
    await _reload();
  }

  Future<void> _showBids(Map<String, dynamic> row) async {
    final s = _scope;
    List<Map<String, dynamic>> bids = const [];
    var err = '';
    try {
      bids = await _service.listBids(
        projectId: row['id'] as int,
        centerId: s.centerId,
        regionId: s.regionId,
      );
    } catch (e) {
      err = e.toString();
    }
    if (!mounted) return;
    await showAdminDialog<void>(
      context,
      title: 'داوطلبان / دانشجویان',
      subtitle: '${row['title'] ?? ''}',
      icon: Icons.people_outline,
      width: 660,
      height: 560,
      body: err.isNotEmpty
          ? SingleChildScrollView(child: Text(err))
          : bids.isEmpty
              ? const Center(child: Text('ثبت‌نامی نیست'))
              : ListView.separated(
                  itemCount: bids.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final b = bids[i];
                    final name =
                        '${b['customer_name'] ?? b['customer_display'] ?? 'داوطلب'}';
                    return ListTile(
                      title: Text(name),
                      subtitle: Text(ghadirStatusFa('${b['status'] ?? ''}')),
                    );
                  },
                ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: ValueNotifier<bool>(false),
          label: 'ثبت داوطلب',
          onPressed: () async {
            Navigator.of(context, rootNavigator: true).pop();
            await _registerVolunteer(row);
          },
        ),
      ],
    );
  }

  Future<void> _registerVolunteer(Map<String, dynamic> row) async {
    final noteCtrl = TextEditingController();
    var customer = <TaxonomyOption>[];
    final busy = ValueNotifier<bool>(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'ثبت داوطلب / دانشجو',
      subtitle: '${row['title'] ?? ''}',
      icon: Icons.person_add_alt_1_outlined,
      width: 660,
      height: 480,
      body: StatefulBuilder(
        builder: (context, setLocal) {
          final s = _scope;
          return SingleChildScrollView(
            child: Column(
              children: [
                AdminOptionPicker(
                  label: 'دانشجو / مشتری',
                  hint: 'جستجو و انتخاب',
                  searchHint: 'نام…',
                  multiple: false,
                  required: true,
                  icon: Icons.person_search_outlined,
                  selected: customer,
                  load: (q) => _loaders.customers(
                    centerId: s.centerId,
                    regionId: s.regionId,
                    query: q,
                  ),
                  onChanged: (v) => setLocal(() => customer = v),
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: noteCtrl,
                  label: 'یادداشت',
                  icon: Icons.notes_outlined,
                  maxLines: 2,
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
          label: 'ثبت',
          onPressed: () async {
            final cid = int.tryParse(
              customer.isEmpty ? '' : '${customer.first.value}',
            );
            if (cid == null) return;
            busy.value = true;
            try {
              final s = _scope;
              await _service.registerVolunteer(
                projectId: row['id'] as int,
                centerId: s.centerId,
                regionId: s.regionId,
                customerId: cid,
                note: noteCtrl.text.trim(),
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
    noteCtrl.dispose();
    if (ok == true) await _reload();
  }

  Future<void> _showHours(Map<String, dynamic> row) async {
    final s = _scope;
    Map<String, dynamic> report = {};
    var err = '';
    try {
      report = await _service.hoursReport(
        projectId: row['id'] as int,
        centerId: s.centerId,
        regionId: s.regionId,
      );
    } catch (e) {
      err = e.toString();
    }
    if (!mounted) return;
    final total = '${report['total_hours'] ?? '0'}';
    final logs = (report['logs'] is List)
        ? (report['logs'] as List).whereType<Map>().toList()
        : const <Map>[];
    await showAdminDialog<void>(
      context,
      title: 'گزارش ساعات',
      subtitle: 'جمع ساعات: $total',
      icon: Icons.timer_outlined,
      width: 660,
      height: 560,
      body: err.isNotEmpty
          ? SingleChildScrollView(child: Text(err))
          : logs.isEmpty
              ? const Center(child: Text('ساعتی ثبت نشده'))
              : ListView.separated(
                  itemCount: logs.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final l = logs[i];
                    final name =
                        '${l['customer_name'] ?? l['customer_display'] ?? 'داوطلب'}';
                    return ListTile(
                      title: Text('$name · ${l['hours']} ساعت'),
                      subtitle:
                          Text('${l['work_date'] ?? ''} ${l['note'] ?? ''}'),
                    );
                  },
                ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: ValueNotifier<bool>(false),
          label: 'ثبت ساعت',
          onPressed: () async {
            Navigator.of(context, rootNavigator: true).pop();
            await _logHours(row);
          },
        ),
      ],
    );
  }

  Future<void> _logHours(Map<String, dynamic> row) async {
    final hoursCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    var customer = <TaxonomyOption>[];
    final busy = ValueNotifier<bool>(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'ثبت ساعات',
      subtitle: '${row['title'] ?? ''}',
      icon: Icons.schedule_outlined,
      width: 660,
      height: 520,
      body: StatefulBuilder(
        builder: (context, setLocal) {
          final s = _scope;
          return SingleChildScrollView(
            child: Column(
              children: [
                AdminOptionPicker(
                  label: 'دانشجو / مشتری',
                  hint: 'جستجو و انتخاب',
                  searchHint: 'نام…',
                  multiple: false,
                  required: true,
                  icon: Icons.person_search_outlined,
                  selected: customer,
                  load: (q) => _loaders.customers(
                    centerId: s.centerId,
                    regionId: s.regionId,
                    query: q,
                  ),
                  onChanged: (v) => setLocal(() => customer = v),
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: hoursCtrl,
                  label: 'ساعات',
                  icon: Icons.timer_outlined,
                  required: true,
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: noteCtrl,
                  label: 'یادداشت',
                  icon: Icons.notes_outlined,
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
          label: 'ثبت',
          onPressed: () async {
            final cid = int.tryParse(
              customer.isEmpty ? '' : '${customer.first.value}',
            );
            final hrs = num.tryParse(hoursCtrl.text.trim());
            if (cid == null || hrs == null) return;
            busy.value = true;
            try {
              final s = _scope;
              await _service.logHours(
                projectId: row['id'] as int,
                centerId: s.centerId,
                regionId: s.regionId,
                customerId: cid,
                hours: hrs,
                note: noteCtrl.text.trim(),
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
    hoursCtrl.dispose();
    noteCtrl.dispose();
    if (ok == true) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final rows = _filtered;
    final open = _rows.where((r) => '${r['status']}' == 'open').length;
    final done = _rows.where((r) => '${r['status']}' == 'completed').length;
    return AdminPage(
      loading: _loading,
      error: _error,
      empty: !_loading && _error.isEmpty && rows.isEmpty,
      emptyTitle: 'پروژه‌ای ثبت نشده',
      emptySubtitle: 'با «پروژه جدید» شروع کنید',
      onRetry: _reload,
      kpis: [
        AdminKpiData(
          label: 'کل پروژه‌ها',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.diversity_3_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'باز',
          value: CommerceFormat.qty(open),
          icon: Icons.lock_open_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'تمام‌شده',
          value: CommerceFormat.qty(done),
          icon: Icons.task_alt_outlined,
          tone: KpiTone.purple,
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
            label: 'پروژه جدید',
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
          AdminColumn('وضعیت', flex: 2),
          AdminColumn('عملیات', flex: 3),
        ],
        rows: [
          for (final row in rows)
            AdminRowData(
              mobile: [
                AdminMobileField('عنوان', '${row['title'] ?? ''}'),
                AdminMobileField('سازمان', '${row['organization'] ?? '—'}'),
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
                  ghadirStatusFa('${row['status'] ?? ''}'),
                  style: adminCellStyle(),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: Icons.people_outline,
                      tooltip: 'داوطلبان',
                      onTap: () => _showBids(row),
                    ),
                    const SizedBox(width: 6),
                    AdminRowActionIcon(
                      icon: Icons.timer_outlined,
                      tooltip: 'ساعات',
                      onTap: () => _showHours(row),
                    ),
                    const SizedBox(width: 6),
                    PopupMenuButton<String>(
                      onSelected: (v) => _setStatus(row, v),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'open', child: Text('باز')),
                        PopupMenuItem(
                          value: 'assigned',
                          child: Text('واگذار'),
                        ),
                        PopupMenuItem(
                          value: 'completed',
                          child: Text('تمام'),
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
