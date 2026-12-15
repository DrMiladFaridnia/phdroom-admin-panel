// GW5-07 / GHX-FIX2 · نیاز سازمانی — الگوی AdminPage + دیالوگ ایجاد تخفیف.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/ghadir_shared/ghadir_option_loaders.dart';
import 'package:smart_admin_app/app/services/services/ghadir_org/ghadir_org_service.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

const _categories = <({String value, String label})>[
  (value: 'role_badge', label: 'تمایز نقش‌ها'),
  (value: 'resume_showcase', label: 'گواهی و رزومه'),
  (value: 'unified_interaction', label: 'تعامل یکپارچه'),
  (value: 'personal_page', label: 'صفحه شخصی'),
  (value: 'specialist_groups', label: 'گروه‌های تخصصی'),
  (value: 'educational_channels', label: 'کانال‌های آموزشی'),
  (value: 'other', label: 'سایر'),
];

class SocialNeedsView extends StatefulWidget {
  const SocialNeedsView({super.key});

  @override
  State<SocialNeedsView> createState() => _SocialNeedsViewState();
}

class _SocialNeedsViewState extends State<SocialNeedsView> {
  final _service = GhadirOrgService();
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
      final rows = await _service.listNeeds(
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
          '${row['title'] ?? ''} ${row['category_label'] ?? ''} ${row['status_label'] ?? ''}';
      return hay.contains(q);
    }).toList();
  }

  Future<void> _create() async {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var category = _categories.first.value;
    final busy = ValueNotifier<bool>(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'ثبت نیاز سازمانی',
      subtitle: 'عنوان و دسته‌بندی نیاز',
      icon: Icons.playlist_add_check_outlined,
      width: 660,
      height: 560,
      body: StatefulBuilder(
        builder: (context, setLocal) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KitTextField(
                  controller: titleCtrl,
                  label: 'عنوان نیاز',
                  icon: Icons.title_outlined,
                  required: true,
                ),
                const SizedBox(height: 14),
                AdminDropdown<String>(
                  value: category,
                  items: [
                    for (final c in _categories) (c.value, c.label),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setLocal(() => category = v);
                  },
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: descCtrl,
                  label: 'توضیح',
                  icon: Icons.notes_outlined,
                  maxLines: 3,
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
            if (titleCtrl.text.trim().isEmpty) return;
            busy.value = true;
            try {
              final s = _scope;
              await _service.createNeed(
                centerId: s.centerId,
                regionId: s.regionId,
                title: titleCtrl.text.trim(),
                category: category,
                description: descCtrl.text.trim(),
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
    if (ok == true) await _reload();
  }

  Future<void> _advance(Map<String, dynamic> row) async {
    final status = '${row['status'] ?? ''}';
    final next = switch (status) {
      'draft' => 'submitted',
      'submitted' => 'reviewing',
      'reviewing' => 'accepted',
      'accepted' => 'closed',
      'deferred' => 'reviewing',
      _ => null,
    };
    if (next == null) return;
    final s = _scope;
    await _service.transition(
      id: row['id'] as int,
      centerId: s.centerId,
      regionId: s.regionId,
      toStatus: next,
    );
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final rows = _filtered;
    final submitted =
        _rows.where((r) => '${r['status']}' == 'submitted').length;
    final reviewing =
        _rows.where((r) => '${r['status']}' == 'reviewing').length;
    return AdminPage(
      loading: _loading,
      error: _error,
      empty: !_loading && _error.isEmpty && rows.isEmpty,
      emptyTitle: 'نیازی ثبت نشده',
      emptySubtitle: 'با «نیاز جدید» ثبت کنید',
      onRetry: _reload,
      kpis: [
        AdminKpiData(
          label: 'کل نیازها',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.playlist_add_check_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'ثبت‌شده',
          value: CommerceFormat.qty(submitted),
          icon: Icons.send_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'در بررسی',
          value: CommerceFormat.qty(reviewing),
          icon: Icons.rate_review_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'نمایش فیلتر',
          value: CommerceFormat.qty(rows.length),
          icon: Icons.search_rounded,
          tone: KpiTone.green,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجو بر اساس عنوان…',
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
            label: 'نیاز جدید',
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
        minRowWidth: 860,
        columns: const [
          AdminColumn('عنوان', flex: 3),
          AdminColumn('دسته', flex: 2),
          AdminColumn('وضعیت', flex: 2),
          AdminColumn('عملیات', flex: 1),
        ],
        rows: [
          for (final row in rows)
            AdminRowData(
              mobile: [
                AdminMobileField('عنوان', '${row['title'] ?? ''}'),
                AdminMobileField(
                  'دسته',
                  '${row['category_label'] ?? ghadirStatusFa('${row['category']}')}',
                ),
                AdminMobileField(
                  'وضعیت',
                  '${row['status_label'] ?? ghadirStatusFa('${row['status']}')}',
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
                  '${row['category_label'] ?? ghadirStatusFa('${row['category']}')}',
                  style: adminCellStyle(),
                ),
                Text(
                  '${row['status_label'] ?? ghadirStatusFa('${row['status']}')}',
                  style: adminCellStyle(),
                ),
                AdminRowActionIcon(
                  icon: Icons.arrow_forward_outlined,
                  tooltip: 'پیشبرد',
                  onTap: () => _advance(row),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
