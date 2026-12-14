// lib/app/providers/matchmaking/matchmaking_form_provider.dart

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_form_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_model.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';
import 'package:smart_admin_app/shared/matchmaking/services/matchmaking_form_store.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/priority/priority_data.dart';

class MainStepInfo {
  final int id;
  final String title;
  final IconData icon;
  final int subStepCount;

  const MainStepInfo({
    required this.id,
    required this.title,
    required this.icon,
    required this.subStepCount,
  });
}

class MatchmakingFormProvider extends ChangeNotifier {
  MatchmakingFormData _formData = MatchmakingFormData();
  String? _ownerId;
  int _currentMainStep = 0;
  int _currentSubStep = 0;
  bool _isSubmitting = false;
  String? _errorMessage;
  String _errorCode = '';
  String? _nextRoute;

  // گروه‌های اصلی (منطبق با محتوای استپ‌ها) + تعداد استپ در هر گروه
  final List<MainStepInfo> _mainSteps = const [
    MainStepInfo(id: 0, title: 'مشخصات فردی', icon: Icons.person_rounded, subStepCount: 1), // استپ1
    MainStepInfo(id: 1, title: 'تحصیلات و شغل', icon: Icons.school_rounded, subStepCount: 2), // 2و3
    MainStepInfo(id: 2, title: 'ظاهر و دینداری', icon: Icons.face_rounded, subStepCount: 3), // 4و5و6
    MainStepInfo(id: 3, title: 'خانواده و سبک زندگی', icon: Icons.family_restroom_rounded, subStepCount: 4), // 7و8و9و10
    MainStepInfo(id: 4, title: 'اولویت‌ها و تکمیل', icon: Icons.check_circle_rounded, subStepCount: 3), // 11و12و13
  ];

  List<MainStepInfo> get mainSteps => _mainSteps;
  int get totalMainSteps => _mainSteps.length;
  int get currentMainStep => _currentMainStep;
  int get currentSubStep => _currentSubStep;

  int get totalSubSteps => _mainSteps[_currentMainStep].subStepCount;

  int get _absoluteStep {
    int idx = 0;
    for (int i = 0; i < _currentMainStep; i++) {
      idx += _mainSteps[i].subStepCount;
    }
    return idx + _currentSubStep;
  }

  MatchmakingFormData get formData => _formData;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  /// کد ماشین‌خوان آخرین خطا (مثل `CASE_CAPACITY_EXCEEDED`) — صفحه با آن
  /// گیت اشتراک را باز می‌کند؛ برای نمایش روی صفحه نیست.
  String get errorCode => _errorCode;

  /// مسیر مرحلهٔ بعد، فقط بعد از ثبت نهاییِ موفق (از پاسخ سرور).
  String? get nextRoute => _nextRoute;

  bool get isFirstStep => _absoluteStep == 0;
  bool get isLastStep =>
      _currentMainStep == totalMainSteps - 1 &&
      _currentSubStep == totalSubSteps - 1;

  /// ایندکس مطلق (تکی) در آرایه کل استپ‌ها
  int get absoluteStep => _absoluteStep;

  // ==================== Navigation (مثل کد خودت) ====================

  void nextStep() {
    if (_currentSubStep < totalSubSteps - 1) {
      _currentSubStep++;
      notifyListeners();
    } else if (_currentMainStep < totalMainSteps - 1) {
      _currentMainStep++;
      _currentSubStep = 0;
      notifyListeners();
    }
  }

  void previousStep() {
    if (_currentSubStep > 0) {
      _currentSubStep--;
      notifyListeners();
    } else if (_currentMainStep > 0) {
      _currentMainStep--;
      _currentSubStep = _mainSteps[_currentMainStep].subStepCount - 1;
      notifyListeners();
    }
  }

  void goToMainStep(int step) {
    if (step >= 0 && step < totalMainSteps) {
      _currentMainStep = step;
      _currentSubStep = 0;
      notifyListeners();
    }
  }

  void goToSubStep(int subStep) {
    if (subStep >= 0 && subStep < totalSubSteps) {
      _currentSubStep = subStep;
      notifyListeners();
    }
  }

  void goToStep(int mainStep, int subStep) {
    if (mainStep >= 0 &&
        mainStep < totalMainSteps &&
        subStep >= 0 &&
        subStep < _mainSteps[mainStep].subStepCount) {
      _currentMainStep = mainStep;
      _currentSubStep = subStep;
      notifyListeners();
    }
  }

  // ==================== Errors ====================

  void setError(String? message) {
    _errorMessage = message ?? 'خطا رخ داد';
    _errorCode = '';
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    _errorCode = '';
    notifyListeners();
  }

  /// متن و کد خطای پاکت سرور.
  ///
  /// خطای اعتبارسنجی فیلد برچسب فارسی خود را نگه می‌دارد؛ پاکت سقف اشتراک
  /// فقط `errors: {'code': 'CASE_CAPACITY_EXCEEDED'}` است و باید پیام فارسی
  /// سرور (یا ترجمهٔ کد) نمایش داده شود، نه خودِ کد.
  void setResponseError(Map data) {
    final errors = data['errors'];
    final field = _firstError(errors);
    _errorCode = field == null && errors is Map
        ? (errors['code']?.toString() ?? '')
        : '';
    _errorMessage = field ??
        CommerceErrorHandler.formErrorText(
          data['message'],
          errors,
          fallback: 'خطا در ارسال فرم',
        );
    notifyListeners();
  }

  // ==================== Update ====================

  /// پیش‌نویس محلی فقط به همین حساب وصل می‌شود.
  void bindUser(UserModel? user) {
    _ownerId = ownerIdFor(user);
  }

