// lib/app/widgets/mobile_states/hatef_empty_art.dart
//
// تصاویر خالی‌بودن / ۴۰۴ — PNG شفاف (سبک نمایش دیجی‌کالا).

enum HatefEmptyKind {
  /// صفحه / مسیر یافت نشد (۴۰۴)
  notFound,

  /// لیست عمومی خالی
  generic,

  /// جستجو / فیلتر بدون نتیجه
  search,

  /// سفارش‌ها / سبد
  orders,

  /// دوره‌های آموزشی
  courses,

  /// آزمون‌ها / تست‌ها
  exams,

  /// کیف پول / تراکنش
  wallet,

  /// اشتراک / پلن عضویت
  subscription,

  /// کمپین / کوپن / پیشنهاد
  campaign,

  /// همسان‌گزینی / متقاضیان
  match,

  /// جلسات / تقویم
  meetings,

  /// خطای دریافت داده
  error,
}

abstract final class HatefEmptyArt {
  static const _dir = 'assets/images/empty_states';

  static String asset(HatefEmptyKind kind) => switch (kind) {
        HatefEmptyKind.notFound => '$_dir/empty_not_found_dk.png',
        HatefEmptyKind.generic => '$_dir/empty_generic_dk.png',
        HatefEmptyKind.search => '$_dir/empty_search_dk.png',
        HatefEmptyKind.orders => '$_dir/empty_orders_dk.png',
        HatefEmptyKind.courses => '$_dir/empty_courses_dk.png',
        HatefEmptyKind.exams => '$_dir/empty_exams_dk.png',
        HatefEmptyKind.wallet => '$_dir/empty_wallet_dk.png',
        HatefEmptyKind.subscription => '$_dir/empty_subscription_dk.png',
        HatefEmptyKind.campaign => '$_dir/empty_campaign_dk.png',
        HatefEmptyKind.match => '$_dir/empty_match_dk.png',
        HatefEmptyKind.meetings => '$_dir/empty_meetings_dk.png',
        HatefEmptyKind.error => '$_dir/empty_error_dk.png',
      };
}
