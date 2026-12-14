// lib/app/pages/dashboard/pages/_mobile_consultant_dashboard/components/_mobile_constants.dart

import 'package:flutter/material.dart';
import 'package:persian_number_utility/persian_number_utility.dart';

/// ============================================================
/// 🎨 پالت رنگی داشبورد موبایل مشاور
/// ============================================================
abstract final class MobileConsultantColors {
  // متن‌ها
  static const Color navy = Color(0xFF17233D);
  static const Color secondary = Color(0xFF66738C);

  // سبز
  static const Color green = Color(0xFF16A56F);
  static const Color lightGreen = Color(0xFFEAF8F2);

  // بنفش
  static const Color purple = Color(0xFF7441D9);
  static const Color lightPurple = Color(0xFFF2ECFF);

  // آبی
  static const Color blue = Color(0xFF1675D1);
  static const Color lightBlue = Color(0xFFEDF5FF);

  // نارنجی
  static const Color orange = Color(0xFFF39A18);
  static const Color lightOrange = Color(0xFFFFF4E4);

  // قرمز
  static const Color red = Color(0xFFF04444);

  // ساختار
  static const Color white = Color(0xFFFFFFFF);
  static const Color pageBackground = Color(0xFFF8FAFC);
  static const Color border = Color(0xFFEDF0F4);

  // کارت عملکرد
  static const Color performanceStart = Color(0xFF4B2BB7);
  static const Color performanceEnd = Color(0xFF5B35D0);
  static const Color neonGreen = Color(0xFF7CF5BE);

  static const BoxShadow softShadow = BoxShadow(
    color: Color(0x0A14233C), // rgba(20, 35, 60, 0.04)
    blurRadius: 18,
    offset: Offset(0, 4),
  );

  /// ته‌رنگ نرم برای حاشیه/پس‌زمینه کارت‌های آماری
  static Color tint(Color color, {double alpha = 0.14}) {
    return Color.alphaBlend(color.withValues(alpha: alpha), Colors.white);
  }
}

/// ============================================================
/// 🖼️ استایل متنی
/// ============================================================
abstract final class MobileConsultantText {
  static const String fontFamily = 'Vazirmatn';

  static TextStyle sectionTitle([double size = 17]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w800,
    color: MobileConsultantColors.navy,
    height: 1.4,
  );

  static TextStyle body([double size = 12]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w400,
    color: MobileConsultantColors.secondary,
    height: 1.5,
  );

  static TextStyle bodyStrong([double size = 13]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w600,
    color: MobileConsultantColors.navy,
    height: 1.4,
  );

  static TextStyle kpi([double size = 22]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w700,
    color: MobileConsultantColors.navy,
    height: 1.2,
  );

  static TextStyle tag([double size = 11.5]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w700,
    height: 1.3,
  );

  static String fa(dynamic value) => value.toString().toPersianDigit();
}
