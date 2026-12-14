// lib/app/models/matchmaking/counselor_assessment_model.dart

import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

import 'package:smart_admin_app/shared/_host/app/models/user_simple_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/customer_profile_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_case_model.dart';

part 'counselor_assessment_model.g.dart';

@JsonSerializable()
class CounselorAssessmentModel extends Equatable {
  final int id;
  final int userId;
  final CustomerProfileModel? user;
  final int? caseId;
  final MatchmakingCaseModel? caseData;

  // ===== بخش ۱: سابقه تخصصی =====
  final String? specialistHistory;

  // ===== بخش ۲: اختلالات =====
  final List<String>? personalityDisorders;
  final List<String>? anxietyDisorders;
  final List<String>? moodDisorders;
  final List<String>? psychosisDisorders;

  // ===== بخش ۳: ویژگی‌های فردی =====
  final String? perfectionism;
  final String? identityFormation;
  final String? intellectualMaturity;
  final String? socialMaturity;
  final String? independentPersonality;
  final String? angerIntensity;
  final String? responsibility;
  final String? sexualNeedLevel;
  final String? otherTraits;
  final String? otherTraitsDetail;

  // ===== بخش ۴: ریسک‌های رفتاری =====
  final List<String>? behavioralRisks;

  // ===== بخش ۵: شاخص‌های سازگاری =====
  final String? attachmentStyle;
  final String? communicationSkill;
  final String? conflictResolution;
  final String? flexibility;
  final String? emotionManagement;
  final String? decisionMakingLevel;

  // ===== بخش ۶: چالش‌های آینده =====
  final List<String>? futureChallenges;

  // ===== بخش ۷: وضعیت متقاضی =====
  final String? applicantStatus;

  // ===== بخش ۸: کارگاه‌ها =====
  final List<Map<String, String>>? requiredWorkshops;

  // ===== بخش ۹: یادداشت‌ها =====
  final String? counselorNotes;
  final String? note;
  final UserSimpleModel? completedBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const CounselorAssessmentModel({
    required this.id,
    required this.userId,
    this.user,
    this.caseId,
    this.caseData,
    this.specialistHistory,
    this.personalityDisorders,
    this.anxietyDisorders,
    this.moodDisorders,
    this.psychosisDisorders,
    this.perfectionism,
    this.identityFormation,
    this.intellectualMaturity,
    this.socialMaturity,
    this.independentPersonality,
    this.angerIntensity,
    this.responsibility,
    this.sexualNeedLevel,
    this.otherTraits,
    this.otherTraitsDetail,
    this.behavioralRisks,
    this.attachmentStyle,
    this.communicationSkill,
    this.conflictResolution,
    this.flexibility,
    this.emotionManagement,
    this.decisionMakingLevel,
    this.futureChallenges,
    this.applicantStatus,
    this.requiredWorkshops,
    this.counselorNotes,
    this.note,
    this.completedBy,
    this.createdAt,
    this.updatedAt,
  });

  factory CounselorAssessmentModel.empty() {
    return CounselorAssessmentModel(id: 0, userId: 0);
  }

