// lib/app/widgets/matchmaking/common/options_chips.dart
//
// کامپوننت باز استفاده‌شونده برای انتخاب تک‌گزینه / چندگزینه با FilterChip
// استایل: راست‌چین منطبق با استپ ۱

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

/// مدل یک گزینهٔ ساده
class OptionItem {
  final String value; // مقدار snake_case جهت ارسال به بکند
  final String label;

  const OptionItem({required this.value, required this.label});
}

/// انتخاب تک‌گزینایی با چیپ (راست‌چین)
class SingleSelectChips extends StatelessWidget {
  final List<OptionItem> options;
  final String? selected;
  final void Function(String?) onSelect;

  const SingleSelectChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.start,
      children: options.map((item) {
        final isSelected = selected == item.value;
        return FilterChip(
          label: Text(
            item.label,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              color: isSelected
                  ? AcnooAppColors.kWhiteColor
                  : AcnooAppColors.kNeutral700,
            ),
          ),
          selected: isSelected,
          onSelected: (_) => onSelect(isSelected ? null : item.value),
          backgroundColor: AcnooAppColors.kWhiteColor,
          selectedColor: AcnooAppColors.kPrimary500,
          checkmarkColor: AcnooAppColors.kWhiteColor,
          side: BorderSide(
            color: isSelected
                ? AcnooAppColors.kPrimary500
                : AcnooAppColors.kNeutral300,
            width: 1.5,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: const StadiumBorder(),
        );
      }).toList(),
    );
  }
}

/// چندگزینایی با علامپ + گزینه «سایر» برای توضیح (راست‌چین)
class MultiSelectChips extends StatelessWidget {
  final String? title; // «چند گزینه» — مثل multi-hint مرجع
  final List<OptionItem> options;
  final List<String> selected;
  final void Function(List<String>) onChanged;
  final String otherValue; // مقدار «سایر»
  final String? description;
  final void Function(String?)? onDescriptionChanged;

  const MultiSelectChips({
    super.key,
    this.title,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.otherValue = 'other',
    this.description,
    this.onDescriptionChanged,
  });

  void _toggle(String value) {
    final next = List<String>.from(selected);
    if (next.contains(value)) {
      next.remove(value);
    } else {
      next.add(value);
    }
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null && title!.isNotEmpty) ...[
          Text(
            title!,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              color: const Color(0xffE67E22),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.start,
          children: options.map((item) {
            final isSelected = selected.contains(item.value);
            return FilterChip(
              label: Text(
                item.label,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  color: isSelected
                      ? AcnooAppColors.kWhiteColor
                      : AcnooAppColors.kNeutral700,
                ),
              ),
              selected: isSelected,
              onSelected: (_) => _toggle(item.value),
              backgroundColor: AcnooAppColors.kPrimary50,
              selectedColor: AcnooAppColors.kPrimary500,
              checkmarkColor: AcnooAppColors.kWhiteColor,
              side: BorderSide(
                color: isSelected
                    ? AcnooAppColors.kPrimary500
                    : AcnooAppColors.kNeutral300,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              shape: const StadiumBorder(),
            );
          }).toList(),
        ),
        // سایر → توضیح
        if (selected.contains(otherValue))
          _buildDescriptionBox(),
      ],
    );
  }

  Widget _buildDescriptionBox() {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      width: double.infinity,
      decoration: BoxDecoration(
        color: AcnooAppColors.kPrimary50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AcnooAppColors.kPrimary200),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'لطفاً دیگر موارد را توضیح دهید',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              color: AcnooAppColors.kPrimary700,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            onChanged: onDescriptionChanged,
            maxLines: 2,
            textAlign: TextAlign.right,
            style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13),
            decoration: InputDecoration(
              hintText: 'توضیح...',
              hintStyle: TextStyle(
                fontFamily: 'Vazirmatn',
                color: AcnooAppColors.kNeutral400,
                fontSize: 12,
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
}
