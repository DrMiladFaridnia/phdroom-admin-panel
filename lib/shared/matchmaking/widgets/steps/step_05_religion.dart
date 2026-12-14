// lib/app/widgets/matchmaking/steps/step_05_religion.dart
//
// بخش ۵: باورها و سبک دینداری — هم‌استایل با مرجع، بدون هدر
// شرط: دین غیر از اسلام → خمس/نماز/روزه/مراسم مخفی

import 'package:flutter/material.dart';
import 'package:responsive_grid/responsive_grid.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_form_model.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/fields.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/options_chips.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/options_data.dart';

class Step05Religion extends StatefulWidget {
  final MatchmakingFormData formData;
  final Function(MatchmakingFormData) onChanged;

  const Step05Religion({
    super.key,
    required this.formData,
    required this.onChanged,
  });

  @override
  State<Step05Religion> createState() => _Step05ReligionState();
}

class _Step05ReligionState extends State<Step05Religion> {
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

  bool get _isIslam =>
      _data.religion == 'shia' || _data.religion == 'sunni';
  bool get _isFemale => _data.gender == 'female';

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
                ? _data.menDress.contains(item.value)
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
                  final next = List<String>.from(_data.menDress);
                  if (isSelected) { next.remove(item.value); } else { next.add(item.value); }
                  _data.menDress = next;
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
              child: _chips(
                label: 'دین و مذهب',
                icon: Icons.church_outlined,
                options: OptionsData.religion,
                selected: _data.religion,
                onSelect: (v) {
                  _data.religion = v;
                  _notify();
                },
              ),
            ),
          ),
          if (_isIslam) ...[
            ResponsiveGridCol(
              md: 6,
              lg: 4,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: _chips(
                  label: 'میزان پایبندی مذهبی',
                  icon: Icons.star_outline_rounded,
                  options: OptionsData.religiosityLevel,
                  selected: _data.religiosityLevel,
                  onSelect: (v) {
                    _data.religiosityLevel = v;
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
                  label: 'وضعیت نماز',
                  icon: Icons.accessibility_new_outlined,
                  options: OptionsData.prayerStatus,
                  selected: _data.prayerStatus,
                  onSelect: (v) {
                    _data.prayerStatus = v;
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
                  label: 'وضعیت روزه',
                  icon: Icons.restaurant_outlined,
                  options: OptionsData.fastingStatus,
                  selected: _data.fastingStatus,
                  onSelect: (v) {
                    _data.fastingStatus = v;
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
                  label: 'پرداخت خمس و زکات',
                  icon: Icons.paid_outlined,
                  options: OptionsData.khomsPractice,
                  selected: _data.khomsPractice,
                  onSelect: (v) {
                    _data.khomsPractice = v;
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
                  label: 'شرکت در مراسمات مذهبی',
                  icon: Icons.event_outlined,
                  options: OptionsData.religiousEvents,
                  selected: _data.religiousEvents,
                  onSelect: (v) {
                    _data.religiousEvents = v;
                    _notify();
                  },
                ),
              ),
            ),
          ],
          if (_isFemale) ...[
            ResponsiveGridCol(
              md: 6,
              lg: 4,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: _chips(
                  label: 'نوع پوشش (حجاب)',
                  icon: Icons.checkroom_outlined,
                  options: OptionsData.hijabStyle,
                  selected: _data.hijabStyle,
                  onSelect: (v) {
                    _data.hijabStyle = v;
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
                  label: 'وضعیت آرایش در اجتماع',
                  icon: Icons.brush_outlined,
                  options: OptionsData.makeup,
                  selected: _data.makeup,
                  onSelect: (v) {
                    _data.makeup = v;
                    _notify();
                  },
                ),
              ),
            ),
          ],
          if (!_isFemale) ...[
            ResponsiveGridCol(
              md: 6,
              lg: 4,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: _chips(
                  label: 'نوع پوشش',
                  icon: Icons.checkroom_outlined,
                  options: OptionsData.menDress,
                  selected: null,
                  multi: true,
                  onSelect: (v) {},
                ),
              ),
            ),
          ],
          ResponsiveGridCol(
            md: 6,
            lg: 4,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: _chips(
                label: 'ارتباط با جنس مخالف',
                icon: Icons.wc_outlined,
                options: OptionsData.sexRelationships,
                selected: _data.sexRelationships,
                onSelect: (v) {
                  _data.sexRelationships = v;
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
                label: 'ارتباط با جنس مخالف در فامیل',
                icon: Icons.group_outlined,
                options: OptionsData.sexRelationships,
                selected: _data.sexFamilyRelationships,
                onSelect: (v) {
                  _data.sexFamilyRelationships = v;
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
                label: 'نگرش به موسیقی و هنر',
                icon: Icons.music_note_outlined,
                options: OptionsData.musicAttitude,
                selected: _data.musicAttitude,
                onSelect: (v) {
                  _data.musicAttitude = v;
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
                label: 'نگرش به ولایت فقیه',
                icon: Icons.account_balance_outlined,
                options: OptionsData.velayatFaqih,
                selected: _data.velayatFaqih,
                onSelect: (v) {
                  _data.velayatFaqih = v;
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
                label: 'جهت‌گیری سیاسی',
                icon: Icons.flag_outlined,
                options: OptionsData.politicalOrientation,
                selected: _data.politicalOrientation,
                onSelect: (v) {
                  _data.politicalOrientation = v;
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
                label: 'شرکت در مناسبت‌های سیاسی',
                icon: Icons.how_to_vote_outlined,
                options: OptionsData.politicalEvents,
                selected: _data.politicalEvents,
                onSelect: (v) {
                  _data.politicalEvents = v;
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