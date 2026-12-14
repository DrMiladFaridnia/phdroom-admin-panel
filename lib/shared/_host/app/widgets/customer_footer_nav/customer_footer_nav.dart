// lib/app/widgets/customer_footer_nav/customer_footer_nav.dart
//
// منوی پایین مشتری — عینِ `AppCurvedNavBar` قالب Hatef-main، با همان
// پکیجی که قالب استفاده می‌کند (`curved_navigation_bar: ^1.0.6`)؛ دیگر
// نقاشیِ دستی نیست، پس بریدگی bezier، دکمهٔ دایره‌ای برجسته و حرکتِ
// بین‌تب‌ها دقیقاً همان چیزی است که کاربر در قالب اجراشده می‌بیند.
//
//  - ۵ تب (به ترتیب خوانش فارسی، راست‌به‌چپ): خانه، خدمات ما، گردش‌کار
//    (متغیر)، دوره‌ها، پروفایل — آیکن‌ها همان شل پنج‌تایی قالب؛ دقیقاً مثل
//    خودِ قالب هر تب یک آیکنِ توپُر دارد: تب فعال onPrimary داخل حباب،
//    بی‌فعال‌ها onSurfaceVariant (هیچ آیکنِ تو‌خالی/کم‌رنگی نیست)
//  - تب سوم با پروندهٔ متقاضی تغییر می‌کند: تا فرم همسان‌گزینی تکمیل
//    نشده «همسان‌گزینی» (path-wizard)، بعد از آن اگر در گردش‌کار باشد
//    «تناقض‌یابی» (ai-chat) و پس از باز شدن پرونده «پرونده من» (my-case).
//    منبع، همان منوی سایدبارِ مشتری است (گره‌های `style_group ==
//    matchmaking_workflow` — بک‌اند در هر مرحله فقط گرهٔ معتبر را در درخت
//    نگه می‌دارد)؛ تا منو بارگذاری نشده، پیش‌فرض همان فرم است.
//  - فقط روی صفحاتِ لینک‌شده نمایش داده می‌شود (تطبیقِ دقیقِ مسیر با
//    route تب‌ها — خواستهٔ کاربر)؛ هر سه صفحهٔ مرحلهٔ گردش‌کار هم به
//    تبِ سوم لینک‌شده شمار می‌روند؛ بقیهٔ صفحات منو رسم نمی‌شود
//  - انیمیشن حباب بین‌تب‌ها: برخلاف قالب که یک Shell زنده دارد، اینجا
//    هر صفحه بارِ خودش را می‌سازد و State پکیج می‌مرد؛ پس ایندکس
//    «از کجا آمده» در یک static زنده می‌ماند و فریم اول روی تب قبلی
//    نشسته، بعد بی‌درنگ به تب تازه سوییچ می‌شود — didUpdateWidget خود
//    پکیج همان ۶۰۰ms easeOutCubic را پخش می‌کند (عین قالب).
//  - رنگ‌ها از تم داینامیک: کارت surfaceContainerLowest، دکمهٔ فعال
//    primary، متن‌ها onSurfaceVariant/primary — برچسب‌ها labelMedium (۱۲/w500)
//  - نگاشت LTR/RTL دقیقاً مثل قالب: پکیج به LTR میخکوب می‌شود و ایندکسِ
//    منطقی فارسی اینجا برگردانده می‌شود، پس «خانه» سمت راست می‌ایستد
//  - شناور، عینِ قالب: حاشیهٔ ۱۶ از چپ/راست، فاصلهٔ ۱۲ از پایین، شعاع
//    ۲۴ و یک سایه رو به بالا (۷٪ با blur ۱۲) — بی سایهٔ رو به پایین، تا
//    باندِ زیر کارت تمیز بماند؛ اینسست ایمنیِ پایین هم نگه داشته می‌شود
//    تا انگشت‌های ناوبری روی تب نیفتد.
//  - فقط در اپ نصب‌شده (اندروید/iOS)؛ در مرورگر و صفحات غیرکاستومر پنهان.

