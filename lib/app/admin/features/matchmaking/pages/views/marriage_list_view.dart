// lib/app/pages/matchmaking/views/marriage_list_view.dart
//
// لیست «ازدواج‌کرده‌ها» (پرونده‌های زوج) — گیت دسترسی + اتصال اکشن‌ها.
// بدون Scaffold تو در تو (شل خودش Scaffold دارد) — وگرنه روی وب بدنه
// سایز نمی‌گیرد و hit-test با صفحهٔ سفید می‌ترکد.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/views/marriage_files_list_view.dart';

class MarriageListView extends StatefulWidget {
  const MarriageListView({super.key});

  @override
  State<MarriageListView> createState() => _MarriageListViewState();
}

class _MarriageListViewState extends State<MarriageListView> {
  bool _isDisposed = false;
  bool _permissionLoadStarted = false;

  late PermissionCacheProvider _permissionProvider;

  bool get _canView {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canView('/matchmaking/marriages');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _permissionProvider = PermissionCacheProvider.of(context);
    if (!_permissionProvider.isLoaded && !_permissionLoadStarted) {
      _permissionLoadStarted = true;
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _loadPermissionsScoped());
    }
  }

  /// دسترسی‌ها را با دامنهٔ واقعی مرکز بخوان — (-1,-1) باعث ۴۰۳ و اسپینر می‌شود.
  Future<void> _loadPermissionsScoped() async {
    if (_isDisposed || !mounted) return;
    final scopeReady = await waitForConcreteCenterScope(context);
    if (_isDisposed || !mounted) return;
    if (!scopeReady) {
      _permissionLoadStarted = false;
      if (mounted) setState(() {});
      return;
    }
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    await _permissionProvider.loadPermissions(
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  void _openFamilyDashboard(int marriageId) {
    if (_isDisposed || !mounted) return;
    context.push('/matchmaking/marriages/$marriageId');
  }

  /// بدنهٔ شل را پر کن — بدون Scaffold تو در تو.
  Widget _shellBody(Widget child) {
    return Material(
      color: context.scaffoldBackground,
      child: SizedBox.expand(child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isDisposed) return const SizedBox.shrink();

    if (_permissionProvider.isLoading ||
        (!_permissionProvider.isLoaded && _permissionLoadStarted)) {
      return _shellBody(
        const Center(child: CircularProgressIndicator()),
      );
    }

    if (!_permissionProvider.isLoaded) {
      return _shellBody(
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.warning_amber_rounded, size: 64, color: context.error),
              const SizedBox(height: 16),
              Text(
                'دسترسی‌ها بارگذاری نشد',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(color: context.error),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () {
                  _permissionLoadStarted = true;
                  _loadPermissionsScoped();
                },
                child: const Text('تلاش مجدد'),
              ),
            ],
          ),
        ),
      );
    }

    if (!_canView) {
      return _shellBody(
        Center(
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

    return MarriageFilesListView(onMarriageTap: _openFamilyDashboard);
  }
}
