// lib/app/pages/matchmaking/views/case_list_view.dart
//
// لیست پرونده‌های همسان‌گزینی
// این صفحه از کامپوننت مشترک CaseFilesListView (طراحی کاستومر) استفاده می‌کند
// و فقط گیت دسترسی (Permission) و اتصال اکشن‌ها را مدیریت می‌کند.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/views/case_files_list_view.dart';

class CaseListView extends StatefulWidget {
  const CaseListView({super.key});

  @override
  State<CaseListView> createState() => _CaseListViewState();
}

class _CaseListViewState extends State<CaseListView> {
  bool _isDisposed = false;

  // ============================================================
  // 📌 Permission Provider
  // ============================================================

  late PermissionCacheProvider _permissionProvider;

  bool get _canView {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canView('/matchmaking/cases');
  }

  // ============================================================
  // 📌 didChangeDependencies
  // ============================================================

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // listen:false — rebuild با ListenableBuilder؛ از notify در فاز build جلوگیری می‌کند
    _permissionProvider = PermissionCacheProvider.of(context, listen: false);

    if (!_permissionProvider.isLoaded && !_permissionProvider.isLoading) {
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
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  // ============================================================
  // 📌 Navigation
  // ============================================================

  void _openCaseDetail(int caseId) {
    if (_isDisposed || !mounted) return;
    // با push صفحهٔ لیست در استک باقی می‌ماند؛ شماره صفحه، اسکرول و فیلترها
    // حفظ می‌شوند و با back دقیقاً به همان حالت قبلی برمی‌گردیم.
    context.push('/matchmaking/cases/$caseId');
  }

  // ============================================================
  // 📌 Build
  // ============================================================

  @override
  Widget build(BuildContext context) {
    if (_isDisposed) return const SizedBox.shrink();

    return ListenableBuilder(
      listenable: _permissionProvider,
      builder: (context, _) {
        if (_permissionProvider.isLoading && !_permissionProvider.isLoaded) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (!_permissionProvider.isLoaded) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 64,
                    color: context.error,
                  ),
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

        return CaseFilesListView(
          onCaseTap: _openCaseDetail,
        );
      },
    );
  }
}