  factory CounselorAssessmentModel.fromJson(Map<String, dynamic> json) {
    List<String>? parseStringList(dynamic value) {
      if (value == null) return null;
      if (value is List) return value.map((e) => e.toString()).toList();
      return null;
    }

    DateTime? parseDate(dynamic value) {
      if (value == null) return null;
      return DateTime.tryParse(value.toString());
    }

    final userValue = json['user'];
    CustomerProfileModel? user;
    if (userValue is Map<String, dynamic>) {
      user = CustomerProfileModel.fromJson(userValue);
    }

    final caseValue = json['caseData'] ?? json['case_data'];
    MatchmakingCaseModel? caseData;
    if (caseValue is Map<String, dynamic>) {
      caseData = MatchmakingCaseModel.fromJson(caseValue);
    }

    final completedByValue = json['completedBy'] ?? json['completed_by'];
    UserSimpleModel? completedBy;
    if (completedByValue is Map<String, dynamic>) {
      completedBy = UserSimpleModel.fromJson(completedByValue);
    }

    final requiredWorkshopsValue =
        json['requiredWorkshops'] ?? json['required_workshops'];
    final requiredWorkshops =
        requiredWorkshopsValue is List<dynamic>
        ? requiredWorkshopsValue
            .whereType<Map>()
            .map((e) => Map<String, String>.from(
                  e.map((k, v) => MapEntry('$k', '$v')),
                ))
            .toList()
            : null;

    return CounselorAssessmentModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      userId: (json['userId'] as num?)?.toInt() ??
          (userValue is num ? userValue.toInt() : 0),
      user: user,
      caseId: (json['caseId'] as num?)?.toInt() ??
          (json['case'] is num ? (json['case'] as num).toInt() : null),
      caseData: caseData,
      specialistHistory: json['specialistHistory'] as String? ??
          json['specialist_history'] as String?,
      personalityDisorders: parseStringList(
        json['personalityDisorders'] ?? json['personality_disorders'],
      ),
      anxietyDisorders: parseStringList(
        json['anxietyDisorders'] ?? json['anxiety_disorders'],
      ),
      moodDisorders: parseStringList(
        json['moodDisorders'] ?? json['mood_disorders'],
      ),
      psychosisDisorders: parseStringList(
        json['psychosisDisorders'] ?? json['psychosis_disorders'],
      ),
      perfectionism: json['perfectionism'] as String?,
      identityFormation: json['identityFormation'] as String? ??
          json['identity_formation'] as String?,
      intellectualMaturity: json['intellectualMaturity'] as String? ??
          json['intellectual_maturity'] as String?,
      socialMaturity: json['socialMaturity'] as String? ??
          json['social_maturity'] as String?,
      independentPersonality: json['independentPersonality'] as String? ??
          json['independent_personality'] as String?,
      angerIntensity: json['angerIntensity'] as String? ??
          json['anger_intensity'] as String?,
      responsibility: json['responsibility'] as String?,
      sexualNeedLevel: json['sexualNeedLevel'] as String? ??
          json['sexual_need_level'] as String?,
      otherTraits: json['otherTraits'] as String? ??
          json['other_traits'] as String?,
      otherTraitsDetail: json['otherTraitsDetail'] as String? ??
          json['other_traits_detail'] as String?,
      behavioralRisks: parseStringList(
        json['behavioralRisks'] ?? json['behavioral_risks'],
      ),
      attachmentStyle: json['attachmentStyle'] as String? ??
          json['attachment_style'] as String?,
      communicationSkill: json['communicationSkill'] as String? ??
          json['communication_skill'] as String?,
      conflictResolution: json['conflictResolution'] as String? ??
          json['conflict_resolution'] as String?,
      flexibility: json['flexibility'] as String?,
      emotionManagement: json['emotionManagement'] as String? ??
          json['emotion_management'] as String?,
      decisionMakingLevel: json['decisionMakingLevel'] as String? ??
          json['decision_making_level'] as String?,
      futureChallenges: parseStringList(
        json['futureChallenges'] ?? json['future_challenges'],
      ),
      applicantStatus: json['applicantStatus'] as String? ??
          json['applicant_status'] as String?,
      requiredWorkshops: requiredWorkshops,
      counselorNotes: json['counselorNotes'] as String? ??
          json['counselor_notes'] as String?,
      note: json['note'] as String?,
      completedBy: completedBy,
      createdAt: parseDate(json['createdAt'] ?? json['created_at']),
      updatedAt: parseDate(json['updatedAt'] ?? json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() => _$CounselorAssessmentModelToJson(this);

  @override
  List<Object?> get props => [id, userId, caseId];

  // ============================================================
  // 📌 Helper برای نمایش
  // ============================================================

  bool get isComplete {
    return applicantStatus != null &&
        applicantStatus!.isNotEmpty &&
        attachmentStyle != null &&
        communicationSkill != null;
  }

  String get specialistHistoryLabel {
    final map = {
      'never': 'هیچ‌وقت',
      'individualFamilyCounseling': 'مشاوره فردی و خانوادگی',
      'clinicalCounseling': 'مشاوره بالینی و تحت درمان غیر دارویی',
      'psychiatrist': 'روانپزشک و تحت درمان دارویی',
    };
    return map[specialistHistory] ?? specialistHistory ?? '—';
  }

  String get perfectionismLabel {
    switch (perfectionism) {
      case 'yes':
        return 'بله، کمال‌گرا است';
      case 'no':
        return 'خیر، کمال‌گرا نیست';
      default:
        return '—';
    }
  }

  String get identityFormationLabel {
    final map = {
      'formed': 'هویت شکل‌گرفته و پایدار',
      'forming': 'در حال شکل‌گیری',
      'confused': 'آشفتگی هویتی',
    };
    return map[identityFormation] ?? identityFormation ?? '—';
  }

  String get intellectualMaturityLabel {
    final map = {
      'mature': 'بلوغ فکری و شناختی کامل',
      'semiMature': 'نسبتاً بالغ',
      'immature': 'نابالغ',
    };
    return map[intellectualMaturity] ?? intellectualMaturity ?? '—';
  }

  String get socialMaturityLabel {
    final map = {
      'mature': 'بلوغ اجتماعی کامل',
      'semiMature': 'نسبتاً بالغ',
      'immature': 'نابالغ',
    };
    return map[socialMaturity] ?? socialMaturity ?? '—';
  }

  String get independentPersonalityLabel {
    final map = {
      'independent': 'کاملاً مستقل',
      'semiIndependent': 'نسبتاً مستقل',
      'dependent': 'وابسته',
    };
    return map[independentPersonality] ?? independentPersonality ?? '—';
  }

  String get angerIntensityLabel {
    final map = {
      'calm': 'آرام و خونسرد',
      'low': 'خشم کم و کنترل‌شده',
      'moderate': 'خشم متوسط',
      'high': 'خشم شدید و سریع',
    };
    return map[angerIntensity] ?? angerIntensity ?? '—';
  }

  String get responsibilityLabel {
    final map = {
      'high': 'مسئولیت‌پذیر',
      'moderate': 'نسبتاً مسئولیت‌پذیر',
      'low': 'کم‌مسئولیت',
    };
    return map[responsibility] ?? responsibility ?? '—';
  }

  String get sexualNeedLevelLabel {
    final map = {
      'veryHigh': 'بسیار بالا',
      'high': 'بالا',
      'moderate': 'متوسط',
      'low': 'کم',
    };
    return map[sexualNeedLevel] ?? sexualNeedLevel ?? '—';
  }

  String get attachmentStyleLabel {
    final map = {
      'secure': 'ایمن',
      'avoidant': 'اجتنابی',
      'anxious': 'دوسوگرا',
      'disorganized': 'آشفته',
    };
    return map[attachmentStyle] ?? attachmentStyle ?? '—';
  }

  String get communicationSkillLabel {
    final map = {
      'poor': 'ضعیف',
      'average': 'متوسط',
      'good': 'خوب',
      'excellent': 'عالی',
    };
    return map[communicationSkill] ?? communicationSkill ?? '—';
  }

  String get conflictResolutionLabel {
    final map = {
      'poor': 'ضعیف',
      'average': 'متوسط',
      'good': 'خوب',
      'excellent': 'عالی',
    };
    return map[conflictResolution] ?? conflictResolution ?? '—';
  }

  String get flexibilityLabel {
    final map = {'low': 'کم', 'moderate': 'متوسط', 'high': 'زیاد'};
    return map[flexibility] ?? flexibility ?? '—';
  }

  String get emotionManagementLabel {
    final map = {
      'poor': 'ضعیف',
      'average': 'متوسط',
      'good': 'خوب',
      'excellent': 'عالی',
    };
    return map[emotionManagement] ?? emotionManagement ?? '—';
  }

  String get decisionMakingLevelLabel {
    final map = {
      'poor': 'ضعیف',
      'average': 'متوسط',
      'good': 'خوب',
      'excellent': 'عالی',
    };
    return map[decisionMakingLevel] ?? decisionMakingLevel ?? '—';
  }

  String get applicantStatusLabel {
    final map = {
      'clearForSearch': 'سرچ و معرفی بلا مانع است',
      'conditionalSearch': 'سرچ و معرفی مشروط به نظارت گام‌به‌گام',
      'needMoreCounseling': 'نیاز به ادامه روند مشاوره دارد',
      'referToClinical': 'نیازمند ارجاع به مشاور بالینی است',
      'conditionalWithLetter':
          'سرچ مشروط به آوردن نامه تأیید روانشناس/روانپزشک',
      'conditionalWithWorkshop': 'سرچ مشروط به گذراندن کارگاه است',
      'conditionalWithCourseExam': 'سرچ مشروط به گذراندن دوره یا آزمون است',
      'notPossible': 'امکان معرفی وجود ندارد',
      'specialConditions': 'دارای شرایط ویژه است',
    };
    return map[applicantStatus] ?? applicantStatus ?? '—';
  }

  List<String> get personalityDisorderLabels {
    final map = {
      'paranoid': 'پارانویید',
      'narcissistic': 'خودشیفته (نارسیسیست)',
      'borderline': 'مرزی',
      'histrionic': 'هیستریونیک',
      'antisocial': 'ضداجتماعی',
      'obsessive': 'وسواسی-اجباری',
      'avoidant': 'اجتنابی',
      'dependent': 'وابسته',
      'schizoid': 'شیزویید',
      'schizotypal': 'شیزوتیپال',
      'other_personality': 'سایر',
    };
    return (personalityDisorders ?? []).map((e) => map[e] ?? e).toList();
  }

  List<String> get anxietyDisorderLabels {
    final map = {
      'generalized': 'اضطراب فراگیر (GAD)',
      'panic': 'پانیک',
      'social': 'اضطراب اجتماعی',
      'ocd': 'وسواس (OCD)',
      'ptsd': 'اختلال استرس پس از سانحه (PTSD)',
      'phobia': 'فوبیا',
      'other_anxiety': 'سایر',
    };
    return (anxietyDisorders ?? []).map((e) => map[e] ?? e).toList();
  }

  List<String> get moodDisorderLabels {
    final map = {
      'majorDepression': 'افسردگی اساسی',
      'dysthymia': 'دیس تایمی (افسردگی خفیف مزمن)',
      'bipolar1': 'دوقطبی نوع ۱',
      'bipolar2': 'دوقطبی نوع ۲',
      'cyclothymia': 'سیکلوتایمیا',
      'seasonal': 'افسردگی فصلی',
      'other_mood': 'سایر',
    };
    return (moodDisorders ?? []).map((e) => map[e] ?? e).toList();
  }

  List<String> get psychosisDisorderLabels {
    final map = {
      'schizophrenia': 'اسکیزوفرنی',
      'schizoaffective': 'اسکیزوافکتیو',
      'delusional': 'اختلال هذیانی',
      'briefPsychotic': 'اختلال روان‌پریشی کوتاه‌مدت',
      'other_psychosis': 'سایر',
    };
    return (psychosisDisorders ?? []).map((e) => map[e] ?? e).toList();
  }

  List<String> get behavioralRiskLabels {
    final map = {
      'impulsiveBehavior': 'رفتارهای تکانشی',
      'controlling': 'کنترل‌گری',
      'emotionalDependency': 'وابستگی شدید عاطفی',
      'jobInstability': 'بی‌ثباتی شغلی یا مالی',
      'violenceHistory': 'سابقه خشونت یا پرخاشگری',
      'suddenBreakup': 'قطع ارتباط ناگهانی یا فرار از رابطه',
      'selfHarm': 'خودآزاری یا افکار خودکشی',
      'gambling': 'قمار یا شرط‌بندی',
      'substanceAbuse': 'مصرف مواد یا الکل',
      'riskySexualBehavior': 'رفتارهای جنسی پرخطر',
      'lying': 'دروغ‌گویی یا پنهان‌کاری مزمن',
      'other_risk': 'سایر',
    };
    return (behavioralRisks ?? []).map((e) => map[e] ?? e).toList();
  }

  List<String> get futureChallengeLabels {
    final map = {
      'financialProblems': 'مشکلات مالی',
      'familyInterference': 'دخالت خانواده‌ها',
      'communicationProblems': 'مشکلات ارتباطی',
      'emotionalInstability': 'بی‌ثباتی عاطفی',
      'differentLifestyles': 'تفاوت در سبک زندگی',
      'childRearing': 'مشکلات فرزندپروری',
      'sexualProblems': 'مشکلات جنسی',
      'trustIssues': 'مشکلات اعتماد',
      'careerConflicts': 'تعارضات شغلی',
      'migrationStress': 'استرس مهاجرت',
      'differentExpectations': 'تفاوت در انتظارات از زندگی مشترک',
      'lackOfIndependence': 'عدم استقلال از خانواده‌ها',
      'other_challenge': 'سایر',
    };
    return (futureChallenges ?? []).map((e) => map[e] ?? e).toList();
  }

  List<String> get workshopNames {
    final map = {
      'communicationSkills': 'مهارت ارتباط با جنس مقابل',
      'problemSolving': 'مهارت حل مسئله',
      'angerManagement': 'کنترل خشم',
      'preMarriage': 'آمادگی قبل از ازدواج',
      'emotionalIntelligence': 'هوش هیجانی',
      'conflictResolution': 'مدیریت تعارض',
      'stressManagement': 'مدیریت استرس',
      'financialManagement': 'مدیریت مالی خانواده',
      'other_workshop': 'سایر',
    };
    return (requiredWorkshops ?? [])
        .map((w) => map[w['name']] ?? w['name'] ?? '')
        .where((e) => e.isNotEmpty)
        .toList();
  }
}
