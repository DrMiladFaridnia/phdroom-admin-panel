// lib/app/pages/shell_route_wrapper/models/models.dart

export 'package:smart_admin_app/shared/shell_route_wrapper/pages/_route_breadcrumb_model.dart';

import 'package:smart_admin_app/shared/shell_route_wrapper/pages/_route_breadcrumb_model.dart';

// ========== دیکشنری مسیرهای Breadcrumb ==========
const Map<String, RouteBreadcrumbModel> routeBreadcrumbMap = {
  // ========== Dashboard ==========
  // تک‌عنوان: فقط «داشبورد»؛ ردیف آدرس خالی می‌ماند
  '/dashboard': RouteBreadcrumbModel(
    title: 'داشبورد',
    parentRoute: '',
    childRoute: 'داشبورد',
  ),

  // ========== Access Control ==========
  '/access/roles': RouteBreadcrumbModel(
    title: 'نقش‌ها و دسترسی',
    parentRoute: 'مدیریت دسترسی',
    childRoute: 'نقش‌ها',
  ),
  '/access/security-events': RouteBreadcrumbModel(
    title: 'رویدادهای امنیتی',
    parentRoute: 'مدیریت دسترسی',
    childRoute: 'رویدادهای امنیتی',
  ),
  '/access/roles/:roleId/edit/access': RouteBreadcrumbModel(
    title: 'ویرایش دسترسی نقش',
    parentRoute: 'مدیریت دسترسی',
    childRoute: 'ویرایش دسترسی',
  ),
  '/support/admin': RouteBreadcrumbModel(
    title: 'پشتیبانی',
    parentRoute: 'ارتباطات',
    childRoute: 'پشتیبانی',
  ),
  '/support/admin-requests': RouteBreadcrumbModel(
    title: 'درخواست‌های اداری',
    parentRoute: 'ارتباطات',
    childRoute: 'درخواست‌های اداری',
  ),
  '/support/graduation': RouteBreadcrumbModel(
    title: 'فارغ‌التحصیلی مرحله‌ای',
    parentRoute: 'ارتباطات',
    childRoute: 'فارغ‌التحصیلی مرحله‌ای',
  ),
  '/profiles/student-activities': RouteBreadcrumbModel(
    title: 'فعالیت فرهنگی/پژوهشی',
    parentRoute: 'پرونده‌ها',
    childRoute: 'فعالیت فرهنگی/پژوهشی',
  ),
  '/hr/employees': RouteBreadcrumbModel(
    title: 'کارکنان',
    parentRoute: 'منابع انسانی',
    childRoute: 'کارکنان',
  ),
  '/hr/bonuses': RouteBreadcrumbModel(
    title: 'کارانه و عملکرد',
    parentRoute: 'منابع انسانی',
    childRoute: 'کارانه و عملکرد',
  ),
  '/org/social-needs': RouteBreadcrumbModel(
    title: 'نیاز سازمانی اجتماعی',
    parentRoute: 'سازمان',
    childRoute: 'نیاز سازمانی اجتماعی',
  ),
  '/org/employers': RouteBreadcrumbModel(
    title: 'کارفرمایان',
    parentRoute: 'سازمان',
    childRoute: 'کارفرمایان',
  ),
  '/org/social-projects': RouteBreadcrumbModel(
    title: 'پروژه‌های اجتماعی',
    parentRoute: 'سازمان',
    childRoute: 'پروژه‌های اجتماعی',
  ),
  '/org/scholarships': RouteBreadcrumbModel(
    title: 'بورسیه‌ها',
    parentRoute: 'سازمان',
    childRoute: 'بورسیه‌ها',
  ),
  '/profiles/instructors': RouteBreadcrumbModel(
    title: 'بانک اساتید',
    parentRoute: 'آموزش',
    childRoute: 'بانک اساتید',
  ),
  '/faculty/courses': RouteBreadcrumbModel(
    title: 'دوره‌های من',
    parentRoute: 'آموزش',
    childRoute: 'دوره‌های من',
  ),
  '/faculty/schedule': RouteBreadcrumbModel(
    title: 'برنامه تدریس من',
    parentRoute: 'آموزش',
    childRoute: 'برنامه تدریس من',
  ),
  '/faculty/students': RouteBreadcrumbModel(
    title: 'دانشجویان دوره',
    parentRoute: 'آموزش',
    childRoute: 'دانشجویان دوره',
  ),
  '/faculty/grades': RouteBreadcrumbModel(
    title: 'ثبت نمره و حضور',
    parentRoute: 'آموزش',
    childRoute: 'ثبت نمره و حضور',
  ),
  '/faculty/profile': RouteBreadcrumbModel(
    title: 'پروفایل من در بانک اساتید',
    parentRoute: 'آموزش',
    childRoute: 'پروفایل من در بانک اساتید',
  ),
  '/messaging/admin': RouteBreadcrumbModel(
    title: 'چت و پیام‌رسانی',
    parentRoute: 'ارتباطات',
    childRoute: 'چت و پیام‌رسانی',
  ),
  '/user-insights/admin': RouteBreadcrumbModel(
    title: 'تحلیل رفتار کاربران',
    parentRoute: 'تحلیل رفتار',
    childRoute: 'خلاصه رفتار',
  ),
  '/matchmaking/marriages': RouteBreadcrumbModel(
    title: 'ازدواج‌ها',
    parentRoute: 'همسان‌یابی',
    childRoute: 'لیست ازدواج‌ها',
  ),
  '/matchmaking/marriages/:id': RouteBreadcrumbModel(
    title: 'جزئیات ازدواج',
    parentRoute: 'همسان‌یابی',
    childRoute: 'جزئیات ازدواج',
  ),
  '/customer-dashboard/notifications': RouteBreadcrumbModel(
    title: 'اعلان‌ها',
    parentRoute: '',
    childRoute: 'اعلان‌ها',
  ),
  '/system/kpi': RouteBreadcrumbModel(
    title: 'شاخص‌های سیستم',
    parentRoute: 'مدیریت سیستم',
    childRoute: 'شاخص‌ها',
  ),

  // ========== System (صفحهٔ سیستم — تب‌محور؛ هر URL تب خودش را باز می‌کند) ==========
  '/system/dashboard': RouteBreadcrumbModel(
    title: 'داشبورد سیستم',
    parentRoute: 'مدیریت سیستم',
    childRoute: 'داشبورد',
  ),
  '/system/audit': RouteBreadcrumbModel(
    title: 'گزارش‌های سیستم',
    parentRoute: 'مدیریت سیستم',
    childRoute: 'گزارش‌ها',
  ),
  '/system/workflow': RouteBreadcrumbModel(
    title: 'گردش کار سیستم',
    parentRoute: 'مدیریت سیستم',
    childRoute: 'گردش کار',
  ),
  '/system/notifications': RouteBreadcrumbModel(
    title: 'اعلان‌ها',
    parentRoute: 'مدیریت سیستم',
    childRoute: 'اعلان‌ها',
  ),
  '/system/scheduler': RouteBreadcrumbModel(
    title: 'تقویم و زمان‌بندی',
    parentRoute: 'مدیریت سیستم',
    childRoute: 'شیفت‌ها و زمان‌بندی',
  ),
  '/calendar-scheduling': RouteBreadcrumbModel(
    title: 'تقویم، منابع و کارگاه‌ها',
    parentRoute: 'پذیرش و نوبت‌دهی',
    childRoute: 'تقویم شعبه و کارگاه‌ها',
  ),
  '/calendar-scheduling/workshops/:id': RouteBreadcrumbModel(
    title: 'جزئیات کارگاه',
    parentRoute: 'تقویم، منابع و کارگاه‌ها',
    childRoute: 'جلسات، ثبت‌نام و حضور',
  ),
  '/system/score': RouteBreadcrumbModel(
    title: 'امتیازدهی سیستم',
    parentRoute: 'مدیریت سیستم',
    childRoute: 'امتیازات',
  ),

  // ========== Menus ==========
  '/menus/list': RouteBreadcrumbModel(
    title: 'منوها',
    parentRoute: 'مدیریت منوها',
    childRoute: 'لیست منوها',
  ),
  '/menus/create': RouteBreadcrumbModel(
    title: 'منوها',
    parentRoute: 'مدیریت منوها',
    childRoute: 'ایجاد منو',
  ),
  '/menus/edit/:id': RouteBreadcrumbModel(
    title: 'منوها',
    parentRoute: 'مدیریت منوها',
    childRoute: 'ویرایش منو',
  ),

  // ✅ ========== Matchmaking (همسان‌یابی) ==========
  '/matchmaking/cases': RouteBreadcrumbModel(
    title: 'پرونده‌ها',
    parentRoute: 'همسان‌یابی',
    childRoute: 'لیست پرونده‌ها',
  ),
  '/matchmaking/cases/detail/:id': RouteBreadcrumbModel(
    title: 'جزئیات پرونده',
    parentRoute: 'همسان‌یابی',
    childRoute: 'جزئیات پرونده',
  ),
  '/matchmaking/cases/:id': RouteBreadcrumbModel(
    title: 'جزئیات پرونده',
    parentRoute: 'همسان‌یابی',
    childRoute: 'جزئیات پرونده',
  ),
  '/matchmaking/workflow-features': RouteBreadcrumbModel(
    title: 'ویژگی‌های گردش‌کار',
    parentRoute: 'همسان‌یابی',
    childRoute: 'مدیریت ویژگی‌های گردش‌کار',
  ),
  '/matchmaking/workflows': RouteBreadcrumbModel(
    title: 'گردش‌کارها',
    parentRoute: 'همسان‌یابی',
    childRoute: 'مدیریت گردش‌کارها',
  ),

  // ✅ ========== Checkout (ثبت سفارش) ==========
  '/customer-dashboard/checkout': RouteBreadcrumbModel(
    title: 'ثبت سفارش',
    parentRoute: 'سبد خرید',
    childRoute: 'ثبت سفارش',
  ),

  // ✅ ========== کیف پول من (دسکتاپ) ==========
  '/customer-dashboard/wallet-desktop': RouteBreadcrumbModel(
    title: 'کیف پول من',
    parentRoute: 'پنل متقاضی',
    childRoute: 'کیف پول من',
  ),

  // ✅ ========== درباره ما (دسکتاپ) — بدون والد: فقط «خانه / درباره ما» ==========
  '/customer-dashboard/about-us-desktop': RouteBreadcrumbModel(
    title: 'درباره ما',
    parentRoute: '',
    childRoute: 'درباره ما',
    subtitle: 'با هم، مسیرهای بهتر',
  ),

  // ✅ ========== لیست دوره‌ها (مشتری) — آیتم تاپ‌لول منوی پایین، بدون والد ==========
  '/customer-dashboard/courses': RouteBreadcrumbModel(
    title: 'دوره‌های آموزشی',
    parentRoute: '',
    childRoute: 'دوره‌های آموزشی',
  ),

  // ✅ ========== لیست اخبار و اطلاعیه‌ها (مشتری) — بدون والد ==========
  '/customer-dashboard/blog': RouteBreadcrumbModel(
    title: 'اخبار و اطلاعیه‌ها',
    parentRoute: '',
    childRoute: 'اخبار و اطلاعیه‌ها',
  ),

  // ✅ ========== جزئیات دوره (مشتری) ==========
  '/customer-dashboard/course-details': RouteBreadcrumbModel(
    title: 'جزئیات دوره',
    parentRoute: 'دوره‌های آموزشی',
    childRoute: 'جزئیات دوره',
  ),

  // ✅ ========== جزئیات خبر (مشتری) ==========
  '/customer-dashboard/blog-detail': RouteBreadcrumbModel(
    title: 'جزئیات خبر',
    parentRoute: 'اخبار و اطلاعیه‌ها',
    childRoute: 'جزئیات خبر',
  ),

  // ✅ ========== کیف پول من (لینک مشترک ریسپانسیو) ==========
  '/customer-dashboard/wallet': RouteBreadcrumbModel(
    title: 'کیف پول من',
    parentRoute: 'پنل متقاضی',
    childRoute: 'کیف پول من',
  ),

  // ✅ ========== پلن‌های اشتراک (لینک مشترک ریسپانسیو) — بدون والد ==========
  '/customer-dashboard/subscriptions': RouteBreadcrumbModel(
    title: 'پلن‌های اشتراک',
    parentRoute: '',
    childRoute: 'پلن‌های اشتراک',
  ),

  // ✅ ========== تخفیف‌های من (لینک مشترک ریسپانسیو) ==========
  '/customer-dashboard/offers': RouteBreadcrumbModel(
    title: 'تخفیف\u200cهای من',
    parentRoute: 'پنل متقاضی',
    childRoute: 'تخفیف\u200cهای من',
  ),

  // ✅ ========== سفارش‌های من (لینک مشترک ریسپانسیو) ==========
  '/customer-dashboard/my-orders': RouteBreadcrumbModel(
    title: 'سفارش‌های من',
    parentRoute: 'خانه',
    childRoute: 'سفارش‌های من',
  ),

  // ✅ ========== سبد خرید (مشتری) — بدون والد ==========
  '/customer-dashboard/cart': RouteBreadcrumbModel(
    title: 'سبد خرید',
    parentRoute: '',
    childRoute: 'سبد خرید',
  ),

  // ✅ ========== درباره ما (لینک مشترک ریسپانسیو) — بدون والد ==========
  '/customer-dashboard/about-us': RouteBreadcrumbModel(
    title: 'درباره ما',
    parentRoute: '',
    childRoute: 'درباره ما',
    subtitle: 'با هم، مسیرهای بهتر',
  ),

  // ✅ ========== امنیت و حریم خصوصی (لینک مشترک ریسپانسیو) — بدون والد ==========
  '/customer-dashboard/security-privacy': RouteBreadcrumbModel(
    title: 'امنیت و حریم خصوصی',
    parentRoute: '',
    childRoute: 'امنیت و حریم خصوصی',
  ),

  // ✅ ========== پشتیبانی (لینک مشترک ریسپانسیو) — بدون والد ==========
  '/customer-dashboard/support': RouteBreadcrumbModel(
    title: 'پشتیبانی',
    parentRoute: '',
    childRoute: 'پشتیبانی',
  ),

  // ✅ ========== ویزارد همسان‌گزینی — بدون والد ==========
  '/customer-dashboard/path-wizard': RouteBreadcrumbModel(
    title: 'همسان‌گزینی',
    parentRoute: '',
    childRoute: 'همسان‌گزینی',
  ),

  // ✅ ========== دستیار هوشمند (رفع تناقض) — بدون والد ==========
  '/customer-dashboard/ai-chat': RouteBreadcrumbModel(
    title: 'دستیار هوشمند',
    parentRoute: '',
    childRoute: 'دستیار هوشمند',
  ),

  // ✅ ========== کاتالوگ آزمون‌های شخصیت (خرید/ثبت‌نام) — بدون والد ==========
  '/personality-tests/exams': RouteBreadcrumbModel(
    title: 'آزمون‌ها',
    parentRoute: '',
    childRoute: 'خرید و شرکت در آزمون',
  ),

  // ✅ ========== آزمون‌های خریداری‌شده — بدون والد ==========
  '/personality-tests/my-exams': RouteBreadcrumbModel(
    title: 'آزمون‌های من',
    parentRoute: '',
    childRoute: 'آزمون‌های خریداری‌شده',
  ),

  // ✅ ========== جستجوی هوشمند (لینک موبایل/ریسپانسیو) — بدون والد ==========
  '/customer-dashboard/smart-search-mobile': RouteBreadcrumbModel(
    title: 'جستجوی هوشمند',
    parentRoute: '',
    childRoute: 'جستجوی هوشمند',
  ),

  // ✅ ========== پروفایل — بدون والد (مشتری و کارکنان) ==========
  '/customer-dashboard/profile': RouteBreadcrumbModel(
    title: 'حساب من',
    parentRoute: '',
    childRoute: 'حساب من',
  ),

  // ✅ ========== تنظیمات پروفایل — بدون والد ==========
  '/customer-dashboard/profile-settiengs': RouteBreadcrumbModel(
    title: 'حساب من',
    parentRoute: '',
    childRoute: 'حساب من',
  ),

  // ✅ ========== دوره‌ها و آزمون‌های من — بدون والد ==========
  '/customer-dashboard/my-courses-exams': RouteBreadcrumbModel(
    title: 'دوره‌ها و آزمون‌های من',
    parentRoute: '',
    childRoute: 'دوره‌ها و آزمون‌های من',
  ),
  '/customer-dashboard/saved': RouteBreadcrumbModel(
    title: 'ذخیره‌شده‌ها',
    parentRoute: '',
    childRoute: 'ذخیره‌شده‌ها',
  ),

  // ✅ ========== ادامه دوره (یادگیری) — والد: دوره‌های من ==========
  '/customer-dashboard/course-learn': RouteBreadcrumbModel(
    title: 'ادامه دوره',
    parentRoute: 'دوره‌های من',
    childRoute: 'ادامه دوره',
  ),

  // ✅ ========== Certificate Designer (ویرایشگر قالب گواهینامه) ==========
  // '/customer-dashboard/certificate-designer': RouteBreadcrumbModel(
  //   title: 'ویرایشگر قالب گواهینامه',
  //   parentRoute: 'دوره‌ها و آموزش',
  //   childRoute: 'طراحی قالب گواهینامه',
  // ),

  // ✅ ========== Subscription Admin (قابلیت‌های اشتراک / اشتراک‌ها) ==========
  '/subscriptions/features': RouteBreadcrumbModel(
    title: 'قابلیت‌های اشتراک',
    parentRoute: 'اشتراک‌ها',
    childRoute: 'قابلیت‌های اشتراک',
  ),
  '/subscriptions/list': RouteBreadcrumbModel(
    title: 'اشتراک‌ها',
    parentRoute: 'اشتراک‌ها',
    childRoute: 'مدیریت اشتراک‌ها',
  ),
  '/subscriptions/regions': RouteBreadcrumbModel(
    title: 'دسترسی موسسه',
    parentRoute: 'اشتراک‌ها',
    childRoute: 'وتوی ماژول و سهمیهٔ مراکز',
  ),

  // ✅ ========== Smart Match Dashboard (تحلیل همسان‌گزینی) ==========
  '/customer-dashboard/smart-match': RouteBreadcrumbModel(
    title: 'تحلیل همسان‌گزینی',
    parentRoute: 'همسان‌گزینی',
    childRoute: 'تحلیل همسان‌گزینی',
  ),

  // ✅ ========== User Assets (مدیریت دارایی کاربران) ==========
  '/users/assets': RouteBreadcrumbModel(
    title: 'مدیریت دارایی کاربران',
    parentRoute: 'مالی',
    childRoute: 'نام، کیف‌پول و اشتراک',
  ),

  // ✅ ========== Wallets Management (کیف پول‌ها) ==========
  '/wallets': RouteBreadcrumbModel(
    title: 'کیف پول‌ها',
    parentRoute: 'مالی',
    childRoute: 'مدیریت کیف پول‌ها',
  ),
  '/wallets/scope': RouteBreadcrumbModel(
    title: 'کیف‌پول من و سازمان',
    parentRoute: 'مالی',
    childRoute: 'کیف‌پول من و سازمان',
  ),

  // ✅ ========== Wheel Segment Add (افزودن بخش به گردونه) ==========
  '/wheels/admin/segments': RouteBreadcrumbModel(
    title: 'گردونه جایزه',
    parentRoute: 'بازاریابی',
    childRoute: 'افزودن بخش به گردونه',
  ),

  // ✅ ========== Wheels List (گردونه‌های شانس) ==========
  '/wheels/admin': RouteBreadcrumbModel(
    title: 'گردونه‌های شانس',
    parentRoute: 'بازاریابی',
    childRoute: 'گردونه‌های شانس',
  ),

  // ✅ ========== Wheel Manage (مدیریت گردونه) ==========
  '/wheels/admin/manage': RouteBreadcrumbModel(
    title: 'مدیریت گردونه',
    parentRoute: 'گردونه‌های شانس',
    childRoute: 'مدیریت گردونه',
  ),
  '/games/admin': RouteBreadcrumbModel(
    title: 'بازی‌ها',
    parentRoute: 'بازاریابی',
    childRoute: 'بازی‌ها',
  ),
  '/games/admin/manage': RouteBreadcrumbModel(
    title: 'مدیریت جوایز بازی',
    parentRoute: 'بازی‌ها',
    childRoute: 'جوایز',
  ),
  '/campaigns/admin/flow': RouteBreadcrumbModel(
    title: 'مسیر مشتری',
    parentRoute: 'کمپین‌ها',
    childRoute: 'مسیر',
  ),

  // ✅ ========== Finance Settings (تنظیمات مالی) ==========
  '/commerce/settings': RouteBreadcrumbModel(
    title: 'تنظیمات مالی',
    parentRoute: 'تنظیمات',
    childRoute: 'تنظیمات مالی',
  ),

  // ✅ مرکز عملیات کامرس — صف Exceptionها
  '/commerce/ops': RouteBreadcrumbModel(
    title: 'مرکز عملیات کامرس',
    parentRoute: 'کامرس',
    childRoute: 'عملیات',
  ),
  // ✅ ========== Commerce admin (اشتراک و فروش) ==========
  '/subscriptions/plans': RouteBreadcrumbModel(
    title: 'مدیریت پلن‌ها',
    parentRoute: 'اشتراک‌ها',
    childRoute: 'مدیریت پلن‌ها',
  ),
  '/client-subscriptions/plans': RouteBreadcrumbModel(
    title: 'پلن‌های مراجع',
    parentRoute: 'اشتراک‌ها و پلن‌ها',
    childRoute: 'پلن‌های مراجع',
  ),
  '/revenue/admin': RouteBreadcrumbModel(
    title: 'مدیریت درآمدها',
    parentRoute: 'مدیریت مالی',
    childRoute: 'مدیریت درآمدها',
  ),
  '/wallets/transactions': RouteBreadcrumbModel(
    title: 'مدیریت درآمدها',
    parentRoute: 'مدیریت مالی',
    childRoute: 'تراکنش‌های کیف‌پول',
  ),
  '/orders/admin': RouteBreadcrumbModel(
    title: 'مدیریت درآمدها',
    parentRoute: 'مدیریت مالی',
    childRoute: 'سفارش‌ها',
  ),
  '/orders/admin/detail': RouteBreadcrumbModel(
    title: 'جزئیات سفارش',
    parentRoute: 'سفارش‌ها',
    childRoute: 'جزئیات سفارش',
  ),
  '/payments/admin': RouteBreadcrumbModel(
    title: 'مدیریت درآمدها',
    parentRoute: 'مدیریت مالی',
    childRoute: 'پرداخت‌ها',
  ),
  '/refunds/admin': RouteBreadcrumbModel(
    title: 'بازگشت وجه',
    parentRoute: 'فروش',
    childRoute: 'مدیریت بازگشت وجه',
  ),
  '/discounts/admin': RouteBreadcrumbModel(
    title: 'مدیریت تخفیف‌ها',
    parentRoute: 'فروش',
    childRoute: 'تخفیف‌ها',
  ),
  '/comments/admin': RouteBreadcrumbModel(
    title: 'مدیریت نظرات',
    parentRoute: 'محتوا',
    childRoute: 'نظرات',
  ),
  '/campaigns/admin': RouteBreadcrumbModel(
    title: 'کمپین‌ها',
    parentRoute: 'فروش',
    childRoute: 'مدیریت کمپین‌ها',
  ),
  '/gamification/admin': RouteBreadcrumbModel(
    title: 'داشبورد گیمیفیکیشن',
    parentRoute: 'بازاریابی',
    childRoute: 'داشبورد گیمیفیکیشن',
  ),
  '/rewards/admin': RouteBreadcrumbModel(
    title: 'کاتالوگ جوایز',
    parentRoute: 'بازاریابی',
    childRoute: 'جوایز',
  ),

  // ✅ ========== Stories (استوری‌ها) ==========
  '/stories': RouteBreadcrumbModel(
    title: 'مدیریت استوری',
    parentRoute: 'استوری‌ها',
    childRoute: 'استوری‌ها',
  ),
  '/stories/templates': RouteBreadcrumbModel(
    title: 'قالب‌های استوری',
    parentRoute: 'استوری‌ها',
    childRoute: 'قالب‌ها',
  ),
  '/stories/analytics': RouteBreadcrumbModel(
    title: 'تحلیل استوری',
    parentRoute: 'استوری‌ها',
    childRoute: 'تحلیل',
  ),
  // دو درِ ساخت — این نشانی‌ها فقط ادیتور را راه می‌اندازند (سطرهای جدول منو).
  '/stories/create-simple': RouteBreadcrumbModel(
    title: 'ایجاد استوری سریع',
    parentRoute: 'استوری‌ها',
    childRoute: 'ایجاد سریع',
  ),
  '/stories/create-advanced': RouteBreadcrumbModel(
    title: 'ایجاد استوری پیشرفته',
    parentRoute: 'استوری‌ها',
    childRoute: 'ایجاد پیشرفته',
  ),
  '/wheels/admin/results': RouteBreadcrumbModel(
    title: 'نتایج گردونه',
    parentRoute: 'گردونه‌های شانس',
    childRoute: 'نتایج گردونه',
  ),

  // ✅ ========== Program Type Selector (برنامه ات چیه؟) ==========
  '/customer-dashboard/program-type-selector': RouteBreadcrumbModel(
    title: 'برنامه ات چیه؟',
    parentRoute: 'رویدادها و برنامه‌ها',
    childRoute: 'انتخاب نوع برنامه',
  ),

  // ✅ ========== Blog (بلاگ) ==========
  '/blog/management': RouteBreadcrumbModel(
    title: 'مدیریت اخبار',
    parentRoute: 'اطلاع‌رسانی',
    childRoute: 'مدیریت اخبار',
  ),
  '/blog/create': RouteBreadcrumbModel(
    title: 'ایجاد خبر جدید',
    parentRoute: 'اطلاع‌رسانی',
    childRoute: 'ایجاد خبر جدید',
  ),
  // 🧱 محتوای ثابت — صفحهٔ مستقل (تبی بود که از مدیریت اخبار جدا شد)
  '/blog/static-content': RouteBreadcrumbModel(
    title: 'مدیریت محتوای ثابت',
    parentRoute: 'اطلاع‌رسانی',
    childRoute: 'مدیریت محتوای ثابت',
  ),

  // ✅ ========== Course (مدیریت دوره‌ها) ==========
  '/course/courses': RouteBreadcrumbModel(
    title: 'مدیریت دوره‌ها',
    parentRoute: 'مدیریت آموزش',
    childRoute: 'دوره‌ها',
  ),
  '/course/create': RouteBreadcrumbModel(
    title: 'ایجاد دوره',
    parentRoute: 'مدیریت آموزش',
    childRoute: 'ایجاد دوره',
  ),
  '/course/certificates': RouteBreadcrumbModel(
    title: 'گواهینامه‌ها',
    parentRoute: 'مدیریت آموزش',
    childRoute: 'گواهینامه‌ها',
  ),
  // '/course/certificate-templates': RouteBreadcrumbModel(
  //   title: 'قالب گواهینامه‌ها',
  //   parentRoute: 'مدیریت آموزش',
  //   childRoute: 'قالب گواهینامه‌ها',
  // ),
  '/course/categories': RouteBreadcrumbModel(
    title: 'دسته‌بندی دوره‌ها',
    parentRoute: 'مدیریت آموزش',
    childRoute: 'دسته‌بندی دوره‌ها',
  ),
  '/course/types': RouteBreadcrumbModel(
    title: 'انواع دوره',
    parentRoute: 'مدیریت آموزش',
    childRoute: 'انواع دوره',
  ),
  '/course/tags': RouteBreadcrumbModel(
    title: 'برچسب‌های دوره',
    parentRoute: 'مدیریت آموزش',
    childRoute: 'برچسب‌های دوره',
  ),
  '/course/orders': RouteBreadcrumbModel(
    title: 'سفارش‌ها',
    parentRoute: 'مدیریت آموزش',
    childRoute: 'سفارش‌ها',
  ),
  '/course/enrollments': RouteBreadcrumbModel(
    title: 'ثبت‌نام‌ها',
    parentRoute: 'مدیریت آموزش',
    childRoute: 'مدیریت ثبت‌نام‌ها',
  ),
  '/course/payments': RouteBreadcrumbModel(
    title: 'پرداخت‌های دوره',
    parentRoute: 'مدیریت آموزش',
    childRoute: 'پرداخت‌ها',
  ),
  '/personality-tests/admin/exams': RouteBreadcrumbModel(
    title: 'مدیریت آزمون‌ها',
    parentRoute: 'آزمون‌های شخصیت',
    childRoute: 'مدیریت آزمون‌ها',
  ),
  '/personality-tests/admin/results': RouteBreadcrumbModel(
    title: 'نتایج آزمون‌ها',
    parentRoute: 'آزمون‌های شخصیت',
    childRoute: 'نتایج آزمون‌ها',
  ),
  '/customer-dashboard/pair-analysis': RouteBreadcrumbModel(
    title: 'تحلیل دو نفره',
    parentRoute: 'همسان‌گزینی',
    childRoute: 'تحلیل دو نفره',
  ),

  // ✅ ========== Smart Search Desktop (جستجوی هوشمند) ==========
  '/customer-dashboard/smart-search-results': RouteBreadcrumbModel(
    title: 'جستجوی هوشمند',
    parentRoute: 'همسان‌گزینی',
    childRoute: 'نتایج جستجوی هوشمند',
  ),
  '/matchmaking/smart-search-desktop': RouteBreadcrumbModel(
    title: 'جستجوی هوشمند',
    parentRoute: 'همسان‌گزینی',
    childRoute: 'جستجوی هوشمند',
  ),

  // ✅ ========== Certificate Templates (قالب‌های گواهینامه) ==========
  '/customer-dashboard/certificate-templates': RouteBreadcrumbModel(
    title: 'قالب‌های گواهینامه',
    parentRoute: 'گواهینامه‌ها',
    childRoute: 'قالب‌های گواهینامه',
  ),

  // ========== Cloud ==========
  '/cloud/regions': RouteBreadcrumbModel(
    title: 'مؤسسه‌ها و واحدها',
    parentRoute: 'مدیریت PhdRoom',
    childRoute: 'مدیریت مؤسسه‌ها و واحدهای آموزشی',
  ),
  '/cloud/centers': RouteBreadcrumbModel(
    title: 'مراکز',
    parentRoute: 'مدیریت ابر',
    childRoute: 'لیست مراکز',
  ),

  // ========== Users ==========
  '/accounts/users': RouteBreadcrumbModel(
    title: 'کاربران',
    parentRoute: 'مدیریت کاربران',
    childRoute: 'لیست کاربران',
  ),

  // ========== Audit trail (W0-02) ==========
  '/audit-trail/data-access': RouteBreadcrumbModel(
    title: 'لاگ دسترسی به داده',
    parentRoute: 'ممیزی و امنیت',
    childRoute: 'لاگ دسترسی',
  ),
  '/audit-trail/security-events': RouteBreadcrumbModel(
    title: 'رویدادهای امنیتی',
    parentRoute: 'مدیریت دسترسی',
    childRoute: 'رویدادهای امنیتی',
  ),
  '/audit/security-events': RouteBreadcrumbModel(
    title: 'رویدادهای امنیتی',
    parentRoute: 'مدیریت دسترسی',
    childRoute: 'رویدادهای امنیتی',
  ),

  // ========== Resources / Catalog / Consent / Documents ==========
  '/resources/manage': RouteBreadcrumbModel(
    title: 'مدیریت منابع',
    parentRoute: 'منابع مرکز',
    childRoute: 'مدیریت منابع',
  ),
  '/service-catalog/manage': RouteBreadcrumbModel(
    title: 'کاتالوگ خدمات',
    parentRoute: 'خدمات',
    childRoute: 'کاتالوگ خدمات',
  ),
  '/consent/manage': RouteBreadcrumbModel(
    title: 'رضایت‌نامه‌ها',
    parentRoute: 'رضایت و حریم خصوصی',
    childRoute: 'رضایت‌نامه‌ها',
  ),
  '/documents/manage': RouteBreadcrumbModel(
    title: 'اسناد امن',
    parentRoute: 'اسناد',
    childRoute: 'اسناد امن',
  ),

  // ========== Profiles (W0-05) ==========
  '/profiles/clients': RouteBreadcrumbModel(
    title: 'مراجعان و پرونده‌ها',
    parentRoute: 'پرونده و بالین',
    childRoute: 'فضای کار یکپارچه',
  ),
  '/profiles/providers': RouteBreadcrumbModel(
    title: 'متخصصان',
    parentRoute: 'پروفایل‌ها',
    childRoute: 'فهرست متخصصان',
  ),
  '/profiles/invitations': RouteBreadcrumbModel(
    title: 'دعوت‌نامه‌ها',
    parentRoute: 'پروفایل‌ها',
    childRoute: 'مدیریت دعوت',
  ),
  '/centers/manage': RouteBreadcrumbModel(
    title: 'مدیریت مرکز',
    parentRoute: 'مدیریت مرکز و تنظیمات',
    childRoute: 'پروفایل، شعب، منابع، نگاشت نقش، ماژول',
  ),
  '/desk/dashboard': RouteBreadcrumbModel(
    title: 'داشبورد و گزارش‌ها',
    parentRoute: 'مالی و گزارش‌ها',
    childRoute: 'پیشخوان امروز',
  ),
  '/desk/reception': RouteBreadcrumbModel(
    title: 'میز پذیرش',
    parentRoute: 'پذیرش و نوبت‌دهی',
    childRoute: 'پذیرش امروز، لیست انتظار، تریاژ',
  ),
  '/screening/triage': RouteBreadcrumbModel(
    title: 'غربالگری و تریاژ',
    parentRoute: 'میز پذیرش',
    childRoute: 'فضای کار پذیرش · تب تریاژ',
  ),
  '/clinical-cases': RouteBreadcrumbModel(
    title: 'پرونده‌های بالینی',
    parentRoute: 'عملیات بالینی',
    childRoute: 'فهرست پرونده‌های مجاز',
  ),
  '/clinical-cases/:id': RouteBreadcrumbModel(
    title: 'جزئیات پرونده',
    parentRoute: 'پرونده‌های بالینی',
    childRoute: 'هسته پرونده',
  ),
  '/clinical-cases/:id/parties': RouteBreadcrumbModel(
    title: 'اعضای پرونده',
    parentRoute: 'پرونده‌های بالینی',
    childRoute: 'زوج/خانواده/کودک',
  ),
  '/clinical-cases/:id/my-view': RouteBreadcrumbModel(
    title: 'نمای عضو',
    parentRoute: 'پرونده‌های بالینی',
    childRoute: 'نمای مجاز عضو',
  ),
  '/clinical-cases/:id/members': RouteBreadcrumbModel(
    title: 'تیم پرونده',
    parentRoute: 'پرونده‌های بالینی',
    childRoute: 'اعضا و Grant',
  ),
  '/clinical-cases/:id/notes': RouteBreadcrumbModel(
    title: 'یادداشت‌های بالینی',
    parentRoute: 'پرونده‌های بالینی',
    childRoute: 'پیش‌نویس، قفل و اصلاح افزوده',
  ),
  '/clinical-cases/:id/documents': RouteBreadcrumbModel(
    title: 'پیوست‌های پرونده',
    parentRoute: 'پرونده‌های بالینی',
    childRoute: 'فایل‌های پیوست',
  ),
  '/service-sessions': RouteBreadcrumbModel(
    title: 'تقویم و زمان‌بندی',
    parentRoute: 'عملیات بالینی',
    childRoute: 'نوبت‌ها و جلسات',
  ),
  '/service-sessions/:id': RouteBreadcrumbModel(
    title: 'جزئیات و مستندسازی جلسه',
    parentRoute: 'میزکار جلسه امروز',
    childRoute: 'حضور و یادداشت',
  ),
  '/service-sessions/:id/lock': RouteBreadcrumbModel(
    title: 'قفل جلسه',
    parentRoute: 'میزکار جلسه امروز',
    childRoute: 'قفل پس از مستندسازی',
  ),
  '/online-meetings/join': RouteBreadcrumbModel(
    title: 'تقویم و زمان‌بندی',
    parentRoute: 'عملیات بالینی',
    childRoute: 'تقویم نوبت‌ها',
  ),
  '/online-meetings/:id': RouteBreadcrumbModel(
    title: 'وضعیت جلسه آنلاین',
    parentRoute: 'جلسه آنلاین',
    childRoute: 'وضعیت اتاق',
  ),
  '/online-meetings/:id/waiting': RouteBreadcrumbModel(
    title: 'اتاق انتظار متخصص',
    parentRoute: 'جلسه آنلاین',
    childRoute: 'تأیید ورود مراجع',
  ),
  '/ai-gateway/config': RouteBreadcrumbModel(
    title: 'پیکربندی',
    parentRoute: 'هوش مصنوعی',
    childRoute: 'پیکربندی',
  ),
  '/ai-gateway/logs': RouteBreadcrumbModel(
    title: 'تاریخچه تماس‌ها',
    parentRoute: 'هوش مصنوعی',
    childRoute: 'تاریخچه تماس‌ها',
  ),
  '/ai-gateway/drafts': RouteBreadcrumbModel(
    title: 'صف تأیید پیش‌نویس',
    parentRoute: 'هوش مصنوعی',
    childRoute: 'صف تأیید پیش‌نویس',
  ),
  '/group-events': RouteBreadcrumbModel(
    title: 'کارگاه‌ها و جلسات گروهی',
    parentRoute: 'عملیات',
    childRoute: 'فهرست کارگاه‌ها',
  ),
  '/group-events/:id': RouteBreadcrumbModel(
    title: 'جزئیات و ثبت‌نام کارگاه',
    parentRoute: 'کارگاه‌ها و جلسات گروهی',
    childRoute: 'جزئیات',
  ),
  '/group-events/:id/attendance': RouteBreadcrumbModel(
    title: 'حضور گروهی',
    parentRoute: 'کارگاه‌ها و جلسات گروهی',
    childRoute: 'حضور',
  ),
  '/support/center/tickets': RouteBreadcrumbModel(
    title: 'صندوق تیکت مرکز',
    parentRoute: 'پشتیبانی',
    childRoute: 'صف تننت',
  ),
  '/support/center/tickets/:id': RouteBreadcrumbModel(
    title: 'جزئیات تیکت مرکز',
    parentRoute: 'صندوق تیکت مرکز',
    childRoute: 'جزئیات',
  ),
  '/waitlist': RouteBreadcrumbModel(
    title: 'لیست انتظار',
    parentRoute: 'میز پذیرش',
    childRoute: 'فضای کار پذیرش · تب انتظار',
  ),
  '/accounting/ledger': RouteBreadcrumbModel(
    title: 'دفتر و اسناد',
    parentRoute: 'حسابداری',
    childRoute: 'دفتر کل',
  ),
  '/accounting/trial-balance': RouteBreadcrumbModel(
    title: 'تراز آزمایشی',
    parentRoute: 'حسابداری',
    childRoute: 'تراز',
  ),
  '/accounting/settlements': RouteBreadcrumbModel(
    title: 'مالی، تسویه و سازمان‌ها',
    parentRoute: 'حسابداری',
    childRoute: 'مالی، تسویه و سازمان‌ها',
  ),
  '/accounting/invoices': RouteBreadcrumbModel(
    title: 'فاکتور داخلی',
    parentRoute: 'حسابداری',
    childRoute: 'فاکتور',
  ),
  '/center-plans': RouteBreadcrumbModel(
    title: 'پلن مراکز مشاوره',
    parentRoute: 'اشتراک‌ها',
    childRoute: 'پلن مراکز مشاوره',
  ),
  '/center-plans/current': RouteBreadcrumbModel(
    title: 'اشتراک مرکز جاری',
    parentRoute: 'اشتراک‌ها',
    childRoute: 'اشتراک جاری',
  ),
  '/resource-sharing/agreements': RouteBreadcrumbModel(
    title: 'قراردادهای اشتراک منابع',
    parentRoute: 'اشتراک منابع',
    childRoute: 'قراردادها',
  ),
  '/resource-sharing/shared-capacity': RouteBreadcrumbModel(
    title: 'ظرفیت اشتراکی',
    parentRoute: 'اشتراک منابع',
    childRoute: 'ظرفیت',
  ),
  '/integrations/hatef-links': RouteBreadcrumbModel(
    title: 'وضعیت پیوند جانا',
    parentRoute: 'اتصالات',
    childRoute: 'جانا',
  ),
  '/referrals': RouteBreadcrumbModel(
    title: 'ثبت و پیگیری ارجاع',
    parentRoute: 'عملیات بالینی',
    childRoute: 'ارجاع',
  ),
  '/referrals/inbox': RouteBreadcrumbModel(
    title: 'کارتابل ارجاع ورودی',
    parentRoute: 'عملیات بالینی',
    childRoute: 'کارتابل ارجاع',
  ),
  '/clinical-supervision/cases': RouteBreadcrumbModel(
    title: 'پرونده‌های زیرنظر',
    parentRoute: 'عملیات بالینی',
    childRoute: 'نظارت بالینی',
  ),
  '/clinical-supervision/feedback': RouteBreadcrumbModel(
    title: 'ثبت بازخورد ناظر',
    parentRoute: 'عملیات بالینی',
    childRoute: 'بازخورد نظارت',
  ),
  '/organizations': RouteBreadcrumbModel(
    title: 'سازمان‌ها',
    parentRoute: 'سازمانی',
    childRoute: 'فهرست',
  ),
  '/organizations/contracts': RouteBreadcrumbModel(
    title: 'قرارداد و سهمیه',
    parentRoute: 'سازمانی',
    childRoute: 'قرارداد',
  ),
  '/organizations/reports': RouteBreadcrumbModel(
    title: 'گزارش تجمیعی',
    parentRoute: 'سازمانی',
    childRoute: 'گزارش',
  ),
  '/reporting/indicators': RouteBreadcrumbModel(
    title: 'داشبورد و گزارش‌ها',
    parentRoute: 'مالی و گزارش‌ها',
    childRoute: 'پیشخوان امروز و گزارش‌های مدیریتی',
  ),
  '/reporting/run': RouteBreadcrumbModel(
    title: 'اجرای گزارش',
    parentRoute: 'گزارش‌ها',
    childRoute: 'اجرا',
  ),
  '/reporting/history': RouteBreadcrumbModel(
    title: 'تاریخچه خروجی',
    parentRoute: 'گزارش‌ها',
    childRoute: 'تاریخچه',
  ),
  '/care-plans': RouteBreadcrumbModel(
    title: 'ویرایش برنامه مشاوره',
    parentRoute: 'عملیات بالینی',
    childRoute: 'برنامه مشاوره',
  ),
  '/care-plans/homework': RouteBreadcrumbModel(
    title: 'فهرست تکالیف درمانگر',
    parentRoute: 'برنامه مشاوره',
    childRoute: 'تکالیف درمانگر',
  ),
  '/care-plans/my-homework': RouteBreadcrumbModel(
    title: 'تکالیف من',
    parentRoute: 'برنامه مشاوره',
    childRoute: 'تکالیف مراجع',
  ),
  '/care-plans/:id': RouteBreadcrumbModel(
    title: 'جزئیات برنامه مشاوره',
    parentRoute: 'برنامه مشاوره',
    childRoute: 'اهداف و تکالیف',
  ),
  '/assessments/instruments': RouteBreadcrumbModel(
    title: 'ابزارهای سنجش',
    parentRoute: 'سنجش پیشرفت',
    childRoute: 'مدیریت ابزار',
  ),
  '/assessments/administer': RouteBreadcrumbModel(
    title: 'اجرای آزمون',
    parentRoute: 'سنجش پیشرفت',
    childRoute: 'ثبت نتیجه پرونده',
  ),
  '/assessments/progress': RouteBreadcrumbModel(
    title: 'پیشرفت سنجش',
    parentRoute: 'سنجش پیشرفت',
    childRoute: 'تاریخچه و نمودار',
  ),
  '/form-builder/manage': RouteBreadcrumbModel(
    title: 'فرم‌ساز',
    parentRoute: 'فرم‌ساز',
    childRoute: 'تعاریف، پیش‌نمایش، پاسخ‌ها',
  ),

  // اگر مسیرهای grid و profile نیاز دارید:
  // '/users/grid': RouteBreadcrumbModel(
  //   title: 'کاربران',
  //   parentRoute: 'کاربران',
  //   childRoute: 'نمایش گرید',
  // ),
  // '/users/profile': RouteBreadcrumbModel(
  //   title: 'پروفایل کاربر',
  //   parentRoute: 'کاربران',
  //   childRoute: 'پروفایل',
  // ),

  // ========== Tables ==========
  '/tables/basic-table': RouteBreadcrumbModel(
    title: 'جدول',
    parentRoute: 'جدول‌ها',
    childRoute: 'جدول پایه',
  ),
  '/tables/data-table': RouteBreadcrumbModel(
    title: 'جدول',
    parentRoute: 'جدول‌ها',
    childRoute: 'جدول داده',
  ),

  // ========== Forms ==========
  '/forms/basic-forms': RouteBreadcrumbModel(
    title: 'فرم‌ها',
    parentRoute: 'فرم‌ها',
    childRoute: 'فرم‌های پایه',
  ),
  '/forms/form-select': RouteBreadcrumbModel(
    title: 'فرم‌ها',
    parentRoute: 'فرم‌ها',
    childRoute: 'انتخاب در فرم',
  ),
  '/forms/form-validation': RouteBreadcrumbModel(
    title: 'فرم‌ها',
    parentRoute: 'فرم‌ها',
    childRoute: 'اعتبارسنجی فرم',
  ),
  '/forms/matchmaking-wizard': RouteBreadcrumbModel(
    title: 'همسان‌گزینی',
    parentRoute: 'فرم‌ها',
    childRoute: 'فرم همسان‌گزینی',
  ),

  // ========== Components ==========
  '/components/dragndrop': RouteBreadcrumbModel(
    title: 'کامپوننت‌ها',
    parentRoute: 'کامپوننت‌ها',
    childRoute: 'کشیدن و رها کردن',
  ),

  // ========== Pages ==========
  '/pages/404': RouteBreadcrumbModel(
    title: 'صفحات',
    parentRoute: 'صفحات',
    childRoute: 'صفحه پیدا نشد',
  ),
};

