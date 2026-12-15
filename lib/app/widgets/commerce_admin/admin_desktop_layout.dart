// lib/shared/_host/app/widgets/commerce_admin/admin_desktop_layout.dart
//
// چگالی دسکتاپ پنل ادمین — یک منبع برای شرط compact در شل، KPI، فیلتر، جدول.
// موبایل/تبلت (عرض < 1024) این حالت را فعال نمی‌کند.

import 'package:flutter/widgets.dart';

/// آستانه‌ها و تشخیص «دسکتاپ فشرده» برای لپ‌تاپ کوچک و scale ویندوز.
abstract final class AdminDesktopLayout {
  /// مرز دسکتاپ؛ زیر این عرض چیدمان موبایل/تبلت دست‌نخورده می‌ماند.
  static const double desktopMinWidth = 1024;

  /// از این عرض به‌بعد (با ارتفاع کافی) ظاهر راحت/فعلی حفظ می‌شود.
  static const double comfortableMinWidth = 1440;

  /// حداقل ارتفاع منطقی برای ظاهر راحت روی مانیتور بزرگ.
  static const double comfortableMinHeight = 800;

  /// عرض ریل آیکونی منوی راست در حالت compact.
  static const double compactRailWidth = 72;

  /// ارتفاع چیپ آمار در compact.
  static const double compactKpiHeight = 64;

  /// ارتفاع ردیف جدول در compact.
  static const double compactRowHeight = 44;

  /// ارتفاع سرستون جدول در compact.
  static const double compactHeaderRowHeight = 40;

  /// ارتفاع نوار ابزار/تاپ‌بار در compact.
  static const double compactTopBarHeight = 52;

  static bool isDesktop(Size size) => size.width >= desktopMinWidth;

  /// عرض ∈ [1024, 1440) یا دسکتاپ با ارتفاع < 800.
  static bool isCompact(Size size) =>
      isDesktop(size) &&
      (size.width < comfortableMinWidth ||
          size.height < comfortableMinHeight);

  static bool isDesktopOf(BuildContext context) =>
      isDesktop(MediaQuery.sizeOf(context));

  static bool isCompactOf(BuildContext context) =>
      isCompact(MediaQuery.sizeOf(context));

  /// مانیتور بزرگ: عرض ≥ 1440 و ارتفاع ≥ 800.
  static bool isComfortableOf(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return isDesktop(size) && !isCompact(size);
  }
}
