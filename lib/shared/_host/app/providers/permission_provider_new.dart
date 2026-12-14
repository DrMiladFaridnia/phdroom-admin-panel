// lib/providers/permission_cache_provider.dart

import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:provider/provider.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/build_safe_notify.dart';
import 'package:smart_admin_app/shared/_host/app/models/permission_model.dart';
import 'package:smart_admin_app/shared/routing/menu_guard.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/permission_service_new.dart';
import 'package:smart_admin_app/shared/_host/app/providers/action_checker_host.dart';

class PermissionCacheProvider extends ChangeNotifier {
  final PermissionCacheService _service = PermissionCacheService();

  UserPermissions? _permissions;
  bool _isLoading = false;
  String? _error;

  // ✅ کش مشابه SidebarMenuProvider
  int? _lastCenterId;
  int? _lastRegionId;

  /// خواندنِ در جریان — فراخوان‌های هم‌زمانِ همان دامنه منتظر همین آینده
  /// می‌مانند. بی این قفل، `notifyListeners` خودِ `loadPermissions` ویجتی را
  /// که از همان provider وابسته است دوباره به `didChangeDependencies`
  /// می‌اندازد و حلقهٔ درخواست بی‌پایان ساخته می‌شود.
  Future<bool>? _pending;
  int? _pendingCenterId;
  int? _pendingRegionId;

  // ============================================================
  // 📌 Getters
  // ============================================================

  UserPermissions? get permissions => _permissions;
  bool get isLoading => _isLoading;
  bool get isLoaded => _permissions != null;
  String? get error => _error;
  int get currentCenterId => _permissions?.centerId ?? -1;
  int get currentRegionId => _permissions?.regionId ?? -1;

  // ============================================================
  // 📌 نرمال‌سازی مسیر (حذف اسلش آخر)
  // ============================================================

  String _normalizeRoute(String route) {
    if (route.endsWith('/') && route.length > 1) {
      return route.substring(0, route.length - 1);
    }
    return route;
  }

  // ============================================================
  // 📌 بارگذاری Permissions از سرور (با کش مشابه SidebarMenu)
  // ============================================================

  Future<bool> loadPermissions({
    required int centerId,
    required int regionId,
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final pending = _pending;
      if (pending != null &&
          _pendingCenterId == centerId &&
          _pendingRegionId == regionId) {
        debugPrint(
          '🟡 PermissionCacheProvider: joining in-flight load for '
          'centerId=$centerId, regionId=$regionId',
        );
        return pending;
      }
    }

    final Future<bool> future = _startLoad(centerId, regionId, forceRefresh);
    _pending = future;
    _pendingCenterId = centerId;
    _pendingRegionId = regionId;
    return future.whenComplete(() {
      if (identical(_pending, future)) {
        _pending = null;
        _pendingCenterId = null;
        _pendingRegionId = null;
      }
    });
  }

  Future<bool> _startLoad(
    int centerId,
    int regionId,
    bool forceRefresh,
  ) async {
    debugPrint(
      '🔵 PermissionCacheProvider.loadPermissions: centerId=$centerId, regionId=$regionId',
    );

    if (!forceRefresh) {
      final alreadyAttempted =
          _lastCenterId == centerId && _lastRegionId == regionId;
      // فقط در صورت موفقیت قبلی از کش استفاده می‌کنیم
      if (alreadyAttempted && _permissions != null) {
        debugPrint('🟡 PermissionCacheProvider: using cached data');
        return true;
      }
      // اگر خطای قبلی بوده، تلاش مجدد انجام می‌شود
      if (_error != null) {
        _error = null;
      }
    }

    _isLoading = true;
    _error = null;
    // خالی کردن گرنتِ قبلی لیست پرونده را از درخت جدا می‌کند و پاسخ دیررس
    // لیست را خالی نشان می‌دهد. تا پاسخ تازه نرسد همان دسترسی قبلی بماند.
    if (_permissions == null) {
      notifyListeners();
    }

    try {
      final result = await _service.getUserPermissions(
        centerId: centerId,
        regionId: regionId,
      );

      if (result['success']) {
        _permissions = UserPermissions.fromJson(result['data']);
        hostActionChecker.replace(_permissions!.actions);
        _lastCenterId = centerId;
        _lastRegionId = regionId;
        _isLoading = false;
        notifyListeners();
        _pokeRouter();

        debugPrint(
          '✅ PermissionCacheProvider: Loaded ${_permissions!.totalPermissions} routes',
        );
        debugPrint(
          '📋 Routes: ${_permissions!.routes.map((r) => r.route).toList()}',
        );
        return true;
      } else {
        // `_extractErrorData` ممکن است کل بدنهٔ خطا (Map) را برگرداند؛ انتساب
        // مستقیم به `String? _error` باعث TypeError در try می‌شد و مسیر خطا را
        // به‌جای نمایش پیام، به catch می‌انداخت.
        _error = (result['error'] ?? 'خطا در دریافت دسترسی‌ها').toString();
        _isLoading = false;
        _lastCenterId = centerId;
        _lastRegionId = regionId;
        notifyListeners();
        debugPrint(
          '❌ PermissionCacheProvider: Failed to load permissions: $_error',
        );
        return false;
      }
    } catch (e) {
      _error = (e is DioException ? e.friendlyMessage : 'خطا در انجام عملیات');
      _isLoading = false;
      _lastCenterId = centerId;
      _lastRegionId = regionId;
      notifyListeners();
      debugPrint('❌ PermissionCacheProvider: Error: $e');
      return false;
    }
  }