  /// شناسهٔ پایدار برای جدا کردن پیش‌نویس هر حساب.
  static String? ownerIdFor(UserModel? user) {
    if (user == null) return null;
    if (user.id > 0) return 'u${user.id}';
    final phone = user.phoneNumber?.trim();
    if (phone != null && phone.isNotEmpty) return 'p$phone';
    final nationalId = user.nationalId?.trim();
    if (nationalId != null && nationalId.isNotEmpty) return 'n$nationalId';
    final username = user.username.trim();
    if (username.isNotEmpty) return 's$username';
    return null;
  }

  Timer? _draftSaveTimer;

  void updateFormData(MatchmakingFormData newData) {
    _formData = newData;
    notifyListeners();
    // ذخیره پیش‌نویس را debounce کن تا هر حرف دیسک/IO را قفل نکند
    // و پر کردن فرم روان بماند.
    _draftSaveTimer?.cancel();
    _draftSaveTimer = Timer(const Duration(milliseconds: 500), () {
      final ownerId = _ownerId;
      if (ownerId != null) {
        MatchmakingFormStore.save(ownerId, _formData);
      }
    });
  }

  void flushDraftSave() {
    _draftSaveTimer?.cancel();
    _draftSaveTimer = null;
    final ownerId = _ownerId;
    if (ownerId != null) {
      MatchmakingFormStore.save(ownerId, _formData);
    }
  }

  /// بازیابی پیش‌نویس همین کاربر. پیش‌نویس بدون صاحب یا متعلق به کاربر
  /// دیگر خوانده نمی‌شود.
  Future<void> restoreDraft() async {
    await MatchmakingFormStore.discardUnscoped();
    final ownerId = _ownerId;
    if (ownerId == null) return;
    final draft = await MatchmakingFormStore.load(ownerId);
    if (draft != null) {
      _formData = draft;
      notifyListeners();
    }
  }

  Future<int> loadStep() async {
    final ownerId = _ownerId;
    if (ownerId == null) return 0;
    return MatchmakingFormStore.loadStep(ownerId);
  }

  void saveStep(int step) {
    final ownerId = _ownerId;
    if (ownerId == null) return;
    MatchmakingFormStore.saveStep(ownerId, step);
  }

  /// پاک‌کردن پیش‌نویس بعد از ثبت موفق
  Future<void> clearDraft() async {
    await MatchmakingFormStore.discardUnscoped();
    final ownerId = _ownerId;
    if (ownerId == null) return;
    await MatchmakingFormStore.clear(ownerId);
  }

  /// پر کردن فیلدهای readonly از اطلاعات لاگین (CustomerProfile)
  void hydrateFromCustomer(UserModel user) {
    if (user.fullName != null && user.fullName!.isNotEmpty) {
      final parts = user.fullName!.trim().split(' ');
      if (parts.isNotEmpty) {
        _formData.firstName ??= parts.first;
        if (parts.length > 1) {
          _formData.lastName ??= parts.sublist(1).join(' ');
        }
      }
    }
    _formData.nationalId ??= user.nationalId;
    _formData.phoneNumber ??= user.phoneNumber;
    _formData.address ??= user.address;
    notifyListeners();
  }

