// lib/app/widgets/mobile_page_header/mobile_page_header.dart
//
// هدر سراسری اپ مشتری — پورتِ `AppTopBar` قالب Hatef-main با سه تغییرِ
// خواسته‌شدهٔ کاربر:
//  - لوگوی جانا فقط برای صفحهٔ اصلی است؛ بقیهٔ صفحه‌ها (تب‌ها و فرعی‌ها)
//    به‌جای لوگو فقط عنوان خودشان را نشان می‌دهند
//  - زنگِ اعلان حذف شد — جاش سبد خرید (با بَج تعداد) می‌نشیند و سبد خرید
//    همیشه در هدر است؛ آواتار پروفایل هم فقط در صفحهٔ اصلی می‌آید
//    (با بَج اعلان‌های ناخوانده روی خودش و منوی سه‌گزینه‌ای: مشاهده
//    پروفایل / اعلان‌ها / خروج) — منو دقیقاً زیرِ همان آواتارِ سمت چپ
//    باز می‌شود (نه RelativeRect.fill که در RTL پنل را به سمت راست
//    صفحه می‌برد)
// ساختار کلی عین قالب است:
//  - `AppBar` واقعی با `toolbarHeight: 56` (appBarHeightCompact) و elevation
//    صفر در هر دو حالت — نوار همیشه صاف، بدون خط جدا
//  - نشان/عنوان در اسلاتِ واقعی `title` با `centerTitle: true` می‌ایستد؛
//    AppBar آن را خودش داخل باندِ toolbar عموداً وسط می‌چیند، پس عنوان
//    همیشه هم‌راستاِ سبد خرید و آواتار است — چه هدر در اسلات appBar
//    نشسته باشد (صفحات مستقل) چه داخل ستونِ بدنهٔ شل. (دورهٔ قبل عنوان
//    با flexibleSpace + جابه‌جایی inset رسم می‌شد؛ داخل شل آن جعبه باندِ
//    نوار وضعیت را شامل نمی‌شد و عنوان ~۱۶px بالاتر از آیکن‌ها می‌افتاد.)
//  - `leadingWidth: headerAction + sm = 56` و `titleSpacing: 0` عین قالب
//  - فلش بازگشت در ابتدای خط خوانش (سمت راستِ عنوان) در همهٔ صفحه‌های
//    داخلی به‌جز صفحهٔ اصلی — با فالبک تاریخچهٔ مکان‌نما (customerHeaderBack)
//  - رنگ نوار `context.surface` تا نوار وضعیتِ شفاف (edgeToEdge) همان رنگ
//    اپ را نشان دهد — آن نوار زیر دوربین دیگر سیاه نیست
//  - فقط در اپ نصب‌شده (اندروید/iOS) رسم می‌شود؛ در مرورگر nothing.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/customer_back_history.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/hatef_header_back_button/hatef_header_back_button.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/dialog_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/system_core_service.dart';
import 'package:smart_admin_app/shared/shell_route_wrapper/pages/models.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

// عنوان صفحه از models.getPageHeaderTitle خوانده می‌شود (نقشهٔ فارسی +
// بدون فالبک انگلیسی از اسلاگ URL).

/// خواندن امن مسیر فعلی — اگر context خارج از درخت go_router باشد
/// (مثلاً صفحه‌ای که با MaterialPageRoute باز شده)، خطا نمی‌دهد و null برمی‌گرداند.
/// برگِ استکِ روتر خوانده می‌شود، نه stateِ scope: هدرِ شل بالای Navigatorِ
/// تودرتو رسم می‌شود و scope‌اش بعد از pushِ صفحه‌ی داخل شل روی مسیر قبلی می‌ماند
/// (عنوان و نمایان/پنهان‌بودن فلش بازگشت روی همان صفحه‌ی اشتباه می‌افتاد).
String? _safeMatchedLocation(BuildContext context) =>
    customerCurrentLocation(context);

/// تنها صفحه‌ای که لوگوی جانا در هدرش می‌نشیند (خواست کاربر).
const String _kHomeRoute = '/customer-dashboard/smart-home';

// ============================================================
// 📌 نشانکِ هدرِ شل — ضدِ تکرار هدر
// ============================================================

