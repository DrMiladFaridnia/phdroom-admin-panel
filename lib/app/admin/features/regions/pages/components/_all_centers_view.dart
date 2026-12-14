// lib/app/pages/regions/components/_all_centers_view.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:responsive_grid/responsive_grid.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/cloud_service.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/models/center_model.dart';
import 'package:smart_admin_app/app/admin/features/regions/pages/region_cards/_vertical_region_card.dart';
import 'package:smart_admin_app/app/admin/features/regions/pages/components/_topbar.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_admin_app/shared/_host/app/providers/sidebar_menu_provider.dart';

class AllCentersView extends StatefulWidget {
  const AllCentersView({
    super.key,
    this.onBack,
    this.canEdit = false,
    this.canDelete = false,
    this.onOpenInstitutions,
  });

  final VoidCallback? onBack;
  final bool canEdit;
  final bool canDelete;
  final VoidCallback? onOpenInstitutions;

  @override
  State<AllCentersView> createState() => _AllCentersViewState();
}

class _AllCentersViewState extends State<AllCentersView> {
  final CloudService _cloudService = CloudService();
  List<CenterModel> allCenters = [];
  List<CenterModel> filteredCenters = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;

  int _filterId = 1;
  String _searchQuery = '';

  // ===== متغیرهای صفحه‌بندی =====
  int _currentPage = 1;
  int _totalPages = 1;
  bool _hasMore = true;