  // ============================================================
  // ✅ متد reload برای بارگذاری مجدد اجباری
  // ============================================================

  Future<bool> reloadPermissions({
    required int centerId,
    required int regionId,
  }) async {
    debugPrint(
      '🔄 PermissionCacheProvider.reload: centerId=$centerId, regionId=$regionId',
    );
    _permissions = null;
    _lastCenterId = null;
    _lastRegionId = null;
    return loadPermissions(
      centerId: centerId,
      regionId: regionId,
      forceRefresh: true,
    );
  }

  // ============================================================
  // 📌 متدهای بررسی دسترسی (همگی از Cache)
  // ============================================================

  bool canView(String route) {
    if (!isLoaded) {
      debugPrint('⚠️ PermissionCacheProvider.canView: not loaded yet');
      return false;
    }
    final normalizedRoute = _normalizeRoute(route);
    final result = _permissions!.canView(normalizedRoute);
    debugPrint(
      '🔍 canView("$route") -> normalized: "$normalizedRoute" -> $result',
    );
    return result;
  }

  bool canAdd(String route) {
    if (!isLoaded) {
      debugPrint('⚠️ PermissionCacheProvider.canAdd: not loaded yet');
      return false;
    }
    final normalizedRoute = _normalizeRoute(route);
    final result = _permissions!.canAdd(normalizedRoute);
    debugPrint(
      '🔍 canAdd("$route") -> normalized: "$normalizedRoute" -> $result',
    );
    return result;
  }

  bool canEdit(String route) {
    if (!isLoaded) {
      debugPrint('⚠️ PermissionCacheProvider.canEdit: not loaded yet');
      return false;
    }
    final normalizedRoute = _normalizeRoute(route);
    final result = _permissions!.canEdit(normalizedRoute);
    debugPrint(
      '🔍 canEdit("$route") -> normalized: "$normalizedRoute" -> $result',
    );
    return result;
  }

  bool canDelete(String route) {
    if (!isLoaded) {
      debugPrint('⚠️ PermissionCacheProvider.canDelete: not loaded yet');
      return false;
    }
    final normalizedRoute = _normalizeRoute(route);
    final result = _permissions!.canDelete(normalizedRoute);
    debugPrint(
      '🔍 canDelete("$route") -> normalized: "$normalizedRoute" -> $result',
    );
    return result;
  }

  bool hasPermission(String route, String action) {
    if (!isLoaded) {
      debugPrint('⚠️ PermissionCacheProvider.hasPermission: not loaded yet');
      return false;
    }
    final normalizedRoute = _normalizeRoute(route);

    switch (action.toLowerCase()) {
      case 'view':
        return _permissions!.canView(normalizedRoute);
      case 'add':
        return _permissions!.canAdd(normalizedRoute);
      case 'edit':
        return _permissions!.canEdit(normalizedRoute);
      case 'delete':
        return _permissions!.canDelete(normalizedRoute);
      default:
        return false;
    }
  }

  bool hasAnyView(List<String> routes) {
    if (!isLoaded) return false;
    return routes.any((r) => canView(r));
  }

  RoutePermission? getPermission(String route) {
    if (!isLoaded) return null;
    final normalizedRoute = _normalizeRoute(route);
    return _permissions!.getPermission(normalizedRoute);
  }

  List<String> getViewableRoutes() {
    if (!isLoaded) return [];
    return _permissions!.getViewableRoutes();
  }

  List<String> getAccessibleRoutes() {
    if (!isLoaded) return [];
    return _permissions!.getAccessibleRoutes();
  }

  // ============================================================
  // 📌 مدیریت Cache
  // ============================================================

  void clearCache() {
    debugPrint('🗑️ PermissionCacheProvider.clearCache: clearing all data');
    _permissions = null;
    _error = null;
    _lastCenterId = null;
    _lastRegionId = null;
    notifyListeners();
    _pokeRouter();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// فراخوانی از داخل build/`didChangeDependencies` را به انتهای فریم موکول می‌کند.
  /// بی این، `notifyListeners` در فاز build پرت می‌کند و `_startLoad` با
  /// `_isLoading = true` نیمه‌کاره می‌ماند → اسپینر بی‌پایان و بدون هیچ درخواستی.
  ///
  /// روتر فقط با `_pokeRouter` (بعد از رسیدن/پاک‌شدن رجیستری) poke می‌شود —
  /// نه روی هر notify بارگذاری، تا redirect پیاپی نسازد.
  @override
  void notifyListeners() {
    notifySafely(() => super.notifyListeners());
  }

  void _pokeRouter() => MenuGuardPulse.instance.poke();

  // ============================================================
  // 📌 Static Helper
  // ============================================================

  static PermissionCacheProvider of(
    BuildContext context, {
    bool listen = true,
  }) {
    return Provider.of<PermissionCacheProvider>(context, listen: listen);
  }
}
