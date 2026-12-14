// lib/app/models/matchmaking/smart_match_model.dart
//
// مدل‌های پاسخ جستجوی هوشمند همسان‌گزینی
// (اتصال موتور matching_engine به مدل customers)

/// آیتم برچسب‌دار: یک کلید خام + برچسب فارسی برای نمایش
class Kv {
  final String key;
  final String label;

  const Kv({required this.key, required this.label});

  factory Kv.fromJson(dynamic json) {
    if (json == null) return const Kv(key: '', label: '');
    if (json is Map<String, dynamic>) {
      return Kv(
        key: (json['key'] as String?) ?? '',
        label: (json['label'] as String?) ?? '',
      );
    }
    if (json is String) return Kv(key: json, label: json);
    return const Kv(key: '', label: '');
  }
}

/// امتیازات تطابق یک کاندیدا
class MatchScores {
  final double aToB;
  final double bToA;
  final double mutual;
  final double similarity;     // backend now returns 'compatibility', mapped here
  final double combined;

  const MatchScores({
    required this.aToB,
    required this.bToA,
    required this.mutual,
    required this.similarity,
    required this.combined,
  });

  factory MatchScores.fromJson(Map<String, dynamic> json) {
    return MatchScores(
      aToB: (json['a_to_b'] as num?)?.toDouble() ?? 0,
      bToA: (json['b_to_a'] as num?)?.toDouble() ?? 0,
      mutual: (json['mutual'] as num?)?.toDouble() ?? 0,
      similarity: (json['compatibility'] as num?)?.toDouble() ??
          (json['similarity'] as num?)?.toDouble() ?? 0,
      combined: (json['combined'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// یک اولویت (نقطه قوت/ضعف) با برچسب فارسی
class MatchPriorityDetail {
  final String label;
  final double score;
  final int weight;
  final double? contribution;

  const MatchPriorityDetail({
    required this.label,
    required this.score,
    required this.weight,
    this.contribution,
  });

  factory MatchPriorityDetail.fromJson(Map<String, dynamic> json) {
    return MatchPriorityDetail(
      label: (json['label'] as String?) ?? '',
      score: (json['score'] as num?)?.toDouble() ?? 0,
      weight: (json['weight'] as num?)?.toInt() ?? 0,
      contribution: (json['contribution'] as num?)?.toDouble(),
    );
  }
}

/// خلاصه هشدارهای روان‌شناختی
class PsychSummary {
  final int total;
  final int high;
  final int medium;
  final int low;

  const PsychSummary({
    required this.total,
    required this.high,
    required this.medium,
    required this.low,
  });

  factory PsychSummary.fromJson(Map<String, dynamic> json) {
    return PsychSummary(
      total: (json['total'] as num?)?.toInt() ?? 0,
      high: (json['high'] as num?)?.toInt() ?? 0,
      medium: (json['medium'] as num?)?.toInt() ?? 0,
      low: (json['low'] as num?)?.toInt() ?? 0,
    );
  }
}

/// خط قرمزها
class RedlineStatus {
  final bool passed;
  final List<String> reasons;

  const RedlineStatus({required this.passed, required this.reasons});

  factory RedlineStatus.fromJson(Map<String, dynamic> json) {
    final reasons = json['reasons'];
    return RedlineStatus(
      passed: (json['passed'] as bool?) ?? false,
      reasons: reasons is List ? reasons.map((e) => e.toString()).toList() : const [],
    );
  }
}

/// وضعیت خط قرمز برای کاندیدا (در حالت جایگزین)
class BreachStatus {
  final bool breached;
  final List<String> reasons;

  const BreachStatus({required this.breached, required this.reasons});

  factory BreachStatus.fromJson(Map<String, dynamic> json) {
    final reasons = json['breach_reasons'];
    return BreachStatus(
      breached: (json['redline_breached'] as bool?) ?? false,
      reasons: reasons is List ? reasons.map((e) => e.toString()).toList() : const [],
    );
  }
}

/// مشخصات پایه‌ای یک متقاضی/کاندیدا برای نمایش
class CandidateSummary {
  final int id;
  final int? caseId;
  final String? code;
  final String fullName;
  final String? gender;
  final int? age;
  final String? city;
  final String? province;
  final Kv education;
  final String? educationField;
  final Kv job;
  final String? jobTitle;
  final Kv income;
  final Kv employment;
  final Kv maritalStatus;
  final Kv religiosity;
  final Kv hijab;
  final Kv makeup;
  final num? height;
  final num? weight;
  final List<String> hobbies;

  const CandidateSummary({
    required this.id,
    this.caseId,
    this.code,
    required this.fullName,
    this.gender,
    this.age,
    this.city,
    this.province,
    required this.education,
    this.educationField,
    required this.job,
    this.jobTitle,
    required this.income,
    required this.employment,
    required this.maritalStatus,
    required this.religiosity,
    required this.hijab,
    required this.makeup,
    this.height,
    this.weight,
    this.hobbies = const [],
  });

  factory CandidateSummary.fromJson(Map<String, dynamic> json) {
    final hobbies = json['hobbies'];
    return CandidateSummary(
      id: (json['id'] as num?)?.toInt() ?? 0,
      caseId: (json['case_id'] as num?)?.toInt(),
      code: json['code'] as String?,
      fullName: (json['full_name'] as String?) ?? '',
      gender: json['gender'] as String?,
      age: (json['age'] as num?)?.toInt(),
      city: json['city'] as String?,
      province: json['province'] as String?,
      education: Kv.fromJson(json['education']),
      educationField: json['education_field'] as String?,
      job: Kv.fromJson(json['job']),
      jobTitle: json['job_title'] as String?,
      income: Kv.fromJson(json['income']),
      employment: Kv.fromJson(json['employment']),
      maritalStatus: Kv.fromJson(json['marital_status']),
      religiosity: Kv.fromJson(json['religiosity']),
      hijab: Kv.fromJson(json['hijab']),
      makeup: Kv.fromJson(json['makeup']),
      height: json['height'] as num?,
      weight: json['weight'] as num?,
      hobbies: hobbies is List ? hobbies.map((e) => e.toString()).toList() : const [],
    );
  }
}

/// جزئیات شباهت (فقط در پاسخ کامل/ادمین)
class SimilarityDetail {
  final String label;
  final double score;
  final int weight;

  const SimilarityDetail({
    required this.label,
    required this.score,
    required this.weight,
  });

  factory SimilarityDetail.fromJson(Map<String, dynamic> json) {
    return SimilarityDetail(
      label: (json['label'] as String?) ?? '',
      score: (json['score'] as num?)?.toDouble() ?? 0,
      weight: (json['weight'] as num?)?.toInt() ?? 0,
    );
  }
}

/// هشدار روان‌شناختی (فقط در پاسخ کامل/ادمین)
class PsychWarning {
  final String severity;
  final String category;
  final String message;

  const PsychWarning({
    required this.severity,
    required this.category,
    required this.message,
  });

  factory PsychWarning.fromJson(Map<String, dynamic> json) {
    return PsychWarning(
      severity: (json['severity'] as String?) ?? 'low',
      category: (json['category'] as String?) ?? 'self',
      message: (json['message'] as String?) ?? '',
    );
  }
}

/// اطلاعات ارزیابی مشاور (فقط در پاسخ کامل/ادمین)
class ConsultantInfo {
  final Kv applicantStatus;
  final String? advisorNotes;
  final String? attachmentStyle;
  final String? responsibility;
  final String? angerIntensity;
  final String? sexualNeedLevel;

  const ConsultantInfo({
    required this.applicantStatus,
    this.advisorNotes,
    this.attachmentStyle,
    this.responsibility,
    this.angerIntensity,
    this.sexualNeedLevel,
  });

  factory ConsultantInfo.fromJson(Map<String, dynamic> json) {
    return ConsultantInfo(
      applicantStatus: Kv.fromJson(json['applicant_status']),
      advisorNotes: (json['counselor_notes'] as String?) ??
          (json['advisor_notes'] as String?),
      attachmentStyle: json['attachment_style'] as String?,
      responsibility: json['responsibility'] as String?,
      angerIntensity: json['anger_intensity'] as String?,
      sexualNeedLevel: json['sexual_need_level'] as String?,
    );
  }
}

/// اطلاعات ارزیابی واسط (فقط در پاسخ کامل/ادمین)
class MediatorInfo {
  final String? idVerification;
  final String? personalInfoCheck;
  final String? conflictDesc;
  final List<String> premarriageMaturities;
  final List<String> needMoreChecks;
  final String? overallAssessment;

  const MediatorInfo({
    this.idVerification,
    this.personalInfoCheck,
    this.conflictDesc,
    this.premarriageMaturities = const [],
    this.needMoreChecks = const [],
    this.overallAssessment,
  });

  factory MediatorInfo.fromJson(Map<String, dynamic> json) {
    return MediatorInfo(
      idVerification: json['id_verification'] as String?,
      personalInfoCheck: json['personal_info_check'] as String?,
      conflictDesc: json['personal_info_conflict_desc'] as String?,
      premarriageMaturities: (json['premarriage_maturities'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      needMoreChecks:
          (json['need_more_checks'] as List?)?.map((e) => e.toString()).toList() ??
              const [],
      overallAssessment: json['overall_assessment'] as String?,
    );
  }
}

/// اطلاعات زمینه متقاضی (target)
class SmartSearchTarget {
  final int id;
  final int? caseId;
  final String? code;
  final String fullName;
  final String? gender;
  final int? age;
  final String? city;
  final String? province;
  final String? birthPlace;
  final Kv education;
  final Kv job;
  final Kv income;
  final Kv maritalStatus;
  final double? strictness;
  final Map<String, double> strictnessSections;
  final List<String> priorityCategories;
  final ConsultantInfo? consultant;
  final MediatorInfo? mediator;

  const SmartSearchTarget({
    required this.id,
    this.caseId,
    this.code,
    required this.fullName,
    this.gender,
    this.age,
    this.city,
    this.province,
    this.birthPlace,
    required this.education,
    required this.job,
    required this.income,
    required this.maritalStatus,
    this.strictness,
    this.strictnessSections = const {},
    this.priorityCategories = const [],
    this.consultant,
    this.mediator,
  });

  factory SmartSearchTarget.fromJson(Map<String, dynamic> json) {
    return SmartSearchTarget(
      id: (json['id'] as num?)?.toInt() ?? 0,
      caseId: (json['case_id'] as num?)?.toInt(),
      code: json['code'] as String?,
      fullName: (json['full_name'] as String?) ?? '',
      gender: json['gender'] as String?,
      age: (json['age'] as num?)?.toInt(),
      city: json['city'] as String?,
      province: json['province'] as String?,
      birthPlace: json['birth_place'] as String?,
      education: Kv.fromJson(json['education']),
      job: Kv.fromJson(json['job']),
      income: Kv.fromJson(json['income']),
      maritalStatus: Kv.fromJson(json['marital_status']),
      strictness: (json['strictness'] as num?)?.toDouble(),
      strictnessSections: _parseDoubleMap(json['strictness_sections']),
      priorityCategories: (json['priority_categories'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      consultant: json['consultant'] is Map<String, dynamic>
          ? ConsultantInfo.fromJson(json['consultant'] as Map<String, dynamic>)
          : null,
      mediator: json['mediator'] is Map<String, dynamic>
          ? MediatorInfo.fromJson(json['mediator'] as Map<String, dynamic>)
          : null,
    );
  }

  static Map<String, double> _parseDoubleMap(dynamic value) {
    if (value is! Map) return const {};
    final result = <String, double>{};
    value.forEach((key, v) {
      if (v is num) result[key.toString()] = v.toDouble();
    });
    return result;
  }
}

/// یک نتیجه جستجو (کاندیدای پیشنهادی)
class SmartMatch {
  final CandidateSummary candidate;
  final MatchScores scores;
  final RedlineStatus redlines;
  final List<MatchPriorityDetail> matchedPriorities;
  final List<MatchPriorityDetail> weakPriorities;
  final PsychSummary psychSummary;
  final String recommendation;
  final BreachStatus breach;

  // فقط در پاسخ کامل (واسط/مدیر)
  final List<SimilarityDetail> similarityDetails;
  final List<MatchPriorityDetail> allPriorityDetails;
  final List<PsychWarning> psychDetails;
  final ConsultantInfo? consultant;
  final MediatorInfo? mediator;
  final String reportText;
  final List<Map<String, dynamic>> boyPriorityRows;
  final List<Map<String, dynamic>> girlPriorityRows;
  final List<Map<String, dynamic>> profileRows;

  const SmartMatch({
    required this.candidate,
    required this.scores,
    required this.redlines,
    required this.matchedPriorities,
    required this.weakPriorities,
    required this.psychSummary,
    required this.recommendation,
    this.breach = const BreachStatus(breached: false, reasons: []),
    this.similarityDetails = const [],
    this.allPriorityDetails = const [],
    this.psychDetails = const [],
    this.consultant,
    this.mediator,
    this.reportText = '',
    this.boyPriorityRows = const [],
    this.girlPriorityRows = const [],
    this.profileRows = const [],
  });

  bool get hasFullDetails => similarityDetails.isNotEmpty || psychDetails.isNotEmpty;

  factory SmartMatch.fromJson(Map<String, dynamic> json) {
    List<MatchPriorityDetail> parseList(String key) {
      final list = json[key];
      if (list is! List) return const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(MatchPriorityDetail.fromJson)
          .toList();
    }

    return SmartMatch(
      candidate: CandidateSummary.fromJson(
        (json['candidate'] as Map<String, dynamic>?) ?? const {},
      ),
      scores: MatchScores.fromJson(
        (json['scores'] as Map<String, dynamic>?) ?? const {},
      ),
      redlines: RedlineStatus.fromJson(
        (json['redlines'] as Map<String, dynamic>?) ?? const {},
      ),
      breach: BreachStatus.fromJson(json),
      matchedPriorities: parseList('matched_priorities'),
      weakPriorities: parseList('weak_priorities'),
      psychSummary: PsychSummary.fromJson(
        (json['psych_summary'] as Map<String, dynamic>?) ?? const {},
      ),
      recommendation: (json['recommendation'] as String?) ?? '',
      similarityDetails: (json['compatibility_details'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(SimilarityDetail.fromJson)
              .toList() ??
          (json['similarity_details'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(SimilarityDetail.fromJson)
              .toList() ??
          const [],
      allPriorityDetails: parseList('all_priority_details'),
      psychDetails: (json['psych_details'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(PsychWarning.fromJson)
              .toList() ??
          const [],
      consultant: json['consultant'] is Map<String, dynamic>
          ? ConsultantInfo.fromJson(json['consultant'] as Map<String, dynamic>)
          : null,
      mediator: json['mediator'] is Map<String, dynamic>
          ? MediatorInfo.fromJson(json['mediator'] as Map<String, dynamic>)
          : null,
      reportText: (json['report_text'] as String?) ?? '',
      boyPriorityRows: (json['boy_priority_rows'] as List<dynamic>?)
              ?.map((e) => e is Map<String, dynamic> ? e : <String, dynamic>{})
              .toList() ??
          const [],
      girlPriorityRows: (json['girl_priority_rows'] as List<dynamic>?)
              ?.map((e) => e is Map<String, dynamic> ? e : <String, dynamic>{})
              .toList() ??
          const [],
      profileRows: (json['profile_rows'] as List<dynamic>?)
              ?.map((e) => e is Map<String, dynamic> ? e : <String, dynamic>{})
              .toList() ??
          const [],
    );
  }
}

/// پاسخ کامل جستجوی هوشمند
class SmartSearchResponse {
  final SmartSearchTarget? target;
  final List<SmartMatch> matches;

  /// کسانی که قبلاً با این متقاضی معرفی شده‌اند (بخش دوم صفحه جستجو)
  final List<IntroducedCandidate> introduced;
  final int filteredCount;
  final int totalMatches;
  final bool fallback;

  const SmartSearchResponse({
    this.target,
    required this.matches,
    this.introduced = const [],
    required this.filteredCount,
    required this.totalMatches,
    this.fallback = false,
  });

  factory SmartSearchResponse.fromJson(Map<String, dynamic> json) {
    final filteredOut = json['filtered_out'];
    final filteredCount = (json['filtered_count'] as num?)?.toInt() ??
        (filteredOut is List ? filteredOut.length : 0);
    return SmartSearchResponse(
      target: json['target'] is Map<String, dynamic>
          ? SmartSearchTarget.fromJson(json['target'] as Map<String, dynamic>)
          : null,
      matches: (json['matches'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(SmartMatch.fromJson)
              .toList() ??
          const [],
      introduced: (json['introduced'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(IntroducedCandidate.fromJson)
              .toList() ??
          const [],
      filteredCount: filteredCount,
      totalMatches: (json['total_matches'] as num?)?.toInt() ?? 0,
      fallback: (json['fallback'] as bool?) ?? false,
    );
  }
}

/// یک کاندیدای «معرفی‌شده» — طرفی که تاکنون درخواست معرفی بین
/// او و این متقاضی ثبت شده؛ معرفی مجدد در او ممکن نیست.
class IntroducedCandidate {
  final CandidateSummary candidate;
  final String direction; // sent | received
  final String status;
  final String statusLabel;
  final String? requestedAt;

  const IntroducedCandidate({
    required this.candidate,
    required this.direction,
    required this.status,
    required this.statusLabel,
    this.requestedAt,
  });

  factory IntroducedCandidate.fromJson(Map<String, dynamic> json) {
    return IntroducedCandidate(
      candidate: CandidateSummary.fromJson(
        (json['candidate'] as Map<String, dynamic>?) ?? const {},
      ),
      direction: (json['direction'] as String?) ?? 'sent',
      status: (json['status'] as String?) ?? 'pending',
      statusLabel: (json['status_label'] as String?) ?? '',
      requestedAt: json['requested_at'] as String?,
    );
  }
}

/// گزینه متقاضی برای انتخاب توسط ادمین (لیست موجود)
class AdminCandidateOption {
  final int id;
  final String? code;
  final String fullName;
  final String? gender;
  final String? phone;
  final String? city;

  const AdminCandidateOption({
    required this.id,
    this.code,
    required this.fullName,
    this.gender,
    this.phone,
    this.city,
  });

  factory AdminCandidateOption.fromJson(Map<String, dynamic> json) {
    return AdminCandidateOption(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['code'] as String?,
      fullName: (json['full_name'] as String?) ?? '',
      gender: json['gender'] as String?,
      phone: json['phone'] as String?,
      city: json['city'] as String?,
    );
  }
}

// ============================================================
// 📌 تحلیل کامل دو نفره (customers/admin/pair-analysis/)
// ============================================================

/// یک فرد در تحلیل دو نفره
class PairAnalysisPerson {
  final CandidateSummary candidate;
  final double? strictness;

  /// شاخص سخت‌گیری تفکیک‌شده به ۷ بخش (faith/job/education/...)
  final Map<String, double> strictnessSections;
  final ConsultantInfo? consultant;
  final MediatorInfo? mediator;

  const PairAnalysisPerson({
    required this.candidate,
    this.strictness,
    this.strictnessSections = const {},
    this.consultant,
    this.mediator,
  });

  factory PairAnalysisPerson.fromJson(Map<String, dynamic> json) {
    return PairAnalysisPerson(
      candidate: CandidateSummary.fromJson(
        (json['candidate'] as Map<String, dynamic>?) ?? const {},
      ),
      strictness: (json['strictness'] as num?)?.toDouble(),
      strictnessSections: _parseDoubleMap(json['strictness_sections']),
      consultant: json['consultant'] is Map<String, dynamic>
          ? ConsultantInfo.fromJson(json['consultant'] as Map<String, dynamic>)
          : null,
      mediator: json['mediator'] is Map<String, dynamic>
          ? MediatorInfo.fromJson(json['mediator'] as Map<String, dynamic>)
          : null,
    );
  }

  static Map<String, double> _parseDoubleMap(dynamic value) {
    if (value is! Map) return const {};
    final result = <String, double>{};
    value.forEach((key, v) {
      if (v is num) result[key.toString()] = v.toDouble();
    });
    return result;
  }
}

/// خط قرمزهای دو طرف در تحلیل دو نفره
class PairRedlines {
  final bool aPasses;
  final bool bPasses;
  final bool passed;
  final List<String> aReasons;
  final List<String> bReasons;

  /// دلایل خط قرمز به‌همراه معیار/اولویت مربوطه ({key, title, reason})
  final List<Map<String, dynamic>> aAnnotated;
  final List<Map<String, dynamic>> bAnnotated;

  const PairRedlines({
    required this.aPasses,
    required this.bPasses,
    required this.passed,
    this.aReasons = const [],
    this.bReasons = const [],
    this.aAnnotated = const [],
    this.bAnnotated = const [],
  });

  factory PairRedlines.fromJson(Map<String, dynamic> json) {
    List<String> list(String key) =>
        (json[key] as List?)?.map((e) => e.toString()).toList() ?? const [];
    List<Map<String, dynamic>> mapList(String key) =>
        (json[key] as List?)
                ?.whereType<Map<String, dynamic>>()
                .toList() ??
            const [];
    return PairRedlines(
      aPasses: (json['a_passes'] as bool?) ?? false,
      bPasses: (json['b_passes'] as bool?) ?? false,
      passed: (json['passed'] as bool?) ?? false,
      aReasons: list('a_reasons'),
      bReasons: list('b_reasons'),
      aAnnotated: mapList('a_annotated'),
      bAnnotated: mapList('b_annotated'),
    );
  }
}

/// هشدارهای روان‌شناختی گروه‌بندی‌شده
class PsychGroup {
  final List<PsychWarning> selfA;
  final List<PsychWarning> selfB;
  final List<PsychWarning> cross;

  const PsychGroup({
    this.selfA = const [],
    this.selfB = const [],
    this.cross = const [],
  });

  factory PsychGroup.fromJson(Map<String, dynamic> json) {
    List<PsychWarning> list(String key) =>
        (json[key] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map(PsychWarning.fromJson)
            .toList() ??
        const [];
    return PsychGroup(
      selfA: list('self_a'),
      selfB: list('self_b'),
      cross: list('cross'),
    );
  }
}

/// هشدار تکمیلی (مهریه، محل سکونت، مهاجرت، جراحی، BMI)
class ExtraWarning {
  final String level;
  final String message;

  const ExtraWarning({required this.level, required this.message});

  factory ExtraWarning.fromJson(Map<String, dynamic> json) {
    return ExtraWarning(
      level: (json['level'] as String?) ?? 'low',
      message: (json['message'] as String?) ?? '',
    );
  }
}

/// پاسخ کامل تحلیل دو نفره
class PairAnalysisResponse {
  final PairAnalysisPerson personA;
  final PairAnalysisPerson personB;
  final MatchScores scores;
  final PairRedlines redlines;
  final List<SimilarityDetail> aToBDetails;
  final List<SimilarityDetail> bToADetails;
  final List<SimilarityDetail> compatibilityDetails;
  final PsychSummary psychSummary;
  final PsychGroup psych;
  final List<ExtraWarning> extraWarnings;
  final String recommendation;
  final String reportText;

  /// ردیف‌های کامل جدول اولویت پسر نسبت به دختر (خروجی موتور)
  final List<Map<String, dynamic>> boyPriorityRows;

  /// ردیف‌های کامل جدول اولویت دختر نسبت به پسر
  final List<Map<String, dynamic>> girlPriorityRows;

  /// ردیف‌های کامل جدول مشخصات دو طرف
  final List<Map<String, dynamic>> profileRows;

  /// شاخص سخت‌گیری هر طرف + تفکیک بخش‌ها
  final double strictnessA;
  final double strictnessB;
  final Map<String, double> strictnessASections;
  final Map<String, double> strictnessBSections;

  const PairAnalysisResponse({
    required this.personA,
    required this.personB,
    required this.scores,
    required this.redlines,
    this.aToBDetails = const [],
    this.bToADetails = const [],
    this.compatibilityDetails = const [],
    required this.psychSummary,
    this.psych = const PsychGroup(),
    this.extraWarnings = const [],
    this.recommendation = '',
    this.reportText = '',
    this.boyPriorityRows = const [],
    this.girlPriorityRows = const [],
    this.profileRows = const [],
    this.strictnessA = 0,
    this.strictnessB = 0,
    this.strictnessASections = const {},
    this.strictnessBSections = const {},
  });

  factory PairAnalysisResponse.fromJson(Map<String, dynamic> json) {
    List<SimilarityDetail> details(String key) =>
        (json[key] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map(SimilarityDetail.fromJson)
            .toList() ??
        const [];

    List<Map<String, dynamic>> mapList(String key) =>
        (json[key] as List?)
                ?.whereType<Map<String, dynamic>>()
                .toList() ??
            const [];

    final strictness = json['strictness'];
    double numOf(dynamic v) => v is num ? v.toDouble() : 0.0;
    Map<String, double> sectionMap(dynamic value) {
      if (value is! Map) return const {};
      final result = <String, double>{};
      value.forEach((key, v) {
        if (v is num) result[key.toString()] = v.toDouble();
      });
      return result;
    }

    final psych = json['psych'] is Map<String, dynamic>
        ? PsychGroup.fromJson(json['psych'] as Map<String, dynamic>)
        : const PsychGroup();

    return PairAnalysisResponse(
      personA: PairAnalysisPerson.fromJson(
        (json['person_a'] as Map<String, dynamic>?) ?? const {},
      ),
      personB: PairAnalysisPerson.fromJson(
        (json['person_b'] as Map<String, dynamic>?) ?? const {},
      ),
      scores: MatchScores.fromJson(
        (json['scores'] as Map<String, dynamic>?) ?? const {},
      ),
      redlines: PairRedlines.fromJson(
        (json['redlines'] as Map<String, dynamic>?) ?? const {},
      ),
      aToBDetails: details('a_to_b_details'),
      bToADetails: details('b_to_a_details'),
      compatibilityDetails: details('compatibility_details'),
      psychSummary: PsychSummary.fromJson(
        (json['psych'] is Map<String, dynamic>)
            ? ((json['psych'] as Map<String, dynamic>)['summary'] as Map<String, dynamic>?) ?? const {}
            : const {},
      ),
      psych: psych,
      extraWarnings: (json['extra_warnings'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(ExtraWarning.fromJson)
              .toList() ??
          const [],
      recommendation: (json['recommendation'] as String?) ?? '',
      reportText: (json['report_text'] as String?) ?? '',
      boyPriorityRows: mapList('boy_priority_rows'),
      girlPriorityRows: mapList('girl_priority_rows'),
      profileRows: mapList('profile_rows'),
      strictnessA: strictness is Map<String, dynamic>
          ? numOf(strictness['a'])
          : 0,
      strictnessB: strictness is Map<String, dynamic>
          ? numOf(strictness['b'])
          : 0,
      strictnessASections: strictness is Map<String, dynamic>
          ? sectionMap(strictness['a_sections'])
          : const {},
      strictnessBSections: strictness is Map<String, dynamic>
          ? sectionMap(strictness['b_sections'])
          : const {},
    );
  }
}

// ============================================================
// 📌 تشخیص سخت‌گیری متقاضی (customers/admin/redline-diagnosis/)
// ============================================================

/// یک دلیل متنی + تعداد تکرار آن در ردیف رتبه‌بندی
class RedlineReasonCount {
  final String reason;
  final int count;

  const RedlineReasonCount({required this.reason, required this.count});

  factory RedlineReasonCount.fromJson(Map<String, dynamic> json) {
    return RedlineReasonCount(
      reason: (json['reason'] as String?) ?? '',
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}

/// یک کاربر حذف‌شده برای لیست زیر ردیف‌های رتبه‌بندی
class RedlineRemovedUser {
  final int id;
  final String name;
  final String code;
  final String city;
  final int? age;
  final bool isActive;

  const RedlineRemovedUser({
    required this.id,
    required this.name,
    required this.code,
    required this.city,
    this.age,
    this.isActive = true,
  });

  factory RedlineRemovedUser.fromJson(Map<String, dynamic> json) {
    return RedlineRemovedUser(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      code: (json['code'] as String?) ?? '',
      city: (json['city'] as String?) ?? '',
      age: (json['age'] as num?)?.toInt(),
      isActive: json['is_active'] is bool ? json['is_active'] as bool : true,
    );
  }
}

/// یک ردیف رتبه‌بندی: کدام معیار/اولویت چند نفر را حذف کرده است
class RedlineBreakdownItem {
  final String? key;
  final String title;
  final String? importance;
  final int removedCount;
  final double removedPercent;
  final List<RedlineReasonCount> topReasons;
  final List<int> candidateIds;
  final List<RedlineRemovedUser> users;

  const RedlineBreakdownItem({
    this.key,
    required this.title,
    this.importance,
    required this.removedCount,
    required this.removedPercent,
    this.topReasons = const [],
    this.candidateIds = const [],
    this.users = const [],
  });

  factory RedlineBreakdownItem.fromJson(Map<String, dynamic> json) {
    List<RedlineReasonCount> reasons() =>
        (json['top_reasons'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(RedlineReasonCount.fromJson)
                .toList() ??
            const [];
    List<int> ids() =>
        (json['candidate_ids'] as List?)
                ?.whereType<num>()
                .map((e) => e.toInt())
                .toList() ??
            const [];
    List<RedlineRemovedUser> users() =>
        (json['users'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(RedlineRemovedUser.fromJson)
                .toList() ??
            const [];
    return RedlineBreakdownItem(
      key: json['key'] as String?,
      title: (json['title'] as String?) ?? '',
      importance: json['importance'] as String?,
      removedCount: (json['removed_count'] as num?)?.toInt() ?? 0,
      removedPercent: (json['removed_percent'] as num?)?.toDouble() ?? 0,
      topReasons: reasons(),
      candidateIds: ids(),
      users: users(),
    );
  }
}

/// خلاصه حذف کاندیداها
class RedlineDiagnosisSummary {
  final int totalCandidates;
  final int ownRedlinesRemoved;
  final int candidateRedlinesRemoved;
  final int passed;
  final double ownRemovedPercent;

  const RedlineDiagnosisSummary({
    required this.totalCandidates,
    required this.ownRedlinesRemoved,
    required this.candidateRedlinesRemoved,
    required this.passed,
    required this.ownRemovedPercent,
  });

  factory RedlineDiagnosisSummary.fromJson(Map<String, dynamic> json) {
    return RedlineDiagnosisSummary(
      totalCandidates: (json['total_candidates'] as num?)?.toInt() ?? 0,
      ownRedlinesRemoved: (json['own_redlines_removed'] as num?)?.toInt() ?? 0,
      candidateRedlinesRemoved:
          (json['candidate_redlines_removed'] as num?)?.toInt() ?? 0,
      passed: (json['passed'] as num?)?.toInt() ?? 0,
      ownRemovedPercent: (json['own_removed_percent'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// پاسخ کامل تشخیص سخت‌گیری (کدام اولویت بیشترین کیس را حذف کرده)
class RedlineDiagnosisResponse {
  final int customerId;
  final String customerName;
  final String? gender;
  final double strictness;
  final Map<String, double> strictnessSections;
  final List<String> priorityCategories;
  final RedlineDiagnosisSummary summary;
  final List<RedlineBreakdownItem> ownBreakdown;
  final List<RedlineBreakdownItem> candidateBreakdown;
  final List<RedlineRemovedUser> ownRemovedUsers;
  final List<RedlineRemovedUser> candidateRemovedUsers;
  final List<int> passedCandidates;

  const RedlineDiagnosisResponse({
    required this.customerId,
    required this.customerName,
    this.gender,
    required this.strictness,
    this.strictnessSections = const {},
    this.priorityCategories = const [],
    required this.summary,
    this.ownBreakdown = const [],
    this.candidateBreakdown = const [],
    this.ownRemovedUsers = const [],
    this.candidateRemovedUsers = const [],
    this.passedCandidates = const [],
  });

  factory RedlineDiagnosisResponse.fromJson(Map<String, dynamic> json) {
    List<RedlineBreakdownItem> breakdown(String key) =>
        (json[key] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(RedlineBreakdownItem.fromJson)
                .toList() ??
            const [];
    List<int> ids() =>
        (json['passed_candidates'] as List?)
                ?.whereType<num>()
                .map((e) => e.toInt())
                .toList() ??
            const [];
    List<RedlineRemovedUser> users(String key) =>
        (json[key] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(RedlineRemovedUser.fromJson)
                .toList() ??
            const [];
    Map<String, double> doubleMap(dynamic value) {
      if (value is! Map) return const {};
      final result = <String, double>{};
      value.forEach((key, v) {
        if (v is num) result[key.toString()] = v.toDouble();
      });
      return result;
    }

    return RedlineDiagnosisResponse(
      customerId: (json['customer_id'] as num?)?.toInt() ?? 0,
      customerName: (json['customer_name'] as String?) ?? '',
      gender: json['gender'] as String?,
      strictness: (json['strictness'] as num?)?.toDouble() ?? 0,
      strictnessSections: doubleMap(json['strictness_sections']),
      priorityCategories: (json['priority_categories'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      summary: RedlineDiagnosisSummary.fromJson(
        (json['summary'] as Map<String, dynamic>?) ?? const {},
      ),
      ownBreakdown: breakdown('own_redlines_breakdown'),
      candidateBreakdown: breakdown('candidate_redlines_breakdown'),
      ownRemovedUsers: users('own_removed_users'),
      candidateRemovedUsers: users('candidate_removed_users'),
      passedCandidates: ids(),
    );
  }
}
