// lib/providers/permission_provider.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // ✅ اضافه شد
import 'package:smart_admin_app/shared/_host/app/services/services/permission_service.dart';

class PermissionProvider extends ChangeNotifier {
  final PermissionService _permissionService;

  // کش برای ذخیره نتایج
  final Map<String, bool> _cache = {};

  // ========== وضعیت‌ها ==========
  bool _isLoading = false;
  String? _error;

  PermissionProvider(this._permissionService);

  // ========== گترها ==========
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// چک کردن دسترسی به یک منو با اکشن مشخص
  Future<bool> hasPermission({
    required int menuId,
    String action = 'view',
    int centerId = -1,
    int regionId = -1,
  }) async {
    final key = '$menuId|$action|$centerId|$regionId';

    if (_cache.containsKey(key)) {
      return _cache[key]!;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _permissionService.hasMenuPermission(
        menuId: menuId,
        action: action,
        centerId: centerId,
        regionId: regionId,
      );

      _cache[key] = result;
      _isLoading = false;
      notifyListeners();
      return result;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// چک کردن چند دسترسی همزمان (برای بهینه‌سازی)
  Future<Map<String, bool>> hasPermissions({
    required List<int> menuIds,
    String action = 'view',
    int centerId = -1,
    int regionId = -1,
  }) async {
    final results = <String, bool>{};
    final uncached = <int>[];

    // چک کردن کش
    for (final menuId in menuIds) {
      final key = '$menuId|$action|$centerId|$regionId';
      if (_cache.containsKey(key)) {
        results['$menuId'] = _cache[key]!;
      } else {
        uncached.add(menuId);
      }
    }

    // اگر همه در کش بودند
    if (uncached.isEmpty) {
      return results;
    }

    // دریافت از سرور (به صورت جداگانه)
    _isLoading = true;
    notifyListeners();

    try {
      for (final menuId in uncached) {
        final result = await _permissionService.hasMenuPermission(
          menuId: menuId,
          action: action,
          centerId: centerId,
          regionId: regionId,
        );
        final key = '$menuId|$action|$centerId|$regionId';
        _cache[key] = result;
        results['$menuId'] = result;
      }
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
    }

    return results;
  }

  /// پاک کردن کش (مثلاً بعد از تغییر مرکز یا خروج کاربر)
  void clearCache() {
    _cache.clear();
    _error = null;
    notifyListeners();
  }

  /// پاک کردن خطا
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// تعداد آیتم‌های کش
  int get cacheSize => _cache.length;

  /// آیا دسترسی در کش موجود است؟
  bool isCached({
    required int menuId,
    String action = 'view',
    int centerId = -1,
    int regionId = -1,
  }) {
    final key = '$menuId|$action|$centerId|$regionId';
    return _cache.containsKey(key);
  }

  /// دریافت از کش (اگر موجود باشد)
  bool? getCached({
    required int menuId,
    String action = 'view',
    int centerId = -1,
    int regionId = -1,
  }) {
    final key = '$menuId|$action|$centerId|$regionId';
    return _cache[key];
  }

  // ============================================================
  // 📌 Static Helper برای استفاده در Provider
  // ============================================================

  static PermissionProvider of(BuildContext context, {bool listen = true}) {
    return Provider.of<PermissionProvider>(context, listen: listen);
  }
}
