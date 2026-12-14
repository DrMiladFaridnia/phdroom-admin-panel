// lib/app/widgets/matchmaking/steps/step_01_personal_info.dart
//
// بخش ۱: مشخصات فردی — دقیقاً هم‌استایل با مرجع step_01_personal_info.dart
// ShadowContainer(showHeader:false) + ResponsiveGridRow + sectionLabel
// سن کشیدنی (Slider)، بدون هدر

import 'package:flutter/material.dart';
import 'package:responsive_grid/responsive_grid.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_form_model.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/fields.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/options_data.dart';

class Step01PersonalInfo extends StatefulWidget {
  final MatchmakingFormData formData;
  final Function(MatchmakingFormData) onChanged;

  const Step01PersonalInfo({
    super.key,
    required this.formData,
    required this.onChanged,
  });

  @override
  State<Step01PersonalInfo> createState() => _Step01PersonalInfoState();
}

class _Step01PersonalInfoState extends State<Step01PersonalInfo> {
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

  @override
  Widget build(BuildContext context) {
    final isMale = _data.gender == 'male';
    final needsChildren = _data.maritalStatus == 'divorcedWithChildCustody' ||
        _data.maritalStatus == 'divorcedWithChildOther' ||
        _data.maritalStatus == 'widowedWithChild';
    final showExemption = _data.militaryStatus == 'permanentExemption';

    return ShadowContainer(
      showHeader: false,
      contentPadding: const EdgeInsetsDirectional.all(0),
      child: ResponsiveGridRow(
        children: [
          ResponsiveGridCol(
            md: 12,
            lg: 12,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F766E).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF0F766E).withValues(alpha: 0.25),
                  ),
                ),
                child: const Text(
                  'اطلاعات این بخش کاملاً محرمانه است و فقط برای فرایند همسان‌گزینی استفاده می‌شود.',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    height: 1.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0F766E),
                  ),
                ),
              ),
            ),
          ),
          // جنسیت
          ResponsiveGridCol(
            md: 12,
            lg: 12,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  sectionLabel('جنسیت', Icons.wc_rounded),
                  const SizedBox(height: 8),
                  Row(
                    children: OptionsData.gender.map((g) {
                      final isSelected = _data.gender == g.value;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () {
                            _data.gender = g.value;
                            _notify();
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: EdgeInsets.only(
                              left: g.value == 'male' ? 0 : 8,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              gradient: isSelected
                                  ? LinearGradient(
                                      colors: [
                                        AcnooAppColors.kPrimary400,
                                        AcnooAppColors.kPrimary600,
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    )
                                  : null,
                              color: isSelected
                                  ? null
                                  : AcnooAppColors.kNeutral100,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? AcnooAppColors.kPrimary500
                                    : AcnooAppColors.kNeutral300,
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Center(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    g.label,
                                    style: TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: isSelected
                                          ? AcnooAppColors.kWhiteColor
                                          : AcnooAppColors.kNeutral700,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    g.value == 'male'
                                        ? Icons.man_rounded
                                        : Icons.woman_rounded,
                                    size: 20,
                                    color: isSelected
                                        ? AcnooAppColors.kWhiteColor
                                        : AcnooAppColors.kNeutral600,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),

          // سن (کشیدنی)
          ResponsiveGridCol(
            md: 6,
            lg: 4,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: LabeledSlider(
                label: 'سن',
                icon: Icons.cake_outlined,
                value: (_data.age ?? 25).toDouble(),
                min: 18,
                max: 70,
                divisions: 52,
                valueLabel: (v) => '${fa(v)} سال',
                onChanged: (v) {
                  _data.age = v.round();
                  _notify();
                },
              ),
            ),
          ),

          // وضعیت تأهل
          ResponsiveGridCol(
            md: 6,
            lg: 4,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  sectionLabel('وضعیت تأهل', Icons.favorite_border_rounded),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.start,
                    children: OptionsData.maritalStatus.map((s) {
                      final isSelected = _data.maritalStatus == s.value;
                      return FilterChip(
                        label: Text(
                          s.label,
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
                          _data.maritalStatus = s.value;
                          _data.childrenCount = null;
                          _notify();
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
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        shape: const StadiumBorder(),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),

          // تعداد فرزندان (شرطی)
          if (needsChildren)
            ResponsiveGridCol(
              md: 6,
              lg: 4,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    sectionLabel('تعداد فرزندان', Icons.child_care_outlined),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.start,
                      children: OptionsData.childrenCount.map((c) {
                        final isSelected = _data.childrenCount == c.value;
                        return FilterChip(
                          label: Text(
                            c.label,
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
                            _data.childrenCount = c.value;
                            _notify();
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          shape: const StadiumBorder(),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),

          // وضعیت سربازی (فقط آقایان)
          if (isMale)
            ResponsiveGridCol(
              md: 6,
              lg: 4,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    sectionLabel('وضعیت سربازی', Icons.military_tech_outlined),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.start,
                      children: OptionsData.militaryStatus.map((s) {
                        final isSelected = _data.militaryStatus == s.value;
                        return FilterChip(
                          label: Text(
                            s.label,
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 13,
                              color: isSelected
                                  ? AcnooAppColors.kWhiteColor
                                  : AcnooAppColors.kNeutral700,
                            ),
                          ),
                          selected: isSelected,
                          onSelected: (_) {
                            _data.militaryStatus = s.value;
                            if (s.value != 'permanentExemption') {
                              _data.exemptionDescription = null;
                            }
                            _notify();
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          shape: const StadiumBorder(),
                        );
                      }).toList(),
                    ),
                    if (showExemption) ...[
                      const SizedBox(height: 8),
                      explanationBox(
                        label: 'توضیحات معافیت',
                        initialValue: _data.exemptionDescription,
                        onChanged: (v) {
                          _data.exemptionDescription = v;
                          _notify();
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),

          // نام / نام خانوادگی / کد ملی / پدر
          ResponsiveGridCol(
            md: 6,
            lg: 4,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  sectionLabel('نام', Icons.person_outline),
                  const SizedBox(height: 8),
                  textField(
                    hint: 'نام',
                    initialValue: _data.firstName,
                    readonly: true,
                    onChanged: (v) {
                      _data.firstName = v;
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
                  sectionLabel('نام خانوادگی', Icons.badge_outlined),
                  const SizedBox(height: 8),
                  textField(
                    hint: 'نام خانوادگی',
                    initialValue: _data.lastName,
                    readonly: true,
                    onChanged: (v) {
                      _data.lastName = v;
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
                  sectionLabel('کد ملی', Icons.credit_card_outlined),
                  const SizedBox(height: 8),
                  textField(
                    hint: '۱۰ رقم',
                    initialValue: _data.nationalId,
                    keyboardType: TextInputType.number,
                    readonly: true,
                    onChanged: (v) {
                      _data.nationalId = v;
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
                  sectionLabel('نام پدر', Icons.man_outlined),
                  const SizedBox(height: 8),
                  textField(
                    hint: 'نام پدر',
                    initialValue: _data.fatherName,
                    onChanged: (v) {
                      _data.fatherName = v;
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
                  sectionLabel('محل تولد', Icons.place_outlined),
                  const SizedBox(height: 8),
                  textField(
                    hint: 'شهر محل تولد',
                    initialValue: _data.birthPlace,
                    onChanged: (v) {
                      _data.birthPlace = v;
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
                  sectionLabel('استان محل سکونت', Icons.map_outlined),
                  const SizedBox(height: 8),
                  textField(
                    hint: 'استان',
                    initialValue: _data.province,
                    onChanged: (v) {
                      _data.province = v;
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
                  sectionLabel('شهر محل سکونت', Icons.location_city_outlined),
                  const SizedBox(height: 8),
                  textField(
                    hint: 'شهر',
                    initialValue: _data.city,
                    onChanged: (v) {
                      _data.city = v;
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
                  sectionLabel('محله', Icons.home_outlined),
                  const SizedBox(height: 8),
                  textField(
                    hint: 'محله (اختیاری)',
                    initialValue: _data.neighborhood,
                    onChanged: (v) {
                      _data.neighborhood = v;
                      _notify();
                    },
                  ),
                ],
              ),
            ),
          ),
          ResponsiveGridCol(
            md: 12,
            lg: 8,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  sectionLabel('آدرس', Icons.location_on_outlined),
                  const SizedBox(height: 8),
                  textField(
                    hint: 'آدرس کامل',
                    maxLines: 2,
                    initialValue: _data.address,
                    readonly: true,
                    onChanged: (v) {
                      _data.address = v;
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
                  sectionLabel('شماره تلفن', Icons.phone_android_outlined),
                  const SizedBox(height: 8),
                  textField(
                    hint: '۰۹۱۲۳۴۵۶۷۸۹',
                    initialValue: _data.phoneNumber,
                    keyboardType: TextInputType.phone,
                    readonly: true,
                    onChanged: (v) {
                      _data.phoneNumber = v;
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
                  sectionLabel('تلفن منزل', Icons.phone_outlined),
                  const SizedBox(height: 8),
                  textField(
                    hint: 'اختیاری',
                    initialValue: _data.homePhone,
                    keyboardType: TextInputType.phone,
                    onChanged: (v) {
                      _data.homePhone = v;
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
                  sectionLabel('تاریخ تولد', Icons.calendar_month_outlined),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: textField(
                        hint: 'سال',
                        initialValue: _data.birthYear?.toString(),
                        keyboardType: TextInputType.number,
                        onChanged: (v) {
                          _data.birthYear = int.tryParse(v);
                          _notify();
                        },
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: textField(
                        hint: 'ماه',
                        initialValue: _data.birthMonth?.toString(),
                        keyboardType: TextInputType.number,
                        onChanged: (v) {
                          _data.birthMonth = int.tryParse(v);
                          _notify();
                        },
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: textField(
                        hint: 'روز',
                        initialValue: _data.birthDay?.toString(),
                        keyboardType: TextInputType.number,
                        onChanged: (v) {
                          _data.birthDay = int.tryParse(v);
                          _notify();
                        },
                      ),
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}