// lib/app/pages/dashboard/pages/_admin_metrics_dashboard/mobile/_mobile_constants.dart

import 'package:flutter/material.dart';
import 'package:persian_number_utility/persian_number_utility.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

export 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

/// ============================================================
/// 🎨 پالت رنگی داشبورد موبایل مشاور همسان‌گزینی — تم داینامیک
/// همه‌ی رنگ‌ها از تم پروژه (Theme-driven) خوانده می‌شوند
/// ============================================================
abstract final class MobileAdvisorColors {
  // ---------- متن ----------
  static Color textPrimary(BuildContext c) => c.onSurface;
  static Color textSecondary(BuildContext c) => c.onSurfaceVariant;

  // ---------- برند / Accent ----------
  static Color green(BuildContext c) => c.primary;
  static Color purple(BuildContext c) => c.waiting;
  static Color blue(BuildContext c) => c.info;
  static Color orange(BuildContext c) => c.warning;
  static Color red(BuildContext c) => c.error;
  static Color orangeChat(BuildContext c) => c.warning;

  // ---------- سطح ----------
  static Color white(BuildContext c) => c.cardBackground;
  static Color border(BuildContext c) => c.outlineVariant;
  static Color divider(BuildContext c) => c.outlineVariant;

  // کارت عملکرد مرکز (گرادیان تیره از Primary)
  static Color perfFrom(BuildContext c) =>
      Color.lerp(c.primary, Colors.black, 0.55)!;
  static Color perfTo(BuildContext c) =>
      Color.lerp(c.primary, Colors.black, 0.22)!;

  /// پس‌زمینه بسیار روشن برای آیکون / Badge / Capsule بر پایه رنگ اصلی
  static Color soft(BuildContext context, Color color, {double alpha = 0.10}) {
    return Color.alphaBlend(
      color.withValues(alpha: alpha),
      context.cardBackground,
    );
  }
}

/// ============================================================
/// 📏 فاصله‌گذاری و ابعاد
/// ============================================================
abstract final class MobileAdvisorSpacing {
  static const double pageH = 30; // Padding افقی محتوا
  static const double gap = 18;
  static const double cardRadius = 20;
  static const double cardBorder = 1;

  static const double perfCardHeight = 180;
  static const double statCardHeight = 135;
  static const double introCardSize = 225;
  static const double quickActionSize = 175;
  static const int statColumns = 2;
}

/// ============================================================
/// 🖋️ استایل متنی مشترک — رنگ‌ها از تم داینامیک
/// ============================================================
abstract final class MobileAdvisorTextStyles {
  static const String fontFamily = 'Vazirmatn';

  static TextStyle sectionTitle(BuildContext c, [double size = 17]) =>
      TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        fontWeight: FontWeight.w800,
        color: MobileAdvisorColors.textPrimary(c),
        height: 1.4,
      );

  static TextStyle cardTitle(BuildContext c, [double size = 14]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w500,
    color: MobileAdvisorColors.textSecondary(c),
    height: 1.4,
  );

  static TextStyle body(BuildContext c, [double size = 13]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w400,
    color: MobileAdvisorColors.textSecondary(c),
    height: 1.6,
  );

  static TextStyle bodyStrong(BuildContext c, [double size = 13]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w600,
    color: MobileAdvisorColors.textPrimary(c),
    height: 1.5,
  );

  static TextStyle kpiValue(BuildContext c, [double size = 28]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w700,
    color: MobileAdvisorColors.textPrimary(c),
    height: 1.2,
  );

  static TextStyle link(BuildContext c, [double size = 13]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w600,
    color: MobileAdvisorColors.blue(c),
    height: 1.4,
  );

  /// تبدیل عدد/رشته به اعداد فارسی
  static String fa(dynamic value) => value.toString().toPersianDigit();
}

/// ============================================================
/// 📄 سایه نرم مشترک کارت‌ها — از تم داینامیک
/// ============================================================
List<BoxShadow> mobileAdvisorSoftShadow(BuildContext c) => [
  BoxShadow(
    color: c.cardShadowColor,
    blurRadius: 18,
    offset: const Offset(0, 4),
    spreadRadius: 0,
  ),
];
