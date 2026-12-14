// lib/app/pages/matchmaking/widgets/matchmaking_form_widgets.dart
//
// ویجت‌های فرم همسان‌گزینی — هم‌سبک با دیالوگ فرم منطقه (RegionFormDialog)
//  - MatchmakingFormField: فیلد متنی با لیبل آیکون‌دار (استایل منطقه)
//  - MatchmakingDateField: فیلد تاریخ/ساعت شمسی (بازکننده پیکر چرخ‌شی)
//  - JalaliDateTimePickerDialog: انتخاب تاریخ + ساعت به سبک منطقه (چرخ‌شی)

import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

// دیالوگ انتخاب تاریخ + ساعت شمسی اکنون یک ویجت مشترک است و از مسیر زیر در
// دسترس است: lib/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart
// (import برای استفادهٔ خود این فایل + export تا importهای قدیمی کار کنند)
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
export 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';

// ============================================================
// 📌 فیلد متنی هم‌سبک با فرم منطقه
// ============================================================

class MatchmakingFormField extends StatelessWidget {
  final String label;
  final IconData icon;
  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final int maxLines;
  final bool required;
  final bool readOnly;

  const MatchmakingFormField({
    super.key,
    required this.label,
    required this.icon,
    required this.controller,
    required this.hint,
    this.keyboardType,
    this.validator,
    this.maxLines = 1,
    this.required = false,
    this.readOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel(context, label, icon, required: required),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          textAlign: TextAlign.right,
          readOnly: readOnly,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 15,
            color: palette.onSurface,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              color: palette.onSurfaceVariant,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: palette.outline),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: palette.outline),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: palette.primary500, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: palette.error, width: 1.5),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: palette.error, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            fillColor: palette.inputBackground,
            filled: true,
          ),
          validator: validator,
        ),
      ],
    );
  }
}

/// لیبل بخش: آیکون + متن با رنگ primary
Widget _sectionLabel(
  BuildContext context,
  String text,
  IconData icon, {
  bool required = false,
}) {
  final palette = context.palette;
  return Row(
    mainAxisAlignment: MainAxisAlignment.start,
    children: [
      Icon(icon, size: 18, color: palette.primary500),
      const SizedBox(width: 6),
      Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: text,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: AdminText.sectionTitle,
                fontWeight: FontWeight.w800,
                height: 1.4,
                letterSpacing: 0,
                color: palette.primary500,
              ),
            ),
            if (required)
              const TextSpan(
                text: ' *',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: AdminText.sectionTitle,
                  fontWeight: FontWeight.w800,
                  height: 1.4,
                  letterSpacing: 0,
                  color: Colors.red,
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

// ============================================================
// 📌 چیپ‌های انتخابی هم‌سبک با فرم همسان‌گزینی (جادوگر)
// ============================================================
//
//  - MatchmakingChipsRow: انتخاب تک‌گزینه‌ای
//  - MatchmakingMultiChipsRow: انتخاب چندگزینه‌ای با شمارنده و راهنمای «چند گزینه»

String _faCount(int n) {
  const english = '0123456789';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  String result = n.toString();
  for (int i = 0; i < english.length; i++) {
    result = result.replaceAll(english[i], persian[i]);
  }
  return result;
}

class MatchmakingChipsRow extends StatelessWidget {
  final String label;
  final IconData icon;
  final List<Map<String, String>> options; // {'value': .., 'label': ..}
  final String? value;
  final ValueChanged<String?> onChanged;
  final bool readOnly;
  final bool required;
  final double fontSize;

  /// ویجت اختیاری کنار برچسب (مثلاً لینک «مشاهده اطلاعات متقاضی»)
  final Widget? labelTrailing;

  const MatchmakingChipsRow({
    super.key,
    required this.label,
    required this.icon,
    required this.options,
    required this.value,
    required this.onChanged,
    this.readOnly = false,
    this.required = false,
    this.fontSize = 13,
    this.labelTrailing,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: palette.onSurfaceVariant),
            const SizedBox(width: 6),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: label,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: AdminText.sectionTitle,
                      fontWeight: FontWeight.w800,
                      color: palette.onSurface,
                      height: 1.4,
                    ),
                  ),
                  if (required)
                    const TextSpan(
                      text: ' *',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: AdminText.sectionTitle,
                        fontWeight: FontWeight.w800,
                        color: Colors.red,
                      ),
                    ),
                ],
              ),
            ),
            if (labelTrailing != null) ...[
              const Spacer(),
              labelTrailing!,
            ],
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((o) {
            final selected = o['value'] == value;
            return _MatchmakingChip(
              label: o['label'] ?? o['value'] ?? '',
              selected: selected,
              onTap: () => onChanged(selected ? null : o['value']),
              fontSize: fontSize,
              readOnly: readOnly,
            );
          }).toList(),
        ),
      ],
    );
  }
}

