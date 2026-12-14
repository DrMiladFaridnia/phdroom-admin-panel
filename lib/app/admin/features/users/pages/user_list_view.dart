// lib/app/pages/users/user_list_view.dart
//
// «مدیریت کاربران» — سوار بر Admin UI Kit (مرجع: تخفیف‌ها).
// جدول/فیلتر/KPI/پیجینیشن همگی از admin_ui_kit ارث می‌برند.

import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/taban_nav.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/user_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_model.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/access_control/pages/center_role_mapping_dialog.dart';
import 'package:smart_admin_app/app/admin/features/users/pages/user_form_dialog.dart';
import 'package:smart_admin_app/app/admin/features/users/pages/user_password_dialog.dart';
import 'package:smart_admin_app/app/admin/features/users/pages/user_personal_info_dialog.dart';
import 'package:smart_admin_app/app/admin/features/users/pages/assign_role_dialog.dart';
import 'package:smart_admin_app/app/admin/features/users/pages/check_national_code_dialog.dart';

// ============================================================
// 📌 لیست آیکون‌های کاربران (۱۰ آیکون غیرتکراری)
// ============================================================
const List<IconData> _userIcons = [
  Icons.person,
  Icons.person_outline,
  Icons.account_circle,
  Icons.face,
  Icons.face_retouching_natural,
  Icons.badge,
  Icons.assignment_ind,
  Icons.perm_identity,
  Icons.person_pin,
  Icons.people_outline,
];

class UserListView extends StatefulWidget {
  const UserListView({super.key});

  @override
  State<UserListView> createState() => _UserListViewState();
}

class _UserListViewState extends State<UserListView> {
  final UserService _userService = UserService();

  List<UserModel> _users = [];
  bool _isLoading = true;
  String? _error;

  int _currentPage = 0;
  int _rowsPerPage = 10;
  String _searchQuery = '';
  String _fStatus = 'همه';

  int _totalCount = 0;
  int _totalPagesClient = 1;

  final Set<int> _deletingIds = {};

  bool _isDisposed = false;
  bool _isInitialized = false;
  bool _scopeWaitStarted = false;

  final TextEditingController _searchCtrl = TextEditingController();

  // ============================================================
  // 📌 Permission Provider
  // ============================================================

  late PermissionCacheProvider _permissionProvider;

  // ============================================================
  // 📌 Permission Getters
  // ============================================================

  bool get _canView {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canView('/accounts/users');
  }

  bool get _canAdd {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canAdd('/accounts/users');
  }

  bool get _canEdit {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canEdit('/accounts/users');
  }

  bool get _canDelete {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canDelete('/accounts/users');
  }

