// lib/models/matchmaking/constants.dart

/// ثابت‌های مربوط به ماژول همسان‌گزینی
class MatchmakingConstants {
  // ============================================================
  // 📌 وضعیت‌های پرونده (CaseStatus)
  // ============================================================

  static const String statusDraft = 'DRAFT';
  static const String statusWaitingMediator = 'WAITING_MEDIATOR';
  static const String statusAssignedToMediator = 'ASSIGNED_TO_MEDIATOR';
  static const String statusMediatorSession = 'MEDIATOR_SESSION';
  static const String statusWaitingCounselor = 'WAITING_COUNSELOR';
  static const String statusCounselorReview = 'COUNSELOR_REVIEW';
  static const String statusClinicalReview = 'CLINICAL_REVIEW';
  static const String statusPsychiatricReferralPending =
      'PSYCHIATRIC_REFERRAL_PENDING';
  static const String statusSmartMatching = 'SMART_MATCHING';
  static const String statusMediation = 'MEDIATION';
  static const String statusMarried = 'MARRIED';
  static const String statusClosed = 'CLOSED';
  static const String statusCancelled = 'CANCELLED';
  static const String statusRejectedByPsychiatrist = 'REJECTED_BY_PSYCHIATRIST';

  static const Map<String, String> statusLabels = {
    statusDraft: 'پیش‌نویس',
    statusWaitingMediator: 'در انتظار واسط',
    statusAssignedToMediator: 'تخصیص به واسط',
    statusMediatorSession: 'جلسه واسط',
    statusWaitingCounselor: 'در انتظار مشاور',
    statusCounselorReview: 'بررسی مشاور',
    statusClinicalReview: 'بررسی بالینی',
    statusPsychiatricReferralPending: 'در انتظار روانپزشک',
    statusSmartMatching: 'جستجوی هوشمند',
    statusMediation: 'معرفی',
    statusMarried: 'ازدواج موفق',
    statusClosed: 'بسته شده',
    statusCancelled: 'لغو شده',
    statusRejectedByPsychiatrist: 'رد توسط روانپزشک',
  };

  static List<String> get allStatuses => statusLabels.keys.toList();
  static List<String> get allStatusLabels => statusLabels.values.toList();

  static String getStatusLabel(String status) {
    return statusLabels[status] ?? 'نامشخص';
  }

  // ============================================================
  // 📌 مراحل پرونده (CaseStep)
  // ============================================================

  static const String stepDashboard = 'DASHBOARD';
  static const String stepFormCompleted = 'FORM_COMPLETED';
  static const String stepAiReviewed = 'AI_REVIEWED';
  static const String stepSecretaryPending = 'SECRETARY_PENDING';
  static const String stepMediatorPending = 'MEDIATOR_PENDING';
  static const String stepMediatorDone = 'MEDIATOR_DONE';
  static const String stepCounselorPending = 'COUNSELOR_PENDING';
  static const String stepCounselorDone = 'COUNSELOR_DONE';
  static const String stepClinicalPending = 'CLINICAL_PENDING';
  static const String stepClinicalDone = 'CLINICAL_DONE';
  static const String stepPsychiatricPending = 'PSYCHIATRIC_PENDING';
  static const String stepPsychiatricApproved = 'PSYCHIATRIC_APPROVED';
  static const String stepSmartSearch = 'SMART_SEARCH';
  static const String stepMediation = 'MEDIATION';
  static const String stepMarried = 'MARRIED';
  static const String stepClosed = 'CLOSED';
  static const String stepCancelled = 'CANCELLED';

  static const Map<String, String> stepLabels = {
    stepDashboard: 'داشبورد',
    stepFormCompleted: 'تکمیل فرم',
    stepAiReviewed: 'بررسی هوش مصنوعی',
    stepSecretaryPending: 'در انتظار منشی',
    stepMediatorPending: 'در انتظار واسط',
    stepMediatorDone: 'تکمیل جلسه واسط',
    stepCounselorPending: 'در انتظار مشاور',
    stepCounselorDone: 'تکمیل جلسه مشاور',
    stepClinicalPending: 'در انتظار بالینی',
    stepClinicalDone: 'تکمیل بررسی بالینی',
    stepPsychiatricPending: 'در انتظار روانپزشک',
    stepPsychiatricApproved: 'تأیید روانپزشک',
    stepSmartSearch: 'جستجوی هوشمند',
    stepMediation: 'معرفی',
    stepMarried: 'ازدواج موفق',
    stepClosed: 'بسته شده',
    stepCancelled: 'لغو شده',
  };

