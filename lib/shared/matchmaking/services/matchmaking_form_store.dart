// lib/app/services/matchmaking_form_store.dart
//
// ذخیره موقت فرم در SharedPreferences تا وسط پر کردن قطع نشود
// (بدون سیو در سرور — فقط ماندگاری محلی)

import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_form_model.dart';

class MatchmakingFormStore {
  /// کلیدهای قدیمیِ بدون صاحب. این پیش‌نویس به هر کسی که بعداً وارد می‌شد
  /// نشان داده می‌شد؛ دیگر خوانده نمی‌شود و در اولین دسترسی پاک می‌شود.
  static const _legacyDraft = 'matchmaking_form_draft';
  static const _legacyStep = 'matchmaking_form_last_step';

  static String _draftKey(String ownerId) => 'matchmaking_form_draft__$ownerId';
  static String _stepKey(String ownerId) => 'matchmaking_form_step__$ownerId';

  /// پیش‌نویس بدون صاحب را دور می‌ریزد تا به کاربر بعدی نچسبد.
  static Future<void> discardUnscoped() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_legacyDraft);
      await prefs.remove(_legacyStep);
    } catch (_) {}
  }

  /// ذخیره فرم به صورت JSON، فقط برای همین کاربر.
  static Future<void> save(String ownerId, MatchmakingFormData d) async {
    if (ownerId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_legacyDraft);
      await prefs.remove(_legacyStep);
      await prefs.setString(_draftKey(ownerId), jsonEncode(_toJson(d)));
    } catch (_) {}
  }

  /// ذخیره آخرین استپ برای برگشت همان کاربر به همان‌جا بعد از خروج.
  static Future<void> saveStep(String ownerId, int step) async {
    if (ownerId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_legacyStep);
      await prefs.setInt(_stepKey(ownerId), step);
    } catch (_) {}
  }

  /// بازیابی آخرین استپ همین کاربر (پیش‌فرض ۰).
  static Future<int> loadStep(String ownerId) async {
    if (ownerId.isEmpty) return 0;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_legacyStep);
      return prefs.getInt(_stepKey(ownerId)) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// پاک کردن پیش‌نویس همین کاربر بعد از ثبت موفق.
  static Future<void> clear(String ownerId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_legacyDraft);
      await prefs.remove(_legacyStep);
      if (ownerId.isEmpty) return;
      await prefs.remove(_draftKey(ownerId));
      await prefs.remove(_stepKey(ownerId));
    } catch (_) {}
  }

  /// بازیابی پیش‌نویس همین کاربر. پیش‌نویس کاربر دیگر برنمی‌گردد.
  static Future<MatchmakingFormData?> load(String ownerId) async {
    if (ownerId.isEmpty) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_legacyDraft);
      final raw = prefs.getString(_draftKey(ownerId));
      if (raw == null || raw.isEmpty) return null;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return _fromJson(map);
    } catch (_) {
      return null;
    }
  }

  static Map<String, dynamic> _toJson(MatchmakingFormData d) {
    return {
      'gender': d.gender,
      'firstName': d.firstName,
      'lastName': d.lastName,
      'nationalId': d.nationalId,
      'age': d.age,
      'birthYear': d.birthYear,
      'birthMonth': d.birthMonth,
      'birthDay': d.birthDay,
      'birthPlace': d.birthPlace,
      'fatherName': d.fatherName,
      'province': d.province,
      'city': d.city,
      'neighborhood': d.neighborhood,
      'address': d.address,
      'phoneNumber': d.phoneNumber,
      'homePhone': d.homePhone,
      'maritalStatus': d.maritalStatus,
      'childrenCount': d.childrenCount,
      'militaryStatus': d.militaryStatus,
      'exemptionDescription': d.exemptionDescription,
      'educationLevel': d.educationLevel,
      'educationField': d.educationField,
      'educationGroup': d.educationGroup,
      'educationStatus': d.educationStatus,
      'universityName': d.universityName,
      'universityType': d.universityType,
      'furtherStudy': d.furtherStudy,
      'employmentStatus': d.employmentStatus,
      'jobTitle': d.jobTitle,
      'jobCategory': d.jobCategory,
      'employmentSector': d.employmentSector,
      'employmentType': d.employmentType,
      'workLocation': d.workLocation,
      'workShift': d.workShift,
      'workHours': d.workHours,
      'workplaceGender': d.workplaceGender,
      'incomeRange': d.incomeRange,
      'carOwnership': d.carOwnership,
      'houseOwnership': d.houseOwnership,
      'height': d.height,
      'weight': d.weight,
      'skinTone': d.skinTone,
      'hairColor': d.hairColor,
      'eyeColor': d.eyeColor,
      'beautyProcedure': d.beautyProcedure,
      'beautyDescription': d.beautyDescription,
      'religion': d.religion,
      'religiosityLevel': d.religiosityLevel,
      'prayerStatus': d.prayerStatus,
      'fastingStatus': d.fastingStatus,
      'khomsPractice': d.khomsPractice,
      'religiousEvents': d.religiousEvents,
      'hijabStyle': d.hijabStyle,
      'menDress': d.menDress,
      'makeup': d.makeup,
      'sexRelationships': d.sexRelationships,
      'sexFamilyRelationships': d.sexFamilyRelationships,
      'musicAttitude': d.musicAttitude,
      'velayatFaqih': d.velayatFaqih,
      'politicalOrientation': d.politicalOrientation,
      'politicalOrientationOther': d.politicalOrientationOther,
      'politicalEvents': d.politicalEvents,
      'religionOther': d.religionOther,
      'ethnicityOther': d.ethnicityOther,
      'healthStatus': d.healthStatus,
      'specificDiseaseDescription': d.specificDiseaseDescription,
      'disabilityDescription': d.disabilityDescription,
      'thalassemiaType': d.thalassemiaType,
      'fertilityStatus': d.fertilityStatus,
      'majorSurgery': d.majorSurgery,
      'surgeryDescription': d.surgeryDescription,
      'substanceUse': d.substanceUse,
      'substanceRecoveryDescription': d.substanceRecoveryDescription,
      'sportActivity': d.sportActivity,
      'socialMediaUsage': d.socialMediaUsage,
      'socialMediaPlatforms': d.socialMediaPlatforms,
      'travelFrequency': d.travelFrequency,
      'ethnicity': d.ethnicity,
      'fatherOrigin': d.fatherOrigin,
      'motherOrigin': d.motherOrigin,
      'fatherEducation': d.fatherEducation,
      'motherEducation': d.motherEducation,
      'fatherJob': d.fatherJob,
      'motherJob': d.motherJob,
      'parentStatus': d.parentStatus,
      'brotherCount': d.brotherCount,
      'sisterCount': d.sisterCount,
      'birthOrder': d.birthOrder,
      'familyProvince': d.familyProvince,
      'familyCity': d.familyCity,
      'familyNeighborhood': d.familyNeighborhood,
      'familyWealth': d.familyWealth,
      'religiousFamily': d.religiousFamily,
      'divorceInFamily': d.divorceInFamily,
      'familySubstanceUse': d.familySubstanceUse,
      'familySubstanceRecoveryDescription':
          d.familySubstanceRecoveryDescription,
      'genderRoles': d.genderRoles,
      'houseworkDivision': d.houseworkDivision,
      'decisionMaking': d.decisionMaking,
      'inlawRelation': d.inlawRelation,
      'residencePreference': d.residencePreference,
      'livingWithInlaws': d.livingWithInlaws,
      'idealChildren': d.idealChildren,
      'hobbies': d.hobbies,
      'hobbyOther': d.hobbyOther,
      'peopleSay': d.peopleSay,
      'migrationPlan': d.migrationPlan,
      'emergencyRelocation': d.emergencyRelocation,
      'weddingDowry': d.weddingDowry,
      'mahrMinSekkeh': d.mahrMinSekkeh,
      'mahrMaxSekkeh': d.mahrMaxSekkeh,
      'ceremonyNotes': d.ceremonyNotes,
      'extraData': d.extraData,
      'selfIntro': d.selfIntro,
      'partnerExpectations': d.partnerExpectations,
      'priorityMultiValues': d.priorityMultiValues,
      'prioritySingleValues': d.prioritySingleValues,
      'priorityNumberValues': d.priorityNumberValues,
      'priorityImportances': d.priorityImportances,
    };
  }

  static MatchmakingFormData _fromJson(Map<String, dynamic> m) {
    final d = MatchmakingFormData();
    d.gender = m['gender'] as String?;
    d.firstName = m['firstName'] as String?;
    d.lastName = m['lastName'] as String?;
    d.nationalId = m['nationalId'] as String?;
    d.age = m['age'] as int?;
    d.birthYear = m['birthYear'] as int?;
    d.birthMonth = m['birthMonth'] as int?;
    d.birthDay = m['birthDay'] as int?;
    d.birthPlace = m['birthPlace'] as String?;
    d.fatherName = m['fatherName'] as String?;
    d.province = m['province'] as String?;
    d.city = m['city'] as String?;
    d.neighborhood = m['neighborhood'] as String?;
    d.address = m['address'] as String?;
    d.phoneNumber = m['phoneNumber'] as String?;
    d.homePhone = m['homePhone'] as String?;
    d.maritalStatus = m['maritalStatus'] as String?;
    d.childrenCount = m['childrenCount'] as String?;
    d.militaryStatus = m['militaryStatus'] as String?;
    d.exemptionDescription = m['exemptionDescription'] as String?;
    d.educationLevel = m['educationLevel'] as String?;
    d.educationField = m['educationField'] as String?;
    d.educationGroup = m['educationGroup'] as String?;
    d.educationStatus = m['educationStatus'] as String?;
    d.universityName = m['universityName'] as String?;
    d.universityType = m['universityType'] as String?;
    d.furtherStudy = m['furtherStudy'] as String?;
    d.employmentStatus = m['employmentStatus'] as String?;
    d.jobTitle = m['jobTitle'] as String?;
    d.jobCategory = m['jobCategory'] as String?;
    d.employmentSector = m['employmentSector'] as String?;
    d.employmentType = m['employmentType'] as String?;
    d.workLocation = m['workLocation'] as String?;
    d.workShift = m['workShift'] as String?;
    d.workHours = m['workHours'] as String?;
    d.workplaceGender = m['workplaceGender'] as String?;
    d.incomeRange = m['incomeRange'] as String?;
    d.carOwnership = m['carOwnership'] as String?;
    d.houseOwnership = m['houseOwnership'] as String?;
    d.height = m['height'] as int?;
    d.weight = m['weight'] as int?;
    d.skinTone = m['skinTone'] as String?;
    d.hairColor = m['hairColor'] as String?;
    d.eyeColor = m['eyeColor'] as String?;
    d.beautyProcedure = m['beautyProcedure'] as String?;
    d.beautyDescription = m['beautyDescription'] as String?;
    d.religion = m['religion'] as String?;
    d.religiosityLevel = m['religiosityLevel'] as String?;
    d.prayerStatus = m['prayerStatus'] as String?;
    d.fastingStatus = m['fastingStatus'] as String?;
    d.khomsPractice = m['khomsPractice'] as String?;
    d.religiousEvents = m['religiousEvents'] as String?;
    d.hijabStyle = m['hijabStyle'] as String?;
    d.menDress = (m['menDress'] as List?)?.cast<String>() ?? [];
    d.makeup = m['makeup'] as String?;
    d.sexRelationships = m['sexRelationships'] as String?;
    d.sexFamilyRelationships = m['sexFamilyRelationships'] as String?;
    d.musicAttitude = m['musicAttitude'] as String?;
    d.velayatFaqih = m['velayatFaqih'] as String?;
    d.politicalOrientation = m['politicalOrientation'] as String?;
    d.politicalOrientationOther = m['politicalOrientationOther'] as String?;
    d.politicalEvents = m['politicalEvents'] as String?;
    d.religionOther = m['religionOther'] as String?;
    d.ethnicityOther = m['ethnicityOther'] as String?;
    d.healthStatus = (m['healthStatus'] as List?)?.cast<String>() ?? [];
    d.specificDiseaseDescription = m['specificDiseaseDescription'] as String?;
    d.disabilityDescription = m['disabilityDescription'] as String?;
    d.thalassemiaType = m['thalassemiaType'] as String?;
    d.fertilityStatus = m['fertilityStatus'] as String?;
    d.majorSurgery = m['majorSurgery'] as String?;
    d.surgeryDescription = m['surgeryDescription'] as String?;
    d.substanceUse = (m['substanceUse'] as List?)?.cast<String>() ?? [];
    d.substanceRecoveryDescription =
        m['substanceRecoveryDescription'] as String?;
    d.sportActivity = m['sportActivity'] as String?;
    d.socialMediaUsage = m['socialMediaUsage'] as String?;
    d.socialMediaPlatforms =
        (m['socialMediaPlatforms'] as List?)?.cast<String>() ?? [];
    d.travelFrequency = m['travelFrequency'] as String?;
    d.ethnicity = m['ethnicity'] as String?;
    d.fatherOrigin = m['fatherOrigin'] as String?;
    d.motherOrigin = m['motherOrigin'] as String?;
    d.fatherEducation = m['fatherEducation'] as String?;
    d.motherEducation = m['motherEducation'] as String?;
    d.fatherJob = m['fatherJob'] as String?;
    d.motherJob = m['motherJob'] as String?;
    d.parentStatus = m['parentStatus'] as String?;
    d.brotherCount = m['brotherCount'] as int?;
    d.sisterCount = m['sisterCount'] as int?;
    d.birthOrder = m['birthOrder'] as String?;
    d.familyProvince = m['familyProvince'] as String?;
    d.familyCity = m['familyCity'] as String?;
    d.familyNeighborhood = m['familyNeighborhood'] as String?;
    d.familyWealth = m['familyWealth'] as String?;
    d.religiousFamily = m['religiousFamily'] as String?;
    d.divorceInFamily = m['divorceInFamily'] as String?;
    d.familySubstanceUse =
        (m['familySubstanceUse'] as List?)?.cast<String>() ?? [];
    d.familySubstanceRecoveryDescription =
        m['familySubstanceRecoveryDescription'] as String?;
    d.genderRoles = m['genderRoles'] as String?;
    d.houseworkDivision = m['houseworkDivision'] as String?;
    d.decisionMaking = m['decisionMaking'] as String?;
    d.inlawRelation = m['inlawRelation'] as String?;
    d.residencePreference = m['residencePreference'] as String?;
    d.livingWithInlaws = m['livingWithInlaws'] as String?;
    d.idealChildren = m['idealChildren'] as String?;
    d.hobbies = (m['hobbies'] as List?)?.cast<String>() ?? [];
    d.hobbyOther = m['hobbyOther'] as String?;
    d.peopleSay = (m['peopleSay'] as List?)?.cast<String>() ?? [];
    d.migrationPlan = m['migrationPlan'] as String?;
    d.emergencyRelocation = m['emergencyRelocation'] as String?;
    d.weddingDowry = m['weddingDowry'] as String?;
    d.mahrMinSekkeh = m['mahrMinSekkeh'] as int?;
    d.mahrMaxSekkeh = m['mahrMaxSekkeh'] as int?;
    d.ceremonyNotes = m['ceremonyNotes'] as String?;
    d.extraData =
        (m['extraData'] as Map?)?.cast<String, dynamic>() ?? {};
    d.selfIntro = m['selfIntro'] as String?;
    d.partnerExpectations = m['partnerExpectations'] as String?;
    d.priorityMultiValues = (m['priorityMultiValues'] as Map?)
            ?.map((k, v) => MapEntry(k as String, (v as List).cast<String>())) ??
        {};
    d.prioritySingleValues = (m['prioritySingleValues'] as Map?)
            ?.map((k, v) => MapEntry(k as String, v as String)) ??
        {};
    d.priorityNumberValues = (m['priorityNumberValues'] as Map?)
            ?.map((k, v) => MapEntry(k as String, v as int)) ??
        {};
    d.priorityImportances = (m['priorityImportances'] as Map?)
            ?.map((k, v) => MapEntry(k as String, v as String)) ??
        {};
    return d;
  }
}