import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/_host/app/models/sidebar_menu_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/sidebar_menu_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/curved_footer_nav/curved_footer_host.dart';

/// یک تب: برچسب و آیکن (عینِ قالب، یک آیکنِ توپُر برای هر تب).
typedef _Tab = ({String label, IconData icon, String route});

// ثاب‌ت‌های همیشگی — «خدمات ما» همان هابِ دسترسی سریع است.
const _Tab _home = (
  label: 'خانه',
  icon: Icons.home_rounded,
  route: '/customer-dashboard/smart-home',
);
const _Tab _services = (
  label: 'خدمات ما',
  icon: Icons.apps_rounded,
  route: '/customer-dashboard/services-hub',
);
const _Tab _courses = (
  label: 'دوره‌ها',
  icon: Icons.school_rounded,
  route: '/customer-dashboard/courses',
);
const _Tab _profile = (
  label: 'پروفایل',
  icon: Icons.person_rounded,
  route: '/customer-dashboard/profile',
);

/// مرحله‌های گردش‌کار همسان‌گزینی — آیکن‌ها همان نگاشتِ عنوانِ خانه
/// («همسان»/«تناقض»/«پرونده من») تا هویت بصری مرحله‌ها یکسان بماند.
const Map<String, _Tab> _workflowStages = {
  '/customer-dashboard/path-wizard': (
    label: 'همسان‌گزینی',
    icon: Icons.favorite_rounded,
    route: '/customer-dashboard/path-wizard',
  ),
  '/customer-dashboard/ai-chat': (
    label: 'تناقض‌یابی',
    icon: Icons.fact_check_rounded,
    route: '/customer-dashboard/ai-chat',
  ),
  '/customer-dashboard/my-case': (
    label: 'پرونده من',
    icon: Icons.favorite_rounded,
    route: '/customer-dashboard/my-case',
  ),
};

/// تا منوی سایدبار load نشده، تب سوم روی همان اولین مرحله (فرم) می‌نشیند.
const String _workflowFallbackRoute = '/customer-dashboard/path-wizard';

/// مسیر تمیز بدون کوئری و اسلش انتهایی — مقایسهٔ دقیقِ route ↔ مسیر.
String _cleanPath(String raw) {
  final q = raw.indexOf('?');
  var p = q == -1 ? raw : raw.substring(0, q);
  if (p.length > 1 && p.endsWith('/')) {
    p = p.substring(0, p.length - 1);
  }
  return p;
}

/// مجموعهٔ مسیرهای لینک‌شده — ثابت است چون گره‌های گردش‌کار همیشه همان
/// سه مسیرِ `_workflowStages`‌اند (تب سوم از همین‌ها ساخته می‌شود).
final Set<String> _linkedRoutes = {
  _home.route,
  _services.route,
  // کاتالوگ دوره‌ها را فوتر اختصاصی دوره‌ها رسم می‌کند، نه این نوار.
  _profile.route,
  ..._workflowStages.keys,
};

/// آیا فوتر روی مسیرِ همین صفحه رسم می‌شود؟ MobilePageScaffold با همین
/// تصمیم ارتفاع رزروشدهٔ بدنه را می‌چیند: اگر فوتر هست، نوارِ خودش
/// باند+ایمنیِ پایین را رزرو می‌کند؛ اگر نیست، صفحه باید فاصلهٔ ایمنی
/// ناوبار سیستمی را دستی بدهد (نخواستهٔ کاربر: هیچ محتوایی زیر
/// دکمهٔ بازگشت/نوارِ سیستم نرود).
bool customerFooterShowsOn(BuildContext context) {
  if (!appChromeModeOf(context)) return false;
  try {
    return _linkedRoutes.contains(
      _cleanPath(GoRouterState.of(context).matchedLocation),
    );
  } on Object {
    return false;
  }
}