// ========== دیکشنری عنوان‌های صفحات مشتری (MobilePageHeader) ==========
// عنوان هدر موبایل فقط در همین‌جا تنظیم می‌شود و نیازی به تغییر در صفحات نیست
const Map<String, String> pageHeaderTitleMap = {
  // ========== Customer Dashboard ==========
  '/customer-dashboard': 'پنل متقاضی',
  '/customer-dashboard/home': 'همسان‌گزینی',
  '/customer-dashboard/smart-home': 'همسان‌گزینی هوشمند',
  '/customer-dashboard/virtual-meeting': 'جلسه مجازی',
  '/customer-dashboard/subscriptions': 'پلن‌های اشتراک',
  '/customer-dashboard/course-details': 'جزئیات دوره',
  '/customer-dashboard/course-details-mobile': 'جزئیات دوره',
  '/customer-dashboard/course-details-mobile-new': 'جزئیات دوره',
  '/customer-dashboard/courses': 'دوره‌های آموزشی',
  '/customer-dashboard/my-courses': 'دوره‌های من',
  '/customer-dashboard/course-learn': 'ادامه دوره',
  '/customer-dashboard/my-courses-exams': 'دوره‌ها و آزمون‌های من',
  '/customer-dashboard/saved': 'ذخیره‌شده‌ها',
  '/customer-dashboard/my-orders': 'سفارش‌های من',
  '/customer-dashboard/my-orders-premium': 'سفارش‌های من',
  '/customer-dashboard/support': 'پشتیبانی',
  '/customer-dashboard/blog': 'اخبار و اطلاعیه‌ها',
  '/customer-dashboard/blog-detail': 'جزئیات خبر',
  '/customer-dashboard/wallet': 'کیف پول من',
  '/customer-dashboard/offers': 'تخفیف\u200cهای من',
  '/customer-dashboard/couple-dashboard': 'داشبورد زوجین',
  '/customer-dashboard/couple-intro': 'جزئیات معرفی',
  '/customer-dashboard/meetings-calendar': 'جلسات و تقویم من',
  '/customer-dashboard/about-us': 'درباره ما',
  '/customer-dashboard/profile': 'حساب من',
  '/customer-dashboard/profile-settiengs': 'حساب من',
  '/customer-dashboard/profile-settings': 'حساب من',
  '/customer-dashboard/system-guide': 'راهنمای سامانه',
  '/customer-dashboard/private-chat': 'چت خصوصی',
  '/personality-tests/my-exams': 'دوره‌ها و آزمون‌های من',
  '/personality-tests/exams': 'آزمون‌های شخصیت',
  '/customer-dashboard/subscription-management': 'مدیریت اشتراک',
  '/subscriptions/features': 'قابلیت‌های اشتراک',
  '/subscriptions/list': 'اشتراک‌ها',
  '/users/assets': 'مدیریت دارایی کاربران',
  '/customer-dashboard/membership-subscriptions': 'اشتراک‌های عضویت',
  '/customer-dashboard/family-dashboard': 'داشبورد خانواده',
  '/customer-dashboard/family-dashboard-mobile': 'داشبورد خانواده',
  '/customer-dashboard/meeting-result-form': 'ثبت نتیجه آشنایی',
  '/customer-dashboard/notifications': 'اعلان‌ها',
  '/customer-dashboard/security-privacy': 'امنیت و حریم خصوصی',
  '/customer-dashboard/matchmaking': 'همسان‌گزینی',
  '/customer-dashboard/my-case': 'پرونده من',
  '/customer-dashboard/path-wizard': 'همسان‌گزینی',
  '/customer-dashboard/path-wizard-mobile': 'همسان‌گزینی',
  '/customer-dashboard/customer-otp-login': 'ورود با کد تایید',
  '/customer-dashboard/smart-search-mobile': 'جستجوی هوشمند',
  '/customer-dashboard/smart-search-results': 'نتایج جستجوی هوشمند',
  '/customer-dashboard/ai-chat': 'دستیار هوشمند',
  '/customer-dashboard/moshaver': 'مشاوره تخصصی',
  '/admin-metrics-dashboard': 'داشبورد مدیریتی',
  '/manager-dashboard': 'داشبورد',
  '/advanced-reports': 'گزارش‌گیری پیشرفته',

  '/customer-dashboard/info-review': 'بررسی اطلاعات',
  '/customer-dashboard/profile-review': 'بررسی اطلاعات متقاضی',
  '/customer-dashboard/red-lines': 'خط قرمزها',
  '/customer-dashboard/personal-info-detail': 'اطلاعات شخصی',
  '/customer-dashboard/new-request': 'درخواست آشنایی',
  '/wheels/admin/segments': 'افزودن بخش به گردونه',
  '/customer-dashboard/program-type-selector': 'برنامه ات چیه؟',
  '/customer-dashboard/campaigns-mobile': 'کمپین‌ها',
  '/customer-dashboard/camp-groups-mobile': 'گروه‌های اردو',
  '/customer-dashboard/records-page': 'فهرست اطلاعات',
  '/customer-dashboard/purchase-receipt-mobile': 'رسید خرید',
  '/customer-dashboard/autumn-wheel-mobile': 'گردونه شانس پاییزی',
  '/customer-dashboard/lucky-wheel-today-mobile': 'گردونه شانس امروز',
  '/customer-dashboard/offers-mobile': 'تخفیف‌ها و پیشنهادها',
  '/customer-dashboard/challenge-mobile': 'چالش‌های فعال',
  '/customer-dashboard/cart': 'سبد خرید',
  '/customer-dashboard/checkout': 'ثبت سفارش / پرداخت',
  '/customer-dashboard/certificate-designer-mobile': 'قالب گواهینامه دوره',
  '/customer-dashboard/strictness-result': 'میزان سخت‌گیری',
  '/customer-dashboard/strictness-result-mobile': 'میزان سخت‌گیری',

  // مسیرهایی که قبلاً در نقشه نبودند و هدر از اسلاگ انگلیسی URL
  // ساخته می‌شد (خواست کاربر: هیچ اسم انگلیسی در هدر نباشد).
  '/customer-dashboard/services-hub': 'همه خدمات',
  '/customer-dashboard/quick-services': 'دسترسی سریع',
  '/customer-dashboard/bank-home': 'خانه بانکی',
  '/customer-dashboard/bottom-nav': 'ناوبری',
  '/customer-dashboard/campaigns-home-mobile': 'کمپین‌ها',
  '/customer-dashboard/games-arena-mobile': 'بازی‌های شانس',
  '/customer-dashboard/slot-mobile': 'ماشین شانس',
  '/customer-dashboard/mystery-box-mobile': 'صندوق شانسی',
  '/customer-dashboard/nine-cards-mobile': 'نه کارت',
  '/customer-dashboard/dice-board-mobile': 'مسیر و تاس',
  '/customer-dashboard/applicants': 'متقاضیان',
  '/customer-dashboard/smart-match': 'همسان هوشمند',
  '/customer-dashboard/pair-analysis': 'تحلیل دو نفره',
  '/customer-dashboard/compatibility-report': 'گزارش سازگاری',
  '/customer-dashboard/intro-options-report': 'گزارش گزینه‌های معرفی',
  '/customer-dashboard/intro-options-report-desktop': 'گزارش گزینه‌های معرفی',
  '/customer-dashboard/request-info-review': 'بررسی اطلاعات درخواست',
  '/customer-dashboard/info-details': 'جزئیات اطلاعات',
  '/customer-dashboard/my-certificates': 'گواهینامه‌های من',
  '/customer-dashboard/certificate-templates': 'قالب‌های گواهینامه',
  '/customer-dashboard/certificate-template-create': 'ایجاد قالب گواهینامه',
  '/customer-dashboard/certificate-text-add': 'افزودن متن گواهینامه',
  '/customer-dashboard/certificate-details': 'جزئیات گواهینامه',
  '/customer-dashboard/certificate-designer': 'طراح گواهینامه',
  '/customer-dashboard/certificates-management': 'مدیریت گواهینامه‌ها',
  '/customer-dashboard/dynamic-field-select': 'انتخاب فیلد پویا',
  '/customer-dashboard/course-details-desktop-new': 'جزئیات دوره',
  '/customer-dashboard/about-us-desktop': 'درباره ما',
  '/customer-dashboard/wallet-desktop': 'کیف پول',
  '/customer-dashboard/notifications-desktop': 'اعلان‌ها',
  '/customer-dashboard/dialog-upgrade-subscription': 'ارتقا اشتراک',
  '/customer-dashboard/dialog-smart-search-add': 'افزودن جستجوی هوشمند',
  '/customer-dashboard/dialog-smart-search-quota': 'سهمیه جستجوی هوشمند',
  '/customer-dashboard/dialog-campaign-wheel': 'گردونه کمپین',
  '/customer-dashboard/dialog-wheel-lost': 'نتیجه گردونه',
  '/customer-dashboard/dialog-wheel-won': 'برنده گردونه',
  '/customer-dashboard/dialog-purchase-chance': 'خرید شانس',
  '/customer-dashboard/dialog-discount-terms': 'شرایط تخفیف',
  '/customer-dashboard/dialog-transaction-details': 'جزئیات تراکنش',
  '/customer-dashboard/dialog-wallet-topup': 'افزایش موجودی',
};

