// lib/app/models/matchmaking/matchmaking_form_model.dart
//
// مدل اصلی فرم همسان‌گزینی (مشخصات + اولویت‌ها)
//
// تمام مقادیر انتخابی به‌صورت رشته‌های snake_case ذخیره می‌شوند که
// دقیقاً با مقادیر بکند (customers/models.py) مطابقت دارد.
//
// قوانین ذخیره‌سازی:
// - فیلدهای خالی/انتخابی → رشته "None"
// - فیلدهای لیستی خالی → []
// - فیلدهای عددی خالی → -1

import 'package:shamsi_date/shamsi_date.dart';

class MatchmakingFormData {
  // ==================== بخش ۱: مشخصات فردی ====================
  String? gender; // male | female
  String? firstName;
  String? lastName;
  String? nationalId;
  int? age;
  int? birthYear;
  int? birthMonth;
  int? birthDay;
  String? birthPlace;
  String? fatherName;
  String? province;
  String? city;
  String? neighborhood;
  String? address;
  String? phoneNumber;
  String? homePhone;
  String? maritalStatus; // neverMarried | engagedBefore | ...
  String? childrenCount; // none | one | two | ...
  String? militaryStatus; // finished | permanentExemption | serving
  String? exemptionDescription;

  // ==================== بخش ۲: تحصیلات ====================
  /// چندمدرک — مقدار اول برای سازگاری با فیلد تک‌مقداری بکند هم استفاده می‌شود
  List<String> educationLevels = [];
  String? educationField;
  List<String> educationGroups = [];
  String? educationStatus; // graduated | student
  String? universityName;
  String? universityType; // governmental | azad | ...
  String? furtherStudy; // currently | no | maybe

  String? get educationLevel =>
      educationLevels.isEmpty ? null : educationLevels.first;
  set educationLevel(String? v) {
    if (v == null || v.isEmpty) {
      educationLevels = [];
    } else {
      educationLevels = [v];
    }
  }

  String? get educationGroup =>
      educationGroups.isEmpty ? null : educationGroups.first;
  set educationGroup(String? v) {
    if (v == null || v.isEmpty) {
      educationGroups = [];
    } else {
      educationGroups = [v];
    }
  }

  // ==================== بخش ۳: وضعیت شغلی و مالی ====================
  String? employmentStatus; // fullTime | partTime | unemployed | ...
  String? jobTitle;
  /// چندشغله — مقدار اول برای سازگاری با فیلد تک‌مقداری بکند
  List<String> jobCategories = [];
  String? jobCategoryOther; // توضیح وقتی «سایر» انتخاب شده
  String? employmentSector; // governmental | private | selfEmployed
  String? employmentType; // official | contractual | ...
  String? workLocation; // same_city | same_province | outside_province
  String? workShift; // fixed | shiftWithoutNight | ...
  String? workHours; // under4 | _4_6 | _6_8 | ...
  String? workplaceGender; // sameGender | mixed | oppositeGender
  String? incomeRange; // noIncome | under20 | _20_30 | ...
  String? carOwnership; // no | yes
  String? houseOwnership; // no | yes | installment | ableToBuy | ableToRent

  String? get jobCategory =>
      jobCategories.isEmpty ? null : jobCategories.first;
  set jobCategory(String? v) {
    if (v == null || v.isEmpty) {
      jobCategories = [];
    } else {
      jobCategories = [v];
    }
  }

  // ==================== بخش ۴: ویژگی‌های ظاهری ====================
  int? height;
  int? weight;
  String? skinTone; // fair | mediumBrown | tan | dark
  String? hairColor; // black | darkBrown | light_brown | blond | white
  String? eyeColor; // black | darkBrown | honey | green | blue | gray
  String? beautyProcedure; // notDone | done
  String? beautyDescription;

  // ==================== بخش ۵: باورها و سبک دینداری ====================
  String? religion; // shia | sunni | christian | ... | otherReligion
  String? religiosityLevel; // veryReligious | religious | ...
  String? prayerStatus; // alwaysOnTime | always | sometimes | never
  String? fastingStatus; // allRamadan | sometimes | never
  String? khomsPractice; // yes | no
  String? religiousEvents; // always | sometimes | never
  String? hijabStyle; // alwaysChador | sometimesChador | ...
  List<String> menDress = []; // formal | semiFormal | casual | traditional (چندانتخابی)
  String? makeup; // never | occasionally | always
  String? sexRelationships; // official | normal | open
  String? sexFamilyRelationships; // official | normal | open
  String? musicAttitude; // anyMusic | halalOnly | never
  String? velayatFaqih; // agree | disagree
  String? politicalOrientation; // principlist | reformist | ...
  String? politicalOrientationOther; // توضیح سایر
  String? politicalEvents; // always | sometimes | never
  String? religionOther; // توضیح سایر ادیان
  String? ethnicityOther; // توضیح سایر قومیت

