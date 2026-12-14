// lib/app/widgets/matchmaking/steps/step_04_appearance.dart
//
// بخش ۴: ویژگی‌های ظاهری — هم‌استایل با مرجع، بدون هدر، قد/وزن کشیدنی

import 'package:flutter/material.dart';
import 'package:responsive_grid/responsive_grid.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_form_model.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/fields.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/options_chips.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/options_data.dart';

class Step04Appearance extends StatefulWidget {
  final MatchmakingFormData formData;
  final Function(MatchmakingFormData) onChanged;

  const Step04Appearance({
    super.key,
    required this.formData,
    required this.onChanged,
  });

  @override
  State<Step04Appearance> createState() => _Step04AppearanceState();
}

class _Step04AppearanceState extends State<Step04Appearance> {
  late MatchmakingFormData _data;

  @override
  void initState() {
    super.initState();
    _data = widget.formData;
  }

  void _notify() {
    widget.onChanged(_data);
    setState(() {});
  }

  Widget _chips({
    required String label,
    required IconData icon,
    required List<OptionItem> options,
    required String? selected,
    required ValueChanged<String?> onSelect,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionLabel(label, icon),
        const SizedBox(height: 8),
        Wrap(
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
                  fontSize: 14,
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
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: const StadiumBorder(),
            );
          }).toList(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final showBeautyDesc = _data.beautyProcedure == 'done';

    return ShadowContainer(
      showHeader: false,
      contentPadding: const EdgeInsetsDirectional.all(0),
      child: ResponsiveGridRow(
        children: [
          // قد (کشیدنی)
          ResponsiveGridCol(
            md: 6,
            lg: 6,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: LabeledSlider(
                label: 'قد (سانتی‌متر)',
                icon: Icons.height_rounded,
                value: (_data.height ?? 170).toDouble(),
                min: 120,
                max: 220,
                divisions: 100,
                valueLabel: (v) => '${fa(v)} سانتی‌متر',
                onChanged: (v) {
                  _data.height = v.round();
                  _notify();
                },
              ),
            ),
          ),
          // وزن (کشیدنی)
          ResponsiveGridCol(
            md: 6,
            lg: 6,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: LabeledSlider(
                label: 'وزن (کیلوگرم)',
                icon: Icons.monitor_weight_outlined,
                value: (_data.weight ?? 70).toDouble(),
                min: 30,
                max: 150,
                divisions: 120,
                valueLabel: (v) => '${fa(v)} کیلوگرم',
                onChanged: (v) {
                  _data.weight = v.round();
                  _notify();
                },
              ),
            ),
          ),
          ResponsiveGridCol(
            md: 6,
            lg: 4,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: _chips(
                label: 'رنگ پوست',
                icon: Icons.palette_outlined,
                options: OptionsData.skinTone,
                selected: _data.skinTone,
                onSelect: (v) {
                  _data.skinTone = v;
                  _notify();
                },
              ),
            ),
          ),
          ResponsiveGridCol(
            md: 6,
            lg: 4,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: _chips(
                label: 'رنگ مو',
                icon: Icons.face_retouching_natural_outlined,
                options: OptionsData.hairColor,
                selected: _data.hairColor,
                onSelect: (v) {
                  _data.hairColor = v;
                  _notify();
                },
              ),
            ),
          ),
          ResponsiveGridCol(
            md: 6,
            lg: 4,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: _chips(
                label: 'رنگ چشم',
                icon: Icons.remove_red_eye_outlined,
                options: OptionsData.eyeColor,
                selected: _data.eyeColor,
                onSelect: (v) {
                  _data.eyeColor = v;
                  _notify();
                },
              ),
            ),
          ),
          ResponsiveGridCol(
            md: 12,
            lg: 12,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _chips(
                    label: 'عمل‌های زیبایی',
                    icon: Icons.medical_services_outlined,
                    options: OptionsData.beautyProcedure,
                    selected: _data.beautyProcedure,
                    onSelect: (v) {
                      _data.beautyProcedure = v;
                      if (v != 'done') _data.beautyDescription = null;
                      _notify();
                    },
                  ),
                  if (showBeautyDesc) ...[
                    const SizedBox(height: 8),
                    explanationBox(
                      label: 'توضیحات عمل زیبایی',
                      initialValue: _data.beautyDescription,
                      onChanged: (v) {
                        _data.beautyDescription = v;
                        _notify();
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}