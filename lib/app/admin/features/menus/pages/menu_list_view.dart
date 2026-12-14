// lib/app/pages/menus/menu_list_view.dart
//
// «مدیریت منوها» — سوار بر Admin UI Kit (مرجع: تخفیف‌ها).
// جدول/فیلتر/KPI/پیجینیشن همگی از admin_ui_kit ارث می‌برند.
// ویرایش ترتیب (Order) همچنان با کلیک روی ستون ترتیب انجام می‌شود.

import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/app/core/helpers/icon_mapper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/menu_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/models/menu_model.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/menus/pages/menu_form_dialog.dart';

const int SERVER_PAGE_SIZE = 20;

class MenuListView extends StatefulWidget {
  const MenuListView({super.key});

  @override
  State<MenuListView> createState() => _MenuListViewState();
}

class _MenuListViewState extends State<MenuListView> {
  final MenuService _menuService = MenuService();

  List<MenuModel> _menus = [];
  bool _isLoading = true;
  String? _error;

  int _currentPage = 0;
  int _rowsPerPage = 10;
  String _searchQuery = '';
  String _fStatus = 'همه';

  int _totalCount = 0;
  int _totalPagesClient = 1;

  final Set<int> _deletingIds = {};
  final Set<int> _updatingOrderIds = {};

  int? _editingOrderMenuId;
  final TextEditingController _orderController = TextEditingController();
  final TextEditingController _searchCtrl = TextEditingController();

  bool _isDisposed = false;
  bool _isInitialized = false;

  // ============================================================
  // 📌 Permission Provider
  // ============================================================

  late PermissionCacheProvider _permissionProvider;

  // ============================================================
  // 📌 Permission Getters
  // ============================================================

  bool get _canView {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canView('/menus');
  }

  bool get _canAdd {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canAdd('/menus');
  }

  bool get _canEdit {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canEdit('/menus');
  }

  bool get _canDelete {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canDelete('/menus');
  }

  // ============================================================
  // 📌 didChangeDependencies - بارگذاری Permissions
  // ============================================================

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    _permissionProvider = PermissionCacheProvider.of(context);

