// lib/app/core/utils/date_helper.dart

import 'package:intl/intl.dart';
import 'package:persian_number_utility/persian_number_utility.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart'; // ✅ اضافه شد

/// کلاس کمکی برای کار با تاریخ‌های شمسی
class DateHelper {
  /// زمان API را برای نمایش محلی آماده می‌کند.
  /// رشتهٔ فقط-تاریخ (مثل تولد) جابه‌جا نمی‌شود.
  /// datetime بدون منطقهٔ زمانی به‌عنوان UTC خوانده می‌شود تا toLocal
  /// آن را به وقت تهران/دستگاه ببرد.
  static DateTime? parseApi(String? raw) {
    if (raw == null) return null;
    final text = raw.trim();
    if (text.isEmpty) return null;
    if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) {
      return DateTime.tryParse(text);
    }
    var normalized = text;
    final hasZone = text.endsWith('Z') ||
        RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(text);
    if (!hasZone && (text.contains('T') || text.contains(' '))) {
      normalized = '${text.replaceFirst(' ', 'T')}Z';
    }
    return DateTime.tryParse(normalized);
  }

  /// تبدیل تاریخ میلادی به شمسی با فرمت مشخص
  static String toPersianDate(
    DateTime date, {
    String format = 'yyyy/MM/dd HH:mm',
  }) {
    try {
      // API زمان را UTC می‌فرستد؛ نمایش سفارش مشتری باید به وقت دستگاه (تهران) باشد.
      date = date.toLocal();
      final jalali = date.toJalali();
      // ✅ استفاده از NumberHelper برای تبدیل اعداد به فارسی
      final year = NumberHelper.toPersian(jalali.year);
      final month = NumberHelper.toPersian(
        jalali.month.toString().padLeft(2, '0'),
      );
      final day = NumberHelper.toPersian(jalali.day.toString().padLeft(2, '0'));
      final hour = NumberHelper.toPersian(
        jalali.hour.toString().padLeft(2, '0'),
      );
      final minute = NumberHelper.toPersian(
        jalali.minute.toString().padLeft(2, '0'),
      );

      // ساخت فرمت سفارشی
      String result = format
          .replaceAll('yyyy', year)
          .replaceAll('MM', month)
          .replaceAll('dd', day)
          .replaceAll('HH', hour)
          .replaceAll('mm', minute);

      return result;
    } catch (e) {
      // در صورت خطا، تاریخ میلادی را با اعداد فارسی نشان بده
      return NumberHelper.toPersian(DateFormat(format).format(date));
    }
  }

  /// تبدیل تاریخ میلادی به شمسی با فرمت کوتاه (فقط تاریخ)
  static String toPersianDateShort(DateTime date) {
    return toPersianDate(date, format: 'yyyy/MM/dd');
  }

  /// تبدیل تاریخ میلادی به شمسی با فرمت کامل (تاریخ و زمان)
  static String toPersianDateTime(DateTime date) {
    return toPersianDate(date, format: 'yyyy/MM/dd HH:mm');
  }

  /// تبدیل تاریخ میلادی به شمسی با فرمت فقط زمان
  static String toPersianTime(DateTime date) {
    return toPersianDate(date, format: 'HH:mm');
  }

  /// روز + نام ماه شمسی (مثل «۱۴ آبان») — لیست پیام‌رسان.
  static String toPersianDayMonth(DateTime date) {
    try {
      date = date.toLocal();
      final jalali = date.toJalali();
      return '${NumberHelper.toPersian(jalali.day)} ${_getPersianMonthName(jalali.month)}';
    } catch (_) {
      return toPersianDateShort(date);
    }
  }

  /// اگر امروز باشد ساعت، وگرنه «روز ماه» شمسی.
  static String toPersianChatListWhen(DateTime date) {
    final local = date.toLocal();
    final now = DateTime.now();
    final sameDay = local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;
    if (sameDay) return toPersianTime(local);
    return toPersianDayMonth(local);
  }

  /// تبدیل تاریخ میلادی به شمسی با فرمت فارسی کامل
  static String toPersianDateFull(DateTime date) {
    try {
      date = date.toLocal();
      final jalali = date.toJalali();
      final monthName = _getPersianMonthName(jalali.month);
      final dayName = _getPersianWeekDayName(jalali.weekDay);
      // ✅ استفاده از NumberHelper برای تبدیل اعداد به فارسی
      return '$dayName ${NumberHelper.toPersian(jalali.day)} $monthName ${NumberHelper.toPersian(jalali.year)}';
    } catch (e) {
      return NumberHelper.toPersian(DateFormat('yyyy/MM/dd').format(date));
    }
  }

  /// دریافت نام ماه شمسی
  static String _getPersianMonthName(int month) {
    const months = [
      'فروردین',
      'اردیبهشت',
      'خرداد',
      'تیر',
      'مرداد',
      'شهریور',
      'مهر',
      'آبان',
      'آذر',
      'دی',
      'بهمن',
      'اسفند',
    ];
    return months[month - 1];
  }

  /// دریافت نام روز هفته شمسی
  static String _getPersianWeekDayName(int weekDay) {
    const weekDays = [
      'شنبه',
      'یکشنبه',
      'دوشنبه',
      'سه‌شنبه',
      'چهارشنبه',
      'پنج‌شنبه',
      'جمعه',
    ];
    return weekDays[weekDay - 1];
  }
}

/// Extension برای تبدیل DateTime به شمسی
extension DateTimeExtension on DateTime {
  /// تبدیل به تاریخ شمسی
  String toPersian({String format = 'yyyy/MM/dd HH:mm'}) {
    return DateHelper.toPersianDate(this, format: format);
  }

  /// تبدیل به تاریخ شمسی کوتاه
  String toPersianShort() {
    return DateHelper.toPersianDateShort(this);
  }

  /// تبدیل به تاریخ شمسی کامل
  String toPersianFull() {
    return DateHelper.toPersianDateFull(this);
  }

  /// تبدیل به تاریخ و زمان شمسی
  String toPersianDateTime() {
    return DateHelper.toPersianDateTime(this);
  }
}
