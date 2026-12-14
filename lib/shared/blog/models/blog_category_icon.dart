// lib/app/models/blog/blog_category_icon.dart
//
// نگاشت نام آیکون دسته‌بندی (فیلد icon مدل Category بک‌اند) به IconData.
// بک‌اند نام آیکون را به‌صورت رشته ذخیره می‌کند (مثلاً "folder" یا
// "sports_soccer")؛ کلاینت بر اساس این نگاشت آیکون Material معادل را
// رندر می‌کند و در صورت ناشناخته بودن، آیکون پیش‌فرض برمی‌گرداند.

import 'package:flutter/material.dart';

class BlogCategoryIcon {
  BlogCategoryIcon._();

  /// آیکون پیش‌فرض وقتی icon خالی/ناشناخته است
  static const IconData fallback = Icons.description_outlined;

  /// نگاشت نام آیکون → IconData
  static const Map<String, IconData> _map = {
    'description': Icons.description_outlined,
    'article': Icons.article_outlined,
    'folder': Icons.folder_outlined,
    'folder_open': Icons.folder_open,
    'category': Icons.category_outlined,
    'campaign': Icons.campaign_outlined,
    'notification': Icons.notifications_none_rounded,
    'announcement': Icons.announcement_outlined,
    'news': Icons.newspaper_outlined,
    'sport': Icons.sports_soccer_outlined,
    'sports_soccer': Icons.sports_soccer_outlined,
    'fitness': Icons.fitness_center_outlined,
    'culture': Icons.auto_stories_outlined,
    'book': Icons.menu_book_outlined,
    'school': Icons.school_outlined,
    'university': Icons.account_balance_outlined,
    'science': Icons.science_outlined,
    'tech': Icons.memory_outlined,
    'technology': Icons.memory_outlined,
    'computer': Icons.computer_outlined,
    'code': Icons.code_outlined,
    'economy': Icons.trending_up_outlined,
    'money': Icons.attach_money_outlined,
    'health': Icons.health_and_safety_outlined,
    'medical': Icons.medical_services_outlined,
    'family': Icons.family_restroom_outlined,
    'people': Icons.people_outline_rounded,
    'group': Icons.groups_outlined,
    'star': Icons.star_outline_rounded,
    'event': Icons.event_outlined,
    'calendar': Icons.calendar_today_outlined,
    'location': Icons.location_city_outlined,
    'city': Icons.location_city_outlined,
    'flag': Icons.flag_outlined,
    'image': Icons.image_outlined,
    'photo': Icons.photo_camera_outlined,
    'video': Icons.videocam_outlined,
    'music': Icons.music_note_outlined,
    'movie': Icons.movie_outlined,
    'shopping': Icons.shopping_bag_outlined,
    'store': Icons.storefront_outlined,
    'work': Icons.work_outline_rounded,
    'business': Icons.business_center_outlined,
    'travel': Icons.flight_outlined,
    'food': Icons.restaurant_outlined,
    'leaf': Icons.eco_outlined,
    'nature': Icons.park_outlined,
    'pet': Icons.pets_outlined,
    'lightbulb': Icons.lightbulb_outline_rounded,
    'idea': Icons.emoji_objects_outlined,
    'info': Icons.info_outline_rounded,
    'help': Icons.help_outline_rounded,
    'chat': Icons.chat_bubble_outline_rounded,
    'mail': Icons.mail_outline_rounded,
    'phone': Icons.phone_outlined,
    'home': Icons.home_outlined,
    'general': Icons.grid_view_outlined,
  };

  /// آیکون معادل نام ذخیره‌شده در بک‌اند (یا fallback)
  static IconData resolve(String? icon) {
    if (icon == null || icon.trim().isEmpty) return fallback;
    return _map[icon.trim().toLowerCase()] ?? fallback;
  }

  /// همه گزینه‌های قابل انتخاب در فرم دسته‌بندی
  static List<(String, IconData)> get choices {
    final list = <(String, IconData)>[];
    _map.forEach((name, data) {
      list.add((name, data));
    });
    return list;
  }
}
