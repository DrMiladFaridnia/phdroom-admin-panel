import 'package:flutter/services.dart'; // ← این خط حیاتی است
import 'package:persian_number_utility/persian_number_utility.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';

/// ابزار مشترک نمایش عدد فارسی با جداکنندهٔ هزارگان
class PersianNumbers {
  PersianNumbers._();

  /// «1234567» / «۱۲۳۴۵۶۷» → «۱,۲۳۴,۵۶۷»
  static String grouped(Object value) {
    final digits = DigitNormalizer.onlyLatinDigits(value.toString());
    if (digits.isEmpty) return value.toString();
    final sb = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) sb.write(',');
      sb.write(digits[i]);
    }
    return sb.toString().toPersianDigit();
  }
}

/// فقط اعداد (فارسی/انگلیسی) — خروجی با ارقام فارسی، بدون هزارگان
class PersianDigitsInputFormatter extends TextInputFormatter {
  const PersianDigitsInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = DigitNormalizer.onlyLatinDigits(newValue.text);
    final formatted = digits.toPersianDigit();
    final offset = digits.length == formatted.length
        ? newValue.selection.baseOffset.clamp(0, formatted.length)
        : formatted.length;
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
      composing: TextRange.empty,
    );
  }
}

/// فقط ارقام — خروجی فارسی با ویرگول هزارگان، مثل «۴۰۰,۰۰۰»
class PersianGroupedDigitsInputFormatter extends TextInputFormatter {
  const PersianGroupedDigitsInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final latin = DigitNormalizer.toLatinDigits(newValue.text);
    final digits = DigitNormalizer.onlyLatinDigits(latin);
    final formatted = PersianNumbers.grouped(digits);

    // تعداد ارقام قبل از کرسر (نه کاراکتر) تا بعد از فرمت گم نشود
    final caret = newValue.selection.baseOffset.clamp(0, latin.length);
    final digitsBefore =
        DigitNormalizer.onlyLatinDigits(latin.substring(0, caret)).length;

    var newOffset = 0;
    if (digitsBefore > 0) {
      var seen = 0;
      for (var i = 0; i < formatted.length; i++) {
        if (RegExp(r'[0-9۰-۹]').hasMatch(formatted[i])) seen++;
        if (seen == digitsBefore) {
          newOffset = i + 1;
          break;
        }
      }
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: newOffset),
      composing: TextRange.empty,
    );
  }
}

/// فرمت‌کننده‌ای که فقط اعداد (فارسی یا انگلیسی) را قبول کرده و
/// خروجی را به صورت اعداد انگلیسی ارائه می‌دهد.
class PersianDigitInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // فارسی/عربی → لاتین، سپس فقط رقم
    final latin = DigitNormalizer.toLatinDigits(newValue.text);
    final filtered = DigitNormalizer.onlyLatinDigits(latin);

    if (filtered == latin) {
      return newValue.copyWith(text: filtered);
    }

    final int offset = newValue.selection.baseOffset;
    final int removedCount = latin.length - filtered.length;
    final int newOffset = (offset - removedCount).clamp(0, filtered.length);

    return TextEditingValue(
      text: filtered,
      selection: TextSelection.collapsed(offset: newOffset),
      composing: TextRange.empty,
    );
  }
}
