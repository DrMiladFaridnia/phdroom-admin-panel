// lib/app/widgets/commerce_admin/fa_number_field.dart
//
// عدد فارسی در خودِ اینپوت: هنگام تایپ «۱,۰۰۰,۰۰۰» ساخته می‌شود و موقعیت
// کرسر با شمارش رقم‌ها حفظ می‌گردد. برای ارسال به سرور جداکننده‌ها و ارقام
// فارسی کنار می‌روند (parseFaNumber).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

const Map<String, String> _toLatin = {
  '۰': '0',
  '۱': '1',
  '۲': '2',
  '۳': '3',
  '۴': '4',
  '۵': '5',
  '۶': '6',
  '۷': '7',
  '۸': '8',
  '۹': '9',
  '٠': '0',
  '١': '1',
  '٢': '2',
  '٣': '3',
  '٤': '4',
  '٥': '5',
  '٦': '6',
  '٧': '7',
  '٨': '8',
  '٩': '9',
};

const Map<String, String> _toFa = {
  '0': '۰',
  '1': '۱',
  '2': '۲',
  '3': '۳',
  '4': '۴',
  '5': '۵',
  '6': '۶',
  '7': '۷',
  '8': '۸',
  '9': '۹',
};

String _mapDigits(String text, Map<String, String> table) =>
    text.split('').map((c) => table[c] ?? c).join();

/// ارقام فارسی/عربی را لاتین می‌کند (بقیهٔ کاراکترها دست‌نخورده).
String faDigitsToLatin(String text) => _mapDigits(text, _toLatin);

/// ارقام لاتین را فارسی می‌کند (جداکننده‌ها دست‌نخورده).
String latinDigitsToFa(String text) => _mapDigits(text, _toFa);

/// جداکنندهٔ هزارگان روی رشتهٔ فقط-رقم.
String groupThousands(String digits) {
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}

/// «۱,۰۰۰,۰۰۰» یا «1000000» → 1000000؛ هیچ رقمی نبود → null.
int? parseFaNumber(String raw) {
  final digits = faDigitsToLatin(raw).replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return null;
  return int.tryParse(digits);
}

/// عدد → متن نمایشی همین فیلدها: ارقام فارسی + جداکنندهٔ هزارگان.
String faNumberText(num? value) {
  if (value == null) return '';
  return latinDigitsToFa(groupThousands(value.round().abs().toString()));
}

/// فقط رقم می‌پذیرد، هزارگان می‌گذارد و ارقام را فارسی نشان می‌دهد.
class FaNumberInputFormatter extends TextInputFormatter {
  FaNumberInputFormatter({this.maxValue});

  final int? maxValue;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = _onlyDigits(newValue.text);
    if (maxValue != null && digits.isNotEmpty) {
      final value = int.tryParse(digits);
      if (value != null && value > maxValue!) digits = '$maxValue';
    }
    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }
    final shown = latinDigitsToFa(groupThousands(digits));
    // کرسر با شمارش رقم‌های پیش از آن پیدا می‌شود، نه با آفست متنیِ ثابت.
    final caret = newValue.selection.end.clamp(0, newValue.text.length);
    final digitsBefore = _onlyDigits(newValue.text.substring(0, caret)).length
        .clamp(0, digits.length);
    return TextEditingValue(
      text: shown,
      selection: TextSelection.collapsed(offset: _offsetAfterDigit(shown, digitsBefore)),
    );
  }

  static String _onlyDigits(String text) =>
      faDigitsToLatin(text).replaceAll(RegExp(r'[^0-9]'), '');

  static int _offsetAfterDigit(String shown, int count) {
    if (count == 0) return 0;
    var seen = 0;
    for (var i = 0; i < shown.length; i++) {
      if (int.tryParse(faDigitsToLatin(shown[i])) == null) continue;
      seen++;
      if (seen == count) return i + 1;
    }
    return shown.length;
  }
}

/// فیلد عددیِ همان استایل KitTextField، با ارقام فارسی و هزارگان.
class FaNumberField extends StatelessWidget {
  const FaNumberField({
    super.key,
    required this.controller,
    required this.label,
    this.icon,
    this.required = false,
    this.help = false,
    this.maxValue,
    this.suffixText,
    this.onChanged,
    this.errorText,
  });

  final TextEditingController controller;
  final String label;
  final IconData? icon;
  final bool required;
  final bool help;

  /// سقف نرم: فقط برش می‌دهد و پیام خطا نمی‌سازد.
  final int? maxValue;
  final String? suffixText;
  final ValueChanged<String>? onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return KitTextField(
      controller: controller,
      label: label,
      icon: icon,
      required: required,
      help: help,
      ltr: true,
      keyboardType: TextInputType.number,
      suffixText: suffixText,
      errorText: errorText,
      inputFormatters: [FaNumberInputFormatter(maxValue: maxValue)],
      onChanged: onChanged,
    );
  }
}
