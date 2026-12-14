// lib/app/pages/dashboard/pages/_ecommerce_admin_dashboard/components/_dashboard_format.dart
//
// قالب‌بندی اعداد/تاریخ‌های خروجی داشبورد. جدا از رندرکننده نگه داشته شده
// تا کارت نمودار و بخش ویت همدیگر را import نکنند.

import 'package:intl/intl.dart';
import 'package:persian_number_utility/persian_number_utility.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';

/// عدد با جداکنندهٔ هزارگان و رقم فارسی.
String faNumber(num value) =>
    NumberFormat.decimalPattern('en_US').format(value).toPersianDigit();

/// درصد با رقم فارسی و علامت٪.
String faPercent(num value) => '${value.toPersian}٪';

final RegExp _isoDateTime = RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}');

/// مقدار خام بک‌اند → متن: تاریخ ISO به شمسی، عدد به رقم فارسی.
String cellToText(Object? raw) {
  if (raw == null) return notRecorded;
  if (raw is num) return faNumber(raw);
  final text = raw.toString();
  if (_isoDateTime.hasMatch(text)) {
    final parsed = DateTime.tryParse(text);
    if (parsed != null) return DateHelper.toPersianDateTime(parsed.toLocal());
  }
  return text.isEmpty ? notRecorded : text.toPersianDigit();
}
