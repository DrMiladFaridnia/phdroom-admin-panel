// lib/models/permission/permission_model.dart

import 'package:flutter/material.dart';

/// مدل دسترسی برای یک مسیر (Route)
class RoutePermission {
  final String route;
  final bool view;
  final bool add;
  final bool edit;
  final bool delete;

  const RoutePermission({
    required this.route,
    this.view = false,
    this.add = false,
    this.edit = false,
    this.delete = false,
  });

  factory RoutePermission.fromJson(Map<String, dynamic> json) {
    final permissions = json['permissions'] as Map<String, dynamic>? ?? {};

    // ✅ نرمال‌سازی: حذف اسلش آخر از مسیر
    String route = json['route']?.toString() ?? '';
    if (route.endsWith('/') && route.length > 1) {
      route = route.substring(0, route.length - 1);
    }

    return RoutePermission(
      route: route,
      view: permissions['view'] ?? false,
      add: permissions['add'] ?? false,
      edit: permissions['edit'] ?? false,
      delete: permissions['delete'] ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'route': route,
    'permissions': {'view': view, 'add': add, 'edit': edit, 'delete': delete},
  };

  /// آیا دسترسی خاصی دارد؟
  bool hasAny() => view || add || edit || delete;

  /// آیا دسترسی View دارد؟
  bool get canView => view;

  /// آیا دسترسی Add دارد؟
  bool get canAdd => add;

  /// آیا دسترسی Edit دارد؟
  bool get canEdit => edit;

  /// آیا دسترسی Delete دارد؟
  bool get canDelete => delete;

  @override
  String toString() =>
      'RoutePermission(route: $route, view: $view, add: $add, edit: $edit, delete: $delete)';
}

/// مدل کامل Permissions کاربر
class UserPermissions {
  final int userId;
  final List<RoutePermission> routes;
  final DateTime fetchedAt;
  final int centerId;
  final int regionId;
  final List<String> actions;

  UserPermissions({
    required this.userId,
    required this.routes,
    required this.fetchedAt,
    required this.centerId,
    required this.regionId,
    this.actions = const [],
  });

  factory UserPermissions.fromJson(Map<String, dynamic> json) {
    final routesList = json['menus'] as List? ?? [];
    final actionsRaw = json['actions'] as List? ?? const [];
    return UserPermissions(
      userId: json['user_id'] ?? 0,
      routes: routesList.map((r) => RoutePermission.fromJson(r)).toList(),
      fetchedAt: DateTime.now(),
      centerId: json['center_id'] ?? -1,
      regionId: json['region_id'] ?? 0,
      actions: actionsRaw
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toList(),
    );
  }

  /// نرمال‌سازی مسیر (حذف اسلش آخر)
  String _normalizeRoute(String route) {
    if (route.endsWith('/') && route.length > 1) {
      return route.substring(0, route.length - 1);
    }
    return route;
  }

  /// ساخت مسیر جایگزین با تغییر مفرد/جمع بودن بخش آخر
  /// مثال: '/cloud/regions' -> '/cloud/region' و برعکس
  String? _routeAlias(String route) {
    final lastSlash = route.lastIndexOf('/');
    if (lastSlash < 0) return null;

    final parent = lastSlash == 0 ? '' : route.substring(0, lastSlash);
    final last = route.substring(lastSlash + 1);
    if (last.isEmpty) return null;

    String alternative;
    if (last.endsWith('s') && last.length > 1) {
      alternative = last.substring(0, last.length - 1);
    } else {
      alternative = '${last}s';
    }

    return '$parent/$alternative';
  }

  /// دریافت Permission برای یک مسیر خاص
  RoutePermission? getPermission(String route) {
    final normalizedRoute = _normalizeRoute(route);
    try {
      return routes.firstWhere((r) => r.route == normalizedRoute);
    } catch (_) {
      // اگر مسیر دقیق پیدا نشد، مسیر مفرد/جمع جایگزین را هم بررسی کن
      // تا منوهایی مثل '/cloud/region' با صفحهٔ '/cloud/regions' هم‌خوانی شوند
      final alias = _routeAlias(normalizedRoute);
      if (alias != null) {
        try {
          return routes.firstWhere((r) => r.route == alias);
        } catch (_) {
          return null;
        }
      }
      return null;
    }
  }

  /// آیا کاربر به مسیر دسترسی View دارد؟
  bool canView(String route) {
    return getPermission(route)?.view ?? false;
  }

  /// آیا کاربر به مسیر دسترسی Add دارد؟
  bool canAdd(String route) {
    return getPermission(route)?.add ?? false;
  }

  /// آیا کاربر به مسیر دسترسی Edit دارد؟
  bool canEdit(String route) {
    return getPermission(route)?.edit ?? false;
  }

  /// آیا کاربر به مسیر دسترسی Delete دارد؟
  bool canDelete(String route) {
    return getPermission(route)?.delete ?? false;
  }

  /// آیا کاربر دسترسی View به حداقل یکی از مسیرها دارد؟
  bool hasAnyView(List<String> routes) {
    return routes.any((r) => canView(r));
  }

  /// گرفتن لیست مسیرهایی که کاربر به آنها دسترسی View دارد
  List<String> getViewableRoutes() {
    return routes.where((r) => r.view).map((r) => r.route).toList();
  }

  /// گرفتن لیست مسیرهایی که کاربر به آنها دسترسی دارد (حداقل یکی از Actions)
  List<String> getAccessibleRoutes() {
    return routes.where((r) => r.hasAny()).map((r) => r.route).toList();
  }

  /// آیا داده‌ها منقضی شده‌اند؟ (پیش‌فرض 5 دقیقه)
  bool isExpired({Duration ttl = const Duration(minutes: 5)}) {
    return DateTime.now().difference(fetchedAt) > ttl;
  }

  /// تعداد منوهایی که کاربر به آنها دسترسی دارد
  int get totalPermissions => routes.length;

  /// تعداد منوهایی که کاربر به آنها دسترسی View دارد
  int get totalViewable => routes.where((r) => r.view).length;

  @override
  String toString() {
    return 'UserPermissions(userId: $userId, routes: ${routes.length}, centerId: $centerId, regionId: $regionId)';
  }
}
