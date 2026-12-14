// lib/app/widgets/matchmaking/steps/step_13_preview.dart
//
// بخش ۱۳: پیش‌نمایش و ثبت نهایی پروفایل
// طراحی: پروفایل واقعی آماده ثبت — همه اطلاعات مشخصات + اولویت‌ها

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_form_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/priority_model.dart';
import 'package:smart_admin_app/shared/_host/app/core/helpers/fuctions/helper_functions.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/options_chips.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/options_data.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/priority/priority_data.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

class Step13Preview extends StatefulWidget {
  final MatchmakingFormData formData;
  final VoidCallback onSubmit;
  final bool embedded;
  final ValueChanged<int>? onEditStep;

  const Step13Preview({
    super.key,
    required this.formData,
    required this.onSubmit,
    this.embedded = false,
    this.onEditStep,
  });

  @override
  State<Step13Preview> createState() => _Step13PreviewState();
}

class _Step13PreviewState extends State<Step13Preview> {
  bool _confirmed = false;

  MatchmakingFormData get _d => widget.formData;

  String _fa(Object? v) => convertToPersianNumber(v.toString());

  String _label(List<OptionItem> options, String? value) {
    if (value == null || value.isEmpty || value == 'None') return '';
    for (final o in options) {
      if (o.value == value) return o.label;
    }
    return value;
  }

  String _plabel(List<PriorityOption> options, String? value) {
    if (value == null || value.isEmpty || value == 'None') return '';
    for (final o in options) {
      if (o.id == value) return o.title;
    }
    return value;
  }

  String _s(String? v) =>
      (v == null || v.trim().isEmpty || v == 'None') ? '' : v;
  String _n(int? v) =>
      (v == null || v == -1) ? '' : convertToPersianNumber('$v');
  String _list(List<String> v, List<OptionItem> options) {
    if (v.isEmpty) return '';
    return v.map((e) => _label(options, e)).where((e) => e.isNotEmpty).join('، ');
  }

