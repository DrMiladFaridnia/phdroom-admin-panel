// GHX-03 / GHX-FIX2 · بانک اساتید — الگوی AdminPage + دیالوگ ایجاد تخفیف.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/ghadir_shared/ghadir_option_loaders.dart';
import 'package:smart_admin_app/app/services/services/ghadir_faculty/ghadir_faculty_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/user_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/role_service.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

class InstructorsBankView extends StatefulWidget {
  const InstructorsBankView({super.key});

  @override
  State<InstructorsBankView> createState() => _InstructorsBankViewState();
}

class _InstructorsBankViewState extends State<InstructorsBankView> {
  final _service = GhadirFacultyService();
  final _userService = UserService();
  final _loaders = GhadirOptionLoaders();
  final _searchCtrl = TextEditingController();
  final _specialtyCtrl = TextEditingController();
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
    _specialtyCtrl.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final s = _scope;
      final rows = await _service.listInstructors(
        centerId: s.centerId,
        regionId: s.regionId,
        q: _searchCtrl.text.trim(),
        specialty: _specialtyCtrl.text.trim(),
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

  Future<void> _showProfile(Map<String, dynamic> row) async {
    final s = _scope;
    Map<String, dynamic> detail = {};
    var err = '';
    try {
      detail = await _service.instructorDetail(
        id: row['id'] as int,
        centerId: s.centerId,
        regionId: s.regionId,
      );
    } catch (e) {
      err = e.toString();
    }
    if (!mounted) return;
    final items = (detail['items'] is List)
        ? (detail['items'] as List).whereType<Map>().toList()
        : const <Map>[];
    final fields = detail['fields'] is List
        ? (detail['fields'] as List).map((e) => '$e').join('، ')
        : '';
    await showAdminDialog<void>(
      context,
      title: '${detail['full_name'] ?? row['full_name'] ?? 'پروفایل استاد'}',
      subtitle: 'سوابق، تخصص و امتیاز',
      icon: Icons.badge_outlined,
      width: 660,
      height: 560,
      body: err.isNotEmpty
          ? SingleChildScrollView(child: Text(err))
          : ListView(
              children: [
                Text(
                  detail['bio']?.toString().isNotEmpty == true
                      ? '${detail['bio']}'
                      : 'بدون توضیح',
                ),
                const SizedBox(height: 8),
                Text('تخصص‌ها: ${fields.isEmpty ? '—' : fields}'),
                Text('امتیاز ارزیابی: ${detail['evaluation_score'] ?? '—'}'),
                const Divider(),
                const Text('سوابق / مدارک'),
                if (items.isEmpty) const Text('آیتمی ثبت نشده'),
                for (final it in items)
                  ListTile(
                    dense: true,
                    title: Text('${it['title'] ?? ''}'),
                    subtitle: Text(ghadirStatusFa('${it['kind'] ?? ''}')),
                  ),
              ],
            ),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
  }

  Future<void> _assignCourse(Map<String, dynamic> row) async {
    var course = <TaxonomyOption>[];
    final busy = ValueNotifier<bool>(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'تخصیص به دوره',
      subtitle: '${row['full_name'] ?? row['username'] ?? ''}',
      icon: Icons.link,
      width: 660,
      height: 420,
      body: StatefulBuilder(
        builder: (context, setLocal) {
          final s = _scope;
          return SingleChildScrollView(
            child: AdminOptionPicker(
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
              onChanged: (v) => setLocal(() => course = v),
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
          label: 'تخصیص',
          onPressed: () async {
            final courseId = int.tryParse(
              course.isEmpty ? '' : '${course.first.value}',
            );
            if (courseId == null) return;
            busy.value = true;
            final nav = Navigator.of(context, rootNavigator: true);
            try {
              final s = _scope;
              await _service.linkCourse(
                instructorId: row['id'] as int,
                courseId: courseId,
                centerId: s.centerId,
                regionId: s.regionId,
                role: 'primary',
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('مدرس به دوره متصل شد')));
    }
  }

  Future<void> _registerInstructor() async {
    final s = _scope;
    if (s.centerId <= 0 && s.regionId <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ابتدا دامنهٔ مؤسسه یا واحد را انتخاب کنید.'),
        ),
      );
      return;
    }
    final rolesResult = await RoleService().getRoles(
      page: 1,
      centerId: s.centerId,
      regionId: s.regionId,
    );
    if (!mounted) return;
    if (rolesResult['success'] != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${rolesResult['error'] ?? 'دریافت نقش‌های دامنه ناموفق بود'}',
          ),
        ),
      );
      return;
    }
    final instructorRoles = (rolesResult['results'] as List? ?? const [])
        .whereType<RoleModel>()
        .where((role) => role.isActive && role.code == 'instructor')
        .toList();
    if (instructorRoles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'نقش مدرس برای این دامنه آماده نیست. ابتدا نقش instructor را در همین مؤسسه یا واحد ایجاد کنید.',
          ),
        ),
      );
      return;
    }
    final usersResult = await _userService.getUsers(
      page: 1,
      pageSize: 100,
      query: '',
      centerId: s.centerId,
      regionId: s.regionId,
    );
    if (!mounted) return;
    if (usersResult['success'] != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${usersResult['error'] ?? 'دریافت کاربران ناموفق بود'}',
          ),
        ),
      );
      return;
    }
    final users = (usersResult['results'] as List? ?? const [])
        .whereType<dynamic>()
        .where((u) => '${u.nationalId ?? ''}'.trim().isNotEmpty)
        .where((u) => !_rows.any((r) => r['user_id'] == u.id))
        .toList();
    if (users.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'حساب واجد شرایطی برای ثبت در بانک استاد پیدا نشد. حساب را در همین دامنه بسازید و کد ملی آن را تکمیل کنید.',
          ),
        ),
      );
      return;
    }
    dynamic selected;
    final busy = ValueNotifier<bool>(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'ثبت استاد در مؤسسه',
      subtitle: 'حساب کاربری موجود در دامنه جاری را به بانک استاد متصل کنید.',
      icon: Icons.school_outlined,
      width: 560,
      height: 390,
      body: StatefulBuilder(
        builder: (context, setLocal) => DropdownButtonFormField<dynamic>(
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'حساب کاربری'),
          items: [
            for (final user in users)
              DropdownMenuItem<dynamic>(
                value: user,
                child: Text(
                  '${user.fullName ?? user.username} · ${user.username}',
                ),
              ),
          ],
          onChanged: (value) => setLocal(() => selected = value),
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
          label: 'ثبت استاد',
          onPressed: () async {
            if (selected == null) return;
            final nav = Navigator.of(context, rootNavigator: true);
            busy.value = true;
            try {
              final roleGrant = await _userService.addUserRole(
                selected.nationalId as String,
                instructorRoles.first.id,
                centerId: s.centerId,
                regionId: s.regionId,
              );
              if (roleGrant['success'] != true) {
                throw StateError(
                  '${roleGrant['error'] ?? 'اعطای نقش مدرس ناموفق بود'}',
                );
              }
              if (roleGrant['need_selection'] == true) {
                final mode = roleGrant['mode']?.toString() ?? 'center';
                final scopedRole = await _userService.saveRoleWithCenter(
                  mode: mode,
                  nationalCode: selected.nationalId as String,
                  roleId: instructorRoles.first.id,
                  userId: selected.id as int,
                  selectedRegion: mode == 'region' ? s.regionId : null,
                  selectedCenter: mode == 'center' && s.centerId > 0
                      ? s.centerId
                      : null,
                  centerId: s.centerId,
                  regionId: s.regionId,
                );
                if (scopedRole['success'] != true) {
                  throw StateError(
                    '${scopedRole['error'] ?? 'تخصیص نقش به دامنه ناموفق بود'}',
                  );
                }
              }
              await _service.createInstructor(
                userId: selected.id as int,
                centerId: s.centerId,
                regionId: s.regionId,
              );
              nav.pop(true);
            } catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('ثبت استاد ناموفق بود: $e')),
              );
            } finally {
              busy.value = false;
            }
          },
        ),
      ],
    );
    if (ok == true && mounted) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final active = _rows.where((r) => '${r['status']}' == 'active').length;
    return AdminPage(
      loading: _loading,
      error: _error,
      empty: !_loading && _error.isEmpty && _rows.isEmpty,
      emptyTitle: 'استادی در بانک ثبت نشده',
      emptySubtitle: 'جستجو یا تخصص را تغییر دهید',
      onRetry: _reload,
      kpis: [
        AdminKpiData(
          label: 'کل اساتید',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.school_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'فعال',
          value: CommerceFormat.qty(active),
          icon: Icons.verified_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'سایر وضعیت‌ها',
          value: CommerceFormat.qty(_rows.length - active),
          icon: Icons.pending_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'نمایش',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.search_rounded,
          tone: KpiTone.purple,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی نام…',
            width: narrow ? 200 : null,
            onChanged: (_) {},
          );
          final specialty = AdminSearchField(
            controller: _specialtyCtrl,
            hint: 'تخصص…',
            width: 160,
            onChanged: (_) {},
          );
          final apply = AdminButton(
            label: 'اعمال',
            icon: Icons.search_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _reload,
          );
          final reset = AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              _searchCtrl.clear();
              _specialtyCtrl.clear();
              _reload();
            },
          );
          final add = AdminButton(
            label: 'ثبت استاد',
            icon: Icons.person_add_alt_1_rounded,
            onPressed: _registerInstructor,
          );
          return AdminFilterBar(
            narrow: narrow,
            children: narrow
                ? [search, specialty, apply, reset, add]
                : [Expanded(child: search), specialty, apply, reset, add],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 960,
        columns: const [
          AdminColumn('نام', flex: 3),
          AdminColumn('تخصص', flex: 3),
          AdminColumn('وضعیت', flex: 2),
          AdminColumn('امتیاز', flex: 1),
          AdminColumn('عملیات', flex: 2),
        ],
        rows: [
          for (final row in _rows)
            () {
              final fields = row['fields'] is List
                  ? (row['fields'] as List).map((e) => '$e').join('، ')
                  : '';
              return AdminRowData(
                mobile: [
                  AdminMobileField(
                    'نام',
                    '${row['full_name'] ?? row['username'] ?? ''}',
                  ),
                  AdminMobileField('تخصص', fields.isEmpty ? '—' : fields),
                  AdminMobileField(
                    'وضعیت',
                    ghadirStatusFa('${row['status'] ?? ''}'),
                  ),
                ],
                cells: [
                  Text(
                    '${row['full_name'] ?? row['username'] ?? ''}',
                    style: adminCellStyle(bold: true),
                  ),
                  Text(
                    fields.isEmpty ? '—' : fields,
                    style: adminCellStyle(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    ghadirStatusFa('${row['status'] ?? ''}'),
                    style: adminCellStyle(),
                  ),
                  Text(
                    '${row['evaluation_score'] ?? '—'}',
                    style: adminCellStyle(),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AdminRowActionIcon(
                        icon: Icons.badge_outlined,
                        tooltip: 'پروفایل',
                        onTap: () => _showProfile(row),
                      ),
                      const SizedBox(width: 6),
                      AdminRowActionIcon(
                        icon: Icons.link,
                        tooltip: 'تخصیص دوره',
                        onTap: () => _assignCourse(row),
                      ),
                    ],
                  ),
                ],
              );
            }(),
        ],
      ),
    );
  }
}
