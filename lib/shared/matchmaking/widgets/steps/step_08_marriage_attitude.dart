// lib/app/widgets/matchmaking/steps/step_08_marriage_attitude.dart
//
// بخش ۸: نگرش به زندگی مشترک — هم‌استایل با مرجع، بدون هدر

import 'package:flutter/material.dart';
import 'package:responsive_grid/responsive_grid.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_form_model.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/fields.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/options_chips.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/options_data.dart';

class Step08MarriageAttitude extends StatefulWidget {
  final MatchmakingFormData formData;
  final Function(MatchmakingFormData) onChanged;

  const Step08MarriageAttitude({
    super.key,
    required this.formData,
    required this.onChanged,
  });

  @override
  State<Step08MarriageAttitude> createState() =>
      _Step08MarriageAttitudeState();
}

class _Step08MarriageAttitudeState extends State<Step08MarriageAttitude> {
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
    final isMale = _data.gender == 'male';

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
                label: 'وضعیت اشتغال در خانواده',
                icon: Icons.groups_outlined,
                options: OptionsData.genderRoles,
                selected: _data.genderRoles,
                onSelect: (v) {
                  _data.genderRoles = v;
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
                label: 'تقسیم کار خانگی',
                icon: Icons.cleaning_services_outlined,
                options: OptionsData.houseworkDivision,
                selected: _data.houseworkDivision,
                onSelect: (v) {
                  _data.houseworkDivision = v;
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
                label: 'تصمیم‌گیری در خانواده',
                icon: Icons.how_to_vote_outlined,
                options: OptionsData.decisionMaking,
                selected: _data.decisionMaking,
                onSelect: (v) {
                  _data.decisionMaking = v;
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
                label: 'رابطه با خانواده همسر',
                icon: Icons.people_alt_outlined,
                options: OptionsData.inlawRelation,
                selected: _data.inlawRelation,
                onSelect: (v) {
                  _data.inlawRelation = v;
                  _notify();
                },
              ),
            ),
          ),
          if (isMale)
            ResponsiveGridCol(
              md: 6,
              lg: 6,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: _chips(
                  label: 'ترجیح اصلی محل سکونت',
                  icon: Icons.home_outlined,
                  options: OptionsData.residencePreference,
                  selected: _data.residencePreference,
                  onSelect: (v) {
                    _data.residencePreference = v;
                    _notify();
                  },
                ),
              ),
            )
          else
            ResponsiveGridCol(
              md: 6,
              lg: 6,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: _chips(
                  label: 'زندگی با خانواده همسر در صورت ضرورت',
                  icon: Icons.family_restroom_outlined,
                  options: OptionsData.livingWithInlaws,
                  selected: _data.livingWithInlaws,
                  onSelect: (v) {
                    _data.livingWithInlaws = v;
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
                label: 'تعداد فرزندان ایده‌آل',
                icon: Icons.child_care_outlined,
                options: OptionsData.idealChildren,
                selected: _data.idealChildren,
                onSelect: (v) {
                  _data.idealChildren = v;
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