  /// پیش‌پر کردن فرم از پاسخ `/customers/me/` (مشخصات پایه + پروفایل).
  /// مقادیر موجود در پیش‌نویس محلی حفظ می‌شوند (`??=`).
  void hydrateFromMePayload(Map<String, dynamic> data) {
    final d = _formData;
    d.firstName ??= _nz(data['first_name']);
    d.lastName ??= _nz(data['last_name']);
    d.nationalId ??= _nz(data['national_id']);
    d.phoneNumber ??= _nz(data['phone']);
    d.gender ??= _nz(data['gender']);
    d.homePhone ??= _nz(data['home_phone']);
    d.address ??= _nz(data['address']);
    if (d.birthYear == null) {
      final bd = DateTime.tryParse('${data['birth_date'] ?? ''}');
      if (bd != null) {
        final j = Jalali.fromDateTime(DateTime(bd.year, bd.month, bd.day));
        d.birthYear = j.year;
        d.birthMonth = j.month;
        d.birthDay = j.day;
      }
    }

    final profile = data['profile'];
    if (profile is Map) {
      final p = Map<String, dynamic>.from(profile);
      d.birthPlace ??= _nz(p['birth_place']);
      d.fatherName ??= _nz(p['father_name']);
      d.province ??= _nz(p['province']);
      d.city ??= _nz(p['city']);
      d.neighborhood ??= _nz(p['neighborhood']);
      d.address ??= _nz(p['address']);
      d.militaryStatus ??= _nz(p['military_status']);
      d.exemptionDescription ??= _nz(p['exemption_description']);
      d.maritalStatus ??= _nz(p['marital_status']);
      d.childrenCount ??= _nz(p['children_count']);
      d.educationLevel ??= _nz(p['education_level']);
      d.educationField ??= _nz(p['education_field']);
      d.educationGroup ??= _nz(p['education_group']);
      d.educationStatus ??= _nz(p['education_status']);
      d.universityName ??= _nz(p['university_name']);
      d.universityType ??= _nz(p['university_type']);
      d.furtherStudy ??= _nz(p['further_study']);
      d.employmentStatus ??= _nz(p['employment_status']);
      d.jobTitle ??= _nz(p['job_title']);
      d.jobCategory ??= _nz(p['job_category']);
      d.employmentSector ??= _nz(p['employment_sector']);
      d.employmentType ??= _nz(p['employment_type']);
      d.workLocation ??= _nz(p['work_location']);
      d.workShift ??= _nz(p['work_shift']);
      d.workHours ??= _nz(p['work_hours']);
      d.workplaceGender ??= _nz(p['workplace_gender']);
      d.incomeRange ??= _nz(p['income_range']);
      d.carOwnership ??= _nz(p['car_ownership']);
      d.houseOwnership ??= _nz(p['house_ownership']);
      d.height ??= _nzInt(p['height']);
      d.weight ??= _nzInt(p['weight']);
      d.skinTone ??= _nz(p['skin_tone']);
      d.hairColor ??= _nz(p['hair_color']);
      d.eyeColor ??= _nz(p['eye_color']);
      d.beautyProcedure ??= _nz(p['beauty_procedure']);
      d.beautyDescription ??= _nz(p['beauty_description']);
      d.religion ??= _nz(p['religion']);
      d.religiosityLevel ??= _nz(p['religiosity_level']);
      d.prayerStatus ??= _nz(p['prayer_status']);
      d.fastingStatus ??= _nz(p['fasting_status']);
      d.khomsPractice ??= _nz(p['khoms_practice']);
      d.religiousEvents ??= _nz(p['religious_events']);
      d.hijabStyle ??= _nz(p['hijab_style']);
      if (d.menDress.isEmpty) d.menDress = _nzList(p['men_dress']);
      d.makeup ??= _nz(p['makeup']);
      d.sexRelationships ??= _nz(p['sex_relationships']);
      d.sexFamilyRelationships ??= _nz(p['sex_family_relationships']);
      d.musicAttitude ??= _nz(p['music_attitude']);
      d.velayatFaqih ??= _nz(p['velayat_faqih']);
      d.politicalOrientation ??= _nz(p['political_orientation']);
      d.politicalEvents ??= _nz(p['political_events']);
      if (d.healthStatus.isEmpty) d.healthStatus = _nzList(p['health_status']);
      d.specificDiseaseDescription ??= _nz(p['specific_disease_description']);
      d.disabilityDescription ??= _nz(p['disability_description']);
      d.thalassemiaType ??= _nz(p['thalassemia_type']);
      d.fertilityStatus ??= _nz(p['fertility_status']);
      d.majorSurgery ??= _nz(p['major_surgery']);
      d.surgeryDescription ??= _nz(p['surgery_description']);
      if (d.substanceUse.isEmpty) d.substanceUse = _nzList(p['substance_use']);
      d.substanceRecoveryDescription ??=
          _nz(p['substance_recovery_description']);
      d.sportActivity ??= _nz(p['sport_activity']);
      d.socialMediaUsage ??= _nz(p['social_media_usage']);
      if (d.socialMediaPlatforms.isEmpty) {
        d.socialMediaPlatforms = _nzList(p['social_media_platforms']);
      }
      d.travelFrequency ??= _nz(p['travel_frequency']);
      d.ethnicity ??= _nz(p['ethnicity']);
      d.fatherOrigin ??= _nz(p['father_origin']);
      d.motherOrigin ??= _nz(p['mother_origin']);
      d.fatherEducation ??= _nz(p['father_education']);
      d.motherEducation ??= _nz(p['mother_education']);
      d.fatherJob ??= _nz(p['father_job']);
      d.motherJob ??= _nz(p['mother_job']);
      d.parentStatus ??= _nz(p['parent_status']);
      d.brotherCount ??= _nzInt(p['brother_count']);
      d.sisterCount ??= _nzInt(p['sister_count']);
      d.birthOrder ??= _nz(p['birth_order']);
      d.familyProvince ??= _nz(p['family_province']);
      d.familyCity ??= _nz(p['family_city']);
      d.familyNeighborhood ??= _nz(p['family_neighborhood']);
      d.familyWealth ??= _nz(p['family_wealth']);
      d.religiousFamily ??= _nz(p['religious_family']);
      d.divorceInFamily ??= _nz(p['divorce_in_family']);
      if (d.familySubstanceUse.isEmpty) {
        d.familySubstanceUse = _nzList(p['family_substance_use']);
      }
      d.familySubstanceRecoveryDescription ??=
          _nz(p['family_substance_recovery_description']);
      d.genderRoles ??= _nz(p['gender_roles']);
      d.houseworkDivision ??= _nz(p['housework_division']);
      d.decisionMaking ??= _nz(p['decision_making']);
      d.inlawRelation ??= _nz(p['inlaw_relation']);
      d.residencePreference ??= _nz(p['residence_preference']);
      d.livingWithInlaws ??= _nz(p['living_with_inlaws']);
      d.idealChildren ??= _nz(p['ideal_children']);
      if (d.hobbies.isEmpty) d.hobbies = _nzList(p['hobbies']);
      if (d.peopleSay.isEmpty) d.peopleSay = _nzList(p['people_say']);
      d.migrationPlan ??= _nz(p['migration_plan']);
      d.emergencyRelocation ??= _nz(p['emergency_relocation']);
      d.weddingDowry ??= _nz(p['wedding_dowry']);
      d.mahrMinSekkeh ??= _nzInt(p['mahr_min_sekkeh']);
      d.mahrMaxSekkeh ??= _nzInt(p['mahr_max_sekkeh']);
      d.ceremonyNotes ??= _nz(p['ceremony_notes']);
      final extra = p['extra_data'];
      if (extra is Map) {
        d.hobbyOther ??= _nz(extra['hobby_other']);
        d.ethnicityOther ??= _nz(extra['ethnicity_other']);
        d.religionOther ??= _nz(extra['religion_other']);
        d.politicalOrientationOther ??=
            _nz(extra['political_orientation_other']);
        if (d.extraData.isEmpty) {
          d.extraData = Map<String, dynamic>.from(extra);
        }
      }
    }
    notifyListeners();
  }

  static String? _nz(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    if (s.isEmpty || s == 'None' || s == 'null' || s == 'none') return null;
    return s;
  }

  static int? _nzInt(dynamic v) {
    if (v == null || v == -1) return null;
    if (v is int) return v > 0 ? v : null;
    return int.tryParse(v.toString());
  }

