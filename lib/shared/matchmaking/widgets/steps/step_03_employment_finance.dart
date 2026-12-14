// lib/app/widgets/matchmaking/steps/step_03_employment_finance.dart
//
// بخش ۳: وضعیت شغلی و مالی — هم‌استایل با مرجع، بدون هدر
// شرط: بیکار → فقط درآمد

import 'package:flutter/material.dart';
import 'package:responsive_grid/responsive_grid.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_form_model.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/fields.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/options_chips.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/options_data.dart';

class Step03EmploymentFinance extends StatefulWidget {
  final MatchmakingFormData formData;
  final Function(MatchmakingFormData) onChanged;

  const Step03EmploymentFinance({
    super.key,
    required this.formData,
    required this.onChanged,
  });

  @override
  State<Step03EmploymentFinance> createState() =>
      _Step03EmploymentFinanceState();
}

class _Step03EmploymentFinanceState extends State<Step03EmploymentFinance> {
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

  bool get _isUnemployed => OptionsData.isJoblessStatus(_data.employmentStatus);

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
              child: _chips(
                label: 'وضعیت اشتغال',
                icon: Icons.badge_outlined,
                options: OptionsData.employmentStatusFor(_data.gender),
                selected: _data.employmentStatus,
                onSelect: (v) {
                  _data.employmentStatus = v;
                  if (OptionsData.isJoblessStatus(v)) {
                    _data.jobTitle = null;
                    _data.jobCategories = [];
                    _data.jobCategoryOther = null;
                    _data.employmentSector = null;
                    _data.employmentType = null;
                    _data.workShift = null;
                    _data.workHours = null;
                    _data.workplaceGender = null;
                    _data.workLocation = null;
                  }
                  _notify();
                },
              ),
            ),
          ),
          if (_isUnemployed)
            if (_data.gender != 'female')
              ResponsiveGridCol(
                md: 12,
                lg: 12,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: _chips(
                    label: 'محدوده درآمد ماهانه',
                    icon: Icons.monetization_on_outlined,
                    options: OptionsData.incomeRange,
                    selected: _data.incomeRange,
                    onSelect: (v) {
                      _data.incomeRange = v;
                      _notify();
                    },
                  ),
                ),
              )
          else ...[
            ResponsiveGridCol(
              md: 12,
              lg: 12,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: MultiSelectChips(
                  title: 'دسته‌بندی شغل (چند گزینه)',
                  options: OptionsData.jobCategory,
                  selected: _data.jobCategories,
                  onChanged: (v) {
                    _data.jobCategories = v;
                    if (!v.contains('other')) _data.jobCategoryOther = null;
                    _notify();
                  },
                  description: _data.jobCategoryOther,
                  onDescriptionChanged: (v) {
                    _data.jobCategoryOther = v;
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
                    sectionLabel('عنوان شغل', Icons.work_outline),
                    const SizedBox(height: 8),
                    textField(
                      hint: 'عنوان شغلی',
                      initialValue: _data.jobTitle,
                      onChanged: (v) {
                        _data.jobTitle = v;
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
                  label: 'بخش شغلی',
                  icon: Icons.apartment_outlined,
                  options: OptionsData.employmentSector,
                  selected: _data.employmentSector,
                  onSelect: (v) {
                    _data.employmentSector = v;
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
                  label: 'نوع استخدام',
                  icon: Icons.description_outlined,
                  options: OptionsData.employmentType,
                  selected: _data.employmentType,
                  onSelect: (v) {
                    _data.employmentType = v;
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
                  label: 'محل کار',
                  icon: Icons.place_outlined,
                  options: OptionsData.workLocation,
                  selected: _data.workLocation,
                  onSelect: (v) {
                    _data.workLocation = v;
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
                  label: 'شیفت کاری',
                  icon: Icons.schedule_outlined,
                  options: OptionsData.workShift,
                  selected: _data.workShift,
                  onSelect: (v) {
                    _data.workShift = v;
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
                  label: 'ساعت کاری در روز',
                  icon: Icons.access_time_outlined,
                  options: OptionsData.workHours,
                  selected: _data.workHours,
                  onSelect: (v) {
                    _data.workHours = v;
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
                  label: 'جنسیت همکاران و مراجعان',
                  icon: Icons.people_outline,
                  options: OptionsData.workplaceGender,
                  selected: _data.workplaceGender,
                  onSelect: (v) {
                    _data.workplaceGender = v;
                    _notify();
                  },
                ),
              ),
            ),
            if (_data.gender != 'female')
              ResponsiveGridCol(
                md: 12,
                lg: 12,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: _chips(
                    label: 'محدوده درآمد ماهانه',
                    icon: Icons.monetization_on_outlined,
                    options: OptionsData.incomeRange,
                    selected: _data.incomeRange,
                    onSelect: (v) {
                      _data.incomeRange = v;
                      _notify();
                    },
                  ),
                ),
              ),
          ],
          if (_data.gender != 'female') ...[
            ResponsiveGridCol(
              md: 6,
              lg: 6,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: _chips(
                  label: 'داشتن خودرو شخصی',
                  icon: Icons.directions_car_outlined,
                  options: OptionsData.carOwnership,
                  selected: _data.carOwnership,
                  onSelect: (v) {
                    _data.carOwnership = v;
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
                  label: 'داشتن منزل شخصی',
                  icon: Icons.home_outlined,
                  options: OptionsData.houseOwnership,
                  selected: _data.houseOwnership,
                  onSelect: (v) {
                    _data.houseOwnership = v;
                    _notify();
                  },
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}