  // ===== کنترلر اسکرول =====
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
    _loadAllCenters();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  // ============================================================
  // 📌 تشخیص اسکرول به انتهای لیست
  // ============================================================
  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMoreCenters();
    }
  }

  Future<void> _loadAllCenters() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _currentPage = 1;
      allCenters.clear();
    });

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final result = await _cloudService.getCenters(
      page: _currentPage,
      name: _searchQuery,
      centerId: centerProvider.centerId,
      regionContextId: centerProvider.regionId,
    );

    if (result['success']) {
      setState(() {
        allCenters = result['results'];
        _totalPages = result['totalPages'] ?? 1;
        _hasMore = _currentPage < _totalPages;
        _applyFilters();
        _isLoading = false;
      });
    } else {
      setState(() {
        _error = result['error'] ?? 'خطا در دریافت مراکز';
        _isLoading = false;
      });
    }
  }

  // ============================================================
  // 📌 بارگذاری صفحه بعدی (Infinite Scroll)
  // ============================================================
  Future<void> _loadMoreCenters() async {
    if (_isLoadingMore || !_hasMore || _isLoading) return;
    if (_searchQuery.isNotEmpty) return; // در حالت جستجو، صفحه‌بندی غیرفعال

    setState(() {
      _isLoadingMore = true;
    });

    final nextPage = _currentPage + 1;
    if (nextPage > _totalPages) {
      setState(() {
        _isLoadingMore = false;
        _hasMore = false;
      });
      return;
    }

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final result = await _cloudService.getCenters(
      page: nextPage,
      name: _searchQuery,
      centerId: centerProvider.centerId,
      regionContextId: centerProvider.regionId,
    );

    if (result['success']) {
      final newCenters = result['results'] as List<CenterModel>;
      setState(() {
        _currentPage = nextPage;
        allCenters.addAll(newCenters);
        _totalPages = result['totalPages'] ?? 1;
        _hasMore = _currentPage < _totalPages;
        _applyFilters();
        _isLoadingMore = false;
      });
    } else {
      setState(() {
        _isLoadingMore = false;
        _error = result['error'] ?? 'خطا در بارگذاری بیشتر';
      });
    }
  }

  void _applyFilters() {
    List<CenterModel> centers = List.from(allCenters);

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

    setState(() {
      filteredCenters = centers;
    });
  }

  void _showMenuDialog({required int centerId, String title = 'منوها'}) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'منوهای مرکز ${allCenters.firstWhere((c) => c.id == centerId).name}',
        ),
        backgroundColor: AcnooAppColors.kInfo,
      ),
    );
  }

  void _navigateToCenterDetail(CenterModel center) {
    // ✅ رفتن به داشبورد با centerId و regionId = -1
    _navigateToCenterDashboard(center.id, regionId: -1);
  }

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);
    final _padding = responsiveValue<double>(context, xs: 6.4, lg: 9.6);
    final _isDesktop = MediaQuery.sizeOf(context).width >= 992;

    if (_isLoading && allCenters.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && allCenters.isEmpty) {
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
            Text(_error!, style: _theme.textTheme.titleMedium),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadAllCenters,
              child: const Text('تلاش مجدد'),
            ),
          ],
        ),
      );
    }

    final content = Column(
      children: [
        Topbar(
          scaffoldKey: GlobalKey<ScaffoldState>(),
          showDesktop: _isDesktop,
          onMenuTap: widget.onOpenInstitutions,
          filterId: _filterId,
          onFilterChange: (value) {
            if (value != null) {
              setState(() => _filterId = value);
              _applyFilters();
            }
          },
          onSearchChanged: (value) {
            setState(() {
              _searchQuery = value;
              _currentPage = 1;
              _hasMore = true;
            });
            // در حالت جستجو، همه را از ابتدا بارگذاری می‌کنیم
            _loadAllCenters();
          },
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
                        color: _theme.colorScheme.onTertiaryContainer
                            .withOpacity(0.3),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _searchQuery.isEmpty
                            ? 'هیچ مرکزی یافت نشد'
                            : 'نتیجه‌ای یافت نشد',
                        style: _theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: _theme.colorScheme.onSurface,
                        ),
                      ),
                      if (_searchQuery.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            'با عبارت "$_searchQuery" مرکزی یافت نشد',
                            style: _theme.textTheme.bodyLarge?.copyWith(
                              color: _theme.colorScheme.onSurface.withOpacity(
                                0.55,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                )
              : _buildCentersList(_theme, _padding),
        ),
        // ===== نشانگر بارگذاری بیشتر (در انتهای لیست) =====
        if (_isLoadingMore)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(
              child: SizedBox(
                height: 40,
                width: 40,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
      ],
    );

    return ClipRRect(borderRadius: BorderRadius.circular(12), child: content);
  }

  // lib/app/pages/regions/components/_all_centers_view.dart

  // ============================================================
  // 📌 متد ناوبری به داشبورد (بدون نمایش در URL)
  // ============================================================
  void _navigateToCenterDashboard(int centerId, {int regionId = -1}) {
    // تنظیم center_id و region_id در Provider
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    centerProvider.setCenter(centerId: centerId, regionId: regionId);

    // بارگذاری مجدد منوهای سایدبار با مرکز جدید
    final sidebarProvider = Provider.of<SidebarMenuProvider>(
      context,
      listen: false,
    );
    sidebarProvider.loadMenus(centerId: centerId, regionId: regionId);

    // ✅ ریدایرکت به صفحه داشبورد با GoRouter
    GoRouter.of(context).go('/dashboard');
  }

  Widget _buildCentersList(ThemeData theme, double padding) {
    return GridView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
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
          regionId: center.regionId ?? -1,
          regionName: center.regionName ?? 'موسسه',
          onTap: () {
            // ✅ کلیک روی کارت -> رفتن به داشبورد با regionId = -1
            _navigateToCenterDashboard(center.id, regionId: -1);
          },
          onViewTap: () {
            // ✅ کلیک روی دکمه مشاهده -> رفتن به داشبورد با regionId = -1
            _navigateToCenterDashboard(center.id, regionId: -1);
          },
          onModulesTap: () {
            _showMenuDialog(centerId: center.id);
          },
          onMenuTap: () {
            _showMenuDialog(
              centerId: center.id,
              title: 'منوهای مرکز ${center.name}',
            );
          },
          onRefresh: _loadAllCenters,
          canEdit: widget.canEdit,
          canDelete: widget.canDelete,
        );
      },
    );
  }

  // ============================================================
  // 📌 ویجت نمایش بارگذاری بیشتر
  // ============================================================
  Widget _buildLoadMoreIndicator(ThemeData theme) {
    return Container(
      height: 80,
      alignment: Alignment.center,
      child: _isLoadingMore
          ? const SizedBox(
              height: 30,
              width: 30,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(
              _hasMore ? 'بارگذاری بیشتر...' : 'همه مراکز بارگذاری شدند',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onTertiaryContainer,
              ),
            ),
    );
  }
}
