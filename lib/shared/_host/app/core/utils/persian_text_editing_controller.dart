import 'package:flutter/material.dart';
import 'package:persian_number_utility/persian_number_utility.dart';

/// یک TextEditingController که تمام اعداد ورودی را به انگلیسی تبدیل کرده و
/// در نمایش (UI) به فارسی نشان می‌دهد.
class PersianTextEditingController extends TextEditingController {
  PersianTextEditingController({String? text})
    : super(text: text?.toEnglishDigit());

  /// مقدار انگلیسی خام (برای ارسال به API یا ذخیره‌سازی)
  String get englishText => super.value.text;

  @override
  TextEditingValue get value {
    final englishValue = super.value;
    final persianText = englishValue.text.toPersianDigit();
    return englishValue.copyWith(text: persianText);
  }

  @override
  set value(TextEditingValue newValue) {
    final englishText = newValue.text.toEnglishDigit();
    final updatedValue = newValue.copyWith(text: englishText);
    super.value = updatedValue;
  }

  @override
  String get text => value.text; // فارسی

  @override
  set text(String newText) {
    value = TextEditingValue(text: newText);
  }
}
