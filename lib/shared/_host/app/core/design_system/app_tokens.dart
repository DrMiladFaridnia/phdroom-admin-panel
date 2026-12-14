// lib/app/core/design_system/app_tokens.dart
//
// 🎨 Design Tokens مرکزی — قابل استفاده در تمام صفحات پروژه
//
// اصول:
//  - Typography / Spacing / Radius / Icon Size ثابت و Token-based هستند.
//  - هیچجا fontSize با scale ضرب نمیشود.
//  - عرض Containerها از Parent Constraints میآید (نه از scale).
//  - ارتفاع Componentها Content-driven است (فضای تنفس > فشردهسازی).
//
// 📐 Reference Logical Width موبایل: 393dp
//    این عدد برای «طراحی» است، نه برای scaleکردن کل UI.

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// ============================================================
/// 📏 Spacing / Radius / Icon / Touch — مقیاس ثابت
/// ============================================================

class AppDimens {
  const AppDimens._();

  /// حاشیه افقی صفحه
  static const double pagePadding = 16;
  static const double pagePaddingNarrow = 12;

  /// مقیاس فاصلهگذاری (4 / 8 / 12 / 16 / 20 / 24 / 32)
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  /// فاصله استاندارد بین Sectionها (Filters → Section Title)
  static const double sectionGap = 24;

  /// Radius
  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 20;
  static const double radiusFull = 999;

  /// Icon
  static const double iconSm = 16;
  static const double iconMd = 20;
  static const double iconLg = 24;

  /// حداقل Touch Target
  static const double touch = 44;
}

/// ============================================================
/// 🔤 Typography — پایدار و بدون Scale
/// ============================================================

class AppTypography {
  const AppTypography._();

  static const double bodySmall = 12;
  static const double body = 14;
  static const double bodyLarge = 16;

  /// عنوان ثانویه / زیرعنوان
  static const double subtitle = 13;

  /// Caption برای Badge و متن‌های ریز
  static const double caption = 11;

  static const double titleSmall = 18;
  static const double title = 20;
  static const double titleLarge = 24;
  static const double display = 28;

  /// سرتیتر بخش/کارت — از دیالوگ مرجع تنظیمات استوری
  static const double titleCard = 17;

  /// قیمت / مبلغ — معمولاً SemiBold با رنگِ Primary
  static const double price = 15;
}

/// ============================================================
/// 🖥 Breakpoints استاندارد
/// ============================================================

class AppBreakpoints {
  const AppBreakpoints._();

  static const double narrowMobile = 375;
  static const double mobile = 600;
  static const double tablet = 900;

  /// Reference Logical Width موبایل — برای طراحی، نه برای Scale
  static const double referenceWidth = 393;
}

/// ============================================================
/// 📐 دستهبندی دستگاه — محاسبهشده از Parent Constraints
/// ============================================================

enum DeviceClass { narrow, mobile, tablet, large }

@immutable
class ScreenMetrics {
  const ScreenMetrics({
    required this.width,
    required this.deviceClass,
    required this.pagePadding,
  });

  final double width;
  final DeviceClass deviceClass;
  final double pagePadding;

  bool get isNarrow => deviceClass == DeviceClass.narrow;
  bool get isMobile => deviceClass == DeviceClass.mobile;
  bool get isTablet => deviceClass == DeviceClass.tablet;
  bool get isLarge => deviceClass == DeviceClass.large;

  /// همهی گوشیها (باریک + مرجع)
  bool get isPhone => isNarrow || isMobile;

  bool isWiderThan(double w) => width > w;
}

/// تابع خالص: فقط بر اساس عرض (Parent Constraints) دستهبندی میکند.
/// هیچ InheritedWidget / Scale سراسری وجود ندارد.
ScreenMetrics screenMetricsOf(double width) {
  if (width < AppBreakpoints.narrowMobile) {
    return ScreenMetrics(
      width: width,
      deviceClass: DeviceClass.narrow,
      pagePadding: AppDimens.pagePaddingNarrow,
    );
  }
  if (width < AppBreakpoints.mobile) {
    return ScreenMetrics(
      width: width,
      deviceClass: DeviceClass.mobile,
      pagePadding: AppDimens.pagePadding,
    );
  }
  if (width < AppBreakpoints.tablet) {
    return ScreenMetrics(
      width: width,
      deviceClass: DeviceClass.tablet,
      pagePadding: AppDimens.pagePadding,
    );
  }
  return ScreenMetrics(
    width: width,
    deviceClass: DeviceClass.large,
    pagePadding: AppDimens.pagePadding,
  );
}
