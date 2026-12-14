// lib/app/pages/authentication/login_style.dart
//
// مقیاس‌ها و پالت یکپارچهٔ ورود / عضویت / تکمیل پروفایل جانا.
// همهٔ رنگ‌ها از تم داینامیک (LoginTheme.of) می‌آیند — نه هگز ثابت.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

class LoginSizes {
  static const double cardWidth = 520;
  static const double cardRadius = 28;
  static const double cardPadding = 28;
  static const double logoSize = 36;
  static const double boxRadius = 16;
  static const double boxHeight = 72;
  static const double fieldHeight = 56;
  static const double buttonHeight = 56;
  static const double otpBoxHeight = 52;
  static const double otpBoxRadius = 12;
  static const double heroCardHeight = 150;
  static const double heroIconTile = 44;
  static const double heroTextMaxWidth = 480;
  static const double desktopRowMinHeight = 560;
  static const double desktopRowMaxHeight = 720;
  static const double sheetTopRadius = 32;
  static const double mobileSheetRadius = 28;
  static const double pillRadius = 999;
}

/// مسیرهای اَسِت لاگین — لوگو/مارک از باندل محلی؛ بقیه در صورت نیاز از سرور.
class LoginAssets {
  /// لوگو کامل شفاف — از app_icons (باندل محلی، نه JPEG سفید سرور).
  static const brandLogo = 'assets/app_icons/hatef_brand_logo.png';
  static const logoMark = 'assets/app_icons/hatef_brand_logo.png';
  /// مارک مرکزی صفحه‌سنج دسکتاپ (از HTML لاگین).
  static const hubMark = 'assets/app_icons/hatef_login_hub_mark.png';
  static const desktopScene =
      'assets/images/login/hatef_login_desktop_scene.jpg';
  static const mobileLeaves =
      'assets/images/login/hatef_login_mobile_leaves.jpg';
  static const otpHero = 'assets/images/login/hatef_login_otp_hero.jpg';
  static const profileHeader =
      'assets/images/login/hatef_login_profile_header.jpg';
}

/// گونهٔ پوستهٔ لاگین (دسکتاپ مشترک؛ موبایل متفاوت).
enum LoginShellVariant { admin, hatef }

/// رنگ‌های ثابت گرادیان لوگو (از HTML: --logo-a / --logo-b).
class LoginBrandGradients {
  static const logoA = Color(0xFF00DDFC);
  static const logoB = Color(0xFF0061FC);
  static const ink = Color(0xFF04283B);
  static const peach = Color(0xFFF9A37C);
  static const canvas = Color(0xFFF3F7FB);
  static const stageBg = Color(0xFFE9F0F3);
}

/// پالت ورود از تم سامانه (با تعویض primary می‌شکند / هم‌رنگ می‌شود).
class LoginTheme {
  LoginTheme._(this.context);

  factory LoginTheme.of(BuildContext context) => LoginTheme._(context);

  final BuildContext context;

  bool get _dark => Theme.of(context).brightness == Brightness.dark;

  /// صفحات ورود همیشه سطح روشن (تم تیره صفحه را سیاه نکند).
  Color get background => Color.alphaBlend(
        context.primary.withValues(alpha: 0.05),
        _dark ? context.primary50 : context.surfaceContainerLowest,
      );

  Color get card =>
      _dark ? context.primary50 : context.surfaceContainerLowest;

  Color get primary => context.primary;

  Color get primaryDark => context.primary700;

  Color get primarySoft => context.primary100;

  Color get softFill => context.mintTile;

  Color get softFillStrong => context.mintTileStrong;

  Color get accent => context.brandSecondary;

  /// آیکن فروشگاه (اندروید / اپل) — سبز.
  Color get storeIcon => context.success;

  Color get navy => _dark ? context.primary900 : context.onSurface;

  Color get muted =>
      _dark ? context.primary700 : context.onSurfaceVariant;

  Color get line => context.outlineVariant;

  Color get fieldFill => card;

  Color get fieldBorder => context.outlineVariant;

  Color get fieldBorderFocus => context.primary;

  Color get success => context.success;

  Color get successSoft => context.successContainer;

  Color get error => context.error;

  Color get buttonDisabled => context.primaryDisabled;

  Color get timerChip => context.mintTile;

  Color get link => context.primary;

  Color get onPrimary => context.onPrimary;

  Color get infoSoft => context.infoContainer;

  Color get pageGray => context.surfaceContainerLow;

  Color get heroTop => context.primary300;

  Color get heroBottom => context.primary700;

  Color get shadow => context.onSurface.withValues(alpha: 0.10);

  /// شعار پیش‌فرض — تا وقتی از برند/محتوای ثابت بیاید.
  static const defaultSlogan =
      'انتخابی آگاهانه در مسیر هوشمند کنار مشاورین متخصص';
}

/// مراحل واقعی جریان ورود موبایل (شماره → کد؛ ثبت‌نام جدا).
enum LoginMobileStep { phone, otp, signup }

/// مرحلهٔ ویژوال شل (هاب دسکتاپ / هیرو موبایل ادمین / loom جانا).
enum LoginVisualStep { phone, otp, fallback, signup, role, blocked }

/// متریک‌های زنده برای صفحه‌سنج / اکولایزر / loom.
class LoginShellMetrics {
  const LoginShellMetrics({
    this.phoneDigitCount = 0,
    this.phoneDigits = const [],
    this.otpDigits = const [],
    this.otpClock = '',
    this.otpFocusIndex = 0,
    this.otpError = false,
    this.otpOk = false,
    this.blocked = false,
  });

  final int phoneDigitCount;

  /// ارقام هستهٔ شماره برای اکولایزر مرحلهٔ phone (HTML syncPhone).
  final List<int> phoneDigits;
  final List<int> otpDigits;
  final String otpClock;
  final int otpFocusIndex;
  final bool otpError;
  final bool otpOk;
  final bool blocked;
}

/// سازگاری موقت با فراخوانی‌های قدیمی — فقط از LoginTheme استفاده کنید.
@Deprecated('Use LoginTheme.of(context)')
class HatefLoginColors {
  static const Color background = Color(0xFFF7F8FC);
  static const Color card = Color(0xFFFFFFFF);
  static const Color primary = Color(0xFF0A4AFF);
  static const Color primaryDark = Color(0xFF0839CC);
  static const Color primarySoft = Color(0xFFE8EFFF);
  static const Color teal = Color(0xFF2EC4B6);
  static const Color tealSoft = Color(0xFF3BC6C1);
  static const Color navy = Color(0xFF0B1B3D);
  static const Color muted = Color(0xFF8A93A6);
  static const Color line = Color(0xFFE5E7EB);
  static const Color fieldFill = Color(0xFFFFFFFF);
  static const Color fieldBorder = Color(0xFFD0D5E0);
  static const Color fieldBorderFocus = Color(0xFF0A4AFF);
  static const Color success = Color(0xFF16A34A);
  static const Color successSoft = Color(0xFFE8F8EE);
  static const Color footerBg = Color(0xFFF3F4F6);
  static const Color error = Color(0xFFDC2626);
  static const Color buttonDisabled = Color(0xFFB8C0CC);
  static const Color timerChip = Color(0xFFE8EEF8);
  static const Color heroTop = Color(0xFF2F6BFF);
  static const Color heroBottom = Color(0xFF1E4FD8);
  static const Color pageGray = Color(0xFFE8ECF3);
  static const Color link = Color(0xFF2F6BFF);
}
