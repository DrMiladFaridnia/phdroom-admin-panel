// lib/app/models/matchmaking/marriage_model.dart
//
// مدل‌های «پروندهٔ زوج» (ازدواج‌کرده‌ها) — لیست + جزئیات کامل با تاریخچه.
// نگاشت مستقیم به payload بک‌اند:
//   GET /matchmaking/marriages/            → MarriageRow
//   GET /matchmaking/marriages/<id>/       → MarriageDetail

/// یک نفر از زوج (آقا یا خانم).
class MarriagePerson {
  const MarriagePerson({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.code,
    required this.gender,
    this.photo,
    this.phone = '',
  });

  final int? id;
  final String firstName;
  final String lastName;
  final String code;
  final String? gender; // male / female
  final String? photo;
  final String phone;

  String get fullName =>
      ('$firstName $lastName').trim().isEmpty ? '—' : '$firstName $lastName';

  bool get isMale => (gender ?? '').toLowerCase() == 'male';

  static MarriagePerson? fromPersonMap(dynamic map) {
    if (map is! Map) return null;
    return MarriagePerson(
      id: (map['id'] as num?)?.toInt(),
      firstName: (map['first_name'] ?? '').toString(),
      lastName: (map['last_name'] ?? '').toString(),
      code: (map['code'] ?? '').toString(),
      gender: map['gender']?.toString(),
      photo: map['photo']?.toString(),
      phone: (map['phone'] ?? '').toString(),
    );
  }

  // در لیست، خودِ شخص بدون پیچش «person/case» می‌آید.
  static MarriagePerson? fromFlatMap(dynamic map) => fromPersonMap(map);
}

/// خلاصهٔ پروندهٔ همسان‌گزینیِ یک طرفِ زوج.
class MarriageCaseRef {
  const MarriageCaseRef({
    required this.id,
    required this.caseNumber,
    required this.currentStep,
    required this.currentStepLabel,
    required this.statusDisplay,
    required this.isActive,
    this.startedAt,
    this.closedAt,
    this.createdAt,
  });

  final int id;
  final String caseNumber;
  final String currentStep;
  final String currentStepLabel;
  final String statusDisplay;
  final bool isActive;
  final DateTime? startedAt;
  final DateTime? closedAt;
  final DateTime? createdAt;

  static MarriageCaseRef? fromMap(dynamic map) {
    if (map is! Map) return null;
    final id = (map['id'] as num?)?.toInt();
    if (id == null) return null;
    return MarriageCaseRef(
      id: id,
      caseNumber: (map['case_number'] ?? '').toString(),
      currentStep: (map['current_step'] ?? '').toString(),
      currentStepLabel: (map['current_step_label'] ?? '').toString(),
      statusDisplay: (map['status_display'] ?? '').toString(),
      isActive: map['is_active'] == true,
      startedAt: _parseDate(map['started_at']),
      closedAt: _parseDate(map['closed_at']),
      createdAt: _parseDate(map['created_at']),
    );
  }
}

/// یک ردیف در «لیست ازدواج‌کرده‌ها».
class MarriageRow {
  const MarriageRow({
    required this.id,
    required this.coupleNumber,
    required this.status,
    required this.statusLabel,
    required this.marriedAt,
    this.divorcedAt,
    this.husband,
    this.wife,
    this.husbandCaseId,
    this.wifeCaseId,
    this.husbandCaseNumber,
    this.wifeCaseNumber,
    this.centerName,
    this.regionName,
  });

  final int id;
  final String coupleNumber;
  final String status; // active / divorced / annulled
  final String statusLabel;
  final DateTime? marriedAt;
  final DateTime? divorcedAt;
  final MarriagePerson? husband;
  final MarriagePerson? wife;
  final int? husbandCaseId;
  final int? wifeCaseId;
  final String? husbandCaseNumber;
  final String? wifeCaseNumber;
  final String? centerName;
  final String? regionName;

