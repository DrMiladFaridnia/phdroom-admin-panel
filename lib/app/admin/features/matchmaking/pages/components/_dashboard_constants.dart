// lib/app/pages/dashboard/pages/_matchmaking_dashboard/components/_dashboard_constants.dart

import 'package:flutter/material.dart';
import 'package:persian_number_utility/persian_number_utility.dart';

/// ============================================================
/// 🎨 پالت رنگی اختصاصی داشبورد همسان‌گزینی
/// بر اساس مشخصات Enterprise Persian SaaS Dashboard
/// ============================================================
abstract final class MatchmakingDashboardColors {
  // ---------- Text ----------
  static const Color textPrimary = Color(0xFF17213D);
  static const Color textSecondary = Color(0xFF6B7280);

  // ---------- Brand ----------
  static const Color green = Color(0xFF0FA968);
  static const Color greenDeep = Color(0xFF16A36F);
  static const Color purple = Color(0xFF6D3CE8);
  static const Color blue = Color(0xFF1677E8);
  static const Color orange = Color(0xFFF59E0B);
  static const Color red = Color(0xFFF04444);

  // ---------- Surface ----------
  static const Color white = Color(0xFFFFFFFF);
  static const Color pageBackground = Color(0xFFF8FAFC);
  static const Color border = Color(0xFFE8EBF2);
  static const Color inputFill = Color(0xFFF3F5F9);

  /// نرم‌پس‌زمینه (Container) برای Badge/آیکون بر پایه رنگ اصلی
  static Color soft(Color color, {double alpha = 0.10}) {
    return Color.alphaBlend(color.withValues(alpha: alpha), Colors.white);
  }
}

/// ============================================================
/// 📏 فاصله‌ها و ابعاد مشترک
/// ============================================================
abstract final class MatchmakingDashboardSpacing {
  static const double pageH = 24;
  static const double pageV = 24;
  static const double gap = 20;
  static const double cardRadius = 14;
  static const double cardPadding = 22;
  static const double iconCircle = 46;
}

/// ============================================================
/// 🖼️ استایل متنی مشترک
/// ============================================================
abstract final class MatchmakingDashboardTextStyles {
  static const String fontFamily = 'Vazirmatn';

  static TextStyle cardTitle([double size = 15]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w700,
    color: MatchmakingDashboardColors.textPrimary,
    height: 1.4,
  );

  static TextStyle body([double size = 13]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w500,
    color: MatchmakingDashboardColors.textSecondary,
    height: 1.6,
  );

  static TextStyle bodyStrong([double size = 13]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w600,
    color: MatchmakingDashboardColors.textPrimary,
    height: 1.5,
  );

  static TextStyle kpiValue([double size = 24]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w800,
    color: MatchmakingDashboardColors.textPrimary,
    height: 1.2,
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
    color: MatchmakingDashboardColors.purple,
    height: 1.4,
  );

  /// تبدیل عدد/رشته به اعداد فارسی
  static String fa(dynamic value) => value.toString().toPersianDigit();
}

/// ============================================================
/// 📊 داده‌های نمونه داشبورد
/// (برای نسخه نمایشی/آفلاین صفحه)
/// ============================================================
abstract final class MatchmakingDashboardSampleData {
  // نمودار عملکرد
  static const List<String> months = [
    'آذر',
    'دی',
    'بهمن',
    'اسفند',
    'فروردین',
    'اردیبهشت',
  ];
  static const List<double> successfulSeries = [4, 6, 5, 9, 11, 14];
  static const List<double> doneSeries = [8, 12, 10, 16, 22, 32];

  // وظایف و پیگیری‌ها
  static const String tasksFilter = '۶ مورد اخیر';
  static const List<dynamic> tasks = [
    {
      'title': 'پیگیری نتیجه جلسه سارا محمدی و علی احمدی',
      'time': 'امروز - ۱۰:۳۰',
      'status': 'اولویت بالا',
      'type': 'high',
    },
    {
      'title': 'بررسی مدارک مریم کاظمی',
      'time': 'امروز - ۱۲:۰۰',
      'status': 'در حال انجام',
      'type': 'progress',
    },
    {
      'title': 'تماس با حسین کریمی',
      'time': 'فردا - ۰۹:۰۰',
      'status': 'در انتظار',
      'type': 'waiting',
    },
    {
      'title': 'ارسال گزینه جدید برای نازنین قربانی',
      'time': 'فردا - ۱۴:۰۰',
      'status': 'معمولی',
      'type': 'normal',
    },
  ];

  // برنامه جلسات امروز
  static const List<dynamic> todayMeetings = [
    {
      'time': '۱۰:۳۰',
      'title': 'جلسه با سارا محمدی و علی احمدی',
      'type': 'جلسه حضوری',
      'kind': 'inPerson',
    },
    {
      'time': '۱۲:۰۰',
      'title': 'جلسه با مریم کاظمی',
      'type': 'جلسه آنلاین',
      'kind': 'online',
    },
    {
      'time': '۱۴:۰۰',
      'title': 'جلسه با نازنین قربانی و حسین کریمی',
      'type': 'جلسه حضوری',
      'kind': 'inPerson',
    },
  ];

  // نرخ موفقیت
  static const List<dynamic> successRate = [
    {'label': 'معرفی موفق', 'count': 14, 'color': 0},
    {'label': 'در انتظار نتیجه', 'count': 10, 'color': 1},
    {'label': 'عدم توافق', 'count': 8, 'color': 2},
  ];

  // آخرین معرفی‌ها
  static const List<dynamic> recentReferrals = [
    {
      'name': 'سارا محمدی',
      'partner': 'علی احمدی',
      'meta': '۲۸ ساله • معلم',
      'date': '۱۴۰۵/۰۲/۲۰',
      'status': 'معرفی موفق',
      'type': 'success',
    },
    {
      'name': 'مریم کاظمی',
      'partner': 'رضا موسوی',
      'meta': '۲۶ ساله • روانشناس',
      'date': '۱۴۰۵/۰۲/۱۹',
      'status': 'در انتظار نتیجه',
      'type': 'waiting',
    },
    {
      'name': 'حسین کریمی',
      'partner': 'فاطمه حسینی',
      'meta': '۳۲ ساله • پزشک',
      'date': '۱۴۰۵/۰۲/۱۸',
      'status': 'معرفی موفق',
      'type': 'success',
    },
    {
      'name': 'محمد تقوی',
      'partner': 'زهرا عباسی',
      'meta': '۳۴ ساله • مهندس',
      'date': '۱۴۰۵/۰۲/۱۸',
      'status': 'عدم توافق',
      'type': 'fail',
    },
  ];

  // روزهای دارای جلسه در تقویم
  static const Set<int> meetingDays = {3, 7, 9, 12, 15, 18, 20, 22, 25, 27};
  static const int highlightedDay = 22;
}