    if (!_permissionProvider.isLoaded) {
      final centerProvider = Provider.of<CenterProvider>(
        context,
        listen: false,
      );

      _permissionProvider.loadPermissions(
        centerId: centerProvider.centerId,
        regionId: centerProvider.regionId,
      );
    }
  }

  // ============================================================
  // 📌 چرخه‌ی حیات
  // ============================================================

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_isDisposed && mounted && !_isInitialized) {
        _isInitialized = true;
        _loadMenus();
      }
    });
  }

  @override
  void dispose() {
    _isDisposed = true;
    _orderController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ============================================================
  // 📌 بارگذاری منوها
  // ============================================================

  Future<void> _loadMenus() async {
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

      final startItem = _currentPage * _rowsPerPage;
      final endItem = startItem + _rowsPerPage;
      final serverPageStart = (startItem ~/ SERVER_PAGE_SIZE) + 1;
      final serverPageEnd = ((endItem - 1) ~/ SERVER_PAGE_SIZE) + 1;
      final offsetStart = startItem % SERVER_PAGE_SIZE;

      List<MenuModel> allItems = [];
      int totalCount = 0;

      for (int page = serverPageStart; page <= serverPageEnd; page++) {
        final result = await _menuService.getMenus(
          page: page,
          query: _searchQuery,
          centerId: centerProvider.centerId,
          regionId: centerProvider.regionId,
        );

        if (_isDisposed || !mounted) return;

        if (!result['success']) {
          setState(() {
            _error = result['error'] ?? 'خطا در دریافت منوها';
            _isLoading = false;
          });
          return;
        }

        allItems.addAll(result['results'] ?? []);
        totalCount = result['count'] ?? 0;
      }

      final sliced = allItems.skip(offsetStart).take(_rowsPerPage).toList();
      _totalPagesClient =
          totalCount > 0 ? (totalCount / _rowsPerPage).ceil() : 1;
      _totalCount = totalCount;

      if (mounted && !_isDisposed) {
        setState(() {
          _menus = sliced;
          _isLoading = false;
          _editingOrderMenuId = null;
        });
      }
    } catch (e) {
      if (mounted && !_isDisposed) {
        setState(() {
          _error = (e is DioException ? e.friendlyMessage : 'خطا در انجام عملیات');
          _isLoading = false;
        });
      }
    }
  }

  // ============================================================
  // 📌 جستجو
  // ============================================================

  void _setSearchQuery(String query) {
    if (_isDisposed || !mounted) return;
    setState(() {
      _searchQuery = query;
      _currentPage = 0;
    });
    _loadMenus();
  }

  // ============================================================
  // 📌 صفحه‌بندی
  // ============================================================

  void _goToPage(int page) {
    if (_isDisposed || !mounted) return;
    final np = page - 1;
    if (np == _currentPage) return;
    if (np < 0 || np >= _totalPagesClient) return;
    setState(() => _currentPage = np);
    _loadMenus();
  }

  // ============================================================
  // 📌 فیلتر وضعیت (روی همین صفحه — مثل صفحه تخفیف‌ها)
  // ============================================================

  List<MenuModel> get _filteredMenus => _menus.where((m) {
        if (_fStatus == 'فعال') return m.isActive;
        if (_fStatus == 'غیرفعال') return !m.isActive;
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
    _loadMenus();
  }

  // ============================================================
  // 📌 دیالوگ‌ها و عملیات CRUD
  // ============================================================

  void _openCreateDialog() {
    if (_isDisposed || !mounted) return;
    showMenuFormDialog(context, onSuccess: _loadMenus);
  }

  void _openEditDialog(MenuModel menu) {
    if (_isDisposed || !mounted) return;
    showMenuFormDialog(context, menu: menu, onSuccess: _loadMenus);
  }

  // ============================================================
  // 📌 متد حذف با DialogService
  // ============================================================

  Future<void> _deleteMenu(MenuModel menu) async {
    if (_isDisposed || !mounted) return;
    if (_deletingIds.contains(menu.id)) return;

    final confirm = await showAdminConfirm(
      context,
      title: 'حذف منو',
      message: 'آیا از حذف منوی «${menu.title}» مطمئن هستید؟',
      confirmLabel: 'حذف',
      danger: true,
      icon: Icons.delete_outline_rounded,
    );

    if (_isDisposed || !mounted) return;
    if (!confirm.confirmed) return;

    setState(() => _deletingIds.add(menu.id));

    try {
      final centerProvider = Provider.of<CenterProvider>(
        context,
        listen: false,
      );
      final result = await _menuService.deleteMenu(
        menu.id,
        centerId: centerProvider.centerId,
        regionId: centerProvider.regionId,
      );

      if (_isDisposed || !mounted) return;

      if (result['success']) {
        ToastService().showSuccessGlobal(
          result['message'] ?? 'منو با موفقیت حذف شد',
        );
        _loadMenus();
      } else {
        final rawError = result['error'];
        String errorMessage = 'خطا در حذف منو';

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
      ToastService().showErrorGlobal('خطا در حذف منو');
    } finally {
      if (_isDisposed || !mounted) return;
      setState(() => _deletingIds.remove(menu.id));
    }
  }

  // ============================================================
  // 📌 ویرایش ترتیب (Order)
  // ============================================================

  void _startEditingOrder(MenuModel menu) {
    if (_isDisposed || !mounted) return;
    if (!_canEdit) return;
    setState(() {
      _editingOrderMenuId = menu.id;
      _orderController.text = menu.order.toString();
    });
  }

  Future<void> _saveOrder(MenuModel menu) async {
    if (_isDisposed || !mounted) return;
    if (!_canEdit) return;

    final newOrder = int.tryParse(_orderController.text.trim());
    if (newOrder == null) {
      ToastService().showErrorGlobal('لطفاً یک عدد معتبر وارد کنید');
      return;
    }

    if (newOrder == menu.order) {
      setState(() => _editingOrderMenuId = null);
      return;
    }

    setState(() => _updatingOrderIds.add(menu.id));

    try {
      final centerProvider = Provider.of<CenterProvider>(
        context,
        listen: false,
      );

      final result = await _menuService.updateMenuOrder(
        menu.id,
        newOrder,
        centerId: centerProvider.centerId,
        regionId: centerProvider.regionId,
      );

      if (_isDisposed || !mounted) return;

      if (result['success']) {
        ToastService().showSuccessGlobal('ترتیب با موفقیت به‌روزرسانی شد');

        final index = _menus.indexWhere((m) => m.id == menu.id);
        if (index != -1) {
          _menus[index] = menu.copyWith(order: newOrder);
        }

        setState(() {
          _editingOrderMenuId = null;
        });
        await _loadMenus();
      } else {
        final errorMsg = result['error'] is String
            ? result['error'] as String
            : 'خطا در به‌روزرسانی ترتیب';
        ToastService().showErrorGlobal(errorMsg);
        setState(() => _editingOrderMenuId = null);
      }
    } catch (e) {
      if (_isDisposed || !mounted) return;
      ToastService().showErrorGlobal('خطا در ارتباط با سرور');
      setState(() => _editingOrderMenuId = null);
    } finally {
      if (_isDisposed || !mounted) return;
      setState(() => _updatingOrderIds.remove(menu.id));
    }
  }

  void _cancelEditingOrder() {
    if (_isDisposed || !mounted) return;
    setState(() => _editingOrderMenuId = null);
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
  // 📌 ویجت اصلی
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
      onRetry: _loadMenus,
      empty: !_isLoading && _error == null && _filteredMenus.isEmpty,
      emptyTitle: 'منویی یافت نشد',
      emptySubtitle: 'فیلترها یا عبارت جستجو را تغییر دهید',
      kpis: [
        AdminKpiData(
          label: 'کل منوها',
          value: CommerceFormat.qty(_totalCount),
          icon: Icons.menu_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'فعال (همین صفحه)',
          value: CommerceFormat.qty(_menus.where((m) => m.isActive).length),
          icon: Icons.check_circle_outline_rounded,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'غیرفعال (همین صفحه)',
          value: CommerceFormat.qty(_menus.where((m) => !m.isActive).length),
          icon: Icons.pause_circle_outline_rounded,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'منوی والد (همین صفحه)',
          value: CommerceFormat.qty(
            _menus.where((m) => m.url == '#').length,
          ),
          icon: Icons.folder_outlined,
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
            hint: 'جستجوی منو...',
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
            label: 'افزودن منوی جدید',
            icon: Icons.add_rounded,
            onPressed: _canAdd ? _openCreateDialog : null,
          );
          return AdminFilterBar(
            narrow: narrow,
            children: narrow
                ? [status, search, clear, create]
                : [status, Expanded(child: search), clear, create],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 1240,
        page: _currentPage + 1,
        pages: _totalPagesClient,
        rangeText:
            'نمایش ${_getDisplayRangeStart()} تا ${_getDisplayRangeEnd()} از ${_totalCount.toPersian} منو',
        onPage: _goToPage,
        columns: [
          const AdminColumn('#', flex: 1, alignment: AlignmentDirectional.center),
          const AdminColumn('عنوان', flex: 4),
          const AdminColumn('آدرس', flex: 2),
          const AdminColumn('ترتیب', flex: 1, alignment: AlignmentDirectional.center),
          const AdminColumn('والد', flex: 2),
          const AdminColumn('وضعیت', flex: 2, alignment: AlignmentDirectional.center),
          const AdminColumn('عملیات', flex: 2, alignment: AlignmentDirectional.center),
        ],
        rows: [
          for (final entry in _filteredMenus.asMap().entries)
            _buildMenuRow(entry.key, entry.value),
        ],
      ),
    );
  }

  // ============================================================
  // 📌 ردیف جدول
  // ============================================================

  AdminRowData _buildMenuRow(int index, MenuModel menu) {
    final rowNumber = _currentPage * _rowsPerPage + index + 1;
    final isDeleting = _deletingIds.contains(menu.id);
    final isUpdatingOrder = _updatingOrderIds.contains(menu.id);
    final isEditingOrder = _editingOrderMenuId == menu.id;

    final iconData = IconMapper.getIcon(menu.icon);
    final isUrlHash = menu.url == '#';

    return AdminRowData(
      mobile: [
        AdminMobileField('عنوان', menu.title),
        AdminMobileField(
          'وضعیت',
          CommerceStatusBadge(status: menu.isActive ? 'ACTIVE' : 'INACTIVE'),
        ),
        AdminMobileField('آدرس', AdminLtrText(menu.url, style: adminCellStyle())),
        AdminMobileField('ترتیب', menu.order.toPersian),
        AdminMobileField('والد', menu.parentTitle ?? 'ریشه'),
      ],
      cells: [
        Text(rowNumber.toPersian, style: adminCellStyle()),
        Row(
          children: [
            if (iconData != null)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Icon(iconData, size: 16, color: AdminTokens.blue),
              ),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          menu.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: adminCellStyle(bold: true),
                        ),
                      ),
                      if (isUrlHash) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AdminTokens.bluePale,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'فقط والد',
                            style: AdminText.ts(
                              AdminText.caption,
                              FontWeight.w600,
                              AdminTokens.blue,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (menu.path.isNotEmpty)
                    Text(
                      'مسیر: ${menu.path}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: adminSoftCellStyle(),
                    ),
                ],
              ),
            ),
          ],
        ),
        AdminLtrText(
          menu.url,
          style: adminCellStyle(color: AdminTokens.muted),
        ),
        isEditingOrder && _canEdit
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 56,
                    height: 34,
                    child: TextField(
                      controller: _orderController,
                      keyboardType: TextInputType.number,
                      autofocus: true,
                      style: AdminText.ts(
                        AdminText.cell,
                        FontWeight.w600,
                        AdminTokens.ink,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: BorderSide(
                            color: AdminTokens.blue,
                            width: 1.4,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: BorderSide(
                            color: AdminTokens.blue,
                            width: 1.4,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: BorderSide(
                            color: AdminTokens.blue,
                            width: 2,
                          ),
                        ),
                      ),
                      onSubmitted: (_) => _saveOrder(menu),
                    ),
                  ),
                  const SizedBox(width: 4),
                  if (!isUpdatingOrder)
                    InkWell(
                      onTap: () => _saveOrder(menu),
                      child: Icon(
                        Icons.check_circle_rounded,
                        size: 20,
                        color: AdminTokens.green,
                      ),
                    ),
                  if (!isUpdatingOrder)
                    InkWell(
                      onTap: _cancelEditingOrder,
                      child: Icon(
                        Icons.cancel_rounded,
                        size: 20,
                        color: AdminTokens.red,
                      ),
                    ),
                  if (isUpdatingOrder)
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AdminTokens.blue,
                      ),
                    ),
                ],
              )
            : InkWell(
                onTap: _canEdit ? () => _startEditingOrder(menu) : null,
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: _canEdit ? AdminTokens.bluePale : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                    border: _canEdit
                        ? Border.all(color: AdminTokens.border, width: 1)
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        menu.order.toPersian,
                        style: adminCellStyle(
                          bold: true,
                          color: _canEdit
                              ? AdminTokens.blue
                              : AdminTokens.muted,
                        ),
                      ),
                      if (_canEdit)
                        Icon(
                          Icons.edit_outlined,
                          size: 12,
                          color: AdminTokens.blue,
                        ),
                    ],
                  ),
                ),
              ),
        Text(
          menu.parentTitle ?? 'ریشه',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: adminCellStyle(
            color: menu.parentTitle == null
                ? AdminTokens.blue
                : AdminTokens.muted,
            bold: menu.parentTitle == null,
          ),
        ),
        CommerceStatusBadge(status: menu.isActive ? 'ACTIVE' : 'INACTIVE'),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_canEdit)
              AdminRowActionIcon(
                icon: Icons.edit_rounded,
                tooltip: 'ویرایش',
                onTap: () => _openEditDialog(menu),
              ),
            if (_canEdit && _canDelete) const SizedBox(width: 5),
            if (_canDelete)
              AdminRowActionIcon(
                icon: Icons.delete_rounded,
                tooltip: 'حذف',
                isDelete: true,
                enabled: !isDeleting,
                onTap: isDeleting ? null : () => _deleteMenu(menu),
              ),
          ],
        ),
      ],
    );
  }
}
