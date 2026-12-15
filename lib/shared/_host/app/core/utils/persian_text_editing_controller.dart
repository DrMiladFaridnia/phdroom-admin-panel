import 'package:flutter/material.dart';
import 'package:persian_number_utility/persian_number_utility.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';

/// یک TextEditingController که تمام اعداد ورودی را به انگلیسی تبدیل کرده و
/// در نمایش (UI) به فارسی نشان می‌دهد.
class PersianTextEditingController extends TextEditingController {
  PersianTextEditingController({String? text})
    : super(text: text == null ? null : DigitNormalizer.toLatinDigits(text));

  /// مقدار انگلیسی خام (ممکن است فاصله/جداکننده داشته باشد).
  String get englishText => DigitNormalizer.toLatinDigits(super.value.text);

  /// فقط ارقام لاتین — برای API / validation شماره، کد ملی، OTP.
  String get latinDigits => DigitNormalizer.onlyLatinDigits(super.value.text);

  @override
  TextEditingValue get value {
    final englishValue = super.value;
    final persianText = englishValue.text.toPersianDigit();
    return englishValue.copyWith(text: persianText);
  }

  @override
  set value(TextEditingValue newValue) {
    final latin = DigitNormalizer.toLatinDigits(newValue.text);
    final updatedValue = newValue.copyWith(text: latin);
    super.value = updatedValue;
  }

  @override
  String get text => value.text; // فارسی

  @override
  set text(String newText) {
    value = TextEditingValue(text: newText);
  }
}
