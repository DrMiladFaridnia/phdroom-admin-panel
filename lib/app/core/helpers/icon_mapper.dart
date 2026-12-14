// lib/app/core/helpers/icon_mapper.dart

import 'package:flutter/material.dart';

class IconMapper {
  static const Map<String, IconData> bootstrapToFlutter = {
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

  static IconData? getIcon(String? bootstrapIcon) {
    if (bootstrapIcon == null || bootstrapIcon.isEmpty) return null;
    return bootstrapToFlutter[bootstrapIcon];
  }

  static Widget? getIconWidget(
    String? bootstrapIcon, {
    double size = 20,
    Color? color,
  }) {
    final iconData = getIcon(bootstrapIcon);
    if (iconData == null) return null;
    return Icon(iconData, size: size, color: color);
  }
}
