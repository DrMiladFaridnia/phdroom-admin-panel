// lib/app/pages/dashboard/pages/_admin_metrics_dashboard/components/_admin_metrics_constants.dart

import 'package:flutter/material.dart';
import 'package:persian_number_utility/persian_number_utility.dart';

/// ============================================================
/// 🎨 پالت رنگی داشبورد همسان‌گزینی (Enterprise)
/// مطابق مشخصات پرامپت
/// ============================================================
abstract final class AdminMetricsColors {
  // ---------- متن ----------
  static const Color textPrimary = Color(0xFF14213D);
  static const Color textSecondary = Color(0xFF667085);

  // ---------- برند ----------
  static const Color green = Color(0xFF12A66A);
  static const Color blue = Color(0xFF2F80ED);
  static const Color purple = Color(0xFF7C4DFF);
  static const Color orange = Color(0xFFF59E0B);
  static const Color red = Color(0xFFEF4444);

  // ---------- سطح ----------
  static const Color white = Color(0xFFFFFFFF);
  static const Color pageBackground = Color(0xFFFCFCFD);
  static const Color border = Color(0xFFE7EAF0);
  static const Color inputFill = Color(0xFFF3F5F9);
  static const Color tableHeaderBg = Color(0xFFF8F9FC);

  /// پس‌زمینه بسیار روشن برای آیکون / Badge بر پایه رنگ اصلی
  static Color soft(Color color, {double alpha = 0.10}) {
    return Color.alphaBlend(color.withValues(alpha: alpha), Colors.white);
  }
}

/// ============================================================
/// 📏 فاصله‌گذاری و ابعاد (سیستم 8px)
/// ============================================================
abstract final class AdminMetricsSpacing {
  static const double page = 28;
  static const double gap = 20;
  static const double gapSmall = 16;
  static const double cardRadius = 14;
  static const double cardPadding = 20;
  static const double iconCircle = 46;
  static const double kpiHeight = 150;
  static const double chartCardHeight = 444;
}

/// ============================================================
/// 🖋️ استایل متنی مشترک (Vazirmatn)
/// ============================================================
abstract final class AdminMetricsTextStyles {
  static const String fontFamily = 'Vazirmatn';

  static TextStyle pageTitle([double size = 28]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w800,
    color: AdminMetricsColors.textPrimary,
    height: 1.3,
  );

  static TextStyle pageSubtitle([double size = 14]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w400,
    color: AdminMetricsColors.textSecondary,
    height: 1.6,
  );

  static TextStyle cardTitle([double size = 17]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w700,
    color: AdminMetricsColors.textPrimary,
    height: 1.4,
  );

  static TextStyle body([double size = 13]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w500,
    color: AdminMetricsColors.textSecondary,
    height: 1.6,
  );

  static TextStyle bodyStrong([double size = 13]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w600,
    color: AdminMetricsColors.textPrimary,
    height: 1.5,
  );

  static TextStyle kpiValue([double size = 27]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w800,
    color: AdminMetricsColors.textPrimary,
    height: 1.15,
  );

  static TextStyle tag([double size = 11]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );

  static TextStyle link([double size = 12]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w600,
    color: AdminMetricsColors.green,
    height: 1.4,
  );

  /// تبدیل عدد/رشته به اعداد فارسی
  static String fa(dynamic value) => value.toString().toPersianDigit();
}

/// ============================================================
/// 📊 داده‌های نمونه داشبورد (نسخه نمایشی)
/// ============================================================
abstract final class AdminMetricsSampleData {
  // ---------- KPI ها ----------
  static const List<Map<String, dynamic>> kpis = [
    {'title': 'موفقیت کل', 'value': '۶۴٫۲٪', 'growth': '۵٪', 'iconIndex': 0},
    {
      'title': 'معرفی‌های انجام شده',
      'value': '۱٬۲۳۴',
      'growth': '۱۸٪',
      'iconIndex': 1,
    },
    {
      'title': 'پرونده‌های فعال',
      'value': '۸٬۹۷۱',
      'growth': '۱۸٪',
      'iconIndex': 2,
    },
    {'title': 'کاربران کل', 'value': '۲٬۴۵۶', 'growth': '۸٪', 'iconIndex': 3},
    {'title': 'مراکز فعال', 'value': '۲۲', 'growth': '۱۳٪', 'iconIndex': 4},
  ];

