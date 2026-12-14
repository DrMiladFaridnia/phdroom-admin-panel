// lib/app/widgets/matchmaking/common/fields.dart
//
// کامپوننت‌های فیلد — دقیقاً هم‌استایل با step_01_personal_info.ts (مرجع)
// ShadowContainer(showHeader:false) + ResponsiveGridRow + sectionLabel
// فیلدهای عددی کشیدنی (Slider)، چندانتخابی با لیبل، فونت بزرگ‌تر

import 'package:flutter/material.dart';
import 'package:responsive_grid/responsive_grid.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/helpers/fuctions/helper_functions.dart';

/// لیبل بخش (راست‌چین) — هم‌استایل با _sectionLabel مرجع
Widget sectionLabel(String text, IconData icon) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.start,
    children: [
      Icon(icon, size: 18, color: AcnooAppColors.kPrimary500),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          text,
          style: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AcnooAppColors.kPrimary500,
          ),
        ),
      ),
    ],
  );
}

/// تبدیل رقم به فارسی
String fa(Object? v) => convertToPersianNumber(v.toString());

/// بسته‌بندی یک فیلد در GridCol با Padding راست‌چین (هم‌استایل مرجع)
Widget fieldCol(Widget child, {int md = 6, int lg = 4}) {
  return ResponsiveGridCol(
    md: md,
    lg: lg,
    child: Padding(
      padding: const EdgeInsets.all(8),
      child: child,
    ),
  );
}

/// تعداد زیادی یک چیلفیلد داخل کولوم
Widget chipBlock({
  required String label,
  required IconData icon,
  required Widget body,
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      sectionLabel(label, icon),
      const SizedBox(height: 8),
      body,
    ],
  );
}

/// دراپ‌داون — هم‌استایل مرجع (DropdownButtonFormField2)
Widget dropDown<T>({
  required String label,
  required IconData icon,
  required Widget child,
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      sectionLabel(label, icon),
      const SizedBox(height: 8),
      child,
    ],
  );
}

/// باکس توضیح (سایر/معافیت/بیماری/...) — هم‌استایل
Widget explanationBox({
  required String label,
  required String? initialValue,
  required ValueChanged<String> onChanged,
  String hint = 'لطفاً توضیح دهید...',
  Color? color,
}) {
  final c = color ?? AcnooAppColors.kPrimary500;
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: c.withOpacity(0.08),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: c.withOpacity(0.3)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: c,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          initialValue: initialValue,
          onChanged: onChanged,
          maxLines: 2,
          textAlign: TextAlign.right,
          style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 15),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              fontFamily: 'Vazirmatn',
              color: AcnooAppColors.kNeutral400,
              fontSize: 13,
            ),
            filled: true,
            fillColor: AcnooAppColors.kWhiteColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AcnooAppColors.kNeutral300),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
          ),
        ),
      ],
    ),
  );
}

/// متنی (راست‌چین) — هم‌با مرجع
Widget textField({
  required String hint,
  required ValueChanged<String> onChanged,
  String? initialValue,
  TextInputType? keyboardType,
  int maxLines = 1,
  bool readonly = false,
}) {
  return TextFormField(
    initialValue: initialValue,
    keyboardType: keyboardType,
    maxLines: maxLines,
    readOnly: readonly,
    textAlign: TextAlign.right,
    style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 16),
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 14,
        color: AcnooAppColors.kNeutral400,
      ),
      fillColor: readonly
          ? AcnooAppColors.kNeutral100
          : AcnooAppColors.kWhiteColor,
      filled: readonly,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AcnooAppColors.kNeutral300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AcnooAppColors.kNeutral300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AcnooAppColors.kPrimary500, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    ),
    onChanged: onChanged,
  );
}

/// هشدار قرم تجاوز (برای خط قرمز اولویت‌ها)
Widget redLineAlert(String message) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AcnooAppColors.kError.withOpacity(0.1),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AcnooAppColors.kError.withOpacity(0.4)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.warning_amber_rounded,
          color: AcnooAppColors.kError,
          size: 20,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              color: AcnooAppColors.kError,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );
}

/// فیلد شمارشی کشیدنی (slider) — برای سن/قد/وزن/مهریه و...
class LabeledSlider extends StatelessWidget {
  final String label;
  final IconData icon;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String Function(int) valueLabel;
  final ValueChanged<double> onChanged;

  const LabeledSlider({
    super.key,
    required this.label,
    required this.icon,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.valueLabel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: sectionLabel(label, icon)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: AcnooAppColors.kPrimary50,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Text(
                valueLabel(value.round()),
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AcnooAppColors.kPrimary700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: AcnooAppColors.kPrimary500,
            inactiveTrackColor: AcnooAppColors.kNeutral300,
            thumbColor: AcnooAppColors.kPrimary500,
            overlayColor: AcnooAppColors.kPrimary500.withValues(alpha: 0.15),
            trackHeight: 6,
          ),
          child: Slider(
            value: (value < min ? min : (value > max ? max : value)),
            min: min,
            max: max,
            divisions: divisions,
            label: valueLabel(value.round()),
            onChanged: onChanged,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(fa(min.round()),
                style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12)),
            Text(
              valueLabel(max.round()),
              style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12),
            ),
          ],
        ),
      ],
    );
  }
}