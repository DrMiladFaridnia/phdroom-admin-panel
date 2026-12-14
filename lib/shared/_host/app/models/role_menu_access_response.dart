// lib/app/models/role_menu_access_response.dart

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';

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

String? _toStringNullable(dynamic value) {
  if (value == null) return null;
  if (value is String) return value;
  return value.toString();
}

List<dynamic> _toList(dynamic value) {
  if (value is List) return value;
  return [];
}

Map<String, dynamic> _toMap(dynamic value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  return {};
}

// ============================================================
// 📌 تبدیل Bootstrap Icon به Flutter IconData
// ============================================================
IconData? _bootstrapToFlutter(String iconName) {
  if (iconName.isEmpty) return null;

  const map = {
    'bi bi-house': Icons.home_rounded,
    'bi bi-speedometer2': Icons.speed_rounded,
    'bi bi-grid': Icons.grid_view_rounded,
    'bi bi-list': Icons.list_rounded,
    'bi bi-columns': Icons.view_column_rounded,
    'bi bi-gear': Icons.settings_rounded,
    'bi bi-sliders2': Icons.tune_rounded,
    'bi bi-tools': Icons.build_rounded,
    'bi bi-people': Icons.people_rounded,
    'bi bi-person': Icons.person_rounded,
    'bi bi-person-plus': Icons.person_add_rounded,
    'bi bi-person-gear': Icons.manage_accounts_rounded,
    'bi bi-shield-lock': Icons.shield_rounded,
    'bi bi-key': Icons.key_rounded,
    'bi bi-lock': Icons.lock_rounded,
    'bi bi-bell': Icons.notifications_rounded,
    'bi bi-chat-dots': Icons.chat_rounded,
    'bi bi-envelope': Icons.email_rounded,
    'bi bi-search': Icons.search_rounded,
    'bi bi-funnel': Icons.filter_alt_rounded,
    'bi bi-check2-square': Icons.check_box_rounded,
    'bi bi-x-square': Icons.cancel_rounded,
    'bi bi-trash': Icons.delete_rounded,
    'bi bi-pencil': Icons.edit_rounded,
    'bi bi-plus-lg': Icons.add_rounded,
    'bi bi-arrow-right': Icons.arrow_forward_rounded,
    'bi bi-arrow-repeat': Icons.refresh_rounded,
    'bi bi-download': Icons.download_rounded,
    'bi bi-upload': Icons.upload_rounded,
    'bi bi-cloud': Icons.cloud_rounded,
    'bi bi-server': Icons.dns_rounded,
    'bi bi-database': Icons.storage_rounded,
    'bi bi-graph-up': Icons.trending_up_rounded,
    'bi bi-bar-chart': Icons.bar_chart_rounded,
    'bi bi-pie-chart': Icons.pie_chart_rounded,
    'bi bi-file-text': Icons.description_rounded,
    'bi bi-file-earmark-pdf': Icons.picture_as_pdf_rounded,
    'bi bi-clipboard-data': Icons.assignment_rounded,
    'bi bi-folder': Icons.folder_rounded,
    'bi bi-folder2-open': Icons.folder_open_rounded,
    'bi bi-image': Icons.image_rounded,
    'bi bi-images': Icons.collections_rounded,
    'bi bi-camera': Icons.camera_alt_rounded,
    'bi bi-play-btn': Icons.play_arrow_rounded,
    'bi bi-calendar-event': Icons.event_rounded,
    'bi bi-clock': Icons.access_time_rounded,
    'bi bi-geo-alt': Icons.location_on_rounded,
    'bi bi-map': Icons.map_rounded,
    'bi bi-diagram-2': Icons.account_tree_rounded,
    'bi bi-diagram-3': Icons.schema_rounded,
    'bi bi-pin': Icons.push_pin_rounded,
    'bi bi-heart': Icons.favorite_rounded,
    'bi bi-star': Icons.star_rounded,
    'bi bi-lightning': Icons.flash_on_rounded,
    'bi bi-bag': Icons.shopping_bag_rounded,
    'bi bi-cash-stack': Icons.attach_money_rounded,
    'bi bi-safe': Icons.savings_rounded,
    'bi bi-credit-card': Icons.credit_card_rounded,
    'bi bi-receipt': Icons.receipt_rounded,
    'bi bi-bug': Icons.bug_report_rounded,
    'bi bi-info-circle': Icons.info_rounded,
    'bi bi-question-circle': Icons.help_rounded,
    'bi bi-exclamation-triangle': Icons.warning_rounded,
    'bi bi-menu-app': Icons.menu_rounded,
    'bi bi-app-indicator': Icons.circle_rounded,
    'bi bi-arrow-up': Icons.arrow_upward_rounded,
    'bi bi-arrow-down': Icons.arrow_downward_rounded,
    'bi bi-arrow-left': Icons.arrow_back_rounded,
    'bi bi-caret-down': Icons.expand_more_rounded,
    'bi bi-caret-right': Icons.chevron_right_rounded,
    'bi bi-caret-left': Icons.chevron_left_rounded,
    'bi bi-cpu': Icons.memory_rounded,
    'bi bi-clock-history': Icons.history_rounded,
  };

  return map[iconName];
}

