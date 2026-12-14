// lib/app/pages/matchmaking/providers/case_provider.dart

import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/matchmaking/services/case_service.dart';
import 'package:smart_admin_app/shared/matchmaking/services/session_service.dart';
import 'package:smart_admin_app/shared/matchmaking/services/case_workflow_runtime_service.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_case_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/mediator_session_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/counselor_session_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/clinical_decision_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/psychiatric_referral_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/case_document_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/case_detail_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/mediator_assessment_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/counselor_assessment_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/case_workflow_runtime.dart';
import 'package:smart_admin_app/shared/_host/app/models/customer_profile_model.dart';

class CaseProvider extends ChangeNotifier {
  final CaseService _caseService = CaseService();
  final SessionService _sessionService = SessionService();
  final CaseWorkflowRuntimeService _workflowRuntimeService =
      CaseWorkflowRuntimeService();

  // ============================================================
  // 📌 State
  // ============================================================

  List<MatchmakingCaseModel> _cases = [];
  CaseDetailModel? _currentCaseDetail;
  MediatorSessionModel? _mediatorSession;
  MediatorAssessmentModel? _mediatorAssessment;
  CounselorAssessmentModel? _counselorAssessment;
  CounselorSessionModel? _counselorSession;
  ClinicalDecisionModel? _clinicalDecision;
  List<PsychiatricReferralModel> _psychiatricReferrals = [];
  List<CaseDocumentModel> _documents = [];
  List<CustomerProfileModel> _customerSearchResults = [];
  bool _isSearchingCustomers = false;

  /// وضعیت گردش‌کار همین پرونده — مراحل مسیر، استپر و اقدامات مجاز کاربر.
  CaseWorkflowRuntime? _caseWorkflow;

  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _error;
  String? _submitError;
  bool _needsClinicalAssignment = false;

  int _currentPage = 0;
  int _totalCount = 0;
  int _totalPages = 1;
  bool _hasMore = false;
  int _casesLoadGen = 0;

  // ============================================================
  // 📌 Getters
  // ============================================================

  List<MatchmakingCaseModel> get cases => _cases;
  CaseDetailModel? get currentCaseDetail => _currentCaseDetail;
  MatchmakingCaseModel? get currentCase => _currentCaseDetail?.caseData;
  MediatorSessionModel? get mediatorSession => _mediatorSession;
  MediatorAssessmentModel? get mediatorAssessment => _mediatorAssessment;
  CounselorAssessmentModel? get counselorAssessment => _counselorAssessment;
  CounselorSessionModel? get counselorSession => _counselorSession;
  ClinicalDecisionModel? get clinicalDecision => _clinicalDecision;
  List<PsychiatricReferralModel> get psychiatricReferrals =>
      _psychiatricReferrals;
  List<CaseDocumentModel> get documents => _documents;
  List<CustomerProfileModel> get customerSearchResults => _customerSearchResults;
  bool get isSearchingCustomers => _isSearchingCustomers;

  CaseWorkflowRuntime? get caseWorkflow => _caseWorkflow;

  /// بعد از ارسال فرم مشاور: آیا پرونده به تخصیص کارشناس بالینی نیاز دارد؟
  bool get needsClinicalAssignment => _needsClinicalAssignment;

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get error => _error;
  String? get submitError => _submitError;

  int get currentPage => _currentPage;
  int get totalCount => _totalCount;
  int get totalPages => _totalPages;
  bool get hasMore => _hasMore;

  // ============================================================
  // 📌 لیست پرونده‌ها
  // ============================================================

  Future<bool> loadCases({
    required int centerId,
    required int regionId,
    String? status,
    List<String>? step,
    List<String>? gender,
    List<String>? state,
    String? search,
    bool refresh = false,
  }) async {
    final gen = ++_casesLoadGen;
    if (refresh) {
      _currentPage = 0;
    }

    _setLoading(true);
    _error = null;

    try {
      final result = await _caseService.getCases(
        page: _currentPage + 1,
        centerId: centerId,
        regionId: regionId,
        status: status,
        step: step,
        gender: gender,
        state: state,
        search: search,
      );

      if (gen != _casesLoadGen) return false;
      _setLoading(false);

      if (result['success']) {
        final List<MatchmakingCaseModel> newCases = result['results'] ?? [];
        final int count = result['count'] ?? 0;
        final int totalPages = result['totalPages'] ?? 1;

        if (refresh) {
          _cases = newCases;
        } else {
          _cases.addAll(newCases);
        }

        _totalCount = count;
        _totalPages = totalPages;
        _hasMore = _cases.length < count;

        notifyListeners();
        return true;
      } else {
        _error = result['error'] ?? 'خطا در دریافت پرونده‌ها';
        notifyListeners();
        return false;
      }
    } catch (e) {
      if (gen != _casesLoadGen) return false;
      _setLoading(false);
      _error = (e is DioException ? e.friendlyMessage : 'خطا در انجام عملیات');
      notifyListeners();
      return false;
    }
  }

