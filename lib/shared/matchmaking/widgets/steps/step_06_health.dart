// lib/app/widgets/matchmaking/steps/step_06_health.dart
//
// بخش ۶: سلامت جسمی و روحی — هم‌استایل با مرجع، بدون هدر

import 'package:flutter/material.dart';
import 'package:responsive_grid/responsive_grid.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_form_model.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/fields.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/options_chips.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/options_data.dart';

class Step06Health extends StatefulWidget {
  final MatchmakingFormData formData;
  final Function(MatchmakingFormData) onChanged;

  const Step06Health({
    super.key,
    required this.formData,
    required this.onChanged,
  });

  @override
  State<Step06Health> createState() => _Step06HealthState();
}

class _Step06HealthState extends State<Step06Health> {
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
    bool multi = false,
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
            final isSelected = multi
                ? _data.healthStatus.contains(item.value)
                : selected == item.value;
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
              onSelected: (_) {
                if (multi) {
                  final next = List<String>.from(_data.healthStatus);
                  if (item.value == 'healthy') { _data.healthStatus = ['healthy']; }
                  else {
                    next.remove('healthy');
                    if (isSelected) { next.remove(item.value); } else { next.add(item.value); }
                    _data.healthStatus = next;
                  }
                  _notify();
                } else {
                  onSelect(isSelected ? null : item.value);
                }
              },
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

  Widget _multi({
    required String label,
    required IconData icon,
    required List<OptionItem> options,
    required List<String> selected,
    required ValueChanged<List<String>> onChanged,
    String otherValue = 'other',
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionLabel(label, icon),
        const SizedBox(height: 8),
        MultiSelectChips(
          title: '⬇️ می‌توانید بیش از یک مورد انتخاب کنید',
          options: options,
          selected: selected,
          otherValue: otherValue,
          onChanged: onChanged,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final health = _data.healthStatus;
    final showDisease = health.contains('specificDisease') && !health.contains('healthy');
    final showThalassemia = health.contains('thalassemia') && !health.contains('healthy');
    final showDisability = health.contains('disability') && !health.contains('healthy');
    final showSurgeryDesc = _data.majorSurgery == 'yes';
    final showRecovery = _data.substanceUse.contains('recovered');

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
              child: _chips(
                label: 'وضعیت سلامت عمومی',
                icon: Icons.health_and_safety_outlined,
                options: OptionsData.healthStatus,
                selected: null,
                multi: true,
                onSelect: (v) {},
              ),
            ),
          ),
          if (showDisease)
            ResponsiveGridCol(
              md: 12,
              lg: 12,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: explanationBox(
                  label: 'توضیحات بیماری خاص',
                  initialValue: _data.specificDiseaseDescription,
                  onChanged: (v) {
                    _data.specificDiseaseDescription = v;
                    _notify();
                  },
                ),
              ),
            ),
          if (showThalassemia)
            ResponsiveGridCol(
              md: 6,
              lg: 4,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: _chips(
                  label: 'نوع تالاسمی',
                  icon: Icons.water_drop_outlined,
                  options: OptionsData.thalassemiaType,
                  selected: _data.thalassemiaType,
                  onSelect: (v) {
                    _data.thalassemiaType = v;
                    _notify();
                  },
                ),
              ),
            ),
          if (showDisability)
            ResponsiveGridCol(
              md: 12,
              lg: 12,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: explanationBox(
                  label: 'توضیحات نقص عضو و معلولیت',
                  initialValue: _data.disabilityDescription,
                  onChanged: (v) {
                    _data.disabilityDescription = v;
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
                label: 'وضعیت باروری',
                icon: Icons.child_care_outlined,
                options: OptionsData.fertilityStatus,
                selected: _data.fertilityStatus,
                onSelect: (v) {
                  _data.fertilityStatus = v;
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
                  _chips(
                    label: 'سابقه جراحی‌های بزرگ',
                    icon: Icons.medical_services_outlined,
                    options: OptionsData.majorSurgery,
                    selected: _data.majorSurgery,
                    onSelect: (v) {
                      _data.majorSurgery = v;
                      if (v != 'yes') _data.surgeryDescription = null;
                      _notify();
                    },
                  ),
                  if (showSurgeryDesc) ...[
                    const SizedBox(height: 8),
                    explanationBox(
                      label: 'توضیحات سابقه جراحی',
                      initialValue: _data.surgeryDescription,
                      onChanged: (v) {
                        _data.surgeryDescription = v;
                        _notify();
                      },
                    ),
                  ],
                ],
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
                  _multi(
                    label: 'مصرف دخانیات و مشروبات الکلی',
                    icon: Icons.no_drinks_outlined,
                    options: OptionsData.substanceUse,
                    selected: _data.substanceUse,
                    onChanged: (v) {
                      _data.substanceUse = v;
                      _notify();
                    },
                  ),
                  if (showRecovery) ...[
                    const SizedBox(height: 8),
                    explanationBox(
                      label: 'توضیحات ترک اعتیاد',
                      initialValue: _data.substanceRecoveryDescription,
                      onChanged: (v) {
                        _data.substanceRecoveryDescription = v;
                        _notify();
                      },
                    ),
                  ],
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
                label: 'فعالیت ورزشی',
                icon: Icons.fitness_center_outlined,
                options: OptionsData.sportActivity,
                selected: _data.sportActivity,
                onSelect: (v) {
                  _data.sportActivity = v;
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
                label: 'مصرف رسانه و فضای مجازی',
                icon: Icons.phone_android_outlined,
                options: OptionsData.socialMediaUsage,
                selected: _data.socialMediaUsage,
                onSelect: (v) {
                  _data.socialMediaUsage = v;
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
                label: 'میزان سفر در سال',
                icon: Icons.flight_takeoff_outlined,
                options: OptionsData.travelFrequency,
                selected: _data.travelFrequency,
                onSelect: (v) {
                  _data.travelFrequency = v;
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
              child: _multi(
                label: 'نوع شبکه‌های اجتماعی',
                icon: Icons.share_outlined,
                options: OptionsData.socialMediaPlatforms,
                selected: _data.socialMediaPlatforms,
                onChanged: (v) {
                  _data.socialMediaPlatforms = v;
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