// ============================================================
// 📌 AccessItem
// ============================================================
class AccessItem {
  final int id;
  final String name;
  final String? logo;
  bool selected;

  AccessItem({
    required this.id,
    required this.name,
    this.logo,
    this.selected = false,
  });

  factory AccessItem.fromJson(Map<String, dynamic> json) {
    return AccessItem(
      id: _toInt(json['id']),
      name: _toString(json['name']),
      logo: _toStringNullable(json['logo']),
      selected: _toBool(json['selected']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'logo': logo,
    'selected': selected,
  };

  AccessItem copyWith({int? id, String? name, String? logo, bool? selected}) {
    return AccessItem(
      id: id ?? this.id,
      name: name ?? this.name,
      logo: logo ?? this.logo,
      selected: selected ?? this.selected,
    );
  }
}

// ============================================================
// 📌 MenuPermissionItem
// ============================================================
class MenuPermissionItem {
  final int menuId;
  final String title;
  final String url;
  final String? icon;
  final IconData? iconData;
  /// When set, this row is an AccessAction nested under [linkedMenuId].
  final int? linkedMenuId;
  bool canView;
  bool canAdd;
  bool canEdit;
  bool canDelete;

  MenuPermissionItem({
    required this.menuId,
    required this.title,
    required this.url,
    this.icon,
    this.iconData,
    this.linkedMenuId,
    this.canView = false,
    this.canAdd = false,
    this.canEdit = false,
    this.canDelete = false,
  });

  bool get isAction => linkedMenuId != null || url.contains('.');

  factory MenuPermissionItem.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('obj') && json.containsKey('perms')) {
      final obj = _toMap(json['obj']);
      final perms = _toMap(json['perms']);
      final iconName = _toString(obj['icon']);
      return MenuPermissionItem(
        menuId: _toInt(obj['id']),
        title: _toString(obj['title']),
        url: _toString(obj['url']),
        icon: iconName,
        iconData: _bootstrapToFlutter(iconName),
        canView: _toBool(perms['view']),
        canAdd: _toBool(perms['add']),
        canEdit: _toBool(perms['edit']),
        canDelete: _toBool(perms['delete']),
      );
    } else {
      final iconName = _toString(json['icon']);
      return MenuPermissionItem(
        menuId: _toInt(json['menu_id'] ?? json['id']),
        title: _toString(json['title']),
        url: _toString(json['url']),
        icon: iconName,
        iconData: _bootstrapToFlutter(iconName),
        canView: _toBool(json['can_view']),
        canAdd: _toBool(json['can_add']),
        canEdit: _toBool(json['can_edit']),
        canDelete: _toBool(json['can_delete']),
      );
    }
  }