/// تب سوم: هر گرهٔ گردش‌کاری که بک‌اند در درختِ منوی همین مشتری باز
/// گذاشته باشد (در هر مرحله دقیقاً یکی)؛ در نبودِ منو پیش‌فرضِ فرم.
_Tab _workflowTab(BuildContext context) {
  final fallback = _workflowStages[_workflowFallbackRoute]!;
  // listen: بله — با هر تغییر منوی سایدبار (مثلاً تکمیل فرم) تب تازه
  // بی‌درنگ جایگزین می‌شود. در محیط‌هایی که Provider ثبت نشده (تست)،
  // خطا خورده و پیش‌فرضِ فرم استفاده می‌شود.
  SidebarMenuProvider? sidebar;
  try {
    sidebar = Provider.of<SidebarMenuProvider>(context);
  } catch (_) {
    sidebar = null;
  }
  if (sidebar == null) return fallback;

  _Tab? walk(SidebarNode node) {
    if (node.allowed && node.isActive) {
      if (node.styleGroup == 'matchmaking_workflow') {
        final tab = _workflowStages[_cleanPath(node.url)];
        if (tab != null) return tab;
      }
      for (final child in node.children) {
        final tab = walk(child);
        if (tab != null) return tab;
      }
    }
    return null;
  }

  for (final group in sidebar.menus) {
    for (final node in <SidebarNode>[...?group.menu, ...?group.adminMenu]) {
      final tab = walk(node);
      if (tab != null) return tab;
    }
  }
  return fallback;
}

/// ابعاد و حرکت — از `AppSizes`/`AppSpacing`/`AppMotion` قالب.
abstract final class _Bar {
  static const double lift = 32; // curvedBarLift — فقط سرِ برجستگیِ حباب
  static const double cardHeight = 64; // curvedBarHeight
  static const double margin = 16; // curvedBarMargin — حاشیهٔ شناور چپ/راست
  static const double radius = 24; // curvedBarRadius — گردیِ کارتِ شناور
  static const double gap = 0; // کارت روی باند کف می‌نشیند (بدون فاصلهٔ خالی)
  static const double iconSize = 24; // iconMd
  static const double labelSize = 12; // labelMedium

  /// band بار بدون safe area — ارتفاع خودِ کارت + برجستگی حباب + فاصله.
  static const double slot = lift + cardHeight + gap;

  // AppMotion.navSlide / navSlideCurve — همان سفرِ دکمه بین تب‌ها.
  static const Duration anim = Duration(milliseconds: 600);
  static const Curve curve = Curves.easeOutCubic;
}

class CustomerFooterNav extends StatefulWidget {
  const CustomerFooterNav({super.key});

  /// ارتفاع رزرو بدنه برای فوتر شناور (بدون safe-area) + تنفس اضافه
  /// تا آخرین محتوا زیر کارت سفید نرود (استایل فوتر دست‌نخورده).
  static const double bodyClearance = _Bar.slot + 28;

  /// ایندکس نمایشیِ آخرین بارِ نشسته — بین mount صفحات زنده می‌ماند تا
  /// حبابِ پکیج به‌جای پریدن، از تب قبلی به تب تازه لیز بخورد.
  static int? lastDisplay;

  @override
  State<CustomerFooterNav> createState() => _CustomerFooterNavState();
}

class _CustomerFooterNavState extends State<CustomerFooterNav> {
  /// جایی که حباب در فریم اول می‌ایستد (تب قبلی)؛ null یعنی بی‌قدم.
  int? _startDisplay;
  bool _swapped = false;

  @override
  Widget build(BuildContext context) {
    if (!appChromeModeOf(context)) return const SizedBox.shrink();

    // خارج از go_router (صفحات MaterialPageRoute) — منو رسم نمی‌شود
    // (رفتار نسخهٔ قبل، بدون رگرسیون برای استاف).
    final String path;
    try {
      path = GoRouterState.of(context).matchedLocation;
    } on GoError {
      return const SizedBox.shrink();
    }

    // فقط صفحاتِ لینک‌شده: تطبیقِ دقیقِ مسیر با route تب‌ها (خواستهٔ
    // کاربر). استثنا: هر سه صفحهٔ مرحلهٔ گردش‌کار به تبِ سوم لینک‌اند —
    // اگر کاربر روی مرحله‌ای غیر از تبِ جاریِ درخت باشد هم فوتر نشان
    // داده می‌شود و همان تبِ مرحله فعال می‌ماند (خواست کاربر).
    if (!customerFooterShowsOn(context)) return const SizedBox.shrink();
    final tabs = <_Tab>[
      _home,
      _services,
      _workflowTab(context),
      _courses,
      _profile,
    ];
    final clean = _cleanPath(path);
    var currentIndex = tabs.indexWhere((t) => t.route == clean);
    if (currentIndex == -1 && _workflowStages.containsKey(clean)) {
      currentIndex = 2;
    }
    if (currentIndex == -1) return const SizedBox.shrink();

    final length = tabs.length;

    // ثبت مبدأ برای انیمیشن — فقط در اولین build این نمونه نوشته می‌شود،
    // پس در cross-fade دو صفحه هیچ رقابتی نیست (نمونهٔ کهنه نمی‌نویسد).
    final int displayCurrent = length - 1 - currentIndex;
    if (_startDisplay == null) {
      _startDisplay = CustomerFooterNav.lastDisplay ?? displayCurrent;
      CustomerFooterNav.lastDisplay = displayCurrent;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _swapped = true);
      });
    }
    // تا فریمِ سوییچ، پکیج روی تب قبلی می‌نشیند؛ تغییر index در setState
    // بعدی همان انیمیشن ۶۰۰ms قالب را راه می‌اندازد.
    final int bubbleDisplay = _swapped ? displayCurrent : _startDisplay!;

    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final colors = context.palette;
    final inactive = colors.onSurfaceVariant;

    // پکیج بریدگی را از چپ می‌تراشد و آیکن‌ها را چپ‌به‌راست می‌چیند؛
    // دقیقاً مثل قالب آن را به LTR میخکوب می‌کنیم و نگاشت منطقی/نمایشی
    // اینجام: در فارسی (همیشه RTL — اپ مشتری فارسی است) تب اول
    // آخرین خانهٔ نمایشی است، پس «خانه» سمت راست می‌ایستد.
    int logicalOf(int display) => length - 1 - display;

    final idleIcon = colors.onSurface.withValues(alpha: 0.78);
    return CurvedFooterShell(
      lift: _Bar.lift,
      cardHeight: _Bar.cardHeight,
      gap: _Bar.gap,
      margin: _Bar.margin,
      bottomSafe: bottomSafe,
      bottomFill: colors.surfaceContainerLowest,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: _Bar.cardHeight,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.all(
                    Radius.circular(_Bar.radius),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: colors.cardShadowColor.withValues(alpha: 0.08),
                      blurRadius: 14,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              top: 0,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(_Bar.radius),
                ),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: CurvedNavigationBar(
                    index: bubbleDisplay,
                    height: _Bar.cardHeight,
                    color: colors.surfaceContainerLowest,
                    backgroundColor: Colors.transparent,
                    buttonBackgroundColor: colors.primary500,
                    animationDuration: _Bar.anim,
                    animationCurve: _Bar.curve,
                    onTap: (display) =>
                        context.go(tabs[logicalOf(display)].route),
                    items: <Widget>[
                      for (var display = 0; display < length; display++)
                        HatefFooterBubbleIcon(
                          icon: tabs[logicalOf(display)].icon,
                          label: tabs[logicalOf(display)].label,
                          size: _Bar.iconSize,
                          idleColor: idleIcon,
                          bubbleColor: colors.onPrimary,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 4,
              child: Row(
                children: <Widget>[
                  for (var display = 0; display < length; display++)
                    Expanded(
                      child: Text(
                        tabs[logicalOf(display)].label,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: _Bar.labelSize,
                          height: 1.3,
                          letterSpacing: 0.1,
                          fontWeight: logicalOf(display) == currentIndex
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: logicalOf(display) == currentIndex
                              ? colors.primary500
                              : inactive,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