/// جعبه‌ی نگهدارنده‌ی «بازگشتِ هدر» که شل (ShellRouteWrapper) مالک آن است و
/// صفحه‌های داخل شل می‌توانند برای مدتِ حضورشان آن را با یک callback پر کنند.
/// چرا لازم است: هدرِ کاستومر را شل رسم می‌کند (نه خودِ صفحه)، پس `onBack`
/// صفحه‌ایِ MobilePageScaffold به شل نمی‌رسید و بازگشت همیشه تاریخچه را می‌پیمود
/// — مثلاً از کاتالوگ آزمون‌ها روی صفحهٔ قدیمیِ لیست آزمون‌ها می‌نشست.
class ShellHeaderBackController {
  VoidCallback? callback;
}

/// ShellRouteWrapper وقتی خودش برای کاستومرِ اپ نصب‌شده یک
/// MobilePageHeader می‌کشد، محتوا را با این نشانک پوشش می‌دهد؛
/// MobilePageScaffold با دیدنش هدر داخلی را رسم نمی‌کند تا هدر
/// دو بار تکرار نشود. همچنین `controller` را در اختیار صفحه می‌گذارد تا
/// بازگشتِ هدر را pin کند (registerBack) و موقع خروج پاک کند (clearBack).
class ShellMobileHeaderScope extends InheritedWidget {
  const ShellMobileHeaderScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final ShellHeaderBackController controller;

  static ShellHeaderBackController? _of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<ShellMobileHeaderScope>()
          ?.controller;

  static bool isProvided(BuildContext context) => _of(context) != null;

  /// کنترلرِ هدرِ شل برای ثبت/پاکِ بازگشتِ سفارشیِ یک صفحه. در
  /// didChangeDependencies صدا زده می‌شود (وابستگی مجاز است).
  static ShellHeaderBackController? controllerOf(BuildContext context) =>
      _of(context);

  @override
  bool updateShouldNotify(ShellMobileHeaderScope oldWidget) =>
      controller != oldWidget.controller;
}

// ============================================================
// 📌 هدر صفحه — همان AppTopBar قالب، سراسری برای همه‌ی صفحات
// ============================================================

class MobilePageHeader extends StatelessWidget implements PreferredSizeWidget {
  const MobilePageHeader({
    super.key,
    this.title,
    this.showBackButton = true,
    this.onBack,
    this.onMore,
  });

  final String? title;
  final bool showBackButton;
  final VoidCallback? onBack;

  /// پوشش لمس آواتار؛ داده نشود خودِ آواتار منوی سه‌گزینه‌ای را باز می‌کند.
  final VoidCallback? onMore;

  /// ابعاد مرجع — از `AppSizes`/`AppSpacing` قالب
  /// (appBarHeightCompact/headerAction/iconMd/avatarMd/notificationDot/sm).
  // کمی کوتاه‌تر از قالب ۵۶ تا هدر جمع‌وجورتر باشد (خواست کاربر).
  static const double _barHeight = 48;
  static const double _actionSize = 44;
  static const double _iconSize = 22;
  static const double _spacingSm = 8;

  /// لوگوی جدید جانا (آیکن + متن) — نسبت ~۲.۹، ارتفاع جمع‌وجور هدر.
  static const double _logoHeight = 30;
  static const double _logoWidth = 96;

  /// `leadingWidth` قالب: headerAction + sm.
  static const double _leadingWidth = _actionSize + _spacingSm;

  @override
  Size get preferredSize => const Size.fromHeight(_barHeight);

  @override
  Widget build(BuildContext context) {
    // این هدر مخصوص کاستومر است و فقط در چیدمان موبایل (اپ نصب‌شده یا
    // مرورگرِ باریک) نمایش داده می‌شود. ادمین تاپ‌بار شل را دارد؛ اینجا
    // هیچ‌وقت برای ادمین رسم نمی‌شود. در عرض دسکتاپ تاپ‌بار جایش می‌نشیند.
    if (!appChromeModeOf(context)) return const SizedBox.shrink();
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!(auth.userType == 'customer')) return const SizedBox.shrink();

