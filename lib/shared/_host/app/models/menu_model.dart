// lib/app/models/menu_model.dart

import 'package:flutter/material.dart';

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

bool _toBool(dynamic value, {bool defaultValue = true}) {
  if (value == null) return defaultValue;
  if (value is bool) return value;
  if (value is int) return value == 1;
  if (value is String) {
    return value == '1' || value.toLowerCase() == 'true';
  }
  return defaultValue;
}

int? _toIntNullable(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is String) return int.tryParse(value);
  if (value is double) return value.toInt();
  return null;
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

// =============================================
// 📌 MenuModel
// =============================================
class MenuModel {
  final int id;
  final String title;
  final String url;
  final String? moduleName;
  final String? icon;
  final IconData? iconData;
  final int order;
  final int? parentId;
  final String? parentTitle;
  final bool isActive;
  final int depth;
  final String path;
  final List<MenuModel> children;

  MenuModel({
    required this.id,
    required this.title,
    required this.url,
    this.moduleName,
    this.icon,
    this.iconData,
    required this.order,
    this.parentId,
    this.parentTitle,
    required this.isActive,
    required this.depth,
    required this.path,
    this.children = const [],
  });

  MenuModel copyWith({
    int? id,
    String? title,
    String? url,
    String? moduleName,
    String? icon,
    IconData? iconData,
    int? order,
    int? parentId,
    String? parentTitle,
    bool? isActive,
    int? depth,
    String? path,
    List<MenuModel>? children,
  }) {
    return MenuModel(
      id: id ?? this.id,
      title: title ?? this.title,
      url: url ?? this.url,
      moduleName: moduleName ?? this.moduleName,
      icon: icon ?? this.icon,
      iconData: iconData ?? this.iconData,
      order: order ?? this.order,
      parentId: parentId ?? this.parentId,
      parentTitle: parentTitle ?? this.parentTitle,
      isActive: isActive ?? this.isActive,
      depth: depth ?? this.depth,
      path: path ?? this.path,
      children: children ?? this.children,
    );
  }

  factory MenuModel.fromJson(Map<String, dynamic> json) {
    final iconName = _toStringNullable(json['icon']) ?? '';
    return MenuModel(
      id: _toInt(json['id']),
      title: _toString(json['title']),
      url: _toString(json['url']),
      moduleName: _toStringNullable(json['module_name']),
      icon: iconName,
      iconData: _bootstrapToFlutter(iconName),
      order: _toInt(json['order']),
      parentId: _toIntNullable(json['parent']),
      parentTitle: _toStringNullable(json['parent_title']),
      isActive: _toBool(json['is_active']),
      depth: _toInt(json['depth']),
      path: _toString(json['path']),
      children: _toList(json['children'])
          .map((child) => MenuModel.fromJson(child as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'url': url,
    'module_name': moduleName,
    'icon': icon,
    'order': order,
    'parent': parentId,
    'parent_title': parentTitle,
    'is_active': isActive,
    'depth': depth,
    'path': path,
  };

  bool get isClickable => url.isNotEmpty && url != '#';

  static IconData? _bootstrapToFlutter(String iconName) {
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
      'bi bi-cpu': Icons.memory_rounded,
      'bi bi-clock-history': Icons.history_rounded,
    };

    return map[iconName];
  }
}

// =============================================
// 📌 MenuCreateModel
// =============================================
class MenuCreateModel {
  final String title;
  final String url;
  final String? moduleName;
  final String? icon;
  final int? parent;
  final int order;
  final bool isActive;

  MenuCreateModel({
    required this.title,
    required this.url,
    this.moduleName,
    this.icon,
    this.parent,
    this.order = 0,
    this.isActive = true,
  });

  Map<String, dynamic> toJson() => {
    'title': title,
    'url': url,
    'module_name': moduleName ?? '',
    'icon': icon,
    'parent': parent,
    'order': order,
    'is_active': isActive,
  };
}

// =============================================
// 📌 PathChoice
// =============================================
class PathChoice {
  final String value;
  final String label;

  PathChoice({required this.value, required this.label});

  factory PathChoice.fromJson(Map<String, dynamic> json) {
    return PathChoice(
      value: _toString(json['value']),
      label: _toString(json['label']),
    );
  }
}

// =============================================
// 📌 ParentChoice
// =============================================
class ParentChoice {
  final int? id;
  final String title;
  final String label;

  ParentChoice({this.id, required this.title, required this.label});

  factory ParentChoice.fromJson(Map<String, dynamic> json) {
    return ParentChoice(
      id: _toIntNullable(json['id']),
      title: _toString(json['title']),
      label: _toString(json['label']),
    );
  }
}
