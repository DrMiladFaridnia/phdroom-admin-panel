// lib/app/core/utils/number_helper.dart

import 'package:persian_number_utility/persian_number_utility.dart';

/// کلاس کمکی برای کار با اعداد فارسی
class NumberHelper {
  /// تبدیل عدد به فارسی
  static String toPersian(dynamic number) {
    if (number == null) return '';
    return number.toString().toPersianDigit();
  }

  /// تبدیل عدد به فارسی با فرمت هزارگان
  static String toPersianWithComma(dynamic number) {
    if (number == null) return '';
    final numValue = number is num
        ? number
        : num.tryParse(number.toString()) ?? 0;
    final formatted = numValue.toStringAsFixed(0);
    final parts = formatted.split('.');
    var integerPart = parts[0];
    var result = '';
    var counter = 0;

    for (var i = integerPart.length - 1; i >= 0; i--) {
      counter++;
      result = integerPart[i] + result;
      if (counter % 3 == 0 && i != 0) {
        result = ',' + result;
      }
    }

    if (parts.length > 1) {
      result = '$result.${parts[1]}';
    }

    return result.toPersianDigit();
  }

  /// تبدیل شماره ردیف به فارسی
  static String toPersianRowNumber(int index) {
    return (index + 1).toString().toPersianDigit();
  }

  /// تبدیل عدد به فارسی (مستعار)
  static String fa(num value) => toPersian(value);

  /// تبدیل درصد به فارسی
  static String faPercent(num value) => '${toPersian(value)}٪';
}

/// Extension برای تبدیل اعداد به فارسی
extension NumberExtension on num {
  /// تبدیل به فارسی
  String get toPersian => NumberHelper.toPersian(this);

  /// تبدیل به فارسی با کاما
  String get toPersianWithComma => NumberHelper.toPersianWithComma(this);
}

/// Extension برای تبدیل int به فارسی
extension IntExtension on int {
  /// تبدیل به فارسی
  String get toPersian => NumberHelper.toPersian(this);
}

/// Extension برای تبدیل String اعداد به فارسی
extension StringNumberExtension on String {
  /// تبدیل به فارسی
  String get toPersianNumber => NumberHelper.toPersian(this);
}
