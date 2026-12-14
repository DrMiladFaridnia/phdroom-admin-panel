// lib/app/widgets/matchmaking/steps/step_10_misc.dart
//
// بخش ۱۰: سایر — هم‌استایل با مرجع، بدون هدر

import 'package:flutter/material.dart';
import 'package:responsive_grid/responsive_grid.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_form_model.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/fields.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/options_chips.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/options_data.dart';

class Step10Misc extends StatefulWidget {
  final MatchmakingFormData formData;
  final Function(MatchmakingFormData) onChanged;

  const Step10Misc({
    super.key,
    required this.formData,
    required this.onChanged,
  });

  @override
  State<Step10Misc> createState() => _Step10MiscState();
}

class _Step10MiscState extends State<Step10Misc> {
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
                ? (_data.peopleSay.contains(item.value))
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
              onSelected: (sel) {
                if (multi) {
                  final next = List<String>.from(_data.peopleSay);
                  if (sel) {
                    if (!next.contains(item.value)) next.add(item.value);
                  } else {
                    next.remove(item.value);
                  }
                  _data.peopleSay = next;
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
                label: 'در چه مواردی می‌گویید «مردم چه می‌گویند»',
                icon: Icons.record_voice_over_outlined,
                options: OptionsData.peopleSay,
                selected: null,
                multi: true,
                onSelect: (v) {},
              ),
            ),
          ),
          ResponsiveGridCol(
            md: 6,
            lg: 6,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: _chips(
                label: 'تمایل به مهاجرت',
                icon: Icons.flight_takeoff_outlined,
                options: OptionsData.migrationPlan,
                selected: _data.migrationPlan,
                onSelect: (v) {
                  _data.migrationPlan = v;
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
                label: 'در صورت ضرورت، آمادگی نقل مکان',
                icon: Icons.location_on_outlined,
                options: OptionsData.emergencyRelocation,
                selected: _data.emergencyRelocation,
                onSelect: (v) {
                  _data.emergencyRelocation = v;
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
                label: 'تأمین مالی جهیزیه',
                icon: Icons.shopping_bag_outlined,
                options: OptionsData.weddingDowry,
                selected: _data.weddingDowry,
                onSelect: (v) {
                  _data.weddingDowry = v;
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
                  sectionLabel('مهریه', Icons.diamond_outlined),
                  const SizedBox(height: 8),
                  FilterChip(
                    label: Text(
                      'مهریه توافقی',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 14,
                        color: _data.mahrAgreed
                            ? AcnooAppColors.kWhiteColor
                            : AcnooAppColors.kNeutral700,
                      ),
                    ),
                    selected: _data.mahrAgreed,
                    onSelected: (v) {
                      _data.mahrAgreed = v;
                      if (v) {
                        _data.mahrMinSekkeh = null;
                        _data.mahrMaxSekkeh = null;
                      }
                      _notify();
                    },
                    backgroundColor: AcnooAppColors.kWhiteColor,
                    selectedColor: AcnooAppColors.kPrimary500,
                    checkmarkColor: AcnooAppColors.kWhiteColor,
                    side: BorderSide(
                      color: _data.mahrAgreed
                          ? AcnooAppColors.kPrimary500
                          : AcnooAppColors.kNeutral300,
                      width: 1.5,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    shape: const StadiumBorder(),
                  ),
                ],
              ),
            ),
          ),
          if (!_data.mahrAgreed) ...[
            ResponsiveGridCol(
              md: 6,
              lg: 6,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    sectionLabel('حداقل مهریه (سکه)', Icons.diamond_outlined),
                    const SizedBox(height: 8),
                    LabeledSlider(
                      label: '',
                      icon: Icons.diamond_outlined,
                      value: (_data.mahrMinSekkeh ?? 0).toDouble(),
                      min: 0,
                      max: 5000,
                      divisions: 500,
                      valueLabel: (v) => '${fa(v)} سکه',
                      onChanged: (v) {
                        _data.mahrAgreed = false;
                        _data.mahrMinSekkeh = v.round();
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
                    sectionLabel('حداکثر مهریه (سکه)', Icons.diamond_outlined),
                    const SizedBox(height: 8),
                    LabeledSlider(
                      label: '',
                      icon: Icons.diamond_outlined,
                      value: (_data.mahrMaxSekkeh ?? 100).toDouble(),
                      min: 0,
                      max: 5000,
                      divisions: 500,
                      valueLabel: (v) => '${fa(v)} سکه',
                      onChanged: (v) {
                        _data.mahrAgreed = false;
                        _data.mahrMaxSekkeh = v.round();
                        _notify();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
          ResponsiveGridCol(
            md: 12,
            lg: 12,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: _text(
                label: 'سایر توضیحات درباره مراسم‌ها و آداب و رسوم',
                icon: Icons.notes_rounded,
                value: _data.ceremonyNotes,
                maxLines: 3,
                onChanged: (v) {
                  _data.ceremonyNotes = v;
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