  Map<String, dynamic> toJson() => {
    'menu_id': menuId,
    'title': title,
    'url': url,
    'icon': icon,
    'linked_menu_id': linkedMenuId,
    'can_view': canView,
    'can_add': canAdd,
    'can_edit': canEdit,
    'can_delete': canDelete,
  };

  MenuPermissionItem copyWith({
    int? menuId,
    String? title,
    String? url,
    String? icon,
    IconData? iconData,
    int? linkedMenuId,
    bool? canView,
    bool? canAdd,
    bool? canEdit,
    bool? canDelete,
  }) {
    return MenuPermissionItem(
      menuId: menuId ?? this.menuId,
      title: title ?? this.title,
      url: url ?? this.url,
      icon: icon ?? this.icon,
      iconData: iconData ?? this.iconData,
      linkedMenuId: linkedMenuId ?? this.linkedMenuId,
      canView: canView ?? this.canView,
      canAdd: canAdd ?? this.canAdd,
      canEdit: canEdit ?? this.canEdit,
      canDelete: canDelete ?? this.canDelete,
    );
  }
}

// ============================================================
// 📌 RoleMenuAccessResponse
// ============================================================
class RoleMenuAccessResponse {
  final String listType;
  final List<AccessItem> items;
  final List<MenuPermissionItem> flatMenus;
  final Map<int, List<MenuPermissionItem>>? cardMenus;
  final Map<int, bool> centerSelectedMap;
  final String? regionKey;
  final RoleModel? selectedRole;
  final int? menuId;
  final List<MenuPermissionItem> actions;

  RoleMenuAccessResponse({
    required this.listType,
    this.items = const [],
    this.flatMenus = const [],
    this.cardMenus,
    this.centerSelectedMap = const {},
    this.regionKey,
    this.selectedRole,
    this.menuId,
    this.actions = const [],
  });

  static List<MenuPermissionItem> _parseActions(dynamic raw) {
    final list = _toList(raw);
    final out = <MenuPermissionItem>[];
    for (final item in list) {
      if (item is! Map) continue;
      final m = Map<String, dynamic>.from(item);
      final code = _toString(m['code']);
      if (code.isEmpty) continue;
      final linked = m['menu_id'];
      final linkedId = linked == null ? null : _toInt(linked);
      out.add(
        MenuPermissionItem(
          // Stable toggle identity (not a real Menu PK).
          menuId: code.hashCode & 0x7fffffff,
          title: _toString(m['title'], defaultValue: code),
          url: code,
          linkedMenuId: linkedId == 0 ? null : linkedId,
          canView: _toBool(m['allowed']),
        ),
      );
    }
    return out;
  }