  @override
  Widget build(BuildContext context) {
    final content = <Widget>[
      _buildHero(context),
      const SizedBox(height: 16),
      _buildAccordion(context),
      const SizedBox(height: 80),
    ];
    if (widget.embedded) {
      return Column(
        children: [
          ...content,
          _buildBottomBar(context),
        ],
      );
    }
    return Column(
      children: [
        Expanded(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            children: content,
          ),
        ),
        _buildBottomBar(context),
      ],
    );
  }

  // ==================== آکاردئون مراحل ====================
  Widget _buildAccordion(BuildContext context) {
    return Column(
      children: [
        _sectionTile(
          title: 'مشخصات فردی',
          icon: Icons.person_outline,
          step: 0,
          rows: [
            _row('جنسیت', _label(OptionsData.gender, _d.gender)),
            _row('نام', _s(_d.firstName)),
            _row('نام خانوادگی', _s(_d.lastName)),
            _row('کد ملی', _s(_d.nationalId)),
            _row('نام پدر', _s(_d.fatherName)),
            _row('محل تولد', _s(_d.birthPlace)),
            _row('وضعیت تأهل', _label(OptionsData.maritalStatus, _d.maritalStatus)),
            _row('تعداد فرزندان', _label(OptionsData.childrenCount, _d.childrenCount)),
            if (_d.gender == 'male')
              _row('سربازی', _label(OptionsData.militaryStatus, _d.militaryStatus)),
            _row('استان', _s(_d.province)),
            _row('شهر', _s(_d.city)),
            _row('محله', _s(_d.neighborhood)),
            _row('آدرس', _s(_d.address)),
            _row('تلفن همراه', _s(_d.phoneNumber)),
            _row('تلفن منزل', _s(_d.homePhone)),
          ],
        ),
        const SizedBox(height: 12),
        _sectionTile(
          title: 'تحصیلات',
          icon: Icons.school_outlined,
          step: 1,
          rows: [
            _row('مدرک تحصیلی', _label(OptionsData.educationLevel, _d.educationLevel)),
            _row('رشته تحصیلی', _s(_d.educationField)),
            _row('گروه تحصیلی', _label(OptionsData.educationGroup, _d.educationGroup)),
            _row('وضعیت تحصیل', _label(OptionsData.educationStatus, _d.educationStatus)),
            _row('دانشگاه', _s(_d.universityName)),
            _row('نوع دانشگاه', _label(OptionsData.universityType, _d.universityType)),
            _row('ادامه تحصیل', _label(OptionsData.furtherStudy, _d.furtherStudy)),
          ],
        ),
        const SizedBox(height: 12),
        _sectionTile(
          title: 'وضعیت شغلی و مالی',
          icon: Icons.work_outline_rounded,
          step: 2,
          rows: [
            _row('وضعیت اشتغال', _label(OptionsData.employmentStatus, _d.employmentStatus)),
            _row('عنوان شغل', _s(_d.jobTitle)),
            _row('دسته شغل', _label(OptionsData.jobCategory, _d.jobCategory)),
            _row('بخش شغلی', _label(OptionsData.employmentSector, _d.employmentSector)),
            _row('نوع استخدام', _label(OptionsData.employmentType, _d.employmentType)),
            _row('شیفت کاری', _label(OptionsData.workShift, _d.workShift)),
            _row('ساعت کاری', _label(OptionsData.workHours, _d.workHours)),
            _row('جنسیت همکاران', _label(OptionsData.workplaceGender, _d.workplaceGender)),
            _row('درآمد', _label(OptionsData.incomeRange, _d.incomeRange)),
            _row('خودرو', _label(OptionsData.carOwnership, _d.carOwnership)),
            _row('منزل', _label(OptionsData.houseOwnership, _d.houseOwnership)),
          ],
        ),
        const SizedBox(height: 12),
        _sectionTile(
          title: 'ویژگی‌های ظاهری',
          icon: Icons.face_rounded,
          step: 3,
          rows: [
            _row('قد', _n(_d.height)),
            _row('وزن', _n(_d.weight)),
            _row('رنگ پوست', _label(OptionsData.skinTone, _d.skinTone)),
            _row('رنگ چشم', _label(OptionsData.eyeColor, _d.eyeColor)),
            _row('عمل زیبایی', _label(OptionsData.beautyProcedure, _d.beautyProcedure)),
          ],
        ),
        const SizedBox(height: 12),
        _sectionTile(
          title: 'باورها و سبک دینداری',
          icon: Icons.mosque_outlined,
          step: 4,
          rows: [
            _row('دین', _label(OptionsData.religion, _d.religion)),
            _row('پایبندی مذهبی', _label(OptionsData.religiosityLevel, _d.religiosityLevel)),
            _row('نماز', _label(OptionsData.prayerStatus, _d.prayerStatus)),
            _row('روزه', _label(OptionsData.fastingStatus, _d.fastingStatus)),
            _row('خمس و زکات', _label(OptionsData.khomsPractice, _d.khomsPractice)),
            _row('مراسم مذهبی', _label(OptionsData.religiousEvents, _d.religiousEvents)),
            if (_d.gender == 'female') ...[
              _row('حجاب', _label(OptionsData.hijabStyle, _d.hijabStyle)),
              _row('آرایش', _label(OptionsData.makeup, _d.makeup)),
            ],
            if (_d.gender == 'male')
              _row('نوع پوشش', _list(_d.menDress, OptionsData.menDress)),
            _row('موسیقی', _label(OptionsData.musicAttitude, _d.musicAttitude)),
            _row('ارتباط با جنس مخالف', _label(OptionsData.sexRelationships, _d.sexRelationships)),
            _row('ولایت فقیه', _label(OptionsData.velayatFaqih, _d.velayatFaqih)),
            _row('جهت‌گیری سیاسی', _label(OptionsData.politicalOrientation, _d.politicalOrientation)),
            _row('مناسبت‌های سیاسی', _label(OptionsData.politicalEvents, _d.politicalEvents)),
          ],
        ),
        const SizedBox(height: 12),
        _sectionTile(
          title: 'سلامت جسمی و روحی',
          icon: Icons.health_and_safety_outlined,
          step: 5,
          rows: [
            _row('سلامت عمومی', _list(_d.healthStatus, OptionsData.healthStatus)),
            _row('باروری', _label(OptionsData.fertilityStatus, _d.fertilityStatus)),
            _row('سابقه جراحی', _label(OptionsData.majorSurgery, _d.majorSurgery)),
            _row('دخانیات', _list(_d.substanceUse, OptionsData.substanceUse)),
            _row('ورزش', _label(OptionsData.sportActivity, _d.sportActivity)),
            _row('فضای مجازی', _label(OptionsData.socialMediaUsage, _d.socialMediaUsage)),
            _row('شبکه‌های اجتماعی', _list(_d.socialMediaPlatforms, OptionsData.socialMediaPlatforms)),
            _row('سفر', _label(OptionsData.travelFrequency, _d.travelFrequency)),
          ],
        ),
        const SizedBox(height: 12),
        _sectionTile(
          title: 'اطلاعات خانوادگی',
          icon: Icons.family_restroom_outlined,
          step: 6,
          rows: [
            _row('قومیت', _label(OptionsData.ethnicity, _d.ethnicity)),
            _row('اصالت پدر', _s(_d.fatherOrigin)),
            _row('اصالت مادر', _s(_d.motherOrigin)),
            _row('مدرک تحصیلی پدر', _label(OptionsData.parentEducation, _d.fatherEducation)),
            _row('مدرک تحصیلی مادر', _label(OptionsData.parentEducation, _d.motherEducation)),
            _row('شغل پدر', _s(_d.fatherJob)),
            _row('شغل مادر', _s(_d.motherJob)),
            _row('وضعیت والدین', _label(OptionsData.parentStatus, _d.parentStatus)),
            _row('برادران', _n(_d.brotherCount)),
            _row('خواهران', _n(_d.sisterCount)),
            _row('ترتیب تولد', _label(OptionsData.birthOrder, _d.birthOrder)),
            _row('استان خانواده', _s(_d.familyProvince)),
            _row('شهر خانواده', _s(_d.familyCity)),
            _row('تمکن مالی خانواده', _label(OptionsData.familyWealth, _d.familyWealth)),
            _row('اعتقادات خانواده', _label(OptionsData.religiousFamily, _d.religiousFamily)),
            _row('طلاق در خانواده', _label(OptionsData.divorceInFamily, _d.divorceInFamily)),
            _row('دخانیات خانواده', _list(_d.familySubstanceUse, OptionsData.familySubstanceUse)),
          ],
        ),
        const SizedBox(height: 12),
        _sectionTile(
          title: 'نگرش به زندگی مشترک',
          icon: Icons.favorite_outline_rounded,
          step: 7,
          rows: [
            _row('نقش جنسیتی', _label(OptionsData.genderRoles, _d.genderRoles)),
            _row('کار خانگی', _label(OptionsData.houseworkDivision, _d.houseworkDivision)),
            _row('تصمیم‌گیری', _label(OptionsData.decisionMaking, _d.decisionMaking)),
            _row('خانواده همسر', _label(OptionsData.inlawRelation, _d.inlawRelation)),
            if (_d.gender == 'male')
              _row('اولویت محل سکونت', _label(OptionsData.residencePreference, _d.residencePreference)),
            if (_d.gender == 'female')
              _row('زندگی با خانواده همسر', _label(OptionsData.livingWithInlaws, _d.livingWithInlaws)),
            _row('فرزندان ایده‌آل', _label(OptionsData.idealChildren, _d.idealChildren)),
          ],
        ),
        const SizedBox(height: 12),
        _sectionTile(
          title: 'سرگرمی‌ها و علایق',
          icon: Icons.interests_outlined,
          step: 8,
          rows: [
            _row('علایق', _list(_d.hobbies, OptionsData.hobbies)),
            _row('سایر علایق', _s(_d.hobbyOther)),
          ],
        ),
        const SizedBox(height: 12),
        _sectionTile(
          title: 'سایر',
          icon: Icons.more_horiz_rounded,
          step: 9,
          rows: [
            _row('مردم چه می‌گویند', _list(_d.peopleSay, OptionsData.peopleSay)),
            _row('مهاجرت', _label(OptionsData.migrationPlan, _d.migrationPlan)),
            _row('نقل مکان در ضرورت', _label(OptionsData.emergencyRelocation, _d.emergencyRelocation)),
            _row('جهیزیه', _label(OptionsData.weddingDowry, _d.weddingDowry)),
            _row('مهریه (سکه)', _d.mahrMinSekkeh != null ? '${_fa(_d.mahrMinSekkeh)} تا ${_fa(_d.mahrMaxSekkeh)}' : ''),
            _row('توضیحات مراسم', _s(_d.ceremonyNotes)),
          ],
        ),
        const SizedBox(height: 12),
        _buildPrioritiesCard(context),
        const SizedBox(height: 12),
        if (_s(_d.selfIntro).isNotEmpty || _s(_d.partnerExpectations).isNotEmpty)
          _textCards(context),
      ],
    );
  }

  // ==================== 1. هدر اصلی ====================
  Widget _buildHero(BuildContext context) {
    final name = '${_s(_d.firstName)} ${_s(_d.lastName)}'.trim();
    final cityProvince = '${_s(_d.city)} ${_s(_d.province)}'.trim();
    final ageText = _d.age != null ? '${_fa(_d.age)} سال' : '';
    final job = _label(OptionsData.employmentStatus, _d.employmentStatus);
    final progress = _completionPercentage();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AcnooAppColors.kPrimary500,
            AcnooAppColors.kPrimary700,
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AcnooAppColors.kPrimary500.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.25),
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(
                  Icons.person_rounded,
                  size: 40,
                  color: AcnooAppColors.kWhiteColor,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? 'پروفایل متقاضی' : name,
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AcnooAppColors.kWhiteColor,
                      ),
                    ),
                    if (cityProvince.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        cityProvince,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 13,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (ageText.isNotEmpty) _heroChip(Icons.cake_outlined, ageText),
                        if (job.isNotEmpty) _heroChip(Icons.work_outline, job),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AcnooAppColors.kSuccess.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_rounded, size: 14, color: AcnooAppColors.kWhiteColor),
                    SizedBox(width: 4),
                    Text(
                      'آماده ثبت',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AcnooAppColors.kWhiteColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'تکمیل پروفایل: ${_fa((progress * 100).round())}٪',
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              color: AcnooAppColors.kWhiteColor,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              valueColor: const AlwaysStoppedAnimation<Color>(AcnooAppColors.kSuccess),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'اطلاعات زیر قبل از ثبت نهایی قابل بازبینی است.',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AcnooAppColors.kWhiteColor),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              color: AcnooAppColors.kWhiteColor,
            ),
          ),
        ],
      ),
    );
  }

  double _completionPercentage() {
    final data = _d;
    final checks = <bool>[
      data.gender != null,
      data.firstName != null,
      data.lastName != null,
      data.city != null,
      data.province != null,
      data.age != null,
      data.height != null,
      data.weight != null,
      data.educationLevel != null,
      data.employmentStatus != null,
      data.maritalStatus != null,
      data.religion != null,
      data.healthStatus.isNotEmpty,
      data.ethnicity != null,
      data.selfIntro != null,
      data.partnerExpectations != null,
      data.priorityImportances.isNotEmpty,
    ];
    if (checks.isEmpty) return 0;
    return checks.where((c) => c).length / checks.length;
  }

  // ==================== 3. کارت اولویت‌ها (تفکیک بر اساس اهمیت) ====================
  Widget _buildPrioritiesCard(BuildContext context) {
    final data = _d;
    // گروه‌بندی بر اساس اهمیت (بدون no_matter)
    const groups = <String, String>{
      PriorityImportance.redline: 'خط قرمز',
      PriorityImportance.important: 'مهم است',
      PriorityImportance.moderate: 'نسبتاً مهم است',
      PriorityImportance.low: 'اهمیت کمی دارد',
    };
    final byImportance = <String, List<MapEntry<PriorityGroup, List<String>>>>{
      for (final k in groups.keys) k: [],
    };

    for (final g in PriorityData.allGroups) {
      final imp = data.priorityImportances[g.field];
      if (imp == null || imp.isEmpty || imp == PriorityImportance.noMatter) continue;
      if (!groups.containsKey(imp)) continue;
      if (!data.isPriorityAnswered(g.field)) continue;
      final vals = _groupValues(g);
      if (vals.isNotEmpty) byImportance[imp]!.add(MapEntry(g, vals));
    }

    final sections = groups.entries.where((e) => byImportance[e.key]!.isNotEmpty).toList();
    if (sections.isEmpty) return const SizedBox.shrink();

    return _sectionTile(
      title: 'اولویت‌های ازدواج',
      icon: Icons.format_list_numbered_rtl_rounded,
      step: 10,
      rows: [
        for (final sec in sections)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: sec.key == PriorityImportance.redline
                  ? AcnooAppColors.kError.withValues(alpha: 0.06)
                  : AcnooAppColors.kPrimary50,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: sec.key == PriorityImportance.redline
                    ? AcnooAppColors.kError.withValues(alpha: 0.3)
                    : AcnooAppColors.kPrimary200,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      sec.key == PriorityImportance.redline ? Icons.shield_outlined : Icons.star_outline_rounded,
                      size: 18,
                      color: sec.key == PriorityImportance.redline ? AcnooAppColors.kError : AcnooAppColors.kPrimary500,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      sec.value,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: sec.key == PriorityImportance.redline ? AcnooAppColors.kError : AcnooAppColors.kPrimary700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...byImportance[sec.key]!.map((entry) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.key.title,
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AcnooAppColors.kNeutral800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: entry.value.map((v) {
                            final c = sec.key == PriorityImportance.redline ? AcnooAppColors.kError : AcnooAppColors.kPrimary500;
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: c.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: c.withValues(alpha: 0.35)),
                              ),
                              child: Text(
                                v,
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: c,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ],
            ),
          ),
      ],
    );
  }

  List<String> _groupValues(PriorityGroup g) {
    final data = _d;
    if (g.type == 'multi') {
      return (data.priorityMultiValues[g.field] ?? [])
          .map((v) => _plabel(g.options, v))
          .where((v) => v.isNotEmpty)
          .toList();
    }
    if (g.type == 'single') {
      final v = data.prioritySingleValues[g.field];
      final l = _plabel(g.options, v);
      return l.isEmpty ? [] : [l];
    }
    if (g.type == 'range') {
      final min = data.priorityNumberValues['${g.field}_min'];
      final max = data.priorityNumberValues['${g.field}_max'];
      final parts = <String>[];
      if (min != null && min != -1) parts.add('حداقل: ${_fa(min)}');
      if (max != null && max != -1) parts.add('حداکثر: ${_fa(max)}');
      return parts;
    }
    if (g.type == 'number') {
      final v = data.priorityNumberValues[g.field];
      return (v == null || v == -1) ? [] : [_fa(v)];
    }
    return [];
  }

  // ==================== بخش باز/بسته (اکاردئون) ====================
  Widget _sectionTile({
    required String title,
    required IconData icon,
    required int step,
    required List<Widget> rows,
  }) {
    final filled = rows.where((r) => !r.toString().contains('__EMPTY__')).toList();
    if (filled.isEmpty) return const SizedBox.shrink();
    final onEdit = widget.onEditStep;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AcnooAppColors.kWhiteColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AcnooAppColors.kNeutral200),
        boxShadow: [
          BoxShadow(
            color: AcnooAppColors.kNeutral100.withValues(alpha: 0.5),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: Icon(icon, color: AcnooAppColors.kPrimary500),
          title: Text(
            title,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AcnooAppColors.kPrimary700,
            ),
          ),
          trailing: onEdit == null
              ? null
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: () => onEdit(step),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: Text(
                          'ویرایش',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 13,
                            color: AcnooAppColors.kPrimary500,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    Icon(Icons.expand_more_rounded, color: AcnooAppColors.kPrimary500),
                  ],
                ),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [Column(crossAxisAlignment: CrossAxisAlignment.start, children: filled)],
        ),
      ),
    );
  }

  // ==================== کارت‌های متنی ====================
  Widget _textCards(BuildContext context) {
    return Column(
      children: [
        if (_s(_d.selfIntro).isNotEmpty) _textCard('معرفی شخصی', _d.selfIntro!),
        if (_s(_d.partnerExpectations).isNotEmpty) ...[
          const SizedBox(height: 16),
          _textCard('انتظارات از همسر', _d.partnerExpectations!),
        ],
      ],
    );
  }

  Widget _textCard(String title, String content) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AcnooAppColors.kWhiteColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AcnooAppColors.kNeutral200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.notes_rounded, size: 20, color: AcnooAppColors.kPrimary500),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AcnooAppColors.kNeutral900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            content,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              height: 1.8,
              color: AcnooAppColors.kNeutral800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    if (value.isEmpty) {
      return const SizedBox(key: ValueKey('__EMPTY__'));
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              color: AcnooAppColors.kNeutral500,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.left,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AcnooAppColors.kNeutral900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== 8. نوار پایینی ثابت ====================
  Widget _buildBottomBar(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        bottom: MediaQuery.of(context).padding.bottom + 12,
      ),
      decoration: BoxDecoration(
        color: AcnooAppColors.kWhiteColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Checkbox(
                value: _confirmed,
                activeColor: AcnooAppColors.kPrimary500,
                onChanged: (v) => setState(() => _confirmed = v ?? false),
              ),
              const SizedBox(width: 4),
              const Expanded(
                child: Text(
                  'صحت اطلاعات را تأیید می‌کنم.',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 14,
                    color: AcnooAppColors.kNeutral700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (!widget.embedded) ...[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: const Text(
                      'بازگشت و ویرایش',
                      style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 14),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AcnooAppColors.kPrimary300),
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                flex: widget.embedded ? 1 : 2,
                child: ElevatedButton.icon(
                  onPressed: _confirmed ? widget.onSubmit : null,
                  icon: const Icon(Icons.check_circle_rounded),
                  label: const Text(
                    'ثبت نهایی پروفایل',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AcnooAppColors.kPrimary500,
                    foregroundColor: AcnooAppColors.kWhiteColor,
                    disabledBackgroundColor: AcnooAppColors.kNeutral400,
                    disabledForegroundColor: AcnooAppColors.kWhiteColor,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}