  static String getStepLabel(String step) {
    return stepLabels[step] ?? 'نامشخص';
  }

  static bool isFinalStep(String step) {
    return step == stepMarried || step == stepClosed || step == stepCancelled;
  }

  // ============================================================
  // 📌 وضعیت‌های جلسه (SessionStatus)
  // ============================================================

  static const String sessionScheduled = 'scheduled';
  static const String sessionCompleted = 'completed';
  static const String sessionCancelled = 'cancelled';
  static const String sessionNoShow = 'no_show';

  static const Map<String, String> sessionStatusLabels = {
    sessionScheduled: 'زمان‌بندی شده',
    sessionCompleted: 'انجام شده',
    sessionCancelled: 'لغو شده',
    sessionNoShow: 'عدم حضور',
  };

  static String getSessionStatusLabel(String status) {
    return sessionStatusLabels[status] ?? 'نامشخص';
  }

  // ============================================================
  // 📌 تصمیم بالینی (ClinicalDecision)
  // ============================================================

  static const String decisionApproved = 'approved';
  static const String decisionRejected = 'rejected';

  static const Map<String, String> decisionLabels = {
    decisionApproved: 'تأیید',
    decisionRejected: 'رد',
  };

  static String getDecisionLabel(String decision) {
    return decisionLabels[decision] ?? 'نامشخص';
  }

  // ============================================================
  // 📌 وضعیت ارجاع روانپزشکی (PsychiatricReferralStatus)
  // ============================================================

  static const String psychiatricPending = 'pending';
  static const String psychiatricApproved = 'approved';
  static const String psychiatricRejected = 'rejected';

  static const Map<String, String> psychiatricStatusLabels = {
    psychiatricPending: 'در انتظار',
    psychiatricApproved: 'تأیید',
    psychiatricRejected: 'رد',
  };

  static String getPsychiatricStatusLabel(String status) {
    return psychiatricStatusLabels[status] ?? 'نامشخص';
  }

  // ============================================================
  // 📌 نوع مستند (DocumentType)
  // ============================================================

  static const String docNationalId = 'national_id';
  static const String docBirthCertificate = 'birth_certificate';
  static const String docPhoto = 'photo';
  static const String docPsychiatricLetter = 'psychiatric_letter';
  static const String docConsent = 'consent';
  static const String docOther = 'other';

  static const Map<String, String> documentTypeLabels = {
    docNationalId: 'کارت ملی',
    docBirthCertificate: 'شناسنامه',
    docPhoto: 'عکس',
    docPsychiatricLetter: 'نامه روانپزشک',
    docConsent: 'رضایت‌نامه',
    docOther: 'سایر',
  };

  static String getDocumentTypeLabel(String type) {
    return documentTypeLabels[type] ?? type;
  }

  // ============================================================
  // 📌 منبع مستند (DocumentSource)
  // ============================================================

  static const String sourceCustomer = 'customer';
  static const String sourceMediator = 'mediator';
  static const String sourceCounselor = 'counselor';
  static const String sourceClinical = 'clinical';
  static const String sourceManager = 'manager';
  static const String sourceSystem = 'system';

  // ============================================================
  // 📌 مخاطب مستند (DocumentAudience)
  // ============================================================

  static const String audienceCustomer = 'customer';
  static const String audienceMediator = 'mediator';
  static const String audienceCounselor = 'counselor';
  static const String audienceClinical = 'clinical';
  static const String audienceManagement = 'management';
  static const String audienceAllStaff = 'all_staff';
}

/// Extension برای تبدیل راحت‌تر
extension CaseStatusExtension on String {
  String get statusLabel => MatchmakingConstants.getStatusLabel(this);
  String get stepLabel => MatchmakingConstants.getStepLabel(this);
  String get sessionStatusLabel =>
      MatchmakingConstants.getSessionStatusLabel(this);
  String get decisionLabel => MatchmakingConstants.getDecisionLabel(this);
  String get psychiatricStatusLabel =>
      MatchmakingConstants.getPsychiatricStatusLabel(this);
  String get documentTypeLabel =>
      MatchmakingConstants.getDocumentTypeLabel(this);
}