  // ============================================================
  // 📌 didChangeDependencies - بارگذاری Permissions
  // ============================================================

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    _permissionProvider = PermissionCacheProvider.of(context);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startWhenScoped());
  }

  Future<void> _startWhenScoped() async {
    if (_isDisposed || !mounted || _scopeWaitStarted) return;
    _scopeWaitStarted = true;
    final scopeReady = await waitForConcreteCenterScope(context);
    if (_isDisposed || !mounted) return;
    if (!scopeReady) {
      setState(() {
        _isLoading = false;
        _error =
            'دامنهٔ مرکز هنوز آماده نیست. تلاش مجدد بزنید یا نقش/مرکز را از سایدبار انتخاب کنید.';
      });
      _scopeWaitStarted = false;
      return;
    }
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    if (!_permissionProvider.isLoaded) {
      await _permissionProvider.loadPermissions(
        centerId: centerProvider.centerId,
        regionId: centerProvider.regionId,
      );
    }
    if (_isDisposed || !mounted || _isInitialized) return;
    _isInitialized = true;
    await _loadUsers();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _searchCtrl.dispose();
    super.dispose();
  }

  // ============================================================
  // 📌 بارگذاری کاربران
  // ============================================================

  Future<void> _loadUsers() async {
    if (_isDisposed || !mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final centerProvider = Provider.of<CenterProvider>(
        context,
        listen: false,
      );
      final result = await _userService.getUsers(
        page: _currentPage + 1,
        query: _searchQuery,
        centerId: centerProvider.centerId,
        regionId: centerProvider.regionId,
      );

      if (_isDisposed || !mounted) return;

      if (result['success']) {
        final List<UserModel> newUsers = result['results'] ?? [];
        _totalCount = result['count'] ?? 0;
        _totalPagesClient = result['totalPages'] ?? 1;

        setState(() {
          _users = newUsers;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = result['error'] ?? 'خطا در دریافت کاربران';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (_isDisposed || !mounted) return;
      setState(() {
        _error = (e is DioException ? e.friendlyMessage : 'خطا در انجام عملیات');
        _isLoading = false;
      });
    }
  }

  // ============================================================
  // 📌 متدهای جستجو و صفحه‌بندی
  // ============================================================

  void _setSearchQuery(String query) {
    if (_isDisposed || !mounted) return;
    setState(() {
      _searchQuery = query;
      _currentPage = 0;
    });
    _loadUsers();
  }

  void _goToPage(int page) {
    if (_isDisposed || !mounted) return;
    final np = page - 1;
    if (np == _currentPage) return;
    if (np < 0 || np >= _totalPagesClient) return;
    setState(() => _currentPage = np);
    _loadUsers();
  }

  // ============================================================
  // 📌 فیلتر وضعیت (روی همین صفحه — مثل صفحه تخفیف‌ها)
  // ============================================================

  List<UserModel> get _filteredUsers => _users.where((u) {
        if (_fStatus == 'فعال') return u.isActive;
        if (_fStatus == 'غیرفعال') return !u.isActive;
        return true;
      }).toList();

  void _clearFilters() {
    if (_isDisposed || !mounted) return;
    setState(() {
      _searchCtrl.clear();
      _searchQuery = '';
      _fStatus = 'همه';
      _currentPage = 0;
    });
    _loadUsers();
  }

  // ============================================================
  // 📌 متدهای دیالوگ
  // ============================================================

  void _openCreateDialog() {
    if (_isDisposed || !mounted) return;
    showCheckNationalCodeDialog(context, onSuccess: _loadUsers);
  }

  void _openEditDialog(UserModel user) {
    if (_isDisposed || !mounted) return;
    showUserFormDialog(context, user: user, onSuccess: _loadUsers);
  }

  void _openPasswordDialog(UserModel user) {
    if (_isDisposed || !mounted) return;
    showUserPasswordDialog(context, user: user, onSuccess: _loadUsers);
  }

  void _openAssignRoleDialog(UserModel user) {
    if (_isDisposed || !mounted) return;
    showAssignRoleDialog(
      context,
      nationalCode: user.nationalId ?? '',
      userInfo: {
        'full_name': user.fullName ?? '',
        'national_id': user.nationalId ?? '',
        'id': user.id,
      },
      rolesDisplay: [],
      hasColleague: false,
      onSuccess: _loadUsers,
    );
  }

  void _openPersonalInfoDialog(UserModel user) {
    if (_isDisposed || !mounted) return;
    showUserPersonalInfoDialog(context, user: user, onSuccess: _loadUsers);
  }

  // ============================================================
  // 📌 حذف کاربر
  // ============================================================

  Future<void> _deleteUser(UserModel user) async {
    if (_isDisposed || !mounted) return;
    if (_deletingIds.contains(user.id)) return;

    final confirm = await showAdminConfirm(
      context,
      title: 'حذف کاربر',
      message: 'آیا از حذف کاربر «${user.fullName ?? user.username}» مطمئن هستید؟',
      confirmLabel: 'حذف',
      danger: true,
      icon: Icons.delete_outline_rounded,
    );

    if (_isDisposed || !mounted) return;
    if (!confirm.confirmed) return;

    setState(() => _deletingIds.add(user.id));

    try {
      final centerProvider = Provider.of<CenterProvider>(
        context,
        listen: false,
      );
      final result = await _userService.deleteUser(
        user.id,
        centerId: centerProvider.centerId,
        regionId: centerProvider.regionId,
      );

      if (_isDisposed || !mounted) return;

      if (result['success']) {
        ToastService().showSuccessGlobal(
          result['message'] ?? 'کاربر با موفقیت حذف شد',
        );
        _loadUsers();
      } else {
        final rawError = result['error'];
        String errorMessage = 'خطا در حذف کاربر';

        if (rawError is String &&
            rawError.trim().isNotEmpty &&
            rawError.trim().toLowerCase() != 'null') {
          errorMessage = rawError.trim();
        } else if (rawError is Map) {
          final msg = rawError['message'];
          if (msg is String &&
              msg.trim().isNotEmpty &&
              msg.trim().toLowerCase() != 'null') {
            errorMessage = msg.trim();
          }
          final errorsMap = rawError['errors'];
          if (errorsMap is Map && errorsMap.isNotEmpty) {
            for (final entry in errorsMap.entries) {
              final value = entry.value;
              if (value is List && value.isNotEmpty) {
                final first = value.first?.toString().trim() ?? '';
                if (first.isNotEmpty && first.toLowerCase() != 'null') {
                  errorMessage = first;
                  break;
                }
              } else if (value is String &&
                  value.trim().isNotEmpty &&
                  value.trim().toLowerCase() != 'null') {
                errorMessage = value.trim();
                break;
              }
            }
          }
        }

        ToastService().showErrorGlobal(errorMessage);
      }
    } catch (e) {
      if (_isDisposed || !mounted) return;
      ToastService().showErrorGlobal('خطا در حذف کاربر');
    } finally {
      if (_isDisposed || !mounted) return;
      setState(() => _deletingIds.remove(user.id));
    }
  }

  // ============================================================
  // 📌 متدهای کمکی برای نمایش محدوده صفحه‌بندی
  // ============================================================

  String _getDisplayRangeStart() {
    return (_currentPage * _rowsPerPage + 1).toPersian;
  }

  String _getDisplayRangeEnd() {
    final end = (_currentPage + 1) * _rowsPerPage;
    return (end > _totalCount ? _totalCount : end).toPersian;
  }

  // ============================================================
  // 📌 نمایش نقش‌ها (تکه‌های رنگی)
  // ============================================================

  Widget _buildRolesDisplay(UserModel user) {
    final raw = user.roleDisplay;
    final hasRoles =
        raw != null && raw.trim().isNotEmpty && raw.trim() != '—';

    if (!hasRoles) {
      return Text('—', style: adminCellStyle(color: AdminTokens.muted));
    }

    final roleItems = raw
        .split('|')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (roleItems.isEmpty) {
      return Text('—', style: adminCellStyle(color: AdminTokens.muted));
    }

    if (roleItems.length == 1) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AdminTokens.bluePale,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          roleItems.first,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AdminText.ts(
            AdminText.caption,
            FontWeight.w700,
            AdminTokens.blue,
          ),
        ),
      );
    }

    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: roleItems.take(2).map((role) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AdminTokens.bluePale,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            role,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AdminText.ts(
              AdminText.caption,
              FontWeight.w600,
              AdminTokens.blue,
            ),
          ),
        );
      }).toList(),
    );
  }

  // ============================================================
  // 📌 Build
  // ============================================================

  @override
  Widget build(BuildContext context) {
    if (_isDisposed) return const SizedBox.shrink();

    if (_permissionProvider.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!_permissionProvider.isLoaded) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.warning_amber_rounded, size: 64, color: context.error),
              const SizedBox(height: 16),
              Text(
                'دسترسی‌ها بارگذاری نشد',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: context.error),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () {
                  final centerProvider = Provider.of<CenterProvider>(
                    context,
                    listen: false,
                  );
                  _permissionProvider.loadPermissions(
                    centerId: centerProvider.centerId,
                    regionId: centerProvider.regionId,
                  );
                },
                child: const Text('تلاش مجدد'),
              ),
            ],
          ),
        ),
      );
    }

    if (!_canView) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.shield_rounded,
                size: 64,
                color: context.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(
                'شما دسترسی لازم برای مشاهدهٔ این بخش را ندارید.',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: context.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      );
    }

    return AdminPage(
      loading: _isLoading,
      error: _error ?? '',
      onRetry: _loadUsers,
      empty: !_isLoading && _error == null && _filteredUsers.isEmpty,
      emptyTitle: 'کاربری یافت نشد',
      emptySubtitle: 'فیلترها یا عبارت جستجو را تغییر دهید',
      kpis: [
        AdminKpiData(
          label: 'کل کاربران',
          value: CommerceFormat.qty(_totalCount),
          icon: Icons.group_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'فعال (همین صفحه)',
          value: CommerceFormat.qty(_users.where((u) => u.isActive).length),
          icon: Icons.check_circle_outline_rounded,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'غیرفعال (همین صفحه)',
          value: CommerceFormat.qty(_users.where((u) => !u.isActive).length),
          icon: Icons.pause_circle_outline_rounded,
          tone: KpiTone.red,
        ),
        AdminKpiData(
          label: 'دارای نقش (همین صفحه)',
          value: CommerceFormat.qty(
            _users.where((u) {
              final r = u.roleDisplay;
              return r != null && r.trim().isNotEmpty && r.trim() != '—';
            }).length),
          icon: Icons.shield_outlined,
          tone: KpiTone.purple,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final status = SizedBox(
            width: 140,
            child: AdminDropdown<String>(
              value: _fStatus,
              items: const [
                ('همه', 'همه وضعیت‌ها'),
                ('فعال', 'فعال'),
                ('غیرفعال', 'غیرفعال'),
              ],
              onChanged: (v) => setState(() => _fStatus = v ?? 'همه'),
            ),
          );
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی کاربر...',
            onChanged: _setSearchQuery,
            width: narrow ? 280 : null,
          );
          final clear = AdminButton(
            label: 'پاک کردن',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _clearFilters,
          );
          final create = AdminButton(
            label: 'افزودن کاربر جدید',
            icon: Icons.add_rounded,
            onPressed: _openCreateDialog,
          );
          final isTaban = isTabanCenter(
            Provider.of<CenterProvider>(context, listen: true).centerId,
          );
          final roleMap = AdminButton(
            label: 'نگاشت نقش‌های مرکز',
            icon: Icons.account_tree_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () => showCenterRoleMappingDialog(
              context,
              canManage: _canEdit || _canAdd,
            ),
          );
          final showCreate = _canView && _canAdd;
          return AdminFilterBar(
            narrow: narrow,
            children: narrow
                ? [
                    status,
                    search,
                    clear,
                    if (isTaban) roleMap,
                    if (showCreate) create,
                  ]
                : [
                    status,
                    Expanded(child: search),
                    clear,
                    if (isTaban) roleMap,
                    if (showCreate) create,
                  ],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 1280,
        page: _currentPage + 1,
        pages: _totalPagesClient,
        rangeText:
            'نمایش ${_getDisplayRangeStart()} تا ${_getDisplayRangeEnd()} از ${_totalCount.toPersian} کاربر',
        onPage: _goToPage,
        columns: [
          const AdminColumn('#', flex: 1, alignment: AlignmentDirectional.center),
          const AdminColumn('نام کامل', flex: 3),
          const AdminColumn('کد ملی', flex: 2),
          const AdminColumn('موبایل', flex: 2),
          const AdminColumn('جنسیت', flex: 1, alignment: AlignmentDirectional.center),
          const AdminColumn('نقش‌ها', flex: 2),
          const AdminColumn('وضعیت', flex: 2, alignment: AlignmentDirectional.center),
          const AdminColumn('عملیات', flex: 3, alignment: AlignmentDirectional.center),
        ],
        rows: [
          for (final entry in _filteredUsers.asMap().entries)
            _buildUserRow(entry.key, entry.value),
        ],
      ),
    );
  }

  // ============================================================
  // 📌 ردیف جدول
  // ============================================================

  AdminRowData _buildUserRow(int index, UserModel user) {
    final rowNumber = _currentPage * _rowsPerPage + index + 1;
    final isDeleting = _deletingIds.contains(user.id);
    final iconData = _userIcons[index % _userIcons.length];

    return AdminRowData(
      mobile: [
        AdminMobileField('نام کامل', user.fullName ?? user.username),
        AdminMobileField(
          'وضعیت',
          CommerceStatusBadge(status: user.isActive ? 'ACTIVE' : 'INACTIVE'),
        ),
        AdminMobileField(
          'کد ملی',
          AdminLtrText(
            user.nationalId?.toPersianNumber ?? '—',
            style: adminCellStyle(),
          ),
        ),
        AdminMobileField(
          'موبایل',
          AdminLtrText(
            user.phoneNumber?.toPersianNumber ?? '—',
            style: adminCellStyle(),
          ),
        ),
        AdminMobileField('جنسیت', user.genderLabel),
        AdminMobileField('نقش‌ها', user.roleDisplay ?? '—'),
      ],
      cells: [
        Text(rowNumber.toPersian, style: adminCellStyle()),
        Row(
          children: [
            Icon(iconData, size: 16, color: AdminTokens.blue),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                user.fullName ?? user.username,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: adminCellStyle(bold: true),
              ),
            ),
          ],
        ),
        AdminLtrText(
          user.nationalId?.toPersianNumber ?? '—',
          style: adminCellStyle(color: AdminTokens.muted),
        ),
        AdminLtrText(
          user.phoneNumber?.toPersianNumber ?? '—',
          style: adminCellStyle(color: AdminTokens.muted),
        ),
        Text(user.genderLabel, style: adminCellStyle()),
        _buildRolesDisplay(user),
        CommerceStatusBadge(status: user.isActive ? 'ACTIVE' : 'INACTIVE'),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_canEdit)
              AdminRowActionIcon(
                icon: Icons.shield_outlined,
                tooltip: 'تخصیص نقش',
                onTap: () => _openAssignRoleDialog(user),
              ),
            if (_canEdit) const SizedBox(width: 5),
            if (_canEdit)
              AdminRowActionIcon(
                icon: Icons.badge_outlined,
                tooltip: 'اطلاعات شخصی',
                onTap: () => _openPersonalInfoDialog(user),
              ),
            if (_canEdit) const SizedBox(width: 5),
            if (_canEdit)
              AdminRowActionIcon(
                icon: Icons.edit_rounded,
                tooltip: 'ویرایش',
                onTap: () => _openEditDialog(user),
              ),
            if (_canEdit) const SizedBox(width: 5),
            if (_canEdit)
              AdminRowActionIcon(
                icon: Icons.key_rounded,
                tooltip: 'تغییر رمز',
                onTap: () => _openPasswordDialog(user),
              ),
            if (_canEdit && _canDelete) const SizedBox(width: 5),
            if (_canDelete)
              AdminRowActionIcon(
                icon: Icons.delete_rounded,
                tooltip: 'حذف',
                isDelete: true,
                enabled: !isDeleting,
                onTap: isDeleting ? null : () => _deleteUser(user),
              ),
          ],
        ),
      ],
    );
  }
}
