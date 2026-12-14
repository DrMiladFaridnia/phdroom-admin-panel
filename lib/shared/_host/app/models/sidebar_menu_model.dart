// lib/app/models/sidebar_menu_model.dart

import 'package:flutter/material.dart';

// =============================================
// ✅ متدهای کمکی امن
// =============================================
int _toInt(dynamic value, {int defaultValue = -1}) {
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

// =============================================
// 📌 SidebarMenuResponse
// =============================================
class SidebarMenuResponse {
  final List<SidebarGroup> menus;
  final int currentCenterId;
  final int currentRegionId;

  SidebarMenuResponse({
    required this.menus,
    required this.currentCenterId,
    required this.currentRegionId,
  });

  factory SidebarMenuResponse.fromJson(Map<String, dynamic> json) {
    return SidebarMenuResponse(
      menus: _toList(json['menus'])
          .map((item) => SidebarGroup.fromJson(item as Map<String, dynamic>))
          .toList(),
      currentCenterId: _toInt(json['current_center_id']),
      currentRegionId: _toInt(json['current_region_id']),
    );
  }
}

// =============================================
// 📌 SidebarGroup
// =============================================
class SidebarGroup {
  final String type;
  final String? name;
  final int? regionId;
  final int? centerId;
  final String? logo;
  final List<SidebarNode>? menu;
  final List<SidebarNode>? adminMenu;
  final List<SidebarCenter>? centers;
  final Map<String, dynamic>? center;

  SidebarGroup({
    required this.type,
    this.name,
    this.regionId,
    this.centerId,
    this.logo,
    this.menu,
    this.adminMenu,
    this.centers,
    this.center,
  });

  factory SidebarGroup.fromJson(Map<String, dynamic> json) {
    final menuList = _toList(json['menu']);
    final adminMenuList = _toList(json['admin_menu']);
    final centersList = _toList(json['centers']);

    return SidebarGroup(
      type: _toString(json['type'], defaultValue: 'global'),
      name: _toStringNullable(json['name']),
      regionId: _toInt(json['region_id']),
      centerId: _toInt(json['center_id']),
      logo: _toStringNullable(json['logo']),
      menu: menuList.isNotEmpty
          ? menuList
                .map(
                  (node) => SidebarNode.fromJson(node as Map<String, dynamic>),
                )
                .toList()
          : null,
      adminMenu: adminMenuList.isNotEmpty
          ? adminMenuList
                .map(
                  (node) => SidebarNode.fromJson(node as Map<String, dynamic>),
                )
                .toList()
          : null,
      centers: centersList.isNotEmpty
          ? centersList
                .map(
                  (center) =>
                      SidebarCenter.fromJson(center as Map<String, dynamic>),
                )
                .toList()
          : null,
      center: json['center'] != null ? _toMap(json['center']) : null,
    );
  }

  bool get isGlobal => type == 'global';
  bool get isRegion => type == 'region';
  bool get isCenter => type == 'center';
}

// =============================================
// 📌 SidebarNode
// =============================================
class SidebarNode {
  final Map<String, dynamic> obj;
  final List<SidebarNode> children;
  final bool allowed;
  final int centerId;
  final int regionId;
  final IconData? iconData;

  SidebarNode({
    required this.obj,
    required this.children,
    required this.allowed,
    required this.centerId,
    required this.regionId,
    this.iconData,
  });

  factory SidebarNode.fromJson(Map<String, dynamic> json) {
    final obj = _toMap(json['obj']);
    final iconName = _toString(obj['icon']);

    return SidebarNode(
      obj: obj,
      children: _toList(json['children'])
          .map((child) => SidebarNode.fromJson(child as Map<String, dynamic>))
          .toList(),
      // درخت سایدبار از قبل با has_menu_permission فیلتر شده؛ اگر کلید
      // allowed غایب باشد نباید همهٔ آیتم‌ها را مخفی کنیم (default false
      // قبلاً سایدبار تابان را با brand پر و لیست خالی می‌کرد).
      allowed: _toBool(json['allowed'], defaultValue: true),
      centerId: _toInt(json['center_id']),
      regionId: _toInt(json['region_id']),
      iconData: _bootstrapToFlutter(iconName),
    );
  }

  String get title => _toString(obj['title']);
  String get url => _toString(obj['url'], defaultValue: '#');
  String get iconName => _toString(obj['icon']);
  int get id => _toInt(obj['id']);
  bool get isActive => _toBool(obj['is_active'], defaultValue: true);
  bool get hasChildren => children.isNotEmpty;
  bool get isAllowed => allowed;

  /// گروه استایل منو: منوهای گردش‌کار همسان‌گزینی (فرم/رفع تناقض/پرونده)
  /// استایل متفاوتی از سایر منوها دارند.
  String get styleGroup => _toString(obj['style_group']);

  /// نگاشتِ مشترکِ نام آیکن bootstrap → آیکن فلاتر. سایدبار از همان نقشه
  /// استفاده می‌کند؛ صفحاتِ بیرونِ سایدبار (مثل هابِ دسترسیِ سریع) برای
  /// برابریِ آیکن‌ها با سایدبار همین متد را صدا می‌زنند.
  static IconData? iconFor(String iconName) => _bootstrapToFlutter(iconName);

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
      'bi bi-film': Icons.movie_filter_rounded,
      'bi bi-layout-text-window': Icons.dashboard_customize_rounded,
      'bi bi-camera': Icons.camera_alt_rounded,
      'bi bi-play-btn': Icons.play_arrow_rounded,
      'bi bi-calendar-event': Icons.event_rounded,
      'bi bi-calendar3': Icons.calendar_month_rounded,
      'bi bi-clock': Icons.access_time_rounded,
      'bi bi-geo-alt': Icons.location_on_rounded,
      'bi bi-map': Icons.map_rounded,
      'bi bi-journal-text': Icons.menu_book_rounded,
      'bi bi-collection': Icons.collections_rounded,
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
      // Taban sidebar (distinct icons — avoid generic ☰ fallback)
      'bi bi-person-workspace': Icons.how_to_reg_rounded,
      'bi bi-ui-checks-grid': Icons.dynamic_form_rounded,
      'bi bi-life-preserver': Icons.support_agent_rounded,
      'bi bi-headset': Icons.headset_mic_rounded,
      'bi bi-building': Icons.apartment_rounded,
      'bi bi-people-fill': Icons.groups_rounded,
      'bi bi-ticket-perforated': Icons.confirmation_number_rounded,
      'bi bi-graph-up-arrow': Icons.trending_up_rounded,
      'bi bi-journal-richtext': Icons.article_rounded,
      'bi bi-card-checklist': Icons.checklist_rounded,
      'bi bi-shield-check': Icons.verified_user_rounded,
      'bi bi-cpu': Icons.memory_rounded,
      'bi bi-clock-history': Icons.history_rounded,
    };

    return map[iconName];
  }
}

// =============================================
// 📌 SidebarCenter
// =============================================
class SidebarCenter {
  final Map<String, dynamic> center;
  final List<SidebarNode> menu;
  final int centerId;

  SidebarCenter({
    required this.center,
    required this.menu,
    required this.centerId,
  });

  factory SidebarCenter.fromJson(Map<String, dynamic> json) {
    return SidebarCenter(
      center: _toMap(json['center']),
      menu: _toList(json['menu'])
          .map((node) => SidebarNode.fromJson(node as Map<String, dynamic>))
          .toList(),
      centerId: _toInt(json['center_id']),
    );
  }

  String get name => _toString(center['name'], defaultValue: 'مرکز');
  String? get logo => _toStringNullable(center['logo_url']);
}