  factory RoleMenuAccessResponse.fromJson(Map<String, dynamic> json) {
    final listType = _toString(json['list_type'], defaultValue: 'menus');
    final selectedRoleJson = json['selected_role'];
    final selectedRole = selectedRoleJson != null && selectedRoleJson is Map
        ? RoleModel.fromJson(Map<String, dynamic>.from(selectedRoleJson))
        : null;

    var itemsJson = _toList(json['items']);
    if (itemsJson.isEmpty && json['all_items'] != null) {
      itemsJson = _toList(json['all_items']);
    }
    final items = itemsJson
        .map((i) => AccessItem.fromJson(i as Map<String, dynamic>))
        .toList();

    final centerSelectedMapJson = _toMap(json['center_selected_map']);
    final centerSelectedMap = <int, bool>{};
    centerSelectedMapJson.forEach((key, value) {
      final id = int.tryParse(key.toString()) ?? 0;
      centerSelectedMap[id] = value == true;
    });

    final regionKey = _toStringNullable(json['region_key']);
    final menuId = _toInt(json['menu_id'] ?? json['MENU_ID']);
    final actions = _parseActions(json['actions']);
    final rowsData = json['rows'];

    if (rowsData is List) {
      final flatMenus = rowsData
          .map((m) => MenuPermissionItem.fromJson(m as Map<String, dynamic>))
          .toList();
      return RoleMenuAccessResponse(
        listType: listType,
        items: items,
        flatMenus: flatMenus,
        cardMenus: null,
        centerSelectedMap: centerSelectedMap,
        regionKey: regionKey,
        selectedRole: selectedRole,
        menuId: menuId,
        actions: actions,
      );
    } else if (rowsData is Map) {
      final cardMenus = <int, List<MenuPermissionItem>>{};
      rowsData.forEach((key, value) {
        final id = int.tryParse(key.toString()) ?? 0;
        final list = _toList(value)
            .map((m) => MenuPermissionItem.fromJson(m as Map<String, dynamic>))
            .toList();
        cardMenus[id] = list;
      });
      return RoleMenuAccessResponse(
        listType: listType,
        items: items,
        flatMenus: [],
        cardMenus: cardMenus,
        centerSelectedMap: centerSelectedMap,
        regionKey: regionKey,
        selectedRole: selectedRole,
        menuId: menuId,
        actions: actions,
      );
    } else {
      return RoleMenuAccessResponse(
        listType: listType,
        items: items,
        flatMenus: [],
        cardMenus: null,
        centerSelectedMap: centerSelectedMap,
        regionKey: regionKey,
        selectedRole: selectedRole,
        menuId: menuId,
        actions: actions,
      );
    }
  }

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'list_type': listType,
      'items': items.map((i) => i.toJson()).toList(),
      'flat_menus': flatMenus.map((m) => m.toJson()).toList(),
      'center_selected_map': centerSelectedMap,
      'menu_id': menuId,
    };

    if (selectedRole != null) {
      json['selected_role'] = selectedRole!.toJson();
    }

    if (regionKey != null) {
      json['region_key'] = regionKey;
    }

    if (cardMenus != null) {
      final cardMenusJson = <String, List<Map<String, dynamic>>>{};
      cardMenus!.forEach((key, value) {
        cardMenusJson[key.toString()] = value.map((m) => m.toJson()).toList();
      });
      json['card_menus'] = cardMenusJson;
    }

    return json;
  }

  RoleMenuAccessResponse copyWith({
    String? listType,
    List<AccessItem>? items,
    List<MenuPermissionItem>? flatMenus,
    Map<int, List<MenuPermissionItem>>? cardMenus,
    Map<int, bool>? centerSelectedMap,
    String? regionKey,
    RoleModel? selectedRole,
    int? menuId,
    List<MenuPermissionItem>? actions,
  }) {
    return RoleMenuAccessResponse(
      listType: listType ?? this.listType,
      items: items ?? this.items,
      flatMenus: flatMenus ?? this.flatMenus,
      cardMenus: cardMenus ?? this.cardMenus,
      centerSelectedMap: centerSelectedMap ?? this.centerSelectedMap,
      regionKey: regionKey ?? this.regionKey,
      selectedRole: selectedRole ?? this.selectedRole,
      menuId: menuId ?? this.menuId,
      actions: actions ?? this.actions,
    );
  }

  bool get isColleague =>
      selectedRole?.setCenter == true && listType != 'menus';
  bool get isFlatMode =>
      listType == 'menus' || !(selectedRole?.setCenter ?? false);

  String get listTypeLabel {
    switch (listType) {
      case 'regions':
        return 'موسسه';
      case 'centers':
        return 'مرکز';
      default:
        return 'منو';
    }
  }

  String get listTypePluralLabel {
    switch (listType) {
      case 'regions':
        return 'موسسه‌ها';
      case 'centers':
        return 'مراکز';
      default:
        return 'منوها';
    }
  }

  int get selectedCardsCount => items.where((i) => i.selected).length;
  int get totalCardsCount => items.length;
  bool get areAllCardsSelected =>
      items.isNotEmpty && items.every((i) => i.selected);

  List<MenuPermissionItem>? getCardMenus(int cardId) => cardMenus?[cardId];
  bool isCardSelected(int cardId) =>
      items.any((i) => i.id == cardId && i.selected);
}
