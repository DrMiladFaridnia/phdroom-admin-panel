// lib/app/pages/customer/wheel/wheel_appearance.dart
// پالت رنگ و آیکن‌های قطعهٔ گردونه — مقدار نهایی (hex/name) در بک‌اند ذخیره می‌شود.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/mobile_seasonal_kit/pages/mobile_seasonal_kit.dart';

/// پالت پیشنهادی رنگ برچسب‌دار (hex ذخیره‌شده در backend).
const Map<String, String> kSegmentPalette = {
  'یاسی': '#5B8DEF',
  'صورتی': '#F06292',
  'فیروزه‌ای': '#26C6DA',
  'نارنجی': '#FFA726',
  'بنفش': '#AB47BC',
  'سبز': '#66BB6A',
  'قرمز': '#EF5350',
  'کرم': '#F5E6C8',
};

/// آیکن‌های قابل انتخاب برای قطعه (نام ذخیره می‌شود).
/// کلیدهای پیشین حذف نشوند — رکوردهای موجود همان نام‌ها را نگه داشته‌اند.
const Map<String, IconData> kSegmentIcons = {
  // — پیش‌فرض‌های قدیمی —
  'gift': Icons.card_giftcard_rounded,
  'wallet': Icons.account_balance_wallet_outlined,
  'percent': Icons.percent_rounded,
  'spin': Icons.autorenew_rounded,
  'star': Icons.star_outline_rounded,
  'diamond': Icons.diamond_outlined,
  'fridge': Icons.kitchen_outlined,
  'tv': Icons.live_tv_rounded,
  'phone': Icons.smartphone_outlined,
  'course': Icons.school_outlined,
  'crown': Icons.workspace_premium_outlined,
  'blank': Icons.block_rounded,
  // — جایزه و تخفیف —
  'coupon': Icons.local_offer,
  'redeem': Icons.redeem,
  'loyalty': Icons.loyalty,
  'cash': Icons.payments,
  'money': Icons.money,
  'coin': Icons.monetization_on,
  'savings': Icons.savings,
  'atm': Icons.local_atm,
  'card': Icons.credit_card,
  'membership': Icons.card_membership,
  'prize': Icons.emoji_events,
  'ticket': Icons.confirmation_number,
  'volunteer': Icons.volunteer_activism,
  // — الکترونیک —
  'laptop': Icons.laptop,
  'desktop': Icons.desktop_windows,
  'android': Icons.phone_android,
  'tablet': Icons.smart_display,
  'camera': Icons.camera_alt,
  'watch': Icons.watch,
  'memory': Icons.memory,
  'headphone': Icons.headphones,
  'headset': Icons.headset,
  'mic': Icons.mic,
  'game': Icons.sports_esports,
  'console': Icons.casino,
  // — خوردنی —
  'cake': Icons.cake,
  'cafe': Icons.local_cafe,
  'restaurant': Icons.restaurant,
  'breakfast': Icons.breakfast_dining,
  'bakery': Icons.bakery_dining,
  'icecream': Icons.icecream,
  'cookie': Icons.cookie,
  // — سبک زندگی —
  'book': Icons.book,
  'bookmark': Icons.bookmark,
  'music': Icons.music_note,
  'movie': Icons.movie,
  'cinema': Icons.theaters,
  'flower': Icons.local_florist,
  'pet': Icons.pets,
  'toy': Icons.toys,
  'backpack': Icons.backpack,
  'ball': Icons.sports_soccer,
  'gym': Icons.fitness_center,
  'yoga': Icons.self_improvement,
  'science': Icons.science,
  'biotech': Icons.biotech,
  // — سفر و خرید —
  'store': Icons.storefront,
  'cart': Icons.shopping_cart,
  'bag': Icons.shopping_bag,
  'shipping': Icons.local_shipping,
  'travel': Icons.card_travel,
  'flight': Icons.flight,
  'map': Icons.map,
  'park': Icons.park,
  'beach': Icons.beach_access,
  'parking': Icons.local_parking,
  'bike': Icons.directions_bike,
  'scooter': Icons.two_wheeler,
  // — حالت‌های خاص —
  'work': Icons.work,
  'event': Icons.local_activity,
  'play': Icons.local_play,
  'bolt': Icons.bolt,
  'sunny': Icons.wb_sunny,
};