  static List<String> _nzList(dynamic v) {
    if (v is! List) return [];
    return v
        .map((e) => e?.toString().trim() ?? '')
        .where((s) => s.isNotEmpty && s != 'None')
        .toList();
  }

  // ==================== Validation ====================

  bool validateCurrentStep() {
    final d = _formData;
    switch (_currentMainStep) {
      case 0: // مشخصات فردی (استپ 1)
        return validatePersonalInfo(d);
      case 1: // تحصیلات (استپ 2) + شغل (استپ 3)
        if (_currentSubStep == 0) return validateEducation(d);
        return validateEmployment(d);
      case 2: // ظاهر (استپ 4) + دینداری (استپ 5) + سلامت (استپ 6)
        if (_currentSubStep == 0) return validateAppearance(d);
        if (_currentSubStep == 1) return validateReligion(d);
        return validateHealth(d);
      case 3: // خانواده (استپ 7) + نگرش (استپ 8) + سرگرمی (استپ 9) + سایر (استپ 10)
        if (_currentSubStep == 0) return validateFamily(d);
        if (_currentSubStep == 1) return validateMarriageAttitude(d);
        if (_currentSubStep == 2) return validateHobbies(d);
        return validateMisc(d);
      case 4: // اولویت بخش ۱ (استپ 11) + بخش ۲ (استپ 12) + preview
        if (_currentSubStep == 0) return validatePrioritySection(PrioritySection.sectionOne);
        if (_currentSubStep == 1) return validatePrioritySection(PrioritySection.sectionTwo);
        return true;
      default:
        return true;
    }
  }

  bool validatePersonalInfo(MatchmakingFormData d) {
    return _require(d.gender != null, 'لطفاً جنسیت را انتخاب کنید') &&
        _require(
          (d.firstName?.trim().isNotEmpty ?? false),
          'لطفاً نام را وارد کنید',
        ) &&
        _require(
          (d.lastName?.trim().isNotEmpty ?? false),
          'لطفاً نام خانوادگی را وارد کنید',
        ) &&
        _require(
          (d.nationalId?.trim().isNotEmpty ?? false),
          'لطفاً کد ملی را وارد کنید',
        ) &&
        _require((d.city?.trim().isNotEmpty ?? false), 'لطفاً شهر را وارد کنید') &&
        _require(
          (d.phoneNumber?.trim().isNotEmpty ?? false),
          'لطفاً شماره تماس را وارد کنید',
        ) &&
        _require(d.maritalStatus != null, 'لطفاً وضعیت تأهل را انتخاب کنید') &&
        _require(d.age != null, 'لطفاً سن را تعیین کنید') &&
        (d.gender != 'male'
            ? true
            : _require(d.militaryStatus != null, 'لطفاً وضعیت سربازی را انتخاب کنید'));
  }

  bool validateEducation(MatchmakingFormData d) {
    return _require(d.educationLevel != null, 'لطفاً آخرین مدرک تحصیلی را انتخاب کنید') &&
        _require(
          (d.educationField?.trim().isNotEmpty ?? false),
          'لطفاً رشته تحصیلی را وارد کنید',
        ) &&
        _require(d.educationStatus != null, 'لطفاً وضعیت تحصیل را انتخاب کنید');
  }

  bool validateEmployment(MatchmakingFormData d) {
    return _require(
          d.employmentStatus != null,
          'لطفاً وضعیت اشتغال را انتخاب کنید',
        ) &&
        (d.employmentStatus == 'unemployed' ||
                d.employmentStatus == 'unemployedSeeking' ||
                d.employmentStatus == 'retired'
            ? true
            : _require(
                (d.jobTitle?.trim().isNotEmpty ?? false),
                'لطفاً عنوان شغل را وارد کنید',
              ) &&
                _require(
                  d.jobCategory != null,
                  'لطفاً دسته‌بندی شغل را انتخاب کنید',
                ));
  }

  bool validateAppearance(MatchmakingFormData d) {
    return _require(d.height != null, 'لطفاً قد را تعیین کنید') &&
        _require(d.weight != null, 'لطفاً وزن را تعیین کنید') &&
        _require(d.skinTone != null, 'لطفاً رنگ پوست را انتخاب کنید') &&
        _require(d.hairColor != null, 'لطفاً رنگ مو را انتخاب کنید') &&
        _require(d.eyeColor != null, 'لطفاً رنگ چشم را انتخاب کنید');
  }

  bool validateReligion(MatchmakingFormData d) {
    return _require(d.religion != null, 'لطفاً دین و مذهب را انتخاب کنید') &&
        (d.religion == 'shia' || d.religion == 'sunni'
            ? _require(
                d.religiosityLevel != null,
                'لطفاً میزان پایبندی مذهبی را انتخاب کنید',
              ) &&
                _require(d.prayerStatus != null, 'لطفاً وضعیت نماز را انتخاب کنید') &&
                _require(d.fastingStatus != null, 'لطفاً وضعیت روزه را انتخاب کنید') &&
                _require(d.khomsPractice != null, 'لطفاً پرداخت خمس و زکات را انتخاب کنید') &&
                _require(
                  d.religiousEvents != null,
                  'لطفاً شرکت در مراسمات مذهبی را انتخاب کنید',
                )
            : true);
  }

  bool validateHealth(MatchmakingFormData d) {
    return _require(d.healthStatus != null, 'لطفاً وضعیت سلامت عمومی را انتخاب کنید') &&
        _require(d.fertilityStatus != null, 'لطفاً وضعیت باروری را انتخاب کنید') &&
        _require(d.majorSurgery != null, 'لطفاً سابقه جراحی را انتخاب کنید') &&
        _require(d.sportActivity != null, 'لطفاً فعالیت ورزشی را انتخاب کنید') &&
        _require(
          d.socialMediaUsage != null,
          'لطفاً مصرف فضای مجازی را انتخاب کنید',
        ) &&
        _require(d.travelFrequency != null, 'لطفاً میزان سفر را انتخاب کنید');
  }

