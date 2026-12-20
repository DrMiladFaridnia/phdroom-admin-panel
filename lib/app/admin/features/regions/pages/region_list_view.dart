// lib/app/pages/regions/region_list_view.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:responsive_grid/responsive_grid.dart';
import 'package:smart_admin_app/shared/_host/app/core/helpers/helpers.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/menu_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/region_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/_host/app/providers/sidebar_menu_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/cloud_service.dart';
import 'package:smart_admin_app/app/services/services/error_handler.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/regions/pages/components/_all_centers_view.dart';
import 'package:smart_admin_app/app/admin/features/regions/pages/components/_center_form_dialog.dart';
import 'package:smart_admin_app/app/admin/features/regions/pages/components/_components.dart' as comp;
import 'package:smart_admin_app/app/admin/features/regions/pages/components/_region_form_dialog.dart';
import 'package:smart_admin_app/app/admin/features/regions/pages/region_detail_view.dart';
import 'package:go_router/go_router.dart';

class RegionListView extends StatefulWidget {
  const RegionListView({super.key});

  @override
  State<RegionListView> createState() => _RegionListViewState();
}

class _RegionListViewState extends State<RegionListView> {
  final scaffoldKey = GlobalKey<ScaffoldState>();
  late final scrollController = ScrollController();

  final CloudService _cloudService = CloudService();
  final ErrorHandler _errorHandler = ErrorHandler();

  List<RegionModel> _regions = [];
  bool _isLoading = true;
  String? _error;

  static const int ALL_CENTERS_MODE = -2;
  int selectedRegionId = -1;
  int currentPage = 1;
  int totalPages = 1;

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

  bool get _canAdd {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canAdd('/cloud/regions');
  }

  bool get _canEdit {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canEdit('/cloud/regions');
  }

  bool get _canDelete {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canDelete('/cloud/regions');
  }

