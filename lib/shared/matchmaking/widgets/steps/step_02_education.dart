// lib/app/widgets/matchmaking/steps/step_02_education.dart
//
// بخش ۲: تحصیلات — هم‌استایل با مرجع، بدون هدر

import 'package:flutter/material.dart';
import 'package:responsive_grid/responsive_grid.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_form_model.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/fields.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/options_chips.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/options_data.dart';

class Step02Education extends StatefulWidget {
  final MatchmakingFormData formData;
  final Function(MatchmakingFormData) onChanged;

  const Step02Education({
    super.key,
    required this.formData,
    required this.onChanged,
  });

  @override
  State<Step02Education> createState() => _Step02EducationState();
}

class _Step02EducationState extends State<Step02Education> {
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
    return ShadowContainer(
      showHeader: false,
      contentPadding: const EdgeInsetsDirectional.all(0),
      child: ResponsiveGridRow(
        children: [
          ResponsiveGridCol(
            md: 12,
            lg: 12,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: MultiSelectChips(
                title: 'گروه تحصیلی (چند گزینه)',
                options: OptionsData.educationGroup,
                selected: _data.educationGroups,
                onChanged: (v) {
                  _data.educationGroups = v;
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
              child: MultiSelectChips(
                title: 'مدرک تحصیلی (چند گزینه)',
                options: OptionsData.educationLevel,
                selected: _data.educationLevels,
                onChanged: (v) {
                  _data.educationLevels = v;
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  sectionLabel('رشته تحصیلی', Icons.science_outlined),
                  const SizedBox(height: 8),
                  textField(
                    hint: 'رشته تحصیلی',
                    initialValue: _data.educationField,
                    onChanged: (v) {
                      _data.educationField = v;
                      _notify();
                    },
                  ),
                ],
              ),
            ),
          ),
          ResponsiveGridCol(
            md: 6,
            lg: 6,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  sectionLabel('دانشگاه محل تحصیل', Icons.domain_outlined),
                  const SizedBox(height: 8),
                  textField(
                    hint: 'نام دانشگاه',
                    initialValue: _data.universityName,
                    onChanged: (v) {
                      _data.universityName = v;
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
                label: 'وضعیت تحصیل',
                icon: Icons.menu_book_outlined,
                options: OptionsData.educationStatus,
                selected: _data.educationStatus,
                onSelect: (v) {
                  _data.educationStatus = v;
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
                label: 'نوع دانشگاه',
                icon: Icons.business_outlined,
                options: OptionsData.universityType,
                selected: _data.universityType,
                onSelect: (v) {
                  _data.universityType = v;
                  _notify();
                },
              ),
            ),
          ),
          ResponsiveGridCol(
            md: 12,
            lg: 4,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: _chips(
                label: 'تمایل به ادامه تحصیل',
                icon: Icons.trending_up_outlined,
                options: OptionsData.furtherStudy,
                selected: _data.furtherStudy,
                onSelect: (v) {
                  _data.furtherStudy = v;
                  _notify();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}