  bool validateFamily(MatchmakingFormData d) {
    return _require(d.ethnicity != null, 'لطفاً قومیت را انتخاب کنید') &&
        _require(d.parentStatus != null, 'لطفاً وضعیت والدین را انتخاب کنید') &&
        _require(d.familyWealth != null, 'لطفاً تمکن مالی خانواده را انتخاب کنید') &&
        _require(d.birthOrder != null, 'لطفاً ترتیب تولد را انتخاب کنید');
  }

  bool validateMarriageAttitude(MatchmakingFormData d) {
    return _require(d.genderRoles != null, 'لطفاً نقش جنسیتی را انتخاب کنید') &&
        _require(d.idealChildren != null, 'لطفاً تعداد فرزندان ایده‌آل را انتخاب کنید');
  }

  bool validateHobbies(MatchmakingFormData d) {
    return _require(d.hobbies.isNotEmpty, 'لطفاً حداقل یک علاقه را انتخاب کنید');
  }

  bool validateMisc(MatchmakingFormData d) {
    return _require(d.migrationPlan != null, 'لطفاً تمایل به مهاجرت را انتخاب کنید') &&
        _require(
          d.mahrMinSekkeh != null,
          'لطفاً حداقل مهریه را تعیین کنید',
        ) &&
        _require(
          d.mahrMaxSekkeh != null,
          'لطفاً حداکثر مهریه را تعیین کنید',
        );
  }

  bool validatePrioritySection(List<String> fields) {
    for (final field in fields) {
      if (!_isPriorityAnswered(field)) {
        setError('لطفاً همه اولویت‌های این بخش را مشخص کنید');
        return false;
      }
    }
    return true;
  }

  bool _isPriorityAnswered(String field) {
    final d = _formData;
    if (d.priorityMultiValues[field]?.isNotEmpty ?? false) return true;
    if ((d.prioritySingleValues[field]?.isNotEmpty ?? false) &&
        d.prioritySingleValues[field] != 'None') {
      return true;
    }
    final numVal = d.priorityNumberValues[field];
    if (numVal != null && numVal != -1) return true;
    final minVal = d.priorityNumberValues['${field}_min'];
    final maxVal = d.priorityNumberValues['${field}_max'];
    if (minVal != null && maxVal != null && (minVal != -1 || maxVal != -1)) {
      return true;
    }
    return false;
  }

  bool get canGoNext {
    final d = _formData;
    switch (_currentMainStep) {
      case 0: // مشخصات فردی
        return d.gender != null &&
            (d.firstName?.trim().isNotEmpty ?? false) &&
            (d.lastName?.trim().isNotEmpty ?? false) &&
            (d.nationalId?.trim().isNotEmpty ?? false) &&
            (d.city?.trim().isNotEmpty ?? false) &&
            (d.phoneNumber?.trim().isNotEmpty ?? false) &&
            d.maritalStatus != null &&
            d.age != null &&
            (d.gender != 'male' || d.militaryStatus != null);
      case 1: // تحصیلات + شغل
        if (_currentSubStep == 0) {
          return d.educationLevel != null &&
              (d.educationField?.trim().isNotEmpty ?? false) &&
              d.educationStatus != null;
        }
        if (d.employmentStatus == null) return false;
        return (d.employmentStatus == 'unemployed' ||
            d.employmentStatus == 'unemployedSeeking' ||
            d.employmentStatus == 'retired')
            ? true
            : ((d.jobTitle?.trim().isNotEmpty ?? false) && d.jobCategory != null);
      case 2: // ظاهر + دینداری + سلامت
        if (_currentSubStep == 0) {
          return d.height != null &&
              d.weight != null &&
              d.skinTone != null &&
              d.hairColor != null &&
              d.eyeColor != null;
        }
        if (_currentSubStep == 1) {
          return d.religion != null &&
              (d.religion == 'shia' || d.religion == 'sunni'
                  ? d.religiosityLevel != null &&
                      d.prayerStatus != null &&
                      d.fastingStatus != null &&
                      d.khomsPractice != null &&
                      d.religiousEvents != null
                  : true);
        }
        return d.healthStatus != null &&
            d.fertilityStatus != null &&
            d.majorSurgery != null &&
            d.sportActivity != null &&
            d.socialMediaUsage != null &&
            d.travelFrequency != null;
      case 3: // خانواده + نگرش + سرگرمی + سایر
        if (_currentSubStep == 0) {
          return d.ethnicity != null &&
              d.parentStatus != null &&
              d.familyWealth != null &&
              d.birthOrder != null;
        }
        if (_currentSubStep == 1) {
          return d.genderRoles != null && d.idealChildren != null;
        }
        if (_currentSubStep == 2) return d.hobbies.isNotEmpty;
        return d.migrationPlan != null &&
            d.mahrMinSekkeh != null &&
            d.mahrMaxSekkeh != null;
      case 4:
        if (_currentSubStep == 0) {
          return PrioritySection.sectionOne.every(_isPriorityAnswered);
        }
        if (_currentSubStep == 1) {
          return PrioritySection.sectionTwo.every(_isPriorityAnswered);
        }
        return true;
      default:
        return true;
    }
  }

  bool _require(bool condition, String message) {
    if (!condition) {
      setError(message);
      return false;
    }
    return true;
  }

  // ==================== Submit ====================