  Future<void> loadMoreCases({
    required int centerId,
    required int regionId,
    String? status,
    List<String>? step,
    List<String>? gender,
    List<String>? state,
    String? search,
  }) async {
    if (_isLoading || !_hasMore) return;
    _currentPage++;
    await loadCases(
      centerId: centerId,
      regionId: regionId,
      status: status,
      step: step,
      gender: gender,
      state: state,
      search: search,
    );
  }

  /// بارگذاری یک صفحهٔ مشخص و جایگزینی کامل لیست (برای دکمه‌های قبلی/بعدی)
  Future<bool> loadPage({
    required int page,
    required int centerId,
    required int regionId,
    String? status,
    List<String>? step,
    List<String>? gender,
    List<String>? state,
    String? search,
  }) async {
    if (_isLoading) return false;

    _currentPage = page;
    _setLoading(true);
    _error = null;

    try {
      final result = await _caseService.getCases(
        page: page + 1,
        centerId: centerId,
        regionId: regionId,
        status: status,
        step: step,
        gender: gender,
        state: state,
        search: search,
      );

      _setLoading(false);

      if (result['success']) {
        _cases = result['results'] ?? [];
        _totalCount = result['count'] ?? 0;
        _totalPages = result['totalPages'] ?? 1;
        _hasMore = _cases.length < _totalCount;
        notifyListeners();
        return true;
      } else {
        _error = result['error'] ?? 'خطا در دریافت پرونده‌ها';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setLoading(false);
      _error = (e is DioException ? e.friendlyMessage : 'خطا در انجام عملیات');
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 جستجوی مشتری
  // ============================================================

  Future<List<CustomerProfileModel>> searchCustomers({
    required String query,
    required int centerId,
    required int regionId,
  }) async {
    if (_isSearchingCustomers) return _customerSearchResults;

    _isSearchingCustomers = true;
    notifyListeners();

    try {
      final result = await _caseService.searchCustomers(
        query: query,
        centerId: centerId,
        regionId: regionId,
      );

      _isSearchingCustomers = false;

      if (result['success']) {
        _customerSearchResults = result['data'] ?? [];
      } else {
        _customerSearchResults = [];
      }

      notifyListeners();
      return _customerSearchResults;
    } catch (e) {
      _isSearchingCustomers = false;
      _customerSearchResults = [];
      notifyListeners();
      return _customerSearchResults;
    }
  }

  // ============================================================
  // 📌 ایجاد پرونده جدید
  // ============================================================

  Future<bool> createCase({
    required int customerId,
    required int centerId,
    required int regionId,
  }) async {
    _setSubmitting(true);
    _submitError = null;

    try {
      final result = await _caseService.createCase(
        customerId: customerId,
        centerId: centerId,
        regionId: regionId,
      );

      _setSubmitting(false);

      if (result['success']) {
        notifyListeners();
        return true;
      } else {
        _submitError = result['error'] ?? 'خطا در ایجاد پرونده';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setSubmitting(false);
      _submitError = 'خطا در ارتباط با سرور';
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 جزئیات پرونده
  // ============================================================

  Future<bool> loadCaseDetail({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    _setLoading(true);
    _error = null;

    try {
      final result = await _caseService.getCaseDetail(
        caseId: caseId,
        centerId: centerId,
        regionId: regionId,
      );

      _setLoading(false);

      if (result['success']) {
        _currentCaseDetail = result['data'];
        notifyListeners();
        return true;
      } else {
        _error = result['error'] ?? 'خطا در دریافت جزئیات پرونده';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setLoading(false);
      _error = (e is DioException ? e.friendlyMessage : 'خطا در انجام عملیات');
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 گردش‌کار همین پرونده (Runtime)
  // ============================================================

  /// بارگذاری مسیر فعال، مرحلهٔ جاری و اقدامات مجاز از گردش‌کار پرونده.
  /// منبع یگانه برای Stepper داینامیک و دکمه‌های نقش؛ هیچ ترتیبی این‌جا ساخته نمی‌شود.
  Future<bool> loadCaseWorkflow({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      _caseWorkflow = await _workflowRuntimeService.currentStep(
        caseId,
        centerId: centerId,
        regionId: regionId,
      );
      notifyListeners();
      return _caseWorkflow != null;
    } catch (e) {
      // نبود گردش‌کار نباید بقیهٔ صفحه را بشکند؛ مسیر قدیمی همچنان کار می‌کند.
      _caseWorkflow = null;
      notifyListeners();
      return false;
    }
  }

  /// پیشروی پرونده به ویژگی بعدیِ فعال (یا ویژگی مشخص‌شده) و بازخوانی وضعیت کامل.
  /// سرویس advance خودش بعد از پیشروی current-step تازه برمی‌گرداند.
  Future<bool> advanceCaseWorkflow({
    required int caseId,
    String? feature,
    String? toStep,
    String note = '',
    required int centerId,
    required int regionId,
  }) async {
    _setSubmitting(true);
    _submitError = null;

    try {
      _caseWorkflow = await _workflowRuntimeService.advance(
        caseId,
        feature: feature,
        toStep: toStep,
        note: note,
        centerId: centerId,
        regionId: regionId,
      );
      _setSubmitting(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setSubmitting(false);
      _submitError = 'خطا در ارتباط با سرور';
      notifyListeners();
      return false;
    }
  }

  /// بعد از هر عملیات نوشتنی، وضعیت گردش‌کار هم تازه می‌شود تا استپر و دکمه‌ها
  /// دقیقاً منطبق بر مسیر همین پرونده بمانند.
  Future<void> _refreshWorkflow({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    await loadCaseWorkflow(
      caseId: caseId,
      centerId: centerId,
      regionId: regionId,
    );
  }

  // ============================================================
  // 📌 جلسه واسط
  // ============================================================

  Future<bool> loadMediatorSession({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    _setLoading(true);

    try {
      final result = await _sessionService.getMediatorSession(
        caseId: caseId,
        centerId: centerId,
        regionId: regionId,
      );

      _setLoading(false);

      if (result['success']) {
        _mediatorSession = result['data'];
        notifyListeners();
        return true;
      } else {
        _mediatorSession = null;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setLoading(false);
      _mediatorSession = null;
      notifyListeners();
      return false;
    }
  }

  Future<bool> createMediatorSession({
    required int caseId,
    required DateTime scheduledAt,
    required int centerId,
    required int regionId,
  }) async {
    _setSubmitting(true);
    _submitError = null;

    try {
      final result = await _sessionService.createMediatorSession(
        caseId: caseId,
        scheduledAt: scheduledAt,
        centerId: centerId,
        regionId: regionId,
      );

      _setSubmitting(false);

      if (result['success']) {
        _mediatorSession = result['data'];

        // ✅ این خط مهم‌ترین بخش اصلاح است!
        notifyListeners(); // به UI اعلام کن که جلسه ایجاد شده است

        return true;
      } else {
        _submitError = result['error'] ?? 'خطا در ایجاد جلسه واسط';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setSubmitting(false);
      _submitError = 'خطا در ارتباط با سرور';
      notifyListeners();
      return false;
    }
  }

  Future<bool> completeMediatorSession({
    required int sessionId, // ✅ changed from caseId to sessionId
    Map<String, dynamic>? assessmentData,
    required int centerId,
    required int regionId,
  }) async {
    _setSubmitting(true);
    _submitError = null;

    try {
      final result = await _sessionService.completeMediatorSession(
        sessionId: sessionId, // ✅ استفاده از sessionId
        assessmentData: assessmentData,
        centerId: centerId,
        regionId: regionId,
      );

      _setSubmitting(false);

      if (result['success']) {
        _mediatorSession = result['data'];
        notifyListeners();
        return true;
      } else {
        _submitError = result['error'] ?? 'خطا در تکمیل جلسه واسط';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setSubmitting(false);
      _submitError = 'خطا در ارتباط با سرور';
      notifyListeners();
      return false;
    }
  }

  Future<bool> cancelMediatorSession({
    required int sessionId, // ✅ changed from caseId to sessionId
    required int centerId,
    required int regionId,
  }) async {
    _setSubmitting(true);
    _submitError = null;

    try {
      final result = await _sessionService.cancelMediatorSession(
        sessionId: sessionId, // ✅ استفاده از sessionId
        centerId: centerId,
        regionId: regionId,
      );

      _setSubmitting(false);

      if (result['success']) {
        // پس از لغو، جلسه را دوباره لود می‌کنیم تا استیت آپدیت شود
        // اما برای این کار باید caseId را داشته باشیم
        // اگر sessionId را داریم، می‌توانیم caseId را از session بگیریم
        if (_mediatorSession != null) {
          await loadMediatorSession(
            caseId: _mediatorSession!.caseId,
            centerId: centerId,
            regionId: regionId,
          );
        }
        return true;
      } else {
        _submitError = result['error'] ?? 'خطا در لغو جلسه واسط';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setSubmitting(false);
      _submitError = 'خطا در ارتباط با سرور';
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 فرم ارزیابی واسط
  // ============================================================

  Future<bool> loadMediatorAssessment({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final result = await _caseService.getMediatorAssessment(
        caseId: caseId,
        centerId: centerId,
        regionId: regionId,
      );

      if (result['success']) {
        _mediatorAssessment = result['data'];
        notifyListeners();
        return true;
      } else {
        _mediatorAssessment = null;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _mediatorAssessment = null;
      notifyListeners();
      return false;
    }
  }

  Future<bool> saveMediatorAssessment({
    required int caseId,
    required String idVerification,
    required String personalInfoCheck,
    required List<String> premarriageMaturities,
    required List<String> needMoreChecks,
    required String overallReport,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    _setSubmitting(true);
    _submitError = null;

    try {
      final result = await _caseService.saveMediatorAssessment(
        caseId: caseId,
        idVerification: idVerification,
        personalInfoCheck: personalInfoCheck,
        premarriageMaturities: premarriageMaturities,
        needMoreChecks: needMoreChecks,
        overallReport: overallReport,
        note: note,
        centerId: centerId,
        regionId: regionId,
      );

      _setSubmitting(false);

      if (result['success']) {
        _mediatorAssessment = result['data'];
        await loadMediatorSession(
          caseId: caseId,
          centerId: centerId,
          regionId: regionId,
        );
        notifyListeners();
        return true;
      } else {
        _submitError = result['error'] ?? 'خطا در ذخیره فرم ارزیابی واسط';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setSubmitting(false);
      _submitError = 'خطا در ارتباط با سرور';
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 فرم ارزیابی مشاور
  // ============================================================

  Future<bool> loadCounselorAssessment({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final result = await _caseService.getCounselorAssessment(
        caseId: caseId,
        centerId: centerId,
        regionId: regionId,
      );

      if (result['success']) {
        _counselorAssessment = result['data'];
        notifyListeners();
        return true;
      } else {
        _counselorAssessment = null;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _counselorAssessment = null;
      notifyListeners();
      return false;
    }
  }

  Future<bool> saveCounselorAssessment({
    required int caseId,
    required String specialistHistory,
    required List<String> personalityDisorders,
    required List<String> anxietyDisorders,
    required List<String> moodDisorders,
    required List<String> psychosisDisorders,
    String? perfectionism,
    String? identityFormation,
    String? intellectualMaturity,
    String? socialMaturity,
    String? independentPersonality,
    String? angerIntensity,
    String? responsibility,
    String? sexualNeedLevel,
    String? otherTraits,
    String? otherTraitsDetail,
    required List<String> behavioralRisks,
    required String attachmentStyle,
    required String communicationSkill,
    String? conflictResolution,
    String? flexibility,
    String? emotionManagement,
    String? decisionMakingLevel,
    required List<String> futureChallenges,
    required String applicantStatus,
    List<Map<String, String>>? requiredWorkshops,
    String? counselorNotes,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    _setSubmitting(true);
    _submitError = null;

    try {
      final result = await _caseService.saveCounselorAssessment(
        caseId: caseId,
        specialistHistory: specialistHistory,
        personalityDisorders: personalityDisorders,
        anxietyDisorders: anxietyDisorders,
        moodDisorders: moodDisorders,
        psychosisDisorders: psychosisDisorders,
        perfectionism: perfectionism,
        identityFormation: identityFormation,
        intellectualMaturity: intellectualMaturity,
        socialMaturity: socialMaturity,
        independentPersonality: independentPersonality,
        angerIntensity: angerIntensity,
        responsibility: responsibility,
        sexualNeedLevel: sexualNeedLevel,
        otherTraits: otherTraits,
        otherTraitsDetail: otherTraitsDetail,
        behavioralRisks: behavioralRisks,
        attachmentStyle: attachmentStyle,
        communicationSkill: communicationSkill,
        conflictResolution: conflictResolution,
        flexibility: flexibility,
        emotionManagement: emotionManagement,
        decisionMakingLevel: decisionMakingLevel,
        futureChallenges: futureChallenges,
        applicantStatus: applicantStatus,
        requiredWorkshops: requiredWorkshops,
        counselorNotes: counselorNotes,
        note: note,
        centerId: centerId,
        regionId: regionId,
      );

      _setSubmitting(false);

      if (result['success']) {
        _counselorAssessment = result['data'];
        _needsClinicalAssignment = result['needs_clinical_assignment'] == true;
        notifyListeners();
        return true;
      } else {
        _submitError = result['error'] ?? 'خطا در ذخیره فرم ارزیابی مشاور';
        _needsClinicalAssignment = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setSubmitting(false);
      _submitError = 'خطا در ارتباط با سرور';
      _needsClinicalAssignment = false;
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 جلسه مشاور
  // ============================================================

  Future<bool> loadCounselorSession({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    _setLoading(true);

    try {
      final result = await _sessionService.getCounselorSession(
        caseId: caseId,
        centerId: centerId,
        regionId: regionId,
      );

      _setLoading(false);

      if (result['success']) {
        _counselorSession = result['data'];
        notifyListeners();
        return true;
      } else {
        _counselorSession = null;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setLoading(false);
      _counselorSession = null;
      notifyListeners();
      return false;
    }
  }

  Future<bool> createCounselorSession({
    required int caseId,
    required DateTime scheduledAt,
    String? location,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    _setSubmitting(true);
    _submitError = null;

    try {
      final result = await _sessionService.createCounselorSession(
        caseId: caseId,
        scheduledAt: scheduledAt,
        location: location,
        note: note,
        centerId: centerId,
        regionId: regionId,
      );

      _setSubmitting(false);

      if (result['success']) {
        _counselorSession = result['data'];
        notifyListeners();
        return true;
      } else {
        _submitError = result['error'] ?? 'خطا در ایجاد جلسه مشاور';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setSubmitting(false);
      _submitError = 'خطا در ارتباط با سرور';
      notifyListeners();
      return false;
    }
  }

  Future<bool> completeCounselorSession({
    required int sessionId, // ✅ changed from caseId to sessionId
    Map<String, dynamic>? assessmentData,
    required int centerId,
    required int regionId,
  }) async {
    _setSubmitting(true);
    _submitError = null;

    try {
      final result = await _sessionService.completeCounselorSession(
        sessionId: sessionId,
        assessmentData: assessmentData,
        centerId: centerId,
        regionId: regionId,
      );

      _setSubmitting(false);

      if (result['success']) {
        _counselorSession = result['data'];
        notifyListeners();
        return true;
      } else {
        _submitError = result['error'] ?? 'خطا در تکمیل جلسه مشاور';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setSubmitting(false);
      _submitError = 'خطا در ارتباط با سرور';
      notifyListeners();
      return false;
    }
  }

  Future<bool> cancelCounselorSession({
    required int sessionId, // ✅ changed from caseId to sessionId
    required int centerId,
    required int regionId,
  }) async {
    _setSubmitting(true);
    _submitError = null;

    try {
      final result = await _sessionService.cancelCounselorSession(
        sessionId: sessionId,
        centerId: centerId,
        regionId: regionId,
      );

      _setSubmitting(false);

      if (result['success']) {
        if (_counselorSession != null) {
          await loadCounselorSession(
            caseId: _counselorSession!.caseId,
            centerId: centerId,
            regionId: regionId,
          );
        }
        return true;
      } else {
        _submitError = result['error'] ?? 'خطا در لغو جلسه مشاور';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setSubmitting(false);
      _submitError = 'خطا در ارتباط با سرور';
      notifyListeners();
      return false;
    }
  }
  // ============================================================
  // 📌 تصمیم بالینی
  // ============================================================

  Future<bool> loadClinicalDecision({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    _setLoading(true);

    try {
      final result = await _caseService.getClinicalDecision(
        caseId: caseId,
        centerId: centerId,
        regionId: regionId,
      );

      _setLoading(false);

      if (result['success']) {
        _clinicalDecision = result['data'];
        notifyListeners();
        return true;
      } else {
        _clinicalDecision = null;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setLoading(false);
      _clinicalDecision = null;
      notifyListeners();
      return false;
    }
  }

  Future<bool> createClinicalDecision({
    required int caseId,
    required String decision,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    _setSubmitting(true);
    _submitError = null;

    try {
      final result = await _caseService.createClinicalDecision(
        caseId: caseId,
        decision: decision,
        note: note,
        centerId: centerId,
        regionId: regionId,
      );

      _setSubmitting(false);

      if (result['success']) {
        _clinicalDecision = result['data'];
        notifyListeners();
        return true;
      } else {
        _submitError = result['error'] ?? 'خطا در ثبت تصمیم بالینی';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setSubmitting(false);
      _submitError = 'خطا در ارتباط با سرور';
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 ارجاع روانپزشکی
  // ============================================================

  Future<bool> loadPsychiatricReferrals({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    _setLoading(true);

    try {
      final result = await _caseService.getPsychiatricReferrals(
        caseId: caseId,
        centerId: centerId,
        regionId: regionId,
      );

      _setLoading(false);

      if (result['success']) {
        _psychiatricReferrals = result['data'] ?? [];
        notifyListeners();
        return true;
      } else {
        _psychiatricReferrals = [];
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setLoading(false);
      _psychiatricReferrals = [];
      notifyListeners();
      return false;
    }
  }

  Future<bool> createPsychiatricReferral({
    required int caseId,
    required String psychiatristName,
    String? psychiatristCenter,
    required int centerId,
    required int regionId,
  }) async {
    _setSubmitting(true);
    _submitError = null;

    try {
      final result = await _caseService.createPsychiatricReferral(
        caseId: caseId,
        psychiatristName: psychiatristName,
        psychiatristCenter: psychiatristCenter,
        centerId: centerId,
        regionId: regionId,
      );

      _setSubmitting(false);

      if (result['success']) {
        await loadPsychiatricReferrals(
          caseId: caseId,
          centerId: centerId,
          regionId: regionId,
        );
        return true;
      } else {
        _submitError = result['error'] ?? 'خطا در ایجاد ارجاع روانپزشکی';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setSubmitting(false);
      _submitError = 'خطا در ارتباط با سرور';
      notifyListeners();
      return false;
    }
  }

  Future<bool> approvePsychiatricReferral({
    required int referralId,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    _setSubmitting(true);
    _submitError = null;

    try {
      final result = await _caseService.approvePsychiatricReferral(
        referralId: referralId,
        note: note,
        centerId: centerId,
        regionId: regionId,
      );

      _setSubmitting(false);

      if (result['success']) {
        final index = _psychiatricReferrals.indexWhere(
          (r) => r.id == referralId,
        );
        if (index != -1) {
          _psychiatricReferrals[index] = result['data'];
          notifyListeners();
        }
        return true;
      } else {
        _submitError = result['error'] ?? 'خطا در تأیید نتیجه روانپزشکی';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setSubmitting(false);
      _submitError = 'خطا در ارتباط با سرور';
      notifyListeners();
      return false;
    }
  }

  Future<bool> rejectPsychiatricReferral({
    required int referralId,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    _setSubmitting(true);
    _submitError = null;

    try {
      final result = await _caseService.rejectPsychiatricReferral(
        referralId: referralId,
        note: note,
        centerId: centerId,
        regionId: regionId,
      );

      _setSubmitting(false);

      if (result['success']) {
        final index = _psychiatricReferrals.indexWhere(
          (r) => r.id == referralId,
        );
        if (index != -1) {
          _psychiatricReferrals[index] = result['data'];
          notifyListeners();
        }
        return true;
      } else {
        _submitError = result['error'] ?? 'خطا در رد نتیجه روانپزشکی';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setSubmitting(false);
      _submitError = 'خطا در ارتباط با سرور';
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 عملیات پرونده
  // ============================================================

  Future<bool> sendToCounselor({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    _setSubmitting(true);
    _submitError = null;

    try {
      final result = await _caseService.sendToCounselor(
        caseId: caseId,
        centerId: centerId,
        regionId: regionId,
      );

      _setSubmitting(false);

      if (result['success']) {
        await loadCaseDetail(
          caseId: caseId,
          centerId: centerId,
          regionId: regionId,
        );
        await _refreshWorkflow(
          caseId: caseId,
          centerId: centerId,
          regionId: regionId,
        );
        return true;
      } else {
        _submitError = result['error'] ?? 'خطا در ارسال به مشاور';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setSubmitting(false);
      _submitError = 'خطا در ارتباط با سرور';
      notifyListeners();
      return false;
    }
  }

  Future<bool> sendToClinical({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    _setSubmitting(true);
    _submitError = null;

    try {
      final result = await _caseService.sendToClinical(
        caseId: caseId,
        centerId: centerId,
        regionId: regionId,
      );

      _setSubmitting(false);

      if (result['success']) {
        await loadCaseDetail(
          caseId: caseId,
          centerId: centerId,
          regionId: regionId,
        );
        await _refreshWorkflow(
          caseId: caseId,
          centerId: centerId,
          regionId: regionId,
        );
        return true;
      } else {
        _submitError = result['error'] ?? 'خطا در ارسال به بالینی';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setSubmitting(false);
      _submitError = 'خطا در ارتباط با سرور';
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 تغییر مسئول پرونده
  // ============================================================

  Future<bool> changeAssignee({
    required int caseId,
    required String role,
    int? userId,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    _setSubmitting(true);
    _submitError = null;

    try {
      final result = await _caseService.changeAssignee(
        caseId: caseId,
        role: role,
        userId: userId,
        note: note,
        centerId: centerId,
        regionId: regionId,
      );

      _setSubmitting(false);

      if (result['success']) {
        // به‌روزرسانی اطلاعات پرونده
        await loadCaseDetail(
          caseId: caseId,
          centerId: centerId,
          regionId: regionId,
        );
        await _refreshWorkflow(
          caseId: caseId,
          centerId: centerId,
          regionId: regionId,
        );
        return true;
      } else {
        _submitError = result['error'] ?? 'خطا در تغییر مسئول';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setSubmitting(false);
      _submitError = 'خطا در ارتباط با سرور';
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 تنظیم جلسه اول توسط منشی
  // ============================================================

  Future<bool> secretarySetup({
    required int caseId,
    required int mediatorId,
    required int counselorId,
    required DateTime mediatorScheduledAt,
    required DateTime counselorScheduledAt,
    required String mediatorLocation,
    required String counselorLocation,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    _setSubmitting(true);
    _submitError = null;

    try {
      final result = await _caseService.secretarySetup(
        caseId: caseId,
        mediatorId: mediatorId,
        counselorId: counselorId,
        mediatorScheduledAt: mediatorScheduledAt,
        counselorScheduledAt: counselorScheduledAt,
        mediatorLocation: mediatorLocation,
        counselorLocation: counselorLocation,
        note: note,
        centerId: centerId,
        regionId: regionId,
      );

      _setSubmitting(false);

      if (result['success']) {
        // به‌روزرسانی اطلاعات پرونده
        await loadCaseDetail(
          caseId: caseId,
          centerId: centerId,
          regionId: regionId,
        );
        await _refreshWorkflow(
          caseId: caseId,
          centerId: centerId,
          regionId: regionId,
        );
        return true;
      } else {
        _submitError = result['error'] ?? 'خطا در تنظیم جلسه اول';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setSubmitting(false);
      _submitError = 'خطا در ارتباط با سرور';
      notifyListeners();
      return false;
    }
  }

  Future<bool> closeCase({
    required int caseId,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    _setSubmitting(true);
    _submitError = null;

    try {
      final result = await _caseService.closeCase(
        caseId: caseId,
        note: note,
        centerId: centerId,
        regionId: regionId,
      );

      _setSubmitting(false);

      if (result['success']) {
        await loadCaseDetail(
          caseId: caseId,
          centerId: centerId,
          regionId: regionId,
        );
        await _refreshWorkflow(
          caseId: caseId,
          centerId: centerId,
          regionId: regionId,
        );
        return true;
      } else {
        _submitError = result['error'] ?? 'خطا در بستن پرونده';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setSubmitting(false);
      _submitError = 'خطا در ارتباط با سرور';
      notifyListeners();
      return false;
    }
  }

  Future<bool> cancelCase({
    required int caseId,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    _setSubmitting(true);
    _submitError = null;

    try {
      final result = await _caseService.cancelCase(
        caseId: caseId,
        note: note,
        centerId: centerId,
        regionId: regionId,
      );

      _setSubmitting(false);

      if (result['success']) {
        await loadCaseDetail(
          caseId: caseId,
          centerId: centerId,
          regionId: regionId,
        );
        await _refreshWorkflow(
          caseId: caseId,
          centerId: centerId,
          regionId: regionId,
        );
        return true;
      } else {
        _submitError = result['error'] ?? 'خطا در لغو پرونده';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setSubmitting(false);
      _submitError = 'خطا در ارتباط با سرور';
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 مستندات
  // ============================================================

  Future<bool> loadDocuments({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    _setLoading(true);

    try {
      final result = await _caseService.getDocuments(
        caseId: caseId,
        centerId: centerId,
        regionId: regionId,
      );

      _setLoading(false);

      if (result['success']) {
        _documents = result['results'] ?? [];
        notifyListeners();
        return true;
      } else {
        _documents = [];
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setLoading(false);
      _documents = [];
      notifyListeners();
      return false;
    }
  }

  Future<bool> uploadDocument({
    required int caseId,
    required String title,
    required String documentType,
    required dynamic file,
    String? description,
    String? audience,
    required int centerId,
    required int regionId,
  }) async {
    _setSubmitting(true);
    _submitError = null;

    try {
      final result = await _caseService.uploadDocument(
        caseId: caseId,
        title: title,
        documentType: documentType,
        file: file,
        description: description,
        audience: audience,
        centerId: centerId,
        regionId: regionId,
      );

      _setSubmitting(false);

      if (result['success']) {
        await loadDocuments(
          caseId: caseId,
          centerId: centerId,
          regionId: regionId,
        );
        return true;
      } else {
        _submitError = result['error'] ?? 'خطا در آپلود مستند';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setSubmitting(false);
      _submitError = 'خطا در ارتباط با سرور';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteDocument({
    required int documentId,
    required int centerId,
    required int regionId,
  }) async {
    _setSubmitting(true);
    _submitError = null;

    try {
      final result = await _caseService.deleteDocument(
        documentId: documentId,
        centerId: centerId,
        regionId: regionId,
      );

      _setSubmitting(false);

      if (result['success']) {
        _documents.removeWhere((d) => d.id == documentId);
        notifyListeners();
        return true;
      } else {
        _submitError = result['error'] ?? 'خطا در حذف مستند';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setSubmitting(false);
      _submitError = 'خطا در ارتباط با سرور';
      notifyListeners();
      return false;
    }
  }

  Future<List<int>?> downloadDocument(String url) async {
    try {
      final result = await _caseService.downloadDocument(url);
      if (result['success']) {
        return result['bytes'] as List<int>;
      }
      _submitError = result['error'] ?? 'خطا در دانلود مستند';
      return null;
    } catch (e) {
      _submitError = 'خطا در ارتباط با سرور';
      return null;
    }
  }

  // ============================================================
  // 📌 انتقال مرحله
  // ============================================================

  Future<bool> transitionCase({
    required int caseId,
    required String toStep,
    String? note,
    bool force = false,
    required int centerId,
    required int regionId,
  }) async {
    _setSubmitting(true);
    _submitError = null;

    try {
      final result = await _caseService.transitionCase(
        caseId: caseId,
        toStep: toStep,
        note: note,
        force: force,
        centerId: centerId,
        regionId: regionId,
      );

      _setSubmitting(false);

      if (result['success']) {
        await loadCaseDetail(
          caseId: caseId,
          centerId: centerId,
          regionId: regionId,
        );
        await _refreshWorkflow(
          caseId: caseId,
          centerId: centerId,
          regionId: regionId,
        );
        return true;
      } else {
        _submitError = result['error'] ?? 'خطا در انتقال مرحله';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setSubmitting(false);
      _submitError = 'خطا در ارتباط با سرور';
      notifyListeners();
      return false;
    }
  }

  Future<Map<String, dynamic>?> getAvailableTransitions({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final result = await _caseService.getAvailableTransitions(
        caseId: caseId,
        centerId: centerId,
        regionId: regionId,
      );

      if (result['success']) {
        return result['data'];
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // ============================================================
  // 📌 Helpers
  // ============================================================

  void goToPreviousPage() {
    if (_currentPage > 0) {
      _currentPage--;
      notifyListeners();
    }
  }

  void goToNextPage() {
    if (_hasMore) {
      _currentPage++;
      notifyListeners();
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setSubmitting(bool value) {
    _isSubmitting = value;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    _submitError = null;
    notifyListeners();
  }

  // ============================================================
  // 📌 تخصیص دوره/آزمون (شرط جستجوی هوشمند)
  // ============================================================

  Future<Map<String, dynamic>> searchCoursesForAssignment({
    required int caseId,
    required String query,
    required int centerId,
    required int regionId,
  }) async {
    return _caseService.searchCoursesForAssignment(
      caseId: caseId,
      query: query,
      centerId: centerId,
      regionId: regionId,
    );
  }

  Future<Map<String, dynamic>> listExamsForAssignment({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    return _caseService.listExamsForAssignment(
      caseId: caseId,
      centerId: centerId,
      regionId: regionId,
    );
  }

  Future<Map<String, dynamic>> assignCourseExam({
    required int caseId,
    required List<Map<String, dynamic>> items,
    required int centerId,
    required int regionId,
  }) async {
    return _caseService.assignCourseExam(
      caseId: caseId,
      items: items,
      centerId: centerId,
      regionId: regionId,
    );
  }

  Future<Map<String, dynamic>> listCourseExamAssignments({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    return _caseService.listCourseExamAssignments(
      caseId: caseId,
      centerId: centerId,
      regionId: regionId,
    );
  }

  /// لیست دوره/آزمون‌های تخصیصی پروندهٔ خود متقاضی (توکن مشتری — فقط مشاهده).
  Future<Map<String, dynamic>> listMyCourseExamAssignments() async {
    return _caseService.listMyCourseExamAssignments();
  }

  Future<Map<String, dynamic>> updateCourseExamStatus({
    required int assignmentId,
    required String status,
    required int centerId,
    required int regionId,
  }) async {
    return _caseService.updateCourseExamStatus(
      assignmentId: assignmentId,
      status: status,
      centerId: centerId,
      regionId: regionId,
    );
  }

  Future<Map<String, dynamic>> unassignCourseExam({
    required int assignmentId,
    required int centerId,
    required int regionId,
  }) async {
    return _caseService.unassignCourseExam(
      assignmentId: assignmentId,
      centerId: centerId,
      regionId: regionId,
    );
  }

  void reset() {
    _cases = [];
    _currentCaseDetail = null;
    _caseWorkflow = null;
    _mediatorSession = null;
    _counselorSession = null;
    _clinicalDecision = null;
    _psychiatricReferrals = [];
    _documents = [];
    _customerSearchResults = [];
    _isSearchingCustomers = false;
    _isLoading = false;
    _isSubmitting = false;
    _error = null;
    _submitError = null;
    _currentPage = 0;
    _totalCount = 0;
    _totalPages = 1;
    _hasMore = false;
    notifyListeners();
  }
}