  // ==================== بخش ۶: سلامت جسمی و روحی ====================
  List<String> healthStatus = []; // healthy | specificDisease | thalassemia | disability (چندانتخابی)
  String? specificDiseaseDescription;
  String? disabilityDescription;
  String? thalassemiaType; // minor | major
  String? fertilityStatus; // healthy | needsTreatment | diagnosedInfertility
  String? majorSurgery; // no | yes
  String? surgeryDescription;
  List<String> substanceUse = []; // none | cigarette | hookah | ...
  String? substanceRecoveryDescription;
  String? sportActivity; // never | sometimes | regular | professional
  String? socialMediaUsage; // low | moderate | high | blogger
  List<String> socialMediaPlatforms = []; // instagram | telegram | ...
  String? travelFrequency; // never | onceOrTwiceYear | ...

  // ==================== بخش ۷: اطلاعات خانوادگی ====================
  String? ethnicity; // fars | turk | kurd | ... | other
  String? fatherOrigin;
  String? motherOrigin;
  String? fatherEducation; // illiterate | underDiploma | ...
  String? motherEducation;
  String? fatherJob;
  String? motherJob;
  String? parentStatus; // bothAlive | fatherDeceased | ...
  int? brotherCount;
  int? sisterCount;
  String? birthOrder; // first | middle | last | onlyChild
  String? familyProvince;
  String? familyCity;
  String? familyNeighborhood;
  String? familyWealth; // poor | average | good | excellent
  String? religiousFamily; // veryReligious | religious | ...
  String? divorceInFamily; // none | parents | siblings
  List<String> familySubstanceUse = [];
  String? familySubstanceRecoveryDescription;

  // ==================== بخش ۸: نگرش به زندگی مشترک ====================
  String? genderRoles; // traditional | semiModern | modern
  String? houseworkDivision; // allWoman | mostlyWoman | equalSplit | ...
  String? decisionMaking; // manAlone | manConsultsWoman | ...
  String? inlawRelation; // minimalContact | respectfulWithBoundaries | ...
  String? residencePreference; // independent | withMyFamily (فقط آقایان)
  String? livingWithInlaws; // no | yes (فقط خانم‌ها)
  String? idealChildren; // noChildren | one | two | three | fourOrMore

  // ==================== بخش ۹: سرگرمی‌ها و علایق ====================
  List<String> hobbies = []; // reading | cinema | ... | other
  String? hobbyOther; // توضیح سایر علایق

  // ==================== بخش ۱۰: سایر ====================
  List<String> peopleSay = []; // religious | party | wife | ...
  String? migrationPlan; // no | insideCountry | outsideCountry
  String? emergencyRelocation; // no | yesInside | yesOutside | yesBoth
  String? weddingDowry; // sharedCosts | groomResponsibility | ...
  int? mahrMinSekkeh;
  int? mahrMaxSekkeh;
  bool mahrAgreed = false; // مهریه توافقی
  String? ceremonyNotes;
  Map<String, dynamic> extraData = {};

  // ==================== اولویت‌ها ====================
  // فیلدهای چندگزینه‌ای: field -> list
  Map<String, List<String>> priorityMultiValues = {};
  // فیلدهای تک‌انتخابی: field -> value
  Map<String, String> prioritySingleValues = {};
  // فیلدهای عددی/بازه: field -> value (min/max به‌صورت field_min/field_max)
  Map<String, int> priorityNumberValues = {};
  // اهمیت هر گروه: field -> importance
  Map<String, String> priorityImportances = {};

  // ==================== توضیحات متنی ====================
  String? selfIntro;
  String? partnerExpectations;

  MatchmakingFormData();

  // ---------- متدهای کمکی اولویت‌ها ----------

  bool isPriorityAnswered(String groupField) {
    if (priorityMultiValues[groupField]?.isNotEmpty ?? false) return true;
    if ((prioritySingleValues[groupField]?.isNotEmpty ?? false) &&
        prioritySingleValues[groupField] != 'None') {
      return true;
    }
    final numVal = priorityNumberValues[groupField];
    if (numVal != null && numVal != -1) return true;
    return false;
  }