  // ---------- نمودار خطی ----------
  static const List<String> months = [
    'آذر',
    'دی',
    'بهمن',
    'اسفند',
    'فروردین',
    'اردیبهشت',
  ];
  static const List<double> successes = [26, 31, 36, 44, 53, 64];
  static const List<double> referrals = [55, 68, 76, 92, 110, 132];

  // ---------- دونات ----------
  static const List<Map<String, dynamic>> donut = [
    {'label': 'توافق نهایی', 'count': 286, 'per': '۲۳٪', 'type': 0},
    {'label': 'توافق اولیه', 'count': 384, 'per': '۳۱٪', 'type': 1},
    {'label': 'در حال بررسی', 'count': 309, 'per': '۲۵٪', 'type': 2},
    {'label': 'عدم توافق', 'count': 255, 'per': '۲۱٪', 'type': 3},
  ];

  // ---------- جدول مراکز برتر ----------
  static const List<Map<String, dynamic>> topCenters = [
    {
      'name': 'مرکز همسان‌گزینی جلفا',
      'users': '۲۳۴',
      'referrals': '۱۸۶',
      'successes': '۱۲۸',
      'rate': '۶۸٫۸٪',
    },
    {
      'name': 'مرکز مشاوره و خدمات آفتاب',
      'users': '۱۹۸',
      'referrals': '۱۵۲',
      'successes': '۹۶',
      'rate': '۶۳٫۲٪',
    },
    {
      'name': 'مرکز زندگی نو',
      'users': '۱۷۶',
      'referrals': '۱۳۸',
      'successes': '۸۸',
      'rate': '۶۳٫۸٪',
    },
    {
      'name': 'مرکز یاس سپید',
      'users': '۱۴۵',
      'referrals': '۱۱۲',
      'successes': '۶۶',
      'rate': '۵۸٫۹٪',
    },
    {
      'name': 'مرکز همسان‌گزینی مهرورزان',
      'users': '۱۲۸',
      'referrals': '۹۸',
      'successes': '۵۴',
      'rate': '۵۵٫۱٪',
    },
  ];

  // ---------- جدیدترین فعالیت‌ها ----------
  static const List<Map<String, dynamic>> activities = [
    {
      'title': 'مرکز همسان‌گزینی به ثبت نام شد.',
      'time': '۱۰:۳۰',
      'iconIndex': 0,
    },
    {
      'title': 'جلسه مشاوره بین سارا محمدی و علی احمدی برگزار شد.',
      'time': '۰۹:۱۵',
      'iconIndex': 1,
    },
    {
      'title': 'معرفی جدید بین نازنین قربانی و حسین کریمی انجام شد.',
      'time': 'دیروز',
      'iconIndex': 2,
    },
    {
      'title': 'پرونده جدید توسط مشاور حسین ایجاد شد.',
      'time': 'دیروز',
      'iconIndex': 3,
    },
    {
      'title': 'گزارش ماهانه مراکز ارسال شد.',
      'time': '۲ روز پیش',
      'iconIndex': 4,
    },
  ];

  // ---------- اطلاعیه‌ها و هشدارها ----------
  static const List<Map<String, dynamic>> alerts = [
    {'text': 'تمدید اشتراک ۳ مرکز در ۷ روز آینده به پایان می‌رسد.', 'type': 0},
    {'text': '۷ مرکز بیش از ۳۰ روز است فعالیتی نداشته‌اند.', 'type': 1},
    {'text': '۱۵ جلسه مشاوره امروز برنامه‌ریزی شده است.', 'type': 2},
    {'text': 'نسخه جدید سامانه منتشر شد.', 'type': 3},
  ];
}
