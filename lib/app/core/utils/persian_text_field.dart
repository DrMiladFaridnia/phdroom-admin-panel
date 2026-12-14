import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/persian_digit_input_formatter.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/persian_text_editing_controller.dart';

/// یک TextFormField با پشتیبانی داخلی از اعداد فارسی/انگلیسی
class PersianTextField extends StatelessWidget {
  final String? labelText;
  final String? hintText;
  final TextEditingController? controller;
  final bool obscureText;
  final TextInputType keyboardType;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final int? maxLength;
  final bool enabled;
  final Widget? suffixIcon;
  final Widget? prefixIcon;
  final List<TextInputFormatter>? inputFormatters;

  const PersianTextField({
    Key? key,
    this.labelText,
    this.hintText,
    this.controller,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.onChanged,
    this.maxLength,
    this.enabled = true,
    this.suffixIcon,
    this.prefixIcon,
    this.inputFormatters,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final effectiveController = controller ?? PersianTextEditingController();

    // ترکیب inputFormatters پیش‌فرض با ورودی کاربر
    final List<TextInputFormatter> formatters = [
      if (keyboardType == TextInputType.number ||
          keyboardType == TextInputType.phone)
        PersianDigitInputFormatter(),
      ...?inputFormatters,
    ];

    return TextFormField(
      controller: effectiveController,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator: validator,
      onChanged: onChanged,
      maxLength: maxLength,
      enabled: enabled,
      inputFormatters: formatters,
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        suffixIcon: suffixIcon,
        prefixIcon: prefixIcon,
      ),
    );
  }
}