  Map<String, dynamic> priorityToJson() {
    final map = <String, dynamic>{};
    priorityMultiValues.forEach((field, values) {
      map[field] = values.isNotEmpty ? values : [];
    });
    prioritySingleValues.forEach((field, value) {
      var raw = (value.isEmpty || value == 'None') ? 'None' : value;
      // برای فیلدهای تک‌انتخابی، بکند مقدار «فرقی نمی‌کند» را با پیشوند فیلد می‌پذیرد
      if (raw == 'no_matter') {
        raw = _singleNoMatterValues[field] ?? 'no_matter';
      }
      map[field] = raw;
    });
    priorityNumberValues.forEach((field, value) {
      // فیلد درآمد در بکند income_min است
      final key = field == 'income' ? 'income_min' : field;
      map[key] = value;
    });
    priorityImportances.forEach((field, value) {
      final raw = (value.isEmpty || value == 'None') ? 'no_matter' : value;
      map['${field}_importance'] = raw;
    });
    return map;
  }

  /// معادل مقدار «فرقی نمی‌کند» هر فیلد تک‌انتخابی در بکند
  static const Map<String, String> _singleNoMatterValues = {
    'education_min': 'education_no_matter',
    'education_hawza_accept': 'education_hawza_no_matter',
    'spouse_employment': 'spouse_employment_no_matter',
    'housing_owner': 'job_housing_no_matter',
    'car_owner': 'job_car_no_matter',
    'beauty_not_done': 'appearance_beauty_no_matter',
    'religiosity_preferred': 'faith_religiosity_no_matter',
    'prayer_preferred': 'faith_prayer_no_matter',
    'fasting_preferred': 'faith_fasting_no_matter',
    'khoms_preferred': 'faith_khoms_no_matter',
    'ceremonies_preferred': 'faith_ceremonies_no_matter',
    'sex_attitude_preferred': 'faith_sex_no_matter',
    'sex_family_preferred': 'faith_sex_family_no_matter',
    'velayat_preferred': 'faith_velayat_no_matter',
    'disability_preferred': 'health_disability_no_matter',
    'fertility_preferred': 'health_fertility_no_matter',
    'travel_preferred': 'health_travel_no_matter',
    'family_religious_preferred': 'family_religious_no_matter',
    'family_size_preferred': 'family_size_no_matter',
  };

  // ---------- تبدیل به JSON برای بکند ----------

  String _s(String? v) => (v == null || v.trim().isEmpty) ? 'None' : v;
  int _n(int? v) => (v == null || v <= 0) ? -1 : v;