    // گوش به روتر تا بعد از go/push عنوان روی صفحهٔ قبلی نماند.
    GoRouter? router;
    try {
      router = GoRouter.of(context);
    } on Object {
      router = null;
    }
    if (router != null) {
      return ListenableBuilder(
        listenable: router.routerDelegate,
        builder: (context, _) => _buildBar(context),
      );
    }
    return _buildBar(context);
  }

  Widget _buildBar(BuildContext context) {
    final location = _safeMatchedLocation(context) ?? '';
    final clean = location.split('?').first;
    // لوگو فقط صفحهٔ اصلی؛ بقیه (تب‌ها و فرعی‌ها) نام خودشان را نشان می‌دهند.
    final isHome = clean == _kHomeRoute;
    final resolvedTitle = isHome ? '' : (title ?? getPageHeaderTitle(clean));

    // صفحات داخلی (جزئیات دوره/خبر/…) حتماً فلش دارند؛ روی خانه و تب‌های
    // ریشهٔ فوتر نه — مگر استک واقعاً قابل pop باشد (push به زیرصفحه).
    final showBack = showBackButton &&
        shouldShowCustomerHeaderBack(context, location: location);

    // استایل نوارهای سیستمی — ثابتِ `SystemUiOverlayStyle.dark/.light`
    // با statusBarColor مشکی می‌آید و خط سیاه زیر دوربین می‌سازد.
    // تم روشن: نوار وضعیت سفیدِ مات (خواست کاربر) + contrast خاموش تا
    // اندروید اسکریم تیره نکشد؛ تم تیره: شفاف تا سطح هدر دیده شود.
    // ناوبار پایین شفاف می‌ماند تا زیر فوتر شناور باند سفید نسازد.
    final bool darkTheme = Theme.of(context).brightness == Brightness.dark;
    final SystemUiOverlayStyle overlayStyle = SystemUiOverlayStyle(
      statusBarColor: darkTheme ? Colors.transparent : Colors.white,
      statusBarBrightness: darkTheme ? Brightness.dark : Brightness.light,
      statusBarIconBrightness: darkTheme ? Brightness.light : Brightness.dark,
      systemStatusBarContrastEnforced: false,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
      systemNavigationBarIconBrightness: darkTheme
          ? Brightness.light
          : Brightness.dark,
    );

    // میخِ RTL — همان جهتِ همیشه‌فارسیِ نسخهٔ قبل: leading (فلش) در
    // ابتدای خط خوانش = راست، actions در چپ؛ مستقل از جهتِ میزبان.
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AppBar(
        toolbarHeight: _barHeight,
        // سفیدِ کارت (surfaceContainerLowest)؛ surface در تم روشن
        // canvasGray است و هدر خاکستری می‌شد (خواست کاربر: سفید).
        backgroundColor: context.surfaceContainerLowest,
        foregroundColor: context.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        automaticallyImplyLeading: false,
        titleSpacing: 0,
        systemOverlayStyle: overlayStyle,
        leading: showBack
            ? _BackButton(
                onPressed: onBack ?? () => customerHeaderBack(context),
              )
            : const SizedBox.shrink(),
        // عرض leading همیشه رزرو شود تا عنوان وسط نپرد وقتی فلش هست.
        leadingWidth: showBack ? _leadingWidth : 0,
        // عنوان در اسلات واقعی title — centerTitle آن را وسط بار می‌گذارد و
        // AppBar خودش داخل باند toolbar وسطش می‌کند (هم‌راستا با actions در
        // هر دو مصرف: اسلات appBar و ستونِ بدنهٔ شل). قاب ۴۸ افقی عین قالب.
        title: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 48),
          child: _CenteredBrand(showLogo: isHome, title: resolvedTitle),
        ),
        actions: <Widget>[
          // سبد خرید با بَج تعداد.
          _HeaderAction(
            tooltip: 'سبد خرید',
            onTap: () => context.go('/customer-dashboard/cart'),
            child: _CartIcon(),
          ),
          // زنگوله اعلان‌ها جای آواتار پروفایل (خواست کاربر).
          _HeaderAction(
            tooltip: 'اعلان‌ها',
            onTap: () => context.go('/customer-dashboard/notifications'),
            child: Icon(
              Icons.notifications_none_rounded,
              size: MobilePageHeader._iconSize,
              color: context.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

/// لوگوی centered جانا و/یا عنوان صفحه (همان `_CenteredTitle` قالب با
/// تغییرِ خواسته‌شده: لوگو فقط برای صفحهٔ اصلی).
class _CenteredBrand extends StatelessWidget {
  const _CenteredBrand({required this.showLogo, required this.title});

  final bool showLogo;
  final String title;

  @override
  Widget build(BuildContext context) {
    if (!showLogo && title.isEmpty) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showLogo)
          SmartImage.asset(
            AppConfig.appIcon,
            width: MobilePageHeader._logoWidth,
            height: MobilePageHeader._logoHeight,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stack) => Icon(
              Icons.favorite_rounded,
              size: MobilePageHeader._logoHeight - 8,
              color: context.primary,
            ),
          ),
        if (title.isNotEmpty) ...[
          if (showLogo) const SizedBox(width: 8), // AppSpacing.sm
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              // سرتیتر صفحه — هم‌تراز دیالوگ مرجع (۱۷ / w800)
              style: TextStyle(
                color: context.onSurface,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                fontFamily: 'Vazirmatn',
                height: 1.3,
                letterSpacing: 0,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// آیکن سبد خرید با بَج تعدادِ آیتم‌های سبد (از CartProvider همانند
/// هدرِ دسکتاپ).
class _CartIcon extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // فقط ProviderNotFound را ببلع — بقیهٔ خطاها بج را صفرِ کاذب نکنند (باگ ۶).
    CartProvider? cart;
    try {
      cart = context.watch<CartProvider>();
    } on ProviderNotFoundException {
      cart = null;
    }
    final count = cart?.itemCount ?? 0;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(
          Icons.shopping_cart_rounded,
          size: MobilePageHeader._iconSize,
          color: context.onSurface,
        ),
        if (count > 0)
          PositionedDirectional(
            // باگ ۵ — نقطهٔ ۸px رقم را می‌برید و «۰» دیده می‌شد.
            top: -4,
            start: -6,
            child: _CountBadge(
              count: count,
              minSize: 16,
            ),
          ),
      ],
    );
  }
}

/// آواتارِ دارای منو — چپ‌ترین قطعهٔ هدر؛ تعداد اعلان‌های خوانده‌نشده
/// (از همان API اعلان‌ها: unread-count) را روی حلقهٔ پروفایل نشان می‌دهد
/// و با لمس، منوی «مشاهده پروفایل / اعلان‌ها / خروج» را باز می‌کند.
class _ProfileAction extends StatefulWidget {
  const _ProfileAction({this.onTap});

  final VoidCallback? onTap;

  @override
  State<_ProfileAction> createState() => _ProfileActionState();
}

class _ProfileActionState extends State<_ProfileAction> {
  // مِهرکِ دکمهٔ آواتار — مستطیلِ سراسریِ آن برای جای‌دادنِ منو خوانده
  // می‌شود؛ بدون این کلید showMenu با RelativeRect.fill منو را در عرضِ
  // کاملِ صفحه (سمت راست) می‌گشود، در حالی که آواتار چپ‌ترین قطعه است.
  final GlobalKey _buttonKey = GlobalKey();
  final SystemCoreService _service = SystemCoreService();
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    _loadUnread();
  }

  Future<void> _loadUnread() async {
    try {
      final result = await _service.getUnreadNotificationCount();
      if (!mounted) return;
      final count = result['success'] == true ? (result['count'] as int) : 0;
      setState(() => _unread = count);
    } catch (_) {
      // خطای شبکه بَج را صفر می‌گذارد — هدر هرگز نمی‌شکند.
    }
  }

  Future<void> _openMenu() async {
    if (widget.onTap != null) {
      widget.onTap!();
      return;
    }
    final user = context.read<AuthProvider>().user;
    final avatarUrl = MediaUrl.resolve(user?.avatar);
    final avatarName = (user?.fullName ?? user?.username ?? '').trim();
    // مستطیلِ سراسریِ دکمهٔ آواتار — منو دقیقاً زیرِ خودش باز می‌شود.
    // RelativeRect با فاصله‌های left/top/right/from-right-of-bottom‌ها
    // کار می‌کند (LTR-محور)، پس لبه‌ها را از مختصاتِ پیکسل محاسبه می‌کنیم.
    final box = _buttonKey.currentContext?.findRenderObject() as RenderBox?;
    final Size screenSize = MediaQuery.sizeOf(context);
    final RelativeRect position;
    // در M3 پیش‌فرضِ پنل minWidth=320 است و عرضِ position را می‌شکند؛
    // وقتی منو را اندازه‌گیری می‌کنیم پنل را به همان عرض قفل می‌کنیم.
    BoxConstraints? menuConstraints;
    if (box != null) {
      final Offset topLeft = box.localToGlobal(Offset.zero);
      final Size size = box.size;
      // عرضِ منو: تا ۲۸۰dp ولی نه بیرون از صفحه — آواتار در لبهٔ چپ
      // نشسته، پس منو به‌سمتِ راستِ آن (داخل صفحه) گسترده می‌شود.
      final double menuWidth = math.min(280.0, screenSize.width - 16.0);
      // مرکزِ افقیِ پنل روی مرکزِ دکمهٔ آواتار، با clamp داخل صفحه.
      final double center = topLeft.dx + size.width / 2;
      final double left = (center - menuWidth / 2).clamp(
        8.0,
        math.max(8.0, screenSize.width - menuWidth - 8.0),
      ).toDouble();
      position = RelativeRect.fromLTRB(
        left,
        topLeft.dy + size.height + 4,
        // right: فاصله از لبهٔ راست — همان left + عرضِ منو.
        screenSize.width - (left + menuWidth),
        math.max(0.0, screenSize.height - (topLeft.dy + size.height + 4)),
      );
      menuConstraints = BoxConstraints.tightFor(width: menuWidth);
    } else {
      position = RelativeRect.fill;
    }
    final picked = await showMenu<String>(
      context: context,
      position: position,
      constraints: menuConstraints,
      items: <PopupMenuEntry<String>>[
        // هدرِ منو: نام و شمارهٔ اعلان‌های ناخوانده، هم‌راستا با آواتار.
        PopupMenuItem<String>(
          enabled: false,
          child: Row(
            children: [
              SizedBox(
                width: 32,
                child: _Avatar(url: avatarUrl, name: avatarName, size: 32),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  avatarName.isEmpty ? 'حساب من' : avatarName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: context.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        _menuItem(
          value: 'profile',
          icon: Icons.person_outline_rounded,
          label: 'مشاهده پروفایل',
        ),
        _menuItem(
          value: 'notifications',
          icon: Icons.notifications_none_rounded,
          label: 'اعلان‌ها',
        ),
        _menuItem(
          value: 'logout',
          icon: Icons.logout_rounded,
          label: 'خروج',
          color: context.error,
        ),
      ],
    );
    if (!mounted || picked == null) return;
    switch (picked) {
      case 'profile':
        context.go('/customer-dashboard/profile');
      case 'notifications':
        // درخواست کاربر: این آیتم باید صفحهٔ اعلان‌ها را بیاورد —
        // بَجِ روی آواتار هم از همان unread-countِ اعلان‌ها تغذیه می‌شود
        // (مسیر '/customer-dashboard/notifications' در app_routes ثبت است).
        context.go('/customer-dashboard/notifications');
      case 'logout':
        await _confirmLogout();
    }
  }

  PopupMenuItem<String> _menuItem({
    required String value,
    required IconData icon,
    required String label,
    Color? color,
  }) {
    final c = color ?? context.onSurface;
    return PopupMenuItem<String>(
      value: value,
      height: 44,
      child: Row(
        children: [
          Icon(icon, size: 20, color: c),
          const SizedBox(width: 12),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: c,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final confirm = await DialogService().confirmAction(
      context: context,
      title: 'خروج از حساب',
      message: 'آیا مطمئن هستید که می‌خواهید خارج شوید؟',
      confirmText: 'خروج',
      cancelText: 'انصراف',
      confirmColor: AcnooAppColors.kError,
      icon: Icons.logout_rounded,
      isDestructive: true,
    );
    if (confirm != true || !mounted) return;
    await context.read<AuthProvider>().logout();
    if (mounted) context.go('/authentication/signin');
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final avatarUrl = MediaUrl.resolve(user?.avatar);
    // نام برای fallback حروف اولی — همان `_Initials` قالب (AppAvatarِ
    // بدون عکس، تک‌حرف/دو‌حرف روی کاشی نعنایی با حاشیه می‌نشیند).
    final avatarName = (user?.fullName ?? user?.username ?? '').trim();

    // Semantics صریح «حساب من» — وگرنه tooltip + حروف اول آواتار
    // (مثلاً «عت») به «حساب من عت» چسبیده می‌شود (باگ ۲۵).
    return Semantics(
      button: true,
      label: 'حساب من',
      excludeSemantics: true,
      child: _HeaderAction(
        key: _buttonKey,
        tooltip: 'حساب من',
        onTap: _openMenu,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            ExcludeSemantics(
              child: _Avatar(url: avatarUrl, name: avatarName),
            ),
            if (_unread > 0)
              PositionedDirectional(
                top: 0,
                end: 0,
                child: ExcludeSemantics(
                  child: _CountBadge(count: _unread, minSize: 16),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// بَج شمارش گرد/قرصی — آیتم‌های سبد روی آیکن و پیام‌های ناخوانده روی
/// آواتار؛ رنگ error تم، متن onError، سقف ۹۹+.
class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count, required this.minSize});

  final int count;
  final double minSize;

  @override
  Widget build(BuildContext context) {
    final label = count > 99 ? '۹۹+' : _persianDigits(count);
    return Container(
      constraints: BoxConstraints(minWidth: minSize, minHeight: minSize),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: context.error,
        // شعاع نصفِ قد → تک‌رقمی گرد و دورقمی قرصی.
        borderRadius: BorderRadius.circular(minSize / 2),
        border: Border.all(color: context.surface, width: 1),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        textDirection: TextDirection.ltr,
        maxLines: 1,
        softWrap: false,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: minSize >= 16 ? 11 : 10,
          fontWeight: FontWeight.w700,
          height: 1.15,
          color: context.onError,
        ),
      ),
    );
  }

  static String _persianDigits(int n) {
    const fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    return n.toString().replaceAllMapped(
      RegExp(r'[0-9]'),
      (m) => fa[int.parse(m[0]!)],
    );
  }
}

/// آواتار کاربر — همان `AppAvatar` قالب (پیش‌فرض size avatarMd): عکس
/// شبکه‌ای با cover؛ بدون عکس، حروف اولی روی کاشی نعنایی با حاشیه
/// (همان `_Initials` قالب) — نه آیکن آدمک.
class _Avatar extends StatelessWidget {
  const _Avatar({this.url, this.name = '', this.size = 40});

  final String? url;
  final String name;
  final double size;

  static String _initialsOf(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    if (words.isEmpty || words.first.isEmpty) return '';
    if (words.length == 1) return words.first.substring(0, 1);
    return '${words.first.substring(0, 1)}${words.last.substring(0, 1)}';
  }

  @override
  Widget build(BuildContext context) {
    if (url != null) {
      return CircleAvatar(
        radius: size / 2,
        backgroundColor: context.mintTile,
        backgroundImage: NetworkImage(url!),
        onBackgroundImageError: (_, _) {},
        child: null,
      );
    }
    final initials = _initialsOf(name);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: context.mintTile,
        border: Border.all(color: context.outlineVariant, width: 1),
      ),
      child: Center(
        child: initials.isEmpty
            // بی‌نام و بی‌عکس (مثلاً لحظهٔ ورود) — تک‌آیکنِ کم‌رنگ، نه آدمک.
            ? Icon(
                Icons.person_rounded,
                size: size * 0.45,
                color: context.primary.withValues(alpha: 0.6),
              )
            : Text(
                // همان labelMedium قالب: ۱۲ / w500 / primary.
                initials,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: size >= 40 ? 12 : 10,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.1,
                  color: context.primary,
                ),
              ),
      ),
    );
  }
}

/// فلش بازگشت هدر — نوک به راست (مرجع لیست‌ها).
class _BackButton extends StatelessWidget {
  const _BackButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 4),
      child: HatefHeaderBackButton(onPressed: onPressed),
    );
  }
}

/// کنترل بدون کادر انتهای هدر — همان `_HeaderAction` قالب.
class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    super.key,
    required this.child,
    required this.tooltip,
    this.onTap,
  });

  final Widget child;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: SizedBox(
        width: MobilePageHeader._actionSize,
        height: MobilePageHeader._actionSize,
        child: Center(child: child),
      ),
    ),
  );
}
