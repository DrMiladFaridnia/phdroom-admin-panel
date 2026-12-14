// lib/app/pages/centers/center_list_view.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/cloud_service.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/_host/app/models/center_model.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';

class CenterListView extends StatefulWidget {
  const CenterListView({super.key});

  @override
  State<CenterListView> createState() => _CenterListViewState();
}

class _CenterListViewState extends State<CenterListView> {
  final CloudService _cloudService = CloudService();
  List<CenterModel> _centers = [];
  bool _isLoading = true;
  String? _error;
  int _currentPage = 1;
  int _totalPages = 1;
  String _searchQuery = '';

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

  @override
  void initState() {
    super.initState();
    _loadCenters();
  }

  Future<void> _loadCenters() async {
    setState(() {
      _isLoading = true;
      _error = null;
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
        _centers = result['results'];
        _totalPages = result['totalPages'] ?? 1;
        _isLoading = false;
      });
    } else {
      setState(() {
        _error = result['error'] ?? 'خطا در دریافت مراکز';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);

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
        ),
      );
    }

    return Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'جستجوی مرکز...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: _theme.colorScheme.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: _theme.colorScheme.primary),
                ),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                  _currentPage = 1;
                });
                _loadCenters();
              },
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 48,
                          color: AcnooAppColors.kError,
                        ),
                        const SizedBox(height: 16),
                        Text(_error!),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadCenters,
                          child: const Text('تلاش مجدد'),
                        ),
                      ],
                    ),
                  )
                : _centers.isEmpty
                ? Center(
                    child: Text(
                      'هیچ مرکزی یافت نشد',
                      style: _theme.textTheme.titleMedium?.copyWith(
                        color: _theme.colorScheme.onTertiary,
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: _centers.length,
                    itemBuilder: (context, index) {
                      final center = _centers[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: ListTile(
                          leading: center.logoUrl != null
                              ? CachedNetImage(
                                  center.logoUrl!,
                                  width: 50,
                                  height: 50,
                                  fit: BoxFit.cover,
                                )
                              : const Icon(Icons.business, size: 50),
                          title: Text(center.name),
                          subtitle: Text(
                            center.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Chip(
                            label: Text(
                              center.isActive ? 'فعال' : 'غیرفعال',
                              style: TextStyle(
                                color: center.isActive
                                    ? AcnooAppColors.kSuccess
                                    : AcnooAppColors.kError,
                              ),
                            ),
                            backgroundColor: center.isActive
                                ? AcnooAppColors.kSuccess.withOpacity(0.1)
                                : AcnooAppColors.kError.withOpacity(0.1),
                          ),
                          onTap: () {
                            // هدایت به صفحه جزئیات مرکز
                          },
                        ),
                      );
                    },
                  ),
          ),
          if (_totalPages > 1)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: _currentPage > 1
                        ? () {
                            setState(() => _currentPage--);
                            _loadCenters();
                          }
                        : null,
                    icon: const Icon(Icons.arrow_back),
                  ),
                  Text('صفحه $_currentPage از $_totalPages'),
                  IconButton(
                    onPressed: _currentPage < _totalPages
                        ? () {
                            setState(() => _currentPage++);
                            _loadCenters();
                          }
                        : null,
                    icon: const Icon(Icons.arrow_forward),
                  ),
                ],
              ),
            ),
        ],
    );
  }
}