  bool get _hasFullAccess {
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    return centerProvider.centerId == -1 && centerProvider.regionId == 0;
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
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_isDisposed && mounted && !_isInitialized) {
        _isInitialized = true;
        _loadRegions();
      }
    });
  }

  @override
  void dispose() {
    _isDisposed = true;
    scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadRegions() async {
    if (_isDisposed || !mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final result = await _cloudService.getRegions(
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    if (_isDisposed || !mounted) return;

    if (result['success']) {
      setState(() {
        _regions = result['results'];
        totalPages = result['totalPages'] ?? 1;
        if (selectedRegionId != ALL_CENTERS_MODE &&
            _regions.isNotEmpty &&
            !_regions.any((r) => r.id == selectedRegionId)) {
          selectedRegionId = _regions.first.id;
        }
        _isLoading = false;
      });
    } else {
      final status = result['statusCode'];
      final raw = result['error'];
      final text = raw is String
          ? raw
          : (raw?.toString() ?? 'خطا در دریافت مؤسسه‌ها');
      final message = status == 403
          ? 'دسترسی این بخش برای نقش شما فعال نیست.'
          : text;
      _errorHandler.handleError(
        context,
        message,
          fallbackMessage: 'خطا در دریافت مؤسسه‌ها',
      );
      setState(() {
        _error = message;
        _isLoading = false;
      });
    }
  }

  RegionModel? get _selectedRegion {
    if (selectedRegionId == ALL_CENTERS_MODE) {
      return null;
    }
    try {
      return _regions.firstWhere((r) => r.id == selectedRegionId);
    } catch (_) {
      return _regions.isNotEmpty ? _regions.first : null;
    }
  }

  Future<void> _showAddRegionDialog() async {
    if (_isDisposed || !mounted) return;

    final success = await showRegionFormDialog(
      context,
      onSuccess: _loadRegions,
    );

    if (_isDisposed || !mounted) return;

    if (success == true) {
      await _loadRegions();
      if (_regions.isNotEmpty) {
        setState(() {
          selectedRegionId = _regions.first.id;
        });
      }
    }
  }

  void _onViewAllCenters() {
    if (_isDisposed || !mounted) return;

    if (!_hasFullAccess) {
      _errorHandler.handleError(
        context,
        'شما دسترسی مشاهده همه مراکز را ندارید.',
      );
      return;
    }

    if (selectedRegionId == ALL_CENTERS_MODE) {
      setState(() {
        selectedRegionId = _regions.isNotEmpty ? _regions.first.id : -1;
      });
      return;
    }

    setState(() {
      selectedRegionId = ALL_CENTERS_MODE;
      currentPage = 1;
    });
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
      _loadRegions();
      ToastService().showSuccess(context, 'فهرست مؤسسه‌ها به‌روز شد');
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

  Future<void> _onCreateCenter() async {
    if (_isDisposed || !mounted) return;
    // ایجاد مرکز برای دسترسی موسسه هم مجاز است؛ فقط ساخت موسسهٔ جدید
    // به دسترسی سراسری (hasFullAccess) نیاز دارد.
    if (!_canAdd) return;

    final region = _selectedRegion;
    if (region == null) return;

    await showCenterFormDialog(
      context,
      regionId: region.id,
      regionName: region.name,
      onSuccess: () {
        _loadRegions();
      },
    );
  }

  /// فهرست موسسه‌ها. دکمهٔ همبرگر قبلاً `openDrawer` اسکفلدِ تودرتو را
  /// صدا می‌زد؛ آن دراور یا اصلاً ساخته نمی‌شد (غیر از دامنهٔ سراسری) یا
  /// با تاریخچهٔ محلیِ مسیرِ شل همان لحظه بسته می‌شد و لمس بی‌اثر می‌ماند.
  void _openInstitutionsPanel() {
    if (_isDisposed || !mounted) return;

    showGeneralDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      barrierLabel: 'بستن فهرست موسسه‌ها',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        void close() {
          Navigator.of(dialogContext).pop();
        }

        final media = MediaQuery.sizeOf(dialogContext);
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Material(
              color: Theme.of(dialogContext).colorScheme.surface,
              elevation: 16,
              child: SizedBox(
                width: media.width < 360 ? media.width * 0.88 : 320,
                height: media.height,
                child: SafeArea(
                  child: Column(
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: IconButton(
                          onPressed: close,
                          tooltip: 'بستن',
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          child: _institutionsSidebar(onClose: close),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      },
    );
  }

  Widget _institutionsSidebar({VoidCallback? onClose}) {
    void closeThen(VoidCallback action) {
      onClose?.call();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _isDisposed) return;
        action();
      });
    }

    return comp.FilterSidebar(
      regions: _regions,
      selectedRegionId: selectedRegionId,
      isLoading: _isLoading,
      onRegionSelected: (id) {
        if (mounted && !_isDisposed) {
          setState(() {
            selectedRegionId =
                id ?? (_regions.isNotEmpty ? _regions.first.id : -1);
            currentPage = 1;
          });
        }
        onClose?.call();
      },
      onAddRegion: (_canAdd && _hasFullAccess)
          ? () => closeThen(() {
              _showAddRegionDialog();
            })
          : null,
      canAdd: _canAdd && _hasFullAccess,
      onViewAllCenters: _hasFullAccess
          ? () => closeThen(_onViewAllCenters)
          : null,
      onCreateCenter: (_canAdd && _hasFullAccess)
          ? () => closeThen(() {
              _onCreateCenter();
            })
          : null,
    );
  }

  // ============================================================
  // 📌 build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    if (_isDisposed) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final mqSize = MediaQuery.sizeOf(context);
    final isDesktop = mqSize.width >= 992;

    final padding = responsiveValue<double>(
      context,
      xs: 16,
      md: isDesktop ? 24 : 16,
      lg: 24,
    );

    // ✅ اگر Permissions در حال بارگذاری است
    if (_permissionProvider.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // ✅ اگر دسترسی View نداشته باشد
    if (!_canView) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.shield_rounded,
                size: 64,
                color: AcnooAppColors.kNeutral400,
              ),
              const SizedBox(height: 16),
              Text(
                'شما دسترسی لازم برای مشاهدهٔ این بخش را ندارید.',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: AcnooAppColors.kNeutral500,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 64,
                color: AcnooAppColors.kError,
              ),
              const SizedBox(height: 16),
              Text(_error!, style: theme.textTheme.titleMedium),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadRegions,
                child: const Text('تلاش مجدد'),
              ),
            ],
          ),
        ),
      );
    }

    final bool showSidebar = _hasFullAccess && _regions.isNotEmpty;
    final bool isAllCentersMode = selectedRegionId == ALL_CENTERS_MODE;
    void closeDrawer() => scaffoldKey.currentState?.closeDrawer();

    final contentPanel = Container(
      decoration: AdminTokens.surface(context, radius: AdminTokens.radiusLg),
      clipBehavior: Clip.antiAlias,
      child: isAllCentersMode
          ? AllCentersView(
              onBack: () {
                if (mounted && !_isDisposed) {
                  setState(() {
                    selectedRegionId =
                        _regions.isNotEmpty ? _regions.first.id : -1;
                  });
                }
              },
              canEdit: _canEdit,
              canDelete: _canDelete,
              onOpenInstitutions: _openInstitutionsPanel,
            )
          : _selectedRegion != null
              ? RegionDetailView(
                  regionId: _selectedRegion!.id,
                  isEmbedded: true,
                  onRegionUpdated: _loadRegions,
                  canEdit: _canEdit,
                  canDelete: _canDelete,
                  scaffoldKey: scaffoldKey,
                  hasFullAccess: _hasFullAccess,
                  canAddCenter: _canAdd,
                  onOpenInstitutions: _openInstitutionsPanel,
                )
              : Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.map_outlined,
                        size: 64,
                        color: context.onSurfaceVariant,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'هیچ موسسه‌ای یافت نشد',
                        style: AdminText.ts(
                          15,
                          FontWeight.w700,
                          context.onSurfaceVariant,
                        ),
                      ),
                      if (_canAdd && _hasFullAccess) ...[
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _showAddRegionDialog,
                          icon: const Icon(Icons.add_location_alt_outlined),
                      label: const Text('ایجاد مؤسسه جدید'),
                        ),
                      ],
                    ],
                  ),
                ),
    );

    return Scaffold(
      key: scaffoldKey,
      backgroundColor: context.scaffoldBackground,
      drawer: !isDesktop && _regions.isNotEmpty
          ? Drawer(
              backgroundColor: context.scaffoldBackground,
              child: SafeArea(
                child: Column(
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: IconButton(
                        onPressed: closeDrawer,
                        icon: const Icon(Icons.close_rounded),
                        tooltip: 'بستن',
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        child: _institutionsSidebar(onClose: closeDrawer),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
      bottomNavigationBar: !isDesktop &&
              _canAdd &&
              !isAllCentersMode &&
              _selectedRegion != null
          ? Material(
              color: context.scaffoldBackground,
              elevation: 8,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: FilledButton.icon(
                    onPressed: _onCreateCenter,
                    icon: const Icon(Icons.add_business_rounded, size: 18),
                    label: const Text('ایجاد مرکز جدید'),
                    style: FilledButton.styleFrom(
                      backgroundColor: context.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ),
            )
          : null,
      body: Padding(
        padding: EdgeInsets.all(padding / 2),
        child: isDesktop
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showSidebar) ...[
                    SizedBox(
                      width: 280,
                      child: SingleChildScrollView(
                        child: _institutionsSidebar(),
                      ),
                    ),
                    SizedBox(width: padding / 2),
                  ],
                  Expanded(child: contentPanel),
                ],
              )
            : contentPanel,
      ),
    );
  }
}
