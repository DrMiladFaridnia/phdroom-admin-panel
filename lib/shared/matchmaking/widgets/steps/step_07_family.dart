// lib/app/widgets/matchmaking/steps/step_07_family.dart
//
// بخش ۷: اطلاعات خانوادگی — هم‌استایل با مرجع، بدون هدر

import 'package:flutter/material.dart';
import 'package:responsive_grid/responsive_grid.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_form_model.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/fields.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/options_chips.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/options_data.dart';

class Step07Family extends StatefulWidget {
  final MatchmakingFormData formData;
  final Function(MatchmakingFormData) onChanged;

  const Step07Family({
    super.key,
    required this.formData,
    required this.onChanged,
  });

  @override
  State<Step07Family> createState() => _Step07FamilyState();
}

class _Step07FamilyState extends State<Step07Family> {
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

  Widget _text({
    required String label,
    required IconData icon,
    required String? value,
    required ValueChanged<String> onChanged,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionLabel(label, icon),
        const SizedBox(height: 8),
        textField(
          hint: label,
          initialValue: value,
          maxLines: maxLines,
          onChanged: onChanged,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final showFamilyRecovery = _data.familySubstanceUse.contains('recovered');

    return ShadowContainer(
      showHeader: false,
      contentPadding: const EdgeInsetsDirectional.all(0),
      child: ResponsiveGridRow(
        children: [
          ResponsiveGridCol(
            md: 6,
            lg: 6,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: _chips(
                label: 'قومیت',
                icon: Icons.flag_outlined,
                options: OptionsData.ethnicity,
                selected: _data.ethnicity,
                onSelect: (v) {
                  _data.ethnicity = v;
                  _notify();
                },
              ),
            ),
          ),
          ResponsiveGridCol(
            md: 6,
            lg: 3,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: _text(
                label: 'اصالت پدر',
                icon: Icons.person_outline,
                value: _data.fatherOrigin,
                onChanged: (v) {
                  _data.fatherOrigin = v;
                  _notify();
                },
              ),
            ),
          ),
          ResponsiveGridCol(
            md: 6,
            lg: 3,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: _text(
                label: 'اصالت مادر',
                icon: Icons.person_outline,
                value: _data.motherOrigin,
                onChanged: (v) {
                  _data.motherOrigin = v;
                  _notify();
                },
              ),
            ),
          ),
          ResponsiveGridCol(
            md: 6,
            lg: 6,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: _chips(
                label: 'آخرین مدرک تحصیلی پدر',
                icon: Icons.school_outlined,
                options: OptionsData.parentEducation,
                selected: _data.fatherEducation,
                onSelect: (v) {
                  _data.fatherEducation = v;
                  _notify();
                },
              ),
            ),
          ),
          ResponsiveGridCol(
            md: 6,
            lg: 6,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: _chips(
                label: 'آخرین مدرک تحصیلی مادر',
                icon: Icons.school_outlined,
                options: OptionsData.parentEducation,
                selected: _data.motherEducation,
                onSelect: (v) {
                  _data.motherEducation = v;
                  _notify();
                },
              ),
            ),
          ),
          ResponsiveGridCol(
            md: 6,
            lg: 6,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: _text(
                label: 'شغل پدر',
                icon: Icons.work_outline,
                value: _data.fatherJob,
                onChanged: (v) {
                  _data.fatherJob = v;
                  _notify();
                },
              ),
            ),
          ),
          ResponsiveGridCol(
            md: 6,
            lg: 6,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: _text(
                label: 'شغل مادر',
                icon: Icons.work_outline,
                value: _data.motherJob,
                onChanged: (v) {
                  _data.motherJob = v;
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
                label: 'وضعیت والدین',
                icon: Icons.family_restroom_rounded,
                options: OptionsData.parentStatus,
                selected: _data.parentStatus,
                onSelect: (v) {
                  _data.parentStatus = v;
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  sectionLabel('تعداد برادران', Icons.male_outlined),
                  const SizedBox(height: 8),
                  LabeledSlider(
                    label: '',
                    icon: Icons.male_outlined,
                    value: (_data.brotherCount ?? 0).toDouble(),
                    min: 0,
                    max: 20,
                    divisions: 20,
                    valueLabel: (v) => '${fa(v)} نفر',
                    onChanged: (v) {
                      _data.brotherCount = v.round();
                      _notify();
                    },
                  ),
                ],
              ),
            ),
          ),
          ResponsiveGridCol(
            md: 6,
            lg: 4,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  sectionLabel('تعداد خواهران', Icons.female_outlined),
                  const SizedBox(height: 8),
                  LabeledSlider(
                    label: '',
                    icon: Icons.female_outlined,
                    value: (_data.sisterCount ?? 0).toDouble(),
                    min: 0,
                    max: 20,
                    divisions: 20,
                    valueLabel: (v) => '${fa(v)} نفر',
                    onChanged: (v) {
                      _data.sisterCount = v.round();
                      _notify();
                    },
                  ),
                ],
              ),
            ),
          ),
          ResponsiveGridCol(
            md: 6,
            lg: 4,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: _chips(
                label: 'ترتیب تولد',
                icon: Icons.format_list_numbered_rtl,
                options: OptionsData.birthOrder,
                selected: _data.birthOrder,
                onSelect: (v) {
                  _data.birthOrder = v;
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
              child: _text(
                label: 'استان محل سکونت خانواده',
                icon: Icons.map_outlined,
                value: _data.familyProvince,
                onChanged: (v) {
                  _data.familyProvince = v;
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
              child: _text(
                label: 'شهر محل سکونت خانواده',
                icon: Icons.location_city_outlined,
                value: _data.familyCity,
                onChanged: (v) {
                  _data.familyCity = v;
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
                label: 'تمکن مالی خانواده',
                icon: Icons.account_balance_wallet_outlined,
                options: OptionsData.familyWealth,
                selected: _data.familyWealth,
                onSelect: (v) {
                  _data.familyWealth = v;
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
                label: 'اعتقادات خانواده',
                icon: Icons.church_outlined,
                options: OptionsData.religiousFamily,
                selected: _data.religiousFamily,
                onSelect: (v) {
                  _data.religiousFamily = v;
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
                label: 'سابقه طلاق در خانواده درجه یک',
                icon: Icons.broken_image_outlined,
                options: OptionsData.divorceInFamily,
                selected: _data.divorceInFamily,
                onSelect: (v) {
                  _data.divorceInFamily = v;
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
                  sectionLabel(
                    'مصرف دخانیات در خانواده درجه یک',
                    Icons.smoking_rooms_outlined,
                  ),
                  const SizedBox(height: 8),
                  MultiSelectChips(
                    title: '⬇️ می‌توانید بیش از یک مورد انتخاب کنید',
                    options: OptionsData.familySubstanceUse,
                    selected: _data.familySubstanceUse,
                    onChanged: (v) {
                      _data.familySubstanceUse = v;
                      _notify();
                    },
                  ),
                  if (showFamilyRecovery) ...[
                    const SizedBox(height: 8),
                    explanationBox(
                      label: 'توضیحات ترک اعتیاد در خانواده',
                      initialValue: _data.familySubstanceRecoveryDescription,
                      onChanged: (v) {
                        _data.familySubstanceRecoveryDescription = v;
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