/// آیا رشته فقط حروف/ارقام لاتین و جداکننده‌هاست؟ (عنوان ساخته‌شده از URL)
bool _looksLikeEnglishSlug(String value) {
  final t = value.trim();
  if (t.isEmpty) return false;
  return RegExp(r'^[A-Za-z0-9][A-Za-z0-9\s\-_./]*$').hasMatch(t);
}

String _stripTrailingSlashes(String path) {
  if (path.length <= 1) return path;
  return path.replaceFirst(RegExp(r'/+$'), '');
}

/// دریافت عنوان هدر صفحه مشتری بر اساس مسیر فعلی
String getPageHeaderTitle(String route) {
  final clean = _stripTrailingSlashes(route.split('?').first);
  String? mapped = pageHeaderTitleMap[clean] ??
      pageHeaderTitleMap['$clean/'] ??
      routeBreadcrumbMap[_cleanRoutePath(clean)]?.title;

  // تطبیق طولانی‌ترین پیشوند — تا بعد از push از حساب من، عنوان روی
  // «حساب من» نماند وقتی مسیر فرزند در نقشه دقیق نباشد.
  if (mapped == null || mapped.isEmpty) {
    var bestLen = -1;
    for (final e in pageHeaderTitleMap.entries) {
      final key = _stripTrailingSlashes(e.key);
      if (key.isEmpty) continue;
      if (clean == key || clean.startsWith('$key/')) {
        if (key.length > bestLen) {
          bestLen = key.length;
          mapped = e.value;
        }
      }
    }
  }

  if (mapped != null && mapped.isNotEmpty) {
    // نقشه نباید عنوان انگلیسی برگرداند؛ اگر کرد، نادیده بگیر.
    if (!_looksLikeEnglishSlug(mapped)) return mapped;
  }

  // فالبک انگلیسی از اسلاگ URL ممنوع است (خواست کاربر).
  return '';
}

// ========== متدهای کمکی ==========

/// دریافت مدل breadcrumb برای مسیر مشخص
RouteBreadcrumbModel? getBreadcrumbForRoute(String route) {
  // حذف پارامترهای مسیر (مثلاً /menus/edit/123 -> /menus/edit/:id)
  final cleanRoute = _cleanRoutePath(route);
  return routeBreadcrumbMap[cleanRoute];
}

/// پاکسازی مسیر از پارامترها
String _cleanRoutePath(String route) {
  // حذف query string (مثلاً /matchmaking/smart-search-desktop?customerId=5)
  final noQuery = route.split('?').first;
  // اگر مسیر شامل پارامتر باشد (مثلاً /menus/edit/123)
  final parts = noQuery.split('/');
  if (parts.length >= 3) {
    // بررسی کنید که آیا مسیر با الگوی خاصی مطابقت دارد
    for (final key in routeBreadcrumbMap.keys) {
      if (_matchesPattern(noQuery, key)) {
        return key;
      }
    }
  }
  return noQuery;
}

/// بررسی تطابق مسیر با الگو
bool _matchesPattern(String actualPath, String patternPath) {
  final actualParts = actualPath.split('/');
  final patternParts = patternPath.split('/');

  if (actualParts.length != patternParts.length) {
    return false;
  }

  for (int i = 0; i < patternParts.length; i++) {
    if (patternParts[i].startsWith(':')) {
      // این یک پارامتر است، هر مقداری قبول است
      continue;
    }
    if (actualParts[i] != patternParts[i]) {
      return false;
    }
  }
  return true;
}

/// دریافت لیست breadcrumb برای مسیرهای تو در تو
List<RouteBreadcrumbModel> getBreadcrumbHierarchy(String route) {
  final breadcrumbs = <RouteBreadcrumbModel>[];
  final cleanRoute = _cleanRoutePath(route);
  final current = routeBreadcrumbMap[cleanRoute];

  if (current != null) {
    // آیتم جاری را با isActive = true اضافه کن
    breadcrumbs.add(current.copyWith(isActive: true));

    // می‌توانید در آینده آیتم‌های والد را نیز اضافه کنید
    // if (current.parentRoute != null) {
    //   // پیدا کردن والد و اضافه کردن
    // }
  }

  return breadcrumbs;
}