  Future<bool> submitForm() async {
    if (!_formData.isComplete) {
      setError('لطفاً تمام فیلدهای اجباری را تکمیل کنید');
      return false;
    }

    flushDraftSave();
    _isSubmitting = true;
    notifyListeners();

    final apiClient = ApiClient();
    final d = _formData;

    try {
      // مشخصات پایه روی CustomerProfile است (جنسیت/نام/تاریخ تولد…) —
      // جدا از Profile جزئیات؛ بدون این PATCH، شهر/پروفایل ذخیره می‌شود ولی
      // جنسیت و نام روی حساب نمی‌نشیند.
      final mePayload = <String, dynamic>{
        if (d.gender != null) 'gender': d.gender,
        if ((d.firstName?.trim().isNotEmpty ?? false))
          'first_name': d.firstName!.trim(),
        if ((d.lastName?.trim().isNotEmpty ?? false))
          'last_name': d.lastName!.trim(),
        if ((d.nationalId?.trim().isNotEmpty ?? false))
          'national_id': d.nationalId!.trim(),
        if (d.birthDateGregorianIso != null)
          'birth_date': d.birthDateGregorianIso,
        if ((d.homePhone?.trim().isNotEmpty ?? false))
          'home_phone': d.homePhone!.trim(),
        if ((d.address?.trim().isNotEmpty ?? false))
          'address': d.address!.trim(),
        if ((d.phoneNumber?.trim().isNotEmpty ?? false))
          'phone': d.phoneNumber!.trim(),
      };
      if (mePayload.isNotEmpty) {
        final meResp = await apiClient.dio.patch(
          '/customers/me/',
          data: mePayload,
        );
        final meData = meResp.data;
        if (meData is Map && meData['success'] == false) {
          _isSubmitting = false;
          setResponseError(meData);
          return false;
        }
      }

      final profilePayload = d.profileToJson();
      final profileResp = await apiClient.dio.post(
        '/customers/profile/',
        data: profilePayload,
      );
      final profileData = profileResp.data;
      if (profileData is Map && profileData['success'] == false) {
        _isSubmitting = false;
        setResponseError(profileData);
        return false;
      }

      final priorityPayload = d.priorityToJson();
      final priorityResp = await apiClient.dio.post(
        '/customers/priority/',
        data: priorityPayload,
      );
      final priorityData = priorityResp.data;
      if (priorityData is Map && priorityData['success'] == false) {
        _isSubmitting = false;
        setResponseError(priorityData);
        return false;
      }

      // ذخیرهٔ پروفایل/اولویت حتی وقتی گیت کامل‌بودن پرونده را جلو نبرد
      // ۲۰۰ برمی‌گرداند. ثبت نهایی جداست و فقط با جابه‌جایی واقعی مرحله
      // موفق حساب می‌شود.
      _nextRoute = null;
      final completeResp = await apiClient.dio.post('/customers/form/complete/');
      final completeData = completeResp.data;
      if (completeData is Map && completeData['success'] == false) {
        _isSubmitting = false;
        setResponseError(Map<String, dynamic>.from(completeData));
        return false;
      }
      // ResponseInterceptor وقتی success=true باشد همان `data` داخلی را
      // جایگزین بدنه می‌کند؛ پس advanced یا داخل data است یا روی ریشه.
      Map<String, dynamic>? payload;
      if (completeData is Map) {
        final nested = completeData['data'];
        if (nested is Map) {
          payload = Map<String, dynamic>.from(nested);
        } else if (completeData.containsKey('advanced') ||
            completeData.containsKey('form_done') ||
            completeData.containsKey('next_route')) {
          payload = Map<String, dynamic>.from(completeData);
        }
      }
      final advanced = payload != null && payload['advanced'] == true;
      final route = payload?['next_route'];
      if (!advanced) {
        _isSubmitting = false;
        setError('فرم ذخیره شد ولی پرونده به مرحلهٔ بعد نرفت');
        return false;
      }
      _nextRoute = route is String && route.isNotEmpty ? route : null;

      _isSubmitting = false;
      clearError();
      // پس از ثبت موفق، پیش‌نویس محلی همین کاربر حذف شود
      await clearDraft();
      notifyListeners();
      return true;
    } on DioException catch (e) {
      _isSubmitting = false;
      final data = e.response?.data;
      if (data is Map) {
        setResponseError(data);
      } else {
        setError(e is DioException ? e.friendlyMessage : 'خطا در انجام عملیات');
      }
      return false;
    } catch (e) {
      _isSubmitting = false;
      setError('خطا در ارسال فرم');
      notifyListeners();
      return false;
    }
  }

  String? _firstError(dynamic errors) {
    if (errors == null) return null;
    if (errors is String) return errors;
    if (errors is Map) {
      for (final key in errors.keys) {
        // `code` شناسهٔ خطاست، نه پیام کاربر — ترجمه‌اش در جای دیگر انجام می‌شود
        if (key == 'code') continue;
        final v = errors[key];
        if (v is List && v.isNotEmpty) {
          if (CommerceErrorHandler.isMachineCode('${v.first}')) continue;
          return '${_faKey(key)}: ${v.first}';
        }
        if (v is String && !CommerceErrorHandler.isMachineCode(v)) return v;
      }
      return null;
    }
    if (errors is List && errors.isNotEmpty) {
      final v = errors.first;
      if (v is Map) return v.values.first.toString();
      return v.toString();
    }
    return null;
  }