  /// تاریخ تولد شمسی (birthYear/birthMonth/birthDay) → میلادی ISO برای بکند
  String? get birthDateGregorianIso {
    final y = birthYear, m = birthMonth, dd = birthDay;
    if (y == null || y <= 0 || m == null || dd == null) return null;
    try {
      final g = Jalali(y, m, dd).toDateTime();
      return '${g.year.toString().padLeft(4, '0')}-'
          '${g.month.toString().padLeft(2, '0')}-'
          '${g.day.toString().padLeft(2, '0')}';
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> profileToJson() {
    return {
      // بخش ۱
      'birth_date': birthDateGregorianIso,
      'birth_place': _s(birthPlace),
      'father_name': _s(fatherName),
      'province': _s(province),
      'city': _s(city),
      'neighborhood': _s(neighborhood),
      'address': _s(address),
      'military_status': _s(militaryStatus),
      'exemption_description': _s(exemptionDescription),
      'marital_status': _s(maritalStatus),
      'children_count': _s(childrenCount),
      // بخش ۲
      'education_level': _s(educationLevel),
      'education_field': _s(educationField),
      'education_group': _s(educationGroup),
      'education_status': _s(educationStatus),
      'university_name': _s(universityName),
      'university_type': _s(universityType),
      'further_study': _s(furtherStudy),
      // بخش ۳
      'employment_status': _s(employmentStatus),
      'job_title': _s(jobTitle),
      'job_category': _s(jobCategory),
      'employment_sector': _s(employmentSector),
      'employment_type': _s(employmentType),
      'work_location': _s(workLocation),
      'work_shift': _s(workShift),
      'work_hours': _s(workHours),
      'workplace_gender': _s(workplaceGender),
      'income_range': _s(incomeRange),
      'car_ownership': _s(carOwnership),
      'house_ownership': _s(houseOwnership),
      // بخش ۴
      'height': _n(height),
      'weight': _n(weight),
      'skin_tone': _s(skinTone),
      'hair_color': _s(hairColor),
      'eye_color': _s(eyeColor),
      'beauty_procedure': _s(beautyProcedure),
      'beauty_description': _s(beautyDescription),
      // بخش ۵
      'religion': _s(religion),
      'religiosity_level': _s(religiosityLevel),
      'prayer_status': _s(prayerStatus),
      'fasting_status': _s(fastingStatus),
      'khoms_practice': _s(khomsPractice),
      'religious_events': _s(religiousEvents),
      'hijab_style': _s(hijabStyle),
      'men_dress': menDress,
      'makeup': _s(makeup),
      'sex_relationships': _s(sexRelationships),
      'sex_family_relationships': _s(sexFamilyRelationships),
      'music_attitude': _s(musicAttitude),
      'velayat_faqih': _s(velayatFaqih),
      'political_orientation': _s(politicalOrientation),
      'political_events': _s(politicalEvents),
      // بخش ۶
      'health_status': healthStatus,
      'specific_disease_description': _s(specificDiseaseDescription),
      'disability_description': _s(disabilityDescription),
      'thalassemia_type': _s(thalassemiaType),
      'fertility_status': _s(fertilityStatus),
      'major_surgery': _s(majorSurgery),
      'surgery_description': _s(surgeryDescription),
      'substance_use': substanceUse,
      'substance_recovery_description': _s(substanceRecoveryDescription),
      'sport_activity': _s(sportActivity),
      'social_media_usage': _s(socialMediaUsage),
      'social_media_platforms': socialMediaPlatforms,
      'travel_frequency': _s(travelFrequency),
      // بخش ۷
      'ethnicity': _s(ethnicity),
      'father_origin': _s(fatherOrigin),
      'mother_origin': _s(motherOrigin),
      'father_education': _s(fatherEducation),
      'mother_education': _s(motherEducation),
      'father_job': _s(fatherJob),
      'mother_job': _s(motherJob),
      'parent_status': _s(parentStatus),
      'brother_count': _n(brotherCount),
      'sister_count': _n(sisterCount),
      'birth_order': _s(birthOrder),
      'family_province': _s(familyProvince),
      'family_city': _s(familyCity),
      'family_neighborhood': _s(familyNeighborhood),
      'family_wealth': _s(familyWealth),
      'religious_family': _s(religiousFamily),
      'divorce_in_family': _s(divorceInFamily),
      'family_substance_use': familySubstanceUse,
      'family_substance_recovery_description':
          _s(familySubstanceRecoveryDescription),
      // بخش ۸
      'gender_roles': _s(genderRoles),
      'housework_division': _s(houseworkDivision),
      'decision_making': _s(decisionMaking),
      'inlaw_relation': _s(inlawRelation),
      'residence_preference': _s(residencePreference),
      'living_with_inlaws': _s(livingWithInlaws),
      'ideal_children': _s(idealChildren),
      // بخش ۹
      'hobbies': hobbies,
      // بخش ۱۰
      'people_say': peopleSay,
      'migration_plan': _s(migrationPlan),
      'emergency_relocation': _s(emergencyRelocation),
      'wedding_dowry': _s(weddingDowry),
      'mahr_min_sekkeh': mahrAgreed ? -1 : _n(mahrMinSekkeh),
      'mahr_max_sekkeh': mahrAgreed ? -1 : _n(mahrMaxSekkeh),
      'ceremony_notes': _s(ceremonyNotes),
      'extra_data': _buildExtraData(),
    };
  }

  Map<String, dynamic> _buildExtraData() {
    final map = Map<String, dynamic>.from(extraData);
    if (_s(hobbyOther) != 'None') map['hobby_other'] = hobbyOther;
    if (jobCategories.contains('other') && _s(jobCategoryOther) != 'None') {
      map['job_category_other'] = jobCategoryOther;
    }
    if (politicalOrientation == 'other' && _s(politicalOrientationOther) != 'None') {
      map['political_orientation_other'] = politicalOrientationOther;
    }
    if (ethnicity == 'other' && _s(ethnicityOther) != 'None') map['ethnicity_other'] = ethnicityOther;
    if (religion == 'otherReligion' && _s(religionOther) != 'None') map['religion_other'] = religionOther;
    if (educationLevels.isNotEmpty) map['education_levels'] = List<String>.from(educationLevels);
    if (educationGroups.isNotEmpty) map['education_groups'] = List<String>.from(educationGroups);
    if (jobCategories.isNotEmpty) map['job_categories'] = List<String>.from(jobCategories);
    map['mahr_agreed'] = mahrAgreed;
    return map;
  }

  /// بررسی کامل بودن حداقل فیلدهای اجباری
  bool get isComplete =>
      gender != null &&
      maritalStatus != null &&
      educationLevel != null &&
      employmentStatus != null &&
      _s(city) != 'None' &&
      _s(phoneNumber) != 'None' &&
      height != null &&
      weight != null;
}
