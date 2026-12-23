// lib/app/pages/regions/region_detail_view.dart

import 'package:flutter/material.dart';
import 'package:smart_admin_app/app/services/services/phdroom_institute_manager_service.dart';
import 'package:smart_admin_app/app/admin/features/regions/pages/components/phdroom_manager_assignment_dialog.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:responsive_grid/responsive_grid.dart';
import 'package:smart_admin_app/shared/_host/app/core/helpers/helpers.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/cloud_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/menu_service.dart';
import 'package:smart_admin_app/app/services/services/error_handler.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/_host/app/providers/sidebar_menu_provider.dart';
import 'package:smart_admin_app/shared/_host/app/models/region_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/center_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/menu_model.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/admin/features/regions/pages/region_cards/_vertical_region_card.dart';
import 'package:smart_admin_app/app/admin/features/regions/pages/components/_region_form_dialog.dart';
import 'package:smart_admin_app/app/admin/features/regions/pages/components/_center_form_dialog.dart';
import 'package:smart_admin_app/app/admin/features/regions/pages/components/_menu_dialog.dart';
import 'package:smart_admin_app/app/admin/features/regions/pages/components/_topbar.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/providers/_dynamic_theme_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/user_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/role_service.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

class RegionDetailView extends StatefulWidget {
  const RegionDetailView({
    super.key,
    required this.regionId,
    this.isEmbedded = false,
    this.onRegionUpdated,
    this.canEdit = false,
    this.canDelete = false,
    this.scaffoldKey,
    this.hasFullAccess = false,
    this.canAddCenter = false,
    this.onOpenInstitutions,
  });

  final int regionId;
  final bool isEmbedded;
  final VoidCallback? onRegionUpdated;
  final bool canEdit;
  final bool canDelete;
  final GlobalKey<ScaffoldState>? scaffoldKey;
  final bool hasFullAccess;
  final bool canAddCenter;
  final VoidCallback? onOpenInstitutions;

  @override
  State<RegionDetailView> createState() => _RegionDetailViewState();
}

class _RegionDetailViewState extends State<RegionDetailView>
    with SingleTickerProviderStateMixin {
  final CloudService _cloudService = CloudService();
  final MenuService _menuService = MenuService();
  final ErrorHandler _errorHandler = ErrorHandler();

  RegionModel? region;
  List<CenterModel> allCenters = [];
  List<CenterModel> filteredCenters = [];
  late final TabController _tabController;

  bool _isLoading = true;
  String? _error;

  int _filterId = 1;
  String _searchQuery = '';
  String _statusFilter = 'active';

  bool _isRegionNameHovered = false;

  // ============================================================
  // 📌 Permission Provider
  // ============================================================

  late PermissionCacheProvider _permissionProvider;

  // ============================================================
  // 📌 Permission Getters
  // ============================================================

  bool get _canView {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canView('/cloud/regions');
  }

  // ============================================================
  // 📌 didChangeDependencies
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
  // 📌 وضعیت‌های lifecycle
  // ============================================================
  bool _isDisposed = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.animation?.addListener(() {
      if (mounted && !_isDisposed) {
        setState(() {});
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_isDisposed && mounted) {
        _loadData();
      }
    });
  }

  @override
  void dispose() {
    _isDisposed = true;
    _tabController.dispose();
    super.dispose();
  }

  // ============================================================
  // 📌 متد _loadData
  // ============================================================
  Future<void> _loadData() async {
    if (_isDisposed || !mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);

    final regionResult = await _cloudService.getRegion(
      widget.regionId,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    if (_isDisposed || !mounted) return;

    if (regionResult == null) {
      _errorHandler.handleError(context, 'خطا در دریافت اطلاعات موسسه');
      setState(() {
        _error = 'خطا در دریافت اطلاعات موسسه';
        _isLoading = false;
      });
      return;
    }

    setState(() {
      region = regionResult;
    });

    final centersResult = await _cloudService.getRegionCenters(
      regionId: widget.regionId,
      centerId: centerProvider.centerId,
      regionContextId: centerProvider.regionId,
    );

    if (_isDisposed || !mounted) return;

    if (centersResult['success']) {
      setState(() {
        allCenters = centersResult['results'];
        _applyFilters();
        _isLoading = false;
      });
    } else {
      final status = centersResult['statusCode'];
      final raw = centersResult['error'];
      final text = raw is String
          ? raw
          : (raw?.toString() ?? 'خطا در دریافت مراکز');
      final denied = status == 403;
      final message = denied
          ? 'دسترسی مشاهدهٔ مراکز این موسسه برای نقش شما فعال نیست.'
          : text;
      _errorHandler.handleError(
        context,
        message,
        fallbackMessage: 'خطا در دریافت مراکز',
      );
      setState(() {
        _error = message;
        _isLoading = false;
      });
    }
  }

  // ============================================================
  // 📌 متد _navigateToCenterDashboard
  // ============================================================
  void _navigateToCenterDashboard(int centerId, {int regionId = -1}) {
    if (_isDisposed || !mounted) return;

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final themeProvider = Provider.of<DynamicThemeProvider>(
      context,
      listen: false,
    );

    final center = allCenters.firstWhere(
      (c) => c.id == centerId,
      orElse: () => CenterModel(
        id: centerId,
        name: '',
        description: '',
        address: '',
        primaryColor: '#1DA5D2',
        createdAt: DateTime.now().toIso8601String(),
        isActive: true,
        status: 'فعال',
      ),
    );

    centerProvider.setCenter(
      centerId: centerId,
      regionId: regionId,
      center: center,
      region: region,
    );

    if (center.id > 0) {
      themeProvider.setCenterTheme(center);
    } else {
      themeProvider.setRegionTheme(region);
    }

    final sidebarProvider = Provider.of<SidebarMenuProvider>(
      context,
      listen: false,
    );
    sidebarProvider.loadMenus(centerId: centerId, regionId: regionId);

    context.go('/dashboard');
  }

  // ============================================================
  // 📌 متد _navigateToRegionDashboard
  // ============================================================
  void _navigateToRegionDashboard(int regionId) {
    if (_isDisposed || !mounted) return;

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final themeProvider = Provider.of<DynamicThemeProvider>(
      context,
      listen: false,
    );

    centerProvider.setCenter(centerId: -1, regionId: regionId);

    if (region != null) {
      themeProvider.setRegionTheme(region);
    }

    final sidebarProvider = Provider.of<SidebarMenuProvider>(
      context,
      listen: false,
    );
    sidebarProvider.loadMenus(centerId: -1, regionId: regionId);

    context.go('/dashboard');
  }

  void _applyFilters() {
    if (_isDisposed || !mounted) return;

    List<CenterModel> centers = List.from(allCenters);

    switch (_statusFilter) {
      case 'active':
        centers = centers.where((c) => c.isActive).toList();
        break;
      case 'inactive':
        centers = centers.where((c) => !c.isActive).toList();
        break;
      case 'all':
      default:
        break;
    }

    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      centers = centers
          .where(
            (c) =>
                c.name.toLowerCase().contains(query) ||
                c.description.toLowerCase().contains(query) ||
                c.address.toLowerCase().contains(query),
          )
          .toList();
    }

    switch (_filterId) {
      case 2:
        centers.sort((a, b) => a.name.compareTo(b.name));
        break;
      case 3:
        centers.sort((a, b) => b.name.compareTo(a.name));
        break;
      case 4:
        centers.sort((a, b) => a.id.compareTo(b.id));
        break;
      default:
        break;
    }

    if (mounted && !_isDisposed) {
      setState(() {
        filteredCenters = centers;
      });
    }
  }

  Future<void> _showMenuDialog({
    required int centerId,
    required int regionId,
    String title = 'منوها',
  }) async {
    if (_isDisposed || !mounted) return;

    final result = await _menuService.getAccessibleMenus(
      centerId: centerId,
      regionId: regionId,
    );

    if (_isDisposed || !mounted) return;

    if (!result['success']) {
      _errorHandler.handleError(
        context,
        result['error'],
        fallbackMessage: 'خطا در دریافت منوها',
      );
      return;
    }

    final menus = (result['menus'] as List)
        .map((json) => MenuModel.fromJson(json))
        .toList();

    showAccessibleMenuDialog(
      context,
      menuTree: menus,
      title: title,
      onMenuItemSelected: (menu) {
        _navigateToMenu(menu, centerId: centerId, regionId: regionId);
      },
    );
  }

  void _navigateToMenu(
    MenuModel menu, {
    required int centerId,
    required int regionId,
  }) {
    if (_isDisposed || !mounted) return;

    if (!menu.isClickable) {
      _errorHandler.handleError(context, 'این منو لینک قابل کلیک ندارد');
      return;
    }

    final isRegionsMenu =
        menu.url.contains('regions') ||
        menu.url == '/cloud/regions/' ||
        menu.url == 'regions' ||
        menu.id == 12;

    if (isRegionsMenu) {
      _navigateToRegionList();
      return;
    }

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    centerProvider.setCenter(centerId: centerId, regionId: regionId);

    final sidebarProvider = Provider.of<SidebarMenuProvider>(
      context,
      listen: false,
    );
    sidebarProvider.loadMenus(centerId: centerId, regionId: regionId);

    String path = menu.url;
    if (path.startsWith('/')) path = path.substring(1);
    if (path.endsWith('/')) path = path.substring(0, path.length - 1);

    final fullPath = '/$path?center_id=$centerId&region_id=$regionId';

    try {
      context.go(fullPath);
    } catch (e) {
      _errorHandler.handleError(context, 'خطا در ناوبری: ${e.toString()}');
    }
  }

  void _navigateToRegionList() {
    if (_isDisposed || !mounted) return;

    if (widget.isEmbedded) {
      Navigator.pop(context);
      return;
    }
    context.go('/cloud/regions');
  }

  Future<void> _handleEditRegion() async {
    if (_isDisposed || !mounted) return;
    if (!widget.canEdit || region == null) return;

    final result = await showRegionFormDialog(
      context,
      region: region,
      onSuccess: _loadData,
    );
    if (result == true && mounted && !_isDisposed) {
      _loadData();
    }
  }

  Future<void> _handleSetRegionManager() async {
    if (_isDisposed || !mounted || region == null) return;
    if (phdRoomInstitutePeopleEnabled) {
      if (context.read<AuthProvider>().user?.isSuperuser != true) return;
      final result = await showPhdRoomManagerAssignmentDialog(
        context, instituteId: region!.id, instituteName: region!.name,
        currentManagerId: region!.managerId,
      );
      if (result == true && mounted && !_isDisposed) {
        ToastService().showSuccess(context, 'مدیر مؤسسه به‌روزرسانی شد');
        await _loadData();
      }
      return;
    }
    final scope = Provider.of<CenterProvider>(context, listen: false);
    final result = await UserService().getUsers(
      page: 1,
      pageSize: 100,
      centerId: scope.centerId,
      regionId: scope.regionId,
    );
    if (!mounted || result['success'] != true) {
      if (mounted) {
        _errorHandler.handleError(
          context,
          '${result['error'] ?? 'دریافت کاربران مؤسسه ناموفق بود'}',
        );
      }
      return;
    }
    final users = (result['results'] as List? ?? const []).toList();
    if (users.isEmpty) {
      _errorHandler.handleError(
        context,
        'ابتدا حساب مدیر را در همین مؤسسه ایجاد کنید.',
      );
      return;
    }
    final roleResult = await RoleService().getRoles(
      page: 1,
      centerId: scope.centerId,
      regionId: scope.regionId,
      forCenterId: -1,
      forRegionId: region!.id,
    );
    if (!mounted) return;
    if (roleResult['success'] != true) {
      _errorHandler.handleError(
        context,
        '${roleResult['error'] ?? 'دریافت نقش‌های مؤسسه ناموفق بود'}',
      );
      return;
    }
    final managerRoles = (roleResult['results'] as List? ?? const [])
        .whereType<RoleModel>()
        .where((role) => role.isActive && role.code == 'center_admin')
        .toList();
    if (managerRoles.isEmpty) {
      _errorHandler.handleError(
        context,
        'نقش مدیر مؤسسه برای این دامنه آماده نیست. ابتدا نقش center_admin را در سطح همین مؤسسه ایجاد و دسترسی‌های آن را تنظیم کنید.',
      );
      return;
    }
    dynamic selected;
    for (final user in users) {
      if (user.id == region!.managerId) {
        selected = user;
        break;
      }
    }
    RoleModel? selectedRole = managerRoles.first;
    final busy = ValueNotifier<bool>(false);
    final saved = await showAdminDialog<bool>(
      context,
      title: 'مدیر مؤسسه',
      subtitle: 'نقش مدیر مؤسسه به حساب انتخاب‌شده در همین دامنه اعطا می‌شود.',
      icon: Icons.manage_accounts_outlined,
      width: 560,
      height: 440,
      body: StatefulBuilder(
        builder: (context, setLocal) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<dynamic>(
              isExpanded: true,
              initialValue: selected,
              decoration: const InputDecoration(labelText: 'حساب مدیر'),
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
            const SizedBox(height: 16),
            DropdownButtonFormField<RoleModel>(
              isExpanded: true,
              initialValue: selectedRole,
              decoration: const InputDecoration(labelText: 'نقش مدیریتی'),
              items: [
                for (final role in managerRoles)
                  DropdownMenuItem<RoleModel>(
                    value: role,
                    child: Text(role.name),
                  ),
              ],
              onChanged: (value) => setLocal(() => selectedRole = value),
            ),
          ],
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(false),
        ),
        AdminPrimaryButton(
          busy: busy,
          label: 'ذخیره مدیر',
          onPressed: () async {
            if (selected == null || selectedRole == null) return;
            if (selected.nationalId == null ||
                '${selected.nationalId}'.trim().isEmpty) {
              _errorHandler.handleError(
                context,
                'برای انتساب نقش مدیریتی، ابتدا کد ملی حساب را در اطلاعات کاربر ثبت کنید.',
              );
              return;
            }
            busy.value = true;
            final nav = Navigator.of(context, rootNavigator: true);
            try {
              final roleGrant = await UserService().addUserRole(
                selected.nationalId as String,
                selectedRole!.id,
                centerId: scope.centerId,
                regionId: scope.regionId,
              );
              if (roleGrant['success'] != true) {
                _errorHandler.handleError(
                  context,
                  '${roleGrant['error'] ?? 'اعطای نقش مدیر ناموفق بود'}',
                );
                return;
              }
              if (roleGrant['need_selection'] == true) {
                final scopedGrant = await UserService().saveRoleWithCenter(
                  mode: 'region',
                  nationalCode: selected.nationalId as String,
                  roleId: selectedRole!.id,
                  userId: selected.id as int,
                  selectedRegion: region!.id,
                  centerId: scope.centerId,
                  regionId: scope.regionId,
                );
                if (scopedGrant['success'] != true) {
                  _errorHandler.handleError(
                    context,
                    '${scopedGrant['error'] ?? 'اعطای نقش به مؤسسه ناموفق بود'}',
                  );
                  return;
                }
              }
              final response = await _cloudService.setRegionManager(
                regionId: region!.id,
                userId: selected.id as int,
                centerContextId: scope.centerId,
                regionContextId: scope.regionId,
              );
              if (response['success'] == true) {
                nav.pop(true);
              } else {
                _errorHandler.handleError(
                  context,
                  'نقش مدیریتی اعطا شد، اما ثبت مدیر ناموفق بود: ${response['error'] ?? 'خطای نامشخص'}',
                );
              }
            } finally {
              busy.value = false;
            }
          },
        ),
      ],
    );
    if (saved == true && mounted) {
      ToastService().showSuccess(context, 'مدیر مؤسسه به‌روزرسانی شد');
      await _loadData();
    }
  }

  Future<void> _handleDeleteRegion() async {
    if (_isDisposed || !mounted) return;
    if (!widget.canDelete || region == null) return;

    final confirm = await showAdminConfirm(
      context,
      title: 'حذف موسسه',
      message: 'آیا از حذف موسسه «${region!.name}» مطمئن هستید؟',
      confirmLabel: 'حذف',
      danger: true,
      icon: Icons.delete_outline_rounded,
    );

    if (_isDisposed || !mounted) return;
    if (!confirm.confirmed) return;

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);

    final result = await _cloudService.deleteRegion(
      id: region!.id,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    if (_isDisposed || !mounted) return;

    if (result['success']) {
      if (mounted) {
        ToastService().showSuccess(
          context,
          result['message'] ?? 'موسسه با موفقیت حذف شد',
        );
      }
      _loadData();
      widget.onRegionUpdated?.call();
      if (!widget.isEmbedded && mounted) {
        context.go('/cloud/regions/');
      }
    } else {
      if (mounted) {
        _errorHandler.handleError(
          context,
          result['error'],
          fallbackMessage: 'خطا در حذف موسسه',
        );
      }
    }
  }

  @override
  void didUpdateWidget(RegionDetailView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.regionId != widget.regionId && mounted && !_isDisposed) {
      _loadData();
      if (_tabController.index != 0) {
        _tabController.animateTo(0);
      }
    }
  }

  // ============================================================
  // 📌 build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    if (_isDisposed) return const SizedBox.shrink();

    final _theme = Theme.of(context);
    final _padding = responsiveValue<double>(context, xs: 6.4, lg: 9.6) ?? 8.0;
    final _isDesktop = MediaQuery.sizeOf(context).width >= 992;

    // ✅ اگر Permissions در حال بارگذاری است
    if (_permissionProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // ✅ اگر دسترسی View نداشته باشد
    if (!_canView) {
      return Center(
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
              style: _theme.textTheme.titleMedium?.copyWith(
                color: context.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null || region == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 48,
              color: AcnooAppColors.kError,
            ),
            const SizedBox(height: 16),
            Text(
              _error ?? 'خطا در بارگذاری',
              style: _theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadData,
              child: const Text('تلاش مجدد'),
            ),
          ],
        ),
      );
    }

    final content = Column(
      children: [
        Topbar(
          scaffoldKey: widget.scaffoldKey ?? GlobalKey<ScaffoldState>(),
          showDesktop: _isDesktop,
          onMenuTap: widget.onOpenInstitutions,
          filterId: _filterId,
          onFilterChange: (value) {
            if (value != null && mounted && !_isDisposed) {
              setState(() => _filterId = value);
              _applyFilters();
            }
          },
          onSearchChanged: (value) {
            if (mounted && !_isDisposed) {
              setState(() => _searchQuery = value);
              _applyFilters();
            }
          },
          statusFilter: _statusFilter,
          onStatusFilterChange: (value) {
            if (mounted && !_isDisposed) {
              setState(() => _statusFilter = value);
              _applyFilters();
            }
          },
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
          child: Container(
            height: 44,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: context.scaffoldBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: context.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              indicator: BoxDecoration(
                color: context.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              labelColor: Colors.white,
              unselectedLabelColor: context.onSurfaceVariant,
              labelStyle: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
              unselectedLabelStyle: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
              tabs: const [
                Tab(text: 'مراکز موسسه'),
                Tab(text: 'مشخصات'),
              ],
            ),
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildCentersTab(_theme, _padding),
              _buildInfoTab(_theme, _padding),
            ],
          ),
        ),
      ],
    );

    if (widget.isEmbedded) {
      return content;
    }

    return Scaffold(
      backgroundColor: _theme.colorScheme.surface,
      body: Column(
        children: [
          Container(
            color: _theme.colorScheme.surface,
            padding: EdgeInsets.symmetric(
              horizontal: _padding,
              vertical: _padding / 2,
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    region!.name,
                    style: _theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _loadData,
                  icon: const Icon(Icons.refresh_rounded),
                  tooltip: 'بارگذاری مجدد',
                ),
              ],
            ),
          ),
          Expanded(child: content),
        ],
      ),
    );
  }

  Widget _buildCentersTab(ThemeData theme, double padding) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              // دسترسی موسسه (بدون سایدبار راست) هم باید بتواند مرکز بسازد.
              if (widget.canAddCenter)
                FilledButton.icon(
                  onPressed: () async {
                    if (_isDisposed || !mounted) return;
                    final result = await showCenterFormDialog(
                      context,
                      regionId: widget.regionId,
                      regionName: region!.name,
                      onSuccess: _loadData,
                    );
                    if (result == true && mounted && !_isDisposed) {
                      _loadData();
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: context.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.add_business_rounded, size: 18),
                  label: const Text(
                    'ایجاد مرکز جدید',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: context.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${filteredCenters.length} مرکز',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: context.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: filteredCenters.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.search_off_rounded,
                        size: 64,
                        color: theme.colorScheme.onTertiaryContainer
                            .withOpacity(0.3),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _searchQuery.isEmpty
                            ? _statusFilter == 'active'
                                  ? 'هیچ مرکز فعالی در این موسسه وجود ندارد'
                                  : _statusFilter == 'inactive'
                                  ? 'هیچ مرکز غیرفعالی در این موسسه وجود ندارد'
                                  : 'هیچ مرکزی در این موسسه وجود ندارد'
                            : 'نتیجه‌ای یافت نشد',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      if (_searchQuery.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            'با عبارت "$_searchQuery" مرکزی یافت نشد',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: theme.colorScheme.onSurface.withOpacity(
                                0.55,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                )
              : _buildCentersList(theme, padding),
        ),
      ],
    );
  }

  Widget _buildCentersList(ThemeData theme, double padding) {
    return GridView.builder(
      padding: EdgeInsets.all(padding * 1.5),
      shrinkWrap: true,
      primary: false,
      physics: const BouncingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 320,
        mainAxisExtent: 420,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
      ),
      itemCount: filteredCenters.length,
      itemBuilder: (context, index) {
        final center = filteredCenters[index];
        return VerticalRegionCard(
          center: center,
          regionId: widget.regionId,
          regionName: region!.name,
          onTap: () {
            _navigateToCenterDashboard(center.id, regionId: -1);
          },
          onViewTap: () {
            _navigateToCenterDashboard(center.id, regionId: -1);
          },
          onModulesTap: () {
            _showMenuDialog(
              centerId: center.id,
              regionId: -1,
              title: 'امکانات مرکز ${center.name}',
            );
          },
          onMenuTap: () {
            _showMenuDialog(
              centerId: center.id,
              regionId: -1,
              title: 'منوهای ${center.name}',
            );
          },
          onRefresh: _loadData,
          canEdit: widget.canEdit,
          canDelete: widget.canDelete,
        );
      },
    );
  }

  Widget _buildInfoTab(ThemeData theme, double padding) {
    if (region == null) {
      return const Center(child: Text('اطلاعات موسسه در دسترس نیست'));
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(padding * 1.5),
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.colorScheme.outline.withValues(alpha: 0.2),
          ),
        ),
        child: ResponsiveGridRow(
          children: [
            ResponsiveGridCol(
              md: 4,
              child: Padding(
                padding: EdgeInsets.all(padding * 2.5),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: () => _navigateToRegionDashboard(region!.id),
                        child: _buildRegionImage(theme),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            ResponsiveGridCol(
              md: 8,
              child: Padding(
                padding:
                    responsiveValue<EdgeInsetsGeometry>(
                      context,
                      xs: EdgeInsets.symmetric(horizontal: padding * 2.5),
                      md: EdgeInsetsDirectional.only(
                        start: 24,
                        top: padding * 2.5,
                        end: padding * 2.5,
                        bottom: padding * 2.5,
                      ),
                    ) ??
                    EdgeInsets.all(padding * 2.5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: MouseRegion(
                            cursor: SystemMouseCursors.click,
                            onEnter: (_) {
                              if (mounted && !_isDisposed) {
                                setState(() => _isRegionNameHovered = true);
                              }
                            },
                            onExit: (_) {
                              if (mounted && !_isDisposed) {
                                setState(() => _isRegionNameHovered = false);
                              }
                            },
                            child: GestureDetector(
                              onTap: () =>
                                  _navigateToRegionDashboard(region!.id),
                              child: Text(
                                region!.name,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 22,
                                  color: _isRegionNameHovered
                                      ? theme.colorScheme.primary
                                      : Colors.black,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (widget.canEdit || widget.canDelete)
                          _buildInfoTabMoreButton(theme),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _infoRow(
                      theme: theme,
                      icon: Icons.description_outlined,
                      label: 'توضیحات',
                      value: region!.description,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _infoRow(
                            theme: theme,
                            icon: Icons.person_outline,
                            label: 'مدیر',
                            value:
                                (region!.managerName != null &&
                                    region!.managerName!.isNotEmpty)
                                ? region!.managerName!
                                : '—',
                          ),
                        ),
                        if (phdRoomInstitutePeopleEnabled
                            ? context.watch<AuthProvider>().user?.isSuperuser == true
                            : widget.hasFullAccess || widget.canEdit)
                          TextButton.icon(
                            onPressed: _handleSetRegionManager,
                            icon: const Icon(
                              Icons.manage_accounts_outlined,
                              size: 18,
                            ),
                            label: const Text('تغییر'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _infoRow(
                      theme: theme,
                      icon: Icons.location_on_outlined,
                      label: 'آدرس',
                      value: region!.address,
                    ),
                    const SizedBox(height: 10),
                    _infoRow(
                      theme: theme,
                      icon: Icons.business_outlined,
                      label: 'تعداد مراکز',
                      value: '${allCenters.length} مرکز',
                    ),
                    const SizedBox(height: 10),
                    _infoRow(
                      theme: theme,
                      icon: Icons.check_circle_outline,
                      label: 'مراکز فعال',
                      value:
                          '${allCenters.where((c) => c.isActive).length} مرکز',
                      valueColor: AcnooAppColors.kSuccess,
                    ),
                    const SizedBox(height: 10),
                    _infoRow(
                      theme: theme,
                      icon: Icons.cancel_outlined,
                      label: 'مراکز غیرفعال',
                      value:
                          '${allCenters.where((c) => !c.isActive).length} مرکز',
                      valueColor: allCenters.any((c) => !c.isActive)
                          ? AcnooAppColors.kError
                          : null,
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: region!.isActive
                            ? AcnooAppColors.kSuccess.withOpacity(0.12)
                            : AcnooAppColors.kError.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: region!.isActive
                                  ? AcnooAppColors.kSuccess
                                  : AcnooAppColors.kError,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            region!.isActive ? 'فعال' : 'غیرفعال',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: region!.isActive
                                  ? AcnooAppColors.kSuccess
                                  : AcnooAppColors.kError,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      children: [
                        _menuButton(
                          label: 'منوهای ${region!.name}',
                          onTap: () {
                            _showMenuDialog(
                              centerId: -1,
                              regionId: widget.regionId,
                              title: 'منوهای ${region!.name}',
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRegionImage(ThemeData theme) {
    final hasImage = region!.logoUrl != null && region!.logoUrl!.isNotEmpty;

    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            height: double.infinity,
            color: theme.colorScheme.primaryContainer,
            child: hasImage
                ? AnimageWidget(
                    imagePath: region!.logoUrl,
                    fit: BoxFit.contain,
                    width: double.infinity,
                    height: double.infinity,
                  )
                : Icon(
                    Icons.map_outlined,
                    size: 72,
                    color: theme.colorScheme.primary.withValues(alpha: 0.6),
                  ),
          ),
        ),
        if (!region!.isActive)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Text(
                    'غیرفعال',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildInfoTabMoreButton(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0),
        borderRadius: BorderRadius.circular(6),
      ),
      child: PopupMenuButton<String>(
        tooltip: 'عملیات',
        color: theme.colorScheme.primaryContainer,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        icon: const Icon(
          Icons.more_vert_rounded,
          color: Colors.black,
          size: 24,
        ),
        offset: const Offset(0, 4),
        onSelected: (value) {
          if (value == 'edit') _handleEditRegion();
          if (value == 'delete') _handleDeleteRegion();
        },
        itemBuilder: (context) => [
          if (widget.canEdit)
            PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.edit_rounded,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'ویرایش',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          if (widget.canDelete)
            PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AcnooAppColors.kError.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.delete_rounded,
                      size: 18,
                      color: AcnooAppColors.kError,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'حذف',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: AcnooAppColors.kError,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _infoRow({
    required ThemeData theme,
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: theme.colorScheme.primary.withValues(alpha: 0.7),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: valueColor ?? theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuButton({
    required VoidCallback onTap,
    String label = 'منوهای موسسه',
  }) {
    final Color _menuColor = context.viewColor;

    return SizedBox(
      height: 38,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.menu_outlined, size: 16),
        label: Text(label),
        style:
            OutlinedButton.styleFrom(
              side: BorderSide(color: _menuColor, width: 1.5),
              backgroundColor: Colors.transparent,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ).copyWith(
              foregroundColor: WidgetStateProperty.resolveWith<Color>((states) {
                if (states.contains(WidgetState.hovered)) {
                  return _menuColor;
                }
                return Colors.white;
              }),
              backgroundColor: WidgetStateProperty.resolveWith<Color?>(((
                states,
              ) {
                if (states.contains(WidgetState.hovered)) {
                  return Colors.transparent;
                }
                return _menuColor;
              })),
            ),
      ),
    );
  }
}
