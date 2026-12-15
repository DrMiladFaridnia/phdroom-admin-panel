// lib/app/core/utils/number_helper.dart

import 'package:persian_number_utility/persian_number_utility.dart';

/// نرمال‌سازی ارقام فارسی/عربی به لاتین — مشترک برای شماره، کد ملی، OTP.
class DigitNormalizer {
  DigitNormalizer._();

  static const _persian = '۰۱۲۳۴۵۶۷۸۹';
  static const _arabic = '٠١٢٣٤٥٦٧٨٩';

  /// ارقام فارسی (۰-۹) و عربی (٠-٩) → لاتین؛ بقیهٔ کاراکترها حفظ می‌شوند.
  static String toLatinDigits(String input) {
    if (input.isEmpty) return input;
    final out = StringBuffer();
    for (final unit in input.runes) {
      final ch = String.fromCharCode(unit);
      final pi = _persian.indexOf(ch);
      if (pi >= 0) {
        out.write(pi);
        continue;
      }
      final ai = _arabic.indexOf(ch);
      if (ai >= 0) {
        out.write(ai);
        continue;
      }
      out.write(ch);
    }
    return out.toString();
  }

  /// فقط ارقام لاتین ۰-۹ (پس از تبدیل فارسی/عربی).
  static String onlyLatinDigits(String input) =>
      toLatinDigits(input).replaceAll(RegExp(r'[^0-9]'), '');
}

/// کلاس کمکی برای کار با اعداد فارسی
class NumberHelper {
  /// تبدیل ارقام فارسی/عربی به لاتین (بدون حذف غیررقم).
  static String toLatinDigits(String input) =>
      DigitNormalizer.toLatinDigits(input);

  /// فقط ارقام لاتین پس از نرمال‌سازی فارسی/عربی.
  static String onlyLatinDigits(String input) =>
      DigitNormalizer.onlyLatinDigits(input);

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