  bool get isActive => status == 'active';
  bool get isDivorced => status == 'divorced';
  bool get isAnnulled => status == 'annulled';

  static MarriageRow fromJson(Map<String, dynamic> json) {
    return MarriageRow(
      id: (json['id'] as num?)?.toInt() ?? 0,
      coupleNumber: (json['couple_number'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      statusLabel: (json['status_display'] ?? '').toString(),
      marriedAt: _parseDate(json['married_at']),
      divorcedAt: _parseDate(json['divorced_at']),
      husband: MarriagePerson.fromFlatMap(json['husband']),
      wife: MarriagePerson.fromFlatMap(json['wife']),
      husbandCaseId: (json['husband_case'] as num?)?.toInt(),
      wifeCaseId: (json['wife_case'] as num?)?.toInt(),
      husbandCaseNumber: json['husband_case_number']?.toString(),
      wifeCaseNumber: json['wife_case_number']?.toString(),
      centerName: json['center_name']?.toString(),
      regionName: json['region_name']?.toString(),
    );
  }
}

/// جزئیات کامل یک پروندهٔ زوج + تاریخچه (جلسات/مراحل/معرفی‌ها/نظرسنجی‌ها).
class MarriageDetail {
  const MarriageDetail({
    required this.id,
    required this.coupleNumber,
    required this.status,
    required this.statusLabel,
    required this.marriedAt,
    this.divorcedAt,
    this.reportText = '',
    this.note = '',
    this.husband,
    this.wife,
    this.husbandCase,
    this.wifeCase,
    this.centerName,
    this.regionName,
    this.stats = const MarriageStats(),
    this.sessions = const [],
    this.meetings = const [],
    this.timeline = const [],
    this.introductions = const [],
    this.surveys = const [],
    this.assessments = const [],
    this.result,
  });

  final int id;
  final String coupleNumber;
  final String status;
  final String statusLabel;
  final DateTime? marriedAt;
  final DateTime? divorcedAt;
  final String reportText;
  final String note;
  final MarriagePerson? husband;
  final MarriagePerson? wife;
  final MarriageCaseRef? husbandCase;
  final MarriageCaseRef? wifeCase;
  final String? centerName;
  final String? regionName;
  final MarriageStats stats;
  final List<MarriageSession> sessions;
  final List<MarriageMeeting> meetings;
  final List<MarriageTimelineEvent> timeline;
  final List<MarriageIntroduction> introductions;
  final List<MarriageSurvey> surveys;
  final List<MarriageAssessment> assessments;
  final MarriageResult? result;

  bool get isActive => status == 'active';

  String get husbandName {
    final n = husband?.fullName.trim() ?? '';
    return n.isEmpty || n == '—' ? 'آقا داماد' : n;
  }

  String get wifeName {
    final n = wife?.fullName.trim() ?? '';
    return n.isEmpty || n == '—' ? 'عروس خانم' : n;
  }

  static MarriageDetail fromJson(Map<String, dynamic> json) {
    Map side(dynamic map) => map is Map ? map : const {};
    final h = side(json['husband']);
    final w = side(json['wife']);
    final history = json['history'] is Map ? json['history'] as Map : const {};
    final stats = json['stats'] is Map ? json['stats'] as Map : const {};

    List<T> parseList<T>(dynamic raw, T Function(Map) f) {
      if (raw is! List) return const [];
      return raw.whereType<Map>().map(f).toList();
    }

    return MarriageDetail(
      id: (json['id'] as num?)?.toInt() ?? 0,
      coupleNumber: (json['couple_number'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      statusLabel: (json['status_display'] ?? '').toString(),
      marriedAt: _parseDate(json['married_at']),
      divorcedAt: _parseDate(json['divorced_at']),
      reportText: (json['report_text'] ?? '').toString(),
      note: (json['note'] ?? '').toString(),
      husband: MarriagePerson.fromPersonMap(h['person']),
      wife: MarriagePerson.fromPersonMap(w['person']),
      husbandCase: MarriageCaseRef.fromMap(h['case']),
      wifeCase: MarriageCaseRef.fromMap(w['case']),
      centerName: (json['center'] is Map) ? (json['center']['name'] ?? '').toString() : null,
      regionName: (json['region'] is Map) ? (json['region']['name'] ?? '').toString() : null,
      stats: MarriageStats.fromJson(stats),
      sessions: parseList(history['sessions'], MarriageSession.fromJson),
      meetings: parseList(history['meetings'], MarriageMeeting.fromJson),
      timeline: parseList(history['timeline'], MarriageTimelineEvent.fromJson),
      introductions: parseList(
        history['introductions'],
        MarriageIntroduction.fromJson,
      ),
      surveys: parseList(history['surveys'], MarriageSurvey.fromJson),
      assessments: parseList(history['assessments'], MarriageAssessment.fromJson),
      result: history['result'] is Map
          ? MarriageResult.fromJson(history['result'] as Map)
          : null,
    );
  }
}

class MarriageStats {
  const MarriageStats({
    this.sessions = 0,
    this.completedSessions = 0,
    this.meetings = 0,
    this.introductions = 0,
    this.surveys = 0,
    this.timelineSteps = 0,
    this.assessments = 0,
  });

  final int sessions;
  final int completedSessions;
  final int meetings;
  final int introductions;
  final int surveys;
  final int timelineSteps;
  final int assessments;

  static MarriageStats fromJson(Map json) => MarriageStats(
    sessions: (json['sessions'] as num?)?.toInt() ?? 0,
    completedSessions: (json['completed_sessions'] as num?)?.toInt() ?? 0,
    meetings: (json['meetings'] as num?)?.toInt() ?? 0,
    introductions: (json['introductions'] as num?)?.toInt() ?? 0,
    surveys: (json['surveys'] as num?)?.toInt() ?? 0,
    timelineSteps: (json['timeline_steps'] as num?)?.toInt() ?? 0,
    assessments: (json['assessments'] as num?)?.toInt() ?? 0,
  );
}

class MarriageSession {
  const MarriageSession({
    required this.id,
    required this.caseSide,
    required this.sessionType,
    required this.sessionTypeLabel,
    required this.status,
    required this.statusLabel,
    this.scheduledAt,
    this.heldAt,
    this.location = '',
    this.note = '',
    this.heldBy,
    this.personName = '',
  });

  final int id;
  final String? caseSide; // husband / wife
  final String sessionType;
  final String sessionTypeLabel;
  final String status;
  final String statusLabel;
  final DateTime? scheduledAt;
  final DateTime? heldAt;
  final String location;
  final String note;
  final String? heldBy;
  final String personName;

  static MarriageSession fromJson(Map json) => MarriageSession(
    id: (json['id'] as num?)?.toInt() ?? 0,
    caseSide: json['case_side']?.toString(),
    sessionType: (json['session_type'] ?? '').toString(),
    sessionTypeLabel: (json['session_type_label'] ?? '').toString(),
    status: (json['status'] ?? '').toString(),
    statusLabel: (json['status_display'] ?? '').toString(),
    scheduledAt: _parseDate(json['scheduled_at']),
    heldAt: _parseDate(json['held_at']),
    location: (json['location'] ?? '').toString(),
    note: (json['note'] ?? '').toString(),
    heldBy: json['held_by']?.toString(),
    personName: (json['person_name'] ?? '').toString(),
  );
}

class MarriageMeeting {
  const MarriageMeeting({
    required this.id,
    required this.status,
    required this.statusLabel,
    this.scheduledAt,
    this.location = '',
    this.note = '',
    this.createdAt,
  });

  final int id;
  final String status;
  final String statusLabel;
  final DateTime? scheduledAt;
  final String location;
  final String note;
  final DateTime? createdAt;

  static MarriageMeeting fromJson(Map json) => MarriageMeeting(
    id: (json['id'] as num?)?.toInt() ?? 0,
    status: (json['status'] ?? '').toString(),
    statusLabel: (json['status_display'] ?? '').toString(),
    scheduledAt: _parseDate(json['scheduled_at']),
    location: (json['location'] ?? '').toString(),
    note: (json['note'] ?? '').toString(),
    createdAt: _parseDate(json['created_at']),
  );
}

class MarriageTimelineEvent {
  const MarriageTimelineEvent({
    required this.id,
    required this.caseSide,
    required this.toStep,
    required this.toStepLabel,
    required this.fromStepLabel,
    this.changedAt,
    this.note = '',
    this.changedBy,
    this.personName = '',
  });

  final int id;
  final String? caseSide;
  final String toStep;
  final String toStepLabel;
  final String fromStepLabel;
  final DateTime? changedAt;
  final String note;
  final String? changedBy;
  final String personName;

  static MarriageTimelineEvent fromJson(Map json) => MarriageTimelineEvent(
    id: (json['id'] as num?)?.toInt() ?? 0,
    caseSide: json['case_side']?.toString(),
    toStep: (json['to_step'] ?? '').toString(),
    toStepLabel: (json['to_step_label'] ?? '').toString(),
    fromStepLabel: (json['from_step_label'] ?? '').toString(),
    changedAt: _parseDate(json['changed_at']),
    note: (json['note'] ?? '').toString(),
    changedBy: json['changed_by']?.toString(),
    personName: (json['person_name'] ?? '').toString(),
  );
}

class MarriageIntroduction {
  const MarriageIntroduction({
    required this.id,
    required this.fromSide,
    required this.toSide,
    required this.status,
    required this.statusLabel,
    this.createdAt,
    this.decidedAt,
    this.note = '',
    this.decisionNote = '',
    this.fromName = '',
    this.toName = '',
    this.createdByName = '',
    this.decidedByName = '',
  });

  final int id;
  final String? fromSide;
  final String? toSide;
  final String status;
  final String statusLabel;
  final DateTime? createdAt;
  final DateTime? decidedAt;
  final String note;
  final String decisionNote;
  final String fromName;
  final String toName;
  final String createdByName;
  final String decidedByName;

  static MarriageIntroduction fromJson(Map json) => MarriageIntroduction(
    id: (json['id'] as num?)?.toInt() ?? 0,
    fromSide: json['from_side']?.toString(),
    toSide: json['to_side']?.toString(),
    status: (json['status'] ?? '').toString(),
    statusLabel: (json['status_display'] ?? '').toString(),
    createdAt: _parseDate(json['created_at']),
    decidedAt: _parseDate(json['decided_at']),
    note: (json['note'] ?? '').toString(),
    decisionNote: (json['decision_note'] ?? '').toString(),
    fromName: (json['from_name'] ?? '').toString(),
    toName: (json['to_name'] ?? '').toString(),
    createdByName: (json['created_by_name'] ?? '').toString(),
    decidedByName: (json['decided_by_name'] ?? '').toString(),
  );
}

class MarriageSurveyAnswer {
  const MarriageSurveyAnswer({
    required this.key,
    required this.label,
    required this.score,
    this.scoreMax = 5,
  });

  final String key;
  final String label;
  final double score;
  final int scoreMax;

  static MarriageSurveyAnswer fromJson(Map json) => MarriageSurveyAnswer(
    key: (json['key'] ?? '').toString(),
    label: (json['label'] ?? '').toString(),
    score: (json['score'] as num?)?.toDouble() ?? 0,
    scoreMax: (json['score_max'] as num?)?.toInt() ?? 5,
  );
}

class MarriageSurvey {
  const MarriageSurvey({
    required this.id,
    required this.meetingId,
    required this.caseSide,
    required this.role,
    required this.decision,
    required this.decisionLabel,
    required this.totalScore,
    this.scoreMax = 5,
    this.note = '',
    this.createdAt,
    this.personName = '',
    this.answers = const [],
  });

  final int id;
  final int meetingId;
  final String? caseSide;
  final String role; // boy / girl
  final String decision; // continue / reject
  final String decisionLabel;
  final double totalScore;
  final int scoreMax;
  final String note;
  final DateTime? createdAt;
  final String personName;
  final List<MarriageSurveyAnswer> answers;

  static MarriageSurvey fromJson(Map json) {
    final rawAnswers = json['answers'];
    final answers = rawAnswers is List
        ? rawAnswers
            .whereType<Map>()
            .map(MarriageSurveyAnswer.fromJson)
            .toList()
        : const <MarriageSurveyAnswer>[];
    return MarriageSurvey(
      id: (json['id'] as num?)?.toInt() ?? 0,
      meetingId: (json['meeting_id'] as num?)?.toInt() ?? 0,
      caseSide: json['case_side']?.toString(),
      role: (json['role'] ?? '').toString(),
      decision: (json['decision'] ?? '').toString(),
      decisionLabel: (json['decision_display'] ?? '').toString(),
      totalScore: (json['total_score'] as num?)?.toDouble() ?? 0,
      scoreMax: (json['score_max'] as num?)?.toInt() ?? 5,
      note: (json['note'] ?? '').toString(),
      createdAt: _parseDate(json['created_at']),
      personName: (json['person_name'] ?? '').toString(),
      answers: answers,
    );
  }
}

class MarriageAssessment {
  const MarriageAssessment({
    required this.id,
    required this.kind,
    required this.kindLabel,
    required this.caseSide,
    this.personName = '',
    this.completedBy,
    this.statusLabel = '',
    this.summary = '',
    this.note = '',
    this.createdAt,
  });

  final int id;
  final String kind; // mediator / counselor
  final String kindLabel;
  final String? caseSide;
  final String personName;
  final String? completedBy;
  final String statusLabel;
  final String summary;
  final String note;
  final DateTime? createdAt;

  static MarriageAssessment fromJson(Map json) => MarriageAssessment(
    id: (json['id'] as num?)?.toInt() ?? 0,
    kind: (json['kind'] ?? '').toString(),
    kindLabel: (json['kind_label'] ?? '').toString(),
    caseSide: json['case_side']?.toString(),
    personName: (json['person_name'] ?? '').toString(),
    completedBy: json['completed_by']?.toString(),
    statusLabel: (json['status_label'] ?? '').toString(),
    summary: (json['summary'] ?? '').toString(),
    note: (json['note'] ?? '').toString(),
    createdAt: _parseDate(json['created_at']),
  );
}

class MarriageResult {
  const MarriageResult({
    required this.id,
    required this.status,
    required this.statusLabel,
    this.reportText = '',
    this.decidedAt,
  });

  final int id;
  final String status;
  final String statusLabel;
  final String reportText;
  final DateTime? decidedAt;

  static MarriageResult fromJson(Map json) => MarriageResult(
    id: (json['id'] as num?)?.toInt() ?? 0,
    status: (json['status'] ?? '').toString(),
    statusLabel: (json['status_display'] ?? '').toString(),
    reportText: (json['report_text'] ?? '').toString(),
    decidedAt: _parseDate(json['decided_at']),
  );
}

DateTime? _parseDate(dynamic raw) {
  if (raw == null) return null;
  // رشتهٔ API با آفست (+03:30) در دارت به UTC برمی‌گردد؛ بدون toLocal
  // ساعت تهران (مثلاً ۱۰:۰۰) به‌صورت ۰۶:۳۰ دیده می‌شود.
  final parsed = raw is DateTime ? raw : DateTime.tryParse(raw.toString());
  return parsed?.toLocal();
}
