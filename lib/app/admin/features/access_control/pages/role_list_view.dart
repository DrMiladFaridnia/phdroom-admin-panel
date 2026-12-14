// lib/app/pages/access_control/role_list_view.dart
//
// «مدیریت نقش‌ها» — سوار بر Admin UI Kit (مرجع: تخفیف‌ها).
// جدول/فیلتر/KPI/پیجینیشن همگی از admin_ui_kit ارث می‌برند.

import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/role_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/access_control/pages/role_form_dialog.dart';
import 'package:smart_admin_app/app/admin/features/access_control/pages/user_role_assign_dialog.dart';

class RoleListView extends StatefulWidget {
  const RoleListView({super.key});

  @override
  State<RoleListView> createState() => _RoleListViewState();
}

class _RoleListViewState extends State<RoleListView> {
  final RoleService _roleService = RoleService();

  List<RoleModel> _roles = [];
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
    return _permissionProvider.canView('/access/roles');
  }

  bool get _canAdd {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canAdd('/access/roles');
  }

  bool get _canEdit {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canEdit('/access/roles');
  }

  bool get _canDelete {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canDelete('/access/roles');
  }

  bool get _canAccess {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canView('/access/roles');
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
    await _loadRoles();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _searchCtrl.dispose();
    super.dispose();
  }

  // ============================================================
  // 📌 بارگذاری نقش‌ها
  // ============================================================

  Future<void> _loadRoles() async {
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
      final result = await _roleService.getRoles(
        page: _currentPage + 1,
        query: _searchQuery,
        centerId: centerProvider.centerId,
        regionId: centerProvider.regionId,
      );

      if (_isDisposed || !mounted) return;

      if (result['success']) {
        final List<RoleModel> newRoles = result['results'] ?? [];
        _totalCount = result['count'] ?? 0;
        _totalPagesClient = result['totalPages'] ?? 1;

        setState(() {
          _roles = newRoles;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = result['error'] ?? 'خطا در دریافت نقش‌ها';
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
    _loadRoles();
  }

  // ============================================================
  // 📌 فیلتر وضعیت (روی همین صفحه — مثل صفحه تخفیف‌ها)
  // ============================================================

  List<RoleModel> get _filteredRoles => _roles.where((r) {
        if (_fStatus == 'فعال') return r.isActive;
        if (_fStatus == 'غیرفعال') return !r.isActive;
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
    _loadRoles();
  }

  // ============================================================
  // 📌 متدهای دیالوگ
  // ============================================================

  void _openCreateDialog() {
    if (_isDisposed || !mounted) return;
    showRoleFormDialog(context, onSuccess: _loadRoles);
  }

  void _openAssignDialog({RoleModel? role}) {
    if (_isDisposed || !mounted) return;
    showUserRoleAssignDialog(
      context,
      presetRole: role,
      onSuccess: _loadRoles,
    );
  }

  void _openEditDialog(RoleModel role) {
    if (_isDisposed || !mounted) return;
    showRoleFormDialog(context, role: role, onSuccess: _loadRoles);
  }

  void _navigateToAccess(RoleModel role) {
    if (_isDisposed || !mounted) return;
    context.push('/access/roles/${role.id}/edit/access');
  }

  // ============================================================
  // 📌 حذف نقش
  // ============================================================

  Future<void> _deleteRole(RoleModel role) async {
    if (_isDisposed || !mounted) return;
    if (_deletingIds.contains(role.id)) return;

    final confirm = await showAdminConfirm(
      context,
      title: 'حذف نقش',
      message: role.isWorkflowBound
          ? 'نقش «${role.name}» مسئول ${role.workflowStepCount.toPersian} '
                'مرحله از گردش‌کار است. با حذف آن، آن مرحله‌ها بی‌مسئول می‌مانند '
                'و به پیش‌فرض سامانه برمی‌گردند (کدِ گردش‌کاری این نقش هم پاک '
                'می‌شود). آیا از حذف مطمئن هستید؟'
          : 'آیا از حذف نقش «${role.name}» مطمئن هستید؟',
      confirmLabel: 'حذف',
      danger: true,
      icon: Icons.delete_outline_rounded,
    );

    if (_isDisposed || !mounted) return;
    if (!confirm.confirmed) return;

    setState(() => _deletingIds.add(role.id));

    try {
      final centerProvider = Provider.of<CenterProvider>(
        context,
        listen: false,
      );
      final result = await _roleService.deleteRole(
        role.id,
        centerId: centerProvider.centerId,
        regionId: centerProvider.regionId,
      );

      if (_isDisposed || !mounted) return;

      if (result['success']) {
        ToastService().showSuccessGlobal(
          result['message'] ?? 'نقش با موفقیت حذف شد',
        );
        _loadRoles();
      } else {
        final rawError = result['error'];
        String errorMessage = 'خطا در حذف نقش';

        if (rawError is String && rawError.trim().isNotEmpty) {
          errorMessage = rawError;
        } else if (rawError is Map) {
          if (rawError['message'] is String &&
              (rawError['message'] as String).trim().isNotEmpty) {
            errorMessage = rawError['message'] as String;
          }
          final errorsMap = rawError['errors'];
          if (errorsMap is Map && errorsMap.isNotEmpty) {
            for (final entry in errorsMap.entries) {
              final value = entry.value;
              if (value is List && value.isNotEmpty) {
                errorMessage = value.first.toString();
                break;
              } else if (value is String && value.trim().isNotEmpty) {
                errorMessage = value;
                break;
              }
            }
          }
        }

        ToastService().showErrorGlobal(errorMessage);
      }
    } catch (e) {
      if (_isDisposed || !mounted) return;
      ToastService().showErrorGlobal('خطا در حذف نقش');
    } finally {
      if (_isDisposed || !mounted) return;
      setState(() => _deletingIds.remove(role.id));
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
      onRetry: _loadRoles,
      empty: !_isLoading && _error == null && _filteredRoles.isEmpty,
      emptyTitle: 'نقشی یافت نشد',
      emptySubtitle: 'فیلترها یا عبارت جستجو را تغییر دهید',
      kpis: [
        AdminKpiData(
          label: 'کل نقش‌ها',
          value: CommerceFormat.qty(_totalCount),
          icon: Icons.shield_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'فعال (همین صفحه)',
          value: CommerceFormat.qty(_roles.where((r) => r.isActive).length),
          icon: Icons.check_circle_outline_rounded,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'غیرفعال (همین صفحه)',
          value: CommerceFormat.qty(_roles.where((r) => !r.isActive).length),
          icon: Icons.pause_circle_outline_rounded,
          tone: KpiTone.red,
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
            hint: 'جستجوی نقش...',
            onChanged: _setSearchQuery,
            width: narrow ? 280 : null,
          );
          final clear = AdminButton(
            label: 'پاک کردن',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _clearFilters,
          );
          final assign = AdminButton(
            label: 'انتساب نقش',
            icon: Icons.person_add_alt_1_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: (_canAdd || _canEdit) ? () => _openAssignDialog() : null,
          );
          final create = AdminButton(
            label: 'افزودن نقش جدید',
            icon: Icons.add_rounded,
            onPressed: _canAdd ? _openCreateDialog : null,
          );
          return AdminFilterBar(
            narrow: narrow,
            children: narrow
                ? [status, search, clear, assign, create]
                : [status, Expanded(child: search), clear, assign, create],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 1080,
        page: _currentPage + 1,
        pages: _totalPagesClient,
        rangeText:
            'نمایش ${_getDisplayRangeStart()} تا ${_getDisplayRangeEnd()} از ${_totalCount.toPersian} نقش',
        onPage: (p) {
          final np = p - 1;
          if (np == _currentPage) return;
          _currentPage = np;
          _loadRoles();
        },
        columns: [
          const AdminColumn('#', flex: 1, alignment: AlignmentDirectional.center),
          const AdminColumn('عنوان نقش', flex: 3),
          const AdminColumn('وضعیت', flex: 2, alignment: AlignmentDirectional.center),
          const AdminColumn('توضیحات', flex: 3),
          const AdminColumn('تاریخ ایجاد', flex: 2),
          const AdminColumn('عملیات', flex: 3, alignment: AlignmentDirectional.center),
        ],
        rows: [
          for (final entry in _filteredRoles.asMap().entries)
            _buildRoleRow(entry.key, entry.value),
        ],
      ),
    );
  }

  // ============================================================
  // 📌 ردیف جدول
  // ============================================================

  AdminRowData _buildRoleRow(int index, RoleModel role) {
    final rowNumber = _currentPage * _rowsPerPage + index + 1;
    final isDeleting = _deletingIds.contains(role.id);

    return AdminRowData(
      mobile: [
        AdminMobileField('عنوان', role.name),
        if (role.setCenter)
          AdminMobileField('نوع', const _ColleagueChip()),
        AdminMobileField(
          'وضعیت',
          CommerceStatusBadge(
            status: role.isActive ? 'ACTIVE' : 'INACTIVE',
          ),
        ),
        AdminMobileField('توضیحات', role.description ?? '—'),
        AdminMobileField(
          'تاریخ ایجاد',
          role.createdAt.toPersian(format: 'yyyy/MM/dd HH:mm'),
        ),
      ],
      cells: [
        Text(rowNumber.toPersian, style: adminCellStyle()),
        Row(
          children: [
            Expanded(
              child: Text(
                role.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: adminCellStyle(bold: true),
              ),
            ),
            // نقش همکار (set_center) — مثل برچسب «همکار» در HTML
            if (role.setCenter) ...[
              const SizedBox(width: 6),
              const _ColleagueChip(),
            ],
          ],
        ),
        CommerceStatusBadge(
          status: role.isActive ? 'ACTIVE' : 'INACTIVE',
        ),
        Text(
          role.description ?? '—',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: adminCellStyle(),
        ),
        Text(
          role.createdAt.toPersian(format: 'yyyy/MM/dd HH:mm'),
          style: adminCellStyle(),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_canAccess)
              AdminRowActionIcon(
                icon: Icons.shield_outlined,
                tooltip: 'دسترسی',
                onTap: () => _navigateToAccess(role),
              ),
            if (_canAccess && (_canAdd || _canEdit)) const SizedBox(width: 5),
            if (_canAdd || _canEdit)
              AdminRowActionIcon(
                icon: Icons.person_add_alt_1_rounded,
                tooltip: 'انتساب نقش',
                onTap: () => _openAssignDialog(role: role),
              ),
            if ((_canAdd || _canEdit) && _canEdit) const SizedBox(width: 5),
            if (_canEdit)
              AdminRowActionIcon(
                icon: Icons.edit_rounded,
                tooltip: 'ویرایش',
                onTap: () => _openEditDialog(role),
              ),
            if (_canEdit && _canDelete) const SizedBox(width: 5),
            if (_canDelete)
              AdminRowActionIcon(
                icon: Icons.delete_rounded,
                tooltip: 'حذف',
                isDelete: true,
                enabled: !isDeleting,
                onTap: isDeleting ? null : () => _deleteRole(role),
              ),
          ],
        ),
      ],
    );
  }
}

/// برچسب کوچک «همکار» برای نقش‌های دارای set_center (قرارداد HTML: text-success).
class _ColleagueChip extends StatelessWidget {
  const _ColleagueChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.green.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.green.withValues(alpha: 0.4)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.groups_rounded, size: 12, color: Colors.green),
          SizedBox(width: 4),
          Text(
            'همکار',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.green,
            ),
          ),
        ],
      ),
    );
  }
}