/// برچسب فارسی آیکن — برای جست‌وجو در انتخاب‌گر آیکن.
const Map<String, String> kSegmentIconLabels = {
  'gift': 'هدیه',
  'wallet': 'کیف‌پول',
  'percent': 'درصد',
  'spin': 'چرخش دوباره',
  'star': 'ستاره',
  'diamond': 'الماس',
  'fridge': 'یخچال',
  'tv': 'تلویزیون',
  'phone': 'موبایل',
  'course': 'دوره آموزشی',
  'crown': 'تاج / ویژه',
  'blank': 'بدون جایزه',
  'coupon': 'کوپن تخفیف',
  'redeem': 'کارت هدیه',
  'loyalty': 'امتیاز وفاداری',
  'cash': 'وجه نقد',
  'money': 'اسکناس',
  'coin': 'سکه',
  'savings': 'پس‌انداز',
  'atm': 'عابربانک',
  'card': 'کارت بانکی',
  'membership': 'عضویت',
  'prize': 'جام / جایزه',
  'ticket': 'بلیت',
  'volunteer': 'خیریه',
  'laptop': 'لپ‌تاپ',
  'desktop': 'رایانه',
  'android': 'گوشی اندروید',
  'tablet': 'تبلت / ویدیو',
  'camera': 'دوربین',
  'watch': 'ساعت',
  'memory': 'کارت حافظه',
  'headphone': 'هدفون',
  'headset': 'هدست',
  'mic': 'میکروفن',
  'game': 'بازی',
  'console': 'کنسول / تاس',
  'cake': 'کیک',
  'cafe': 'کافه',
  'restaurant': 'رستوران',
  'breakfast': 'صبحانه',
  'bakery': 'نانوایی',
  'icecream': 'بستنی',
  'cookie': 'شیرینی',
  'book': 'کتاب',
  'bookmark': 'نشانک',
  'music': 'موسیقی',
  'movie': 'فیلم',
  'cinema': 'سینما',
  'flower': 'گل',
  'pet': 'حیوان خانگی',
  'toy': 'اسباب‌بازی',
  'backpack': 'کوله‌پشتی',
  'ball': 'توپ فوتبال',
  'gym': 'باشگاه ورزشی',
  'yoga': 'مدیتیشن',
  'science': 'آزمایشگاه',
  'biotech': 'فناوری',
  'store': 'فروشگاه',
  'cart': 'سبد خرید',
  'bag': 'خرید',
  'shipping': 'ارسال رایگان',
  'travel': 'سفر',
  'flight': 'پرواز',
  'map': 'نقشه',
  'park': 'پارک',
  'beach': 'ساحل',
  'parking': 'پارکینگ',
  'bike': 'دوچرخه',
  'scooter': 'موتورسیکلت',
  'work': 'استخدام',
  'event': 'رویداد',
  'play': 'پخش',
  'bolt': 'جایزه فوری',
  'sunny': 'تابستانی',
};

IconData segmentIconFor(String name, {IconData fallback = Icons.card_giftcard_rounded}) =>
    kSegmentIcons[name] ?? fallback;

/// پالت پشتیبان: فقط برای قطعه‌هایی که ادمین رنگ/آیکن تنظیم نکرده —
/// همان مقادیرِ صفحهٔ «گردونه امروز»، تا پیش‌نمایش ادمین با واقعیت یکی باشد.
const List<Color> kSegmentFallbackColors = [
  Color(0xFFE8455C),
  Color(0xFFF59A2B),
  Color(0xFFF7B733),
  Color(0xFF2FB26D),
  Color(0xFF25B3C9),
  Color(0xFF3D9BE8),
  Color(0xFF7C5CE0),
  Color(0xFFF06292),
];

const List<IconData> kSegmentIconFallbacks = [
  Icons.percent_rounded,
  Icons.confirmation_number_rounded,
  Icons.local_shipping_rounded,
  Icons.account_balance_wallet_rounded,
  Icons.star_rounded,
  Icons.refresh_rounded,
  Icons.card_giftcard_rounded,
  Icons.workspace_premium_outlined,
];

/// رنگ قطعه در جایگاه `index` — hexِ خود قطعه، وگرنه پالت پشتیبان.
Color segmentColorAt(String hex, int index) =>
    segmentColorOrNull(hex) ?? kSegmentFallbackColors[index % kSegmentFallbackColors.length];

/// آیکن قطعه در جایگاه `index` — نام خود قطعه، وگرنه آیکن پشتیبان.
IconData segmentIconAt(String name, int index) => segmentIconFor(
  name,
  fallback: kSegmentIconFallbacks[index % kSegmentIconFallbacks.length],
);

/// آیکن هر مأموریت/راه کسب شانس — کلید را سرور می‌فرستد، اینجا فقط گلیف است.
const Map<String, IconData> kMissionIcons = {
  'PROFILE_COMPLETE': Icons.person_rounded,
  'FIRST_PURCHASE': Icons.shopping_cart_rounded,
  'ANY_PURCHASE': Icons.shopping_bag_rounded,
  'INVITE_ACCEPTED': Icons.groups_rounded,
  'WHEEL_SPIN': Icons.casino_rounded,
  'COUPON_USED': Icons.local_offer_rounded,
};

IconData missionIconFor(String key, {IconData fallback = Icons.bolt_rounded}) =>
    kMissionIcons[key] ?? fallback;

/// '#RRGGBB' → Color؛ در صورت نامعتبر بودن null.
Color? segmentColorOrNull(String hex) {
  final m = RegExp(r'^#?([0-9a-fA-F]{6})$').firstMatch(hex);
  if (m == null) return null;
  final v = int.tryParse(m.group(1)!, radix: 16);
  if (v == null) return null;
  return Color(0xFF000000 | v);
}

String colorHexOf(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// رنگ تأکید کمپین/گردونه — hexِ display_config؛ در نبودش رنگ برند تم.
Color displayAccent(BuildContext context, String hex) =>
    segmentColorOrNull(hex) ?? SeasonalBrand.primary(context);