class MatchmakingMultiChipsRow extends StatelessWidget {
  final String label;
  final IconData icon;
  final List<Map<String, String>> options; // {'value': .., 'label': ..}
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;
  final bool readOnly;
  final bool required;
  final double fontSize;

  const MatchmakingMultiChipsRow({
    super.key,
    required this.label,
    required this.icon,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.readOnly = false,
    this.required = false,
    this.fontSize = 13,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: palette.onSurfaceVariant),
            const SizedBox(width: 6),
            Flexible(
              child: Text.rich(
                TextSpan(
                  text: label,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: AdminText.sectionTitle,
                    fontWeight: FontWeight.w800,
                    color: palette.onSurface,
                    height: 1.4,
                  ),
                  children: [
                    if (required)
                      const TextSpan(
                        text: ' *',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: AdminText.sectionTitle,
                          fontWeight: FontWeight.w800,
                          color: Colors.red,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (selected.isNotEmpty) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: palette.primary500.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${_faCount(selected.length)} گزینه',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 10.5,
                    color: palette.primary500,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'چند گزینه انتخاب کنید',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 11,
            color: palette.onSurfaceVariant.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((o) {
            final value = o['value'] ?? '';
            final isSelected = selected.contains(value);
            return _MatchmakingChip(
              label: o['label'] ?? value,
              selected: isSelected,
              onTap: () {
                final list = List<String>.from(selected);
                if (isSelected) {
                  list.remove(value);
                } else {
                  list.add(value);
                }
                onChanged(list);
              },
              fontSize: fontSize,
              readOnly: readOnly,
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _MatchmakingChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double fontSize;
  final bool readOnly;

  const _MatchmakingChip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.fontSize,
    required this.readOnly,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final Color bg = selected ? palette.primary500 : palette.cardBackground;
    final Color borderColor = selected ? palette.primary500 : palette.outlineVariant;
    final Color textColor = selected ? palette.onPrimary : palette.onSurfaceVariant;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: readOnly ? null : onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 340),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: selected ? 1.5 : 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: fontSize,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: textColor,
                    height: 1.4,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 📌 فیلد تاریخ/ساعت شمسی (بازکننده پیکر چرخ‌شی)
// ============================================================

class MatchmakingDateField extends StatelessWidget {
  final String label;
  final IconData icon;
  final DateTime? value;
  final String hint;
  final ValueChanged<DateTime> onChanged;
  final bool includeTime;

  const MatchmakingDateField({
    super.key,
    required this.label,
    required this.icon,
    required this.value,
    required this.onChanged,
    this.hint = 'انتخاب تاریخ و زمان',
    this.includeTime = true,
  });

  String _toPersianDigits(String text) {
    const english = '0123456789';
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    String result = text;
    for (int i = 0; i < english.length; i++) {
      result = result.replaceAll(english[i], persian[i]);
    }
    return result;
  }

  String _formatJalali(DateTime date) {
    final j = date.toJalali();
    final datePart =
        '${_toPersianDigits(j.year.toString())}/${_toPersianDigits(j.month.toString().padLeft(2, '0'))}/${_toPersianDigits(j.day.toString().padLeft(2, '0'))}';
    if (!includeTime) return datePart;
    final timePart =
        '${_toPersianDigits(date.hour.toString().padLeft(2, '0'))}:${_toPersianDigits(date.minute.toString().padLeft(2, '0'))}';
    return '$datePart — $timePart';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel(context, label, icon),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () async {
            final picked = await showDialog<DateTime>(
              context: context,
              builder: (_) => JalaliDateTimePickerDialog(
                initial: value,
                includeTime: includeTime,
              ),
            );
            if (picked != null) onChanged(picked);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: palette.primaryContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: palette.outline),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: palette.onSurfaceVariant, size: 22),
                Expanded(
                  child: Text(
                    value != null ? _formatJalali(value!) : hint,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 14,
                      color: value != null
                          ? palette.onSurface
                          : palette.onSurfaceVariant,
                    ),
                  ),
                ),
                Icon(Icons.arrow_drop_down, color: palette.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ],
    );
  }
}