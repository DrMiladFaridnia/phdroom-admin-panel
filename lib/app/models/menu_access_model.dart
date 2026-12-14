// lib/app/models/menu_access_model.dart

import 'package:smart_admin_app/shared/_host/app/models/menu_model.dart';

// =============================================
// ✅ متدهای کمکی امن
// =============================================
int _toInt(dynamic value, {int defaultValue = 0}) {
  if (value == null) return defaultValue;
  if (value is int) return value;
  if (value is String) return int.tryParse(value) ?? defaultValue;
  if (value is double) return value.toInt();
  return defaultValue;
}

String _toString(dynamic value, {String defaultValue = ''}) {
  if (value == null) return defaultValue;
  if (value is String) return value;
  return value.toString();
}

bool _toBool(dynamic value, {bool defaultValue = false}) {
  if (value == null) return defaultValue;
  if (value is bool) return value;
  if (value is int) return value == 1;
  if (value is String) {
    return value == '1' || value.toLowerCase() == 'true';
  }
  return defaultValue;
}

List<dynamic> _toList(dynamic value) {
  if (value is List) return value;
  return [];
}

// =============================================
// 📌 دسترسی یک منو برای یک نقش
// =============================================
class MenuItemAccess {
  final int menuId;
  bool canView;
  bool canAdd;
  bool canEdit;
  bool canDelete;

  MenuItemAccess({
    required this.menuId,
    this.canView = false,
    this.canAdd = false,
    this.canEdit = false,
    this.canDelete = false,
  });

  factory MenuItemAccess.fromJson(Map<String, dynamic> json) {
    return MenuItemAccess(
      menuId: _toInt(json['menu_id']),
      canView: _toBool(json['can_view']),
      canAdd: _toBool(json['can_add']),
      canEdit: _toBool(json['can_edit']),
      canDelete: _toBool(json['can_delete']),
    );
  }

  Map<String, dynamic> toJson() => {
    'menu_id': menuId,
    'can_view': canView,
    'can_add': canAdd,
    'can_edit': canEdit,
    'can_delete': canDelete,
  };
}

// =============================================
// 📌 داده‌های کامل دسترسی برای یک نقش
// =============================================
class RoleMenuAccessData {
  final int roleId;
  final String roleName;
  final bool setCenter;
  final String listType;
  final List<AccessCard> cards;
  final List<MenuItemAccess>? flatMenus;

  RoleMenuAccessData({
    required this.roleId,
    required this.roleName,
    required this.setCenter,
    required this.listType,
    this.cards = const [],
    this.flatMenus,
  });

  factory RoleMenuAccessData.fromJson(Map<String, dynamic> json) {
    final cardsJson = _toList(json['cards']);
    final cards = cardsJson
        .map((c) => AccessCard.fromJson(c as Map<String, dynamic>))
        .toList();

    final flatMenusJson = _toList(json['flat_menus']);
    final flatMenus = flatMenusJson
        .map((m) => MenuItemAccess.fromJson(m as Map<String, dynamic>))
        .toList();

    return RoleMenuAccessData(
      roleId: _toInt(json['role_id']),
      roleName: _toString(json['role_name']),
      setCenter: _toBool(json['set_center']),
      listType: _toString(json['list_type'], defaultValue: 'menus'),
      cards: cards,
      flatMenus: flatMenus.isNotEmpty ? flatMenus : null,
    );
  }
}

// =============================================
// 📌 یک کارت (منطقه/مرکز) با لیست منوهای خود
// =============================================
class AccessCard {
  final String id;
  final String title;
  final String type;
  bool isSelected;
  final List<MenuItemAccess> menus;

  AccessCard({
    required this.id,
    required this.title,
    required this.type,
    this.isSelected = false,
    this.menus = const [],
  });

  factory AccessCard.fromJson(Map<String, dynamic> json) {
    final menusJson = _toList(json['menus']);
    final menus = menusJson
        .map((m) => MenuItemAccess.fromJson(m as Map<String, dynamic>))
        .toList();

    return AccessCard(
      id: _toString(json['id']),
      title: _toString(json['title']),
      type: _toString(json['type'], defaultValue: 'normal'),
      isSelected: _toBool(json['is_selected']),
      menus: menus,
    );
  }
}