  String _faKey(String key) {
    const map = {
      // ===== مشخصات فردی =====
      'first_name': 'نام',
      'last_name': 'نام خانوادگی',
      'gender': 'جنسیت',
      'birth_date': 'تاریخ تولد',
      'national_id': 'کد ملی',
      'father_name': 'نام پدر',
      'birth_place': 'محل تولد',
      'marital_status': 'وضعیت تأهل',
      'children_count': 'تعداد فرزندان',
      'military_status': 'وضعیت سربازی',
      'exemption_description': 'توضیحات معافیت',
      'province': 'استان',
      'city': 'شهر',
      'neighborhood': 'محله',
      'address': 'آدرس',
      'phone': 'شماره تماس',
      'phone_number': 'شماره تماس',
      'home_phone': 'تلفن منزل',
      // ===== تحصیلات و شغل =====
      'education_level': 'مدرک تحصیلی',
      'education_field': 'رشته تحصیلی',
      'education_group': 'گروه تحصیلی',
      'education_status': 'وضعیت تحصیل',
      'university_name': 'دانشگاه',
      'university_type': 'نوع دانشگاه',
      'further_study': 'تمایل به ادامه تحصیل',
      'employment_status': 'وضعیت اشتغال',
      'job_title': 'عنوان شغل',
      'job_category': 'دسته‌بندی شغل',
      'employment_sector': 'بخش شغلی',
      'employment_type': 'نوع استخدام',
      'work_shift': 'شیفت کاری',
      'work_hours': 'ساعت کاری',
      'income_range': 'محدوده درآمد',
      'car_ownership': 'داشتن خودرو',
      'house_ownership': 'داشتن منزل',
      // ===== ظاهر =====
      'height': 'قد',
      'weight': 'وزن',
      'skin_tone': 'رنگ پوست',
      'hair_color': 'رنگ مو',
      'eye_color': 'رنگ چشم',
      'beauty_procedure': 'عمل زیبایی',
      'beauty_description': 'توضیحات عمل زیبایی',
      // ===== دینداری =====
      'religion': 'دین و مذهب',
      'religiosity_level': 'میزان پایبندی مذهبی',
      'prayer_status': 'وضعیت نماز',
      'fasting_status': 'وضعیت روزه',
      'khoms_practice': 'پرداخت خمس و زکات',
      'religious_events': 'مراسمات مذهبی',
      'hijab_style': 'نوع حجاب',
      'makeup': 'آرایش',
      'music_attitude': 'نگرش به موسیقی',
      'political_orientation': 'جهت‌گیری سیاسی',
      'sex_relationships': 'ارتباط با جنس مخالف',
      'sex_family_relationships': 'ارتباط با جنس مخالف در فامیل',
      'velayat_faqih': 'نگرش به ولایت فقیه',
      // ===== سلامت =====
      'health_status': 'وضعیت سلامت',
      'specific_disease_description': 'توضیحات بیماری خاص',
      'thalassemia_type': 'نوع تالاسمی',
      'disability_description': 'توضیحات نقص عضو',
      'fertility_status': 'وضعیت باروری',
      'major_surgery': 'سابقه جراحی',
      'surgery_description': 'توضیحات جراحی',
      'substance_use': 'مصرف دخانیات و الکل',
      'substance_recovery_description': 'توضیحات ترک اعتیاد',
      'sport_activity': 'فعالیت ورزشی',
      'social_media_usage': 'مصرف فضای مجازی',
      'travel_frequency': 'میزان سفر',
      // ===== خانواده =====
      'ethnicity': 'قومیت',
      'father_origin': 'اصالت پدر',
      'mother_origin': 'اصالت مادر',
      'father_education': 'مدرک تحصیلی پدر',
      'mother_education': 'مدرک تحصیلی مادر',
      'father_job': 'شغل پدر',
      'mother_job': 'شغل مادر',
      'parent_status': 'وضعیت والدین',
      'brother_count': 'تعداد برادران',
      'sister_count': 'تعداد خواهران',
      'birth_order': 'ترتیب تولد',
      'family_wealth': 'تمکن مالی خانواده',
      'religious_family': 'اعتقادات خانواده',
      'divorce_in_family': 'طلاق در خانواده',
      'family_substance_use': 'مصرف دخانیات در خانواده',
      'family_substance_recovery_description': 'توضیحات ترک اعتیاد خانواده',
      // ===== نگرش به زندگی =====
      'gender_roles': 'نقش جنسیتی',
      'housework_division': 'تقسیم کار خانگی',
      'decision_making': 'تصمیم‌گیری',
      'inlaw_relation': 'رابطه با خانواده همسر',
      'residence_preference': 'اولویت محل سکونت',
      'living_with_inlaws': 'زندگی با خانواده همسر',
      'ideal_children': 'تعداد فرزندان ایده‌آل',
      // ===== سرگرمی =====
      'hobbies': 'علایق و سرگرمی‌ها',
      'hobby_other': 'سایر علایق',
      // ===== سایر =====
      'people_say': 'مردم چه می‌گویند',
      'migration_plan': 'تمایل به مهاجرت',
      'emergency_relocation': 'نقل مکان در ضرورت',
      'wedding_dowry': 'تأمین مالی جهیزیه',
      'mahr_min_sekkeh': 'حداقل مهریه',
      'mahr_max_sekkeh': 'حداکثر مهریه',
      'ceremony_notes': 'توضیحات مراسم',
      // ===== اولویت‌ها (همسر) =====
      'age_diff_min': 'حداقل اختلاف سنی',
      'age_diff_max': 'حداکثر اختلاف سنی',
      'age_diff': 'بازه اختلاف سنی',
      'age_diff_importance': 'اهمیت اختلاف سنی',
      'spouse_history': 'سابقه ازدواج همسر',
      'spouse_history_importance': 'اهمیت سابقه ازدواج همسر',
      'spouse_location': 'محل سکونت همسر',
      'spouse_location_importance': 'اهمیت محل سکونت همسر',
      'education_min': 'حداقل مدرک تحصیلی',
      'education_min_importance': 'اهمیت حداقل مدرک تحصیلی',
      'education_hawza_accept': 'تحصیلات حوزوی',
      'education_hawza_importance': 'اهمیت تحصیلات حوزوی',
      'spouse_employment': 'وضعیت اشتغال همسر',
      'spouse_employment_importance': 'اهمیت اشتغال همسر',
      'job_not_acceptable': 'دسته‌بندی شغلی غیرقابل قبول',
      'job_not_acceptable_importance': 'اهمیت شغل غیرقابل قبول',
      'job_location_acceptable': 'محل کار',
      'job_location_importance': 'اهمیت محل کار',
      'job_shift_acceptable': 'شیفت کاری',
      'job_shift_importance': 'اهمیت شیفت کاری',
      'job_hours_acceptable': 'ساعت کاری روزانه',
      'job_hours_importance': 'اهمیت ساعت کاری',
      'job_gender_acceptable': 'جنسیت همکاران',
      'job_gender_importance': 'اهمیت جنسیت همکاران',
      'income_min': 'حداقل درآمد ماهانه',
      'income': 'حداقل درآمد ماهانه',
      'income_importance': 'اهمیت درآمد',
      'housing_owner': 'وضعیت مسکن',
      'housing_importance': 'اهمیت مسکن',
      'car_owner': 'داشتن خودرو',
      'car_importance': 'اهمیت داشتن خودرو',
      'height_min': 'حداقل قد',
      'height_max': 'حداکثر قد',
      'height_importance': 'اهمیت قد',
      'weight_min': 'حداقل وزن',
      'weight_max': 'حداکثر وزن',
      'weight_importance': 'اهمیت وزن',
      'skin_acceptable': 'رنگ پوست',
      'skin_importance': 'اهمیت رنگ پوست',
      'hair_acceptable': 'رنگ مو',
      'hair_importance': 'اهمیت رنگ مو',
      'eye_acceptable': 'رنگ چشم',
      'eye_importance': 'اهمیت رنگ چشم',
      'beauty_not_done': 'عمل‌های زیبایی',
      'beauty_importance': 'اهمیت عمل زیبایی',
      'religion_acceptable': 'دین و مذهب همسر',
      'religion_importance': 'اهمیت دین و مذهب',
      'religiosity_preferred': 'میزان پایبندی مذهبی همسر',
      'religiosity_importance': 'اهمیت پایبندی مذهبی',
      'prayer_preferred': 'وضعیت نماز همسر',
      'prayer_importance': 'اهمیت وضعیت نماز',
      'fasting_preferred': 'وضعیت روزه همسر',
      'fasting_importance': 'اهمیت وضعیت روزه',
      'khoms_preferred': 'خمس و زکات همسر',
      'khoms_importance': 'اهمیت خمس و زکات',
      'ceremonies_preferred': 'مراسمات مذهبی همسر',
      'ceremonies_importance': 'اهمیت مراسمات مذهبی',
      'hijab_acceptable': 'نوع پوشش همسر',
      'hijab_importance': 'اهمیت نوع پوشش',
      'makeup_acceptable': 'آرایش همسر',
      'makeup_importance': 'اهمیت آرایش',
      'sex_attitude_preferred': 'ارتباط با جنس مخالف',
      'sex_attitude_importance': 'اهمیت ارتباط با جنس مخالف',
      'sex_family_preferred': 'ارتباط با جنس مخالف در فامیل',
      'sex_family_importance': 'اهمیت ارتباط در فامیل',
      'music_acceptable': 'نگرش به موسیقی',
      'music_importance': 'اهمیت نگرش به موسیقی',
      'velayat_preferred': 'نگرش به ولایت فقیه',
      'velayat_importance': 'اهمیت نگرش به ولایت فقیه',
      'political_acceptable': 'جهت‌گیری سیاسی',
      'political_importance': 'اهمیت جهت‌گیری سیاسی',
      'political_events_acceptable': 'مناسبت‌های سیاسی',
      'political_events_importance': 'اهمیت مناسبت‌های سیاسی',
      'disability_preferred': 'معلولیت',
      'disability_importance': 'اهمیت معلولیت',
      'fertility_preferred': 'باروری',
      'fertility_importance': 'اهمیت باروری',
      'substance_acceptable': 'مصرف دخانیات و الکل همسر',
      'substance_importance': 'اهمیت مصرف دخانیات',
      'social_media_acceptable': 'مصرف فضای مجازی همسر',
      'social_media_importance': 'اهمیت مصرف فضای مجازی',
      'travel_preferred': 'میزان سفر همسر',
      'travel_importance': 'اهمیت میزان سفر',
      'ethnicity_not_acceptable': 'قومیت‌های غیرقابل قبول',
      'ethnicity_importance': 'اهمیت قومیت',
      'family_religious_preferred': 'اعتقادات خانواده همسر',
      'family_religious_importance': 'اهمیت اعتقادات خانواده',
      'family_divorce_acceptable': 'سابقه طلاق در خانواده همسر',
      'family_divorce_importance': 'اهمیت سابقه طلاق',
      'family_substance_acceptable': 'مصرف دخانیات در خانواده همسر',
      'family_substance_importance': 'اهمیت مصرف دخانیات خانواده',
      'family_wealth_preferred': 'تمکن مالی خانواده همسر',
      'family_wealth_importance': 'اهمیت تمکن مالی خانواده',
      'family_size_preferred': 'جمعیت خانواده همسر',
      'family_size_importance': 'اهمیت جمعیت خانواده',
      'extra_data': 'توضیحات',
      'user': 'کاربر',
      'detail': 'خطا',
      'non_field_errors': 'خطا در فرم',
    };
    return map[key] ?? key;
  }

  void resetForm() {
    _formData = MatchmakingFormData();
    _currentMainStep = 0;
    _currentSubStep = 0;
    _isSubmitting = false;
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    flushDraftSave();
    _draftSaveTimer?.cancel();
    _draftSaveTimer = null;
    super.dispose();
  }
}

/// فیلدهای هر بخش از اولویت‌ها برای اعتبارسنجی
class PrioritySection {
  static List<String> get sectionOne =>
      PriorityData.sectionOneGroups.map((g) => g.field).toList();

  static List<String> get sectionTwo =>
      PriorityData.sectionTwoGroups.map((g) => g.field).toList();
}