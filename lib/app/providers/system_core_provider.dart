// lib/app/providers/system_core_provider.dart
import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/system_core_service.dart';
import 'package:smart_admin_app/app/models/system_core_models.dart';

class SystemCoreProvider extends ChangeNotifier {
  final SystemCoreService _service = SystemCoreService();

  // ============================================================
  // 📌 Dashboard
  // ============================================================
  Map<String, dynamic>? _dashboardData;
  bool _isDashboardLoading = false;

  Map<String, dynamic>? get dashboardData => _dashboardData;
  bool get isDashboardLoading => _isDashboardLoading;

  Future<void> loadDashboard({
    required int centerId,
    required int regionId,
  }) async {
    _isDashboardLoading = true;
    notifyListeners();
    final result = await _service.getDashboardSummary(
      centerId: centerId,
      regionId: regionId,
    );
    if (result['success']) _dashboardData = result;
    _isDashboardLoading = false;
    notifyListeners();
  }

  // ============================================================
  // 📌 Audit Logs
  // ============================================================
  List<dynamic> _auditLogs = [];
  bool _isAuditLoading = false;
  int _auditPage = 1;
  int _auditTotalPages = 1;
  int _auditTotalCount = 0;
  String _auditError = '';

  List<dynamic> get auditLogs => _auditLogs;
  bool get isAuditLoading => _isAuditLoading;
  int get auditPage => _auditPage;
  int get auditTotalPages => _auditTotalPages;
  int get auditTotalCount => _auditTotalCount;
  String get auditError => _auditError;

  Future<void> loadAuditLogs({
    int page = 1,
    String module = '',
    String action = '',
    int centerId = -1,
    int regionId = 0,
  }) async {
    _isAuditLoading = true;
    _auditError = '';
    notifyListeners();
    final result = await _service.getAuditLogs(
      page: page,
      module: module,
      action: action,
      centerId: centerId,
      regionId: regionId,
    );
    if (result['success']) {
      _auditLogs = result['results'];
      _auditPage = result['currentPage'];
      _auditTotalPages = result['totalPages'];
      _auditTotalCount = result['count'];
    } else {
      _auditError = result['error'] ?? 'خطا';
    }
    _isAuditLoading = false;
    notifyListeners();
  }

  // ============================================================
  // 📌 User Audit Summary
  // ============================================================
  List<UserAuditSummaryModel> _userSummaries = [];
  bool _isUserSummaryLoading = false;

  List<UserAuditSummaryModel> get userSummaries => _userSummaries;
  bool get isUserSummaryLoading => _isUserSummaryLoading;

  Future<void> loadUserAuditSummary({
    String date = '',
    int centerId = -1,
    int regionId = 0,
  }) async {
    _isUserSummaryLoading = true;
    notifyListeners();
    final result = await _service.getUserAuditSummary(
      date: date,
      centerId: centerId,
      regionId: regionId,
    );
    if (result['success']) {
      _userSummaries = (result['sessions'] as List)
          .map((e) => UserAuditSummaryModel.fromJson(e))
          .toList();
    }
    _isUserSummaryLoading = false;
    notifyListeners();
  }

  // ============================================================
  // 📌 Workflows
  // ============================================================
  List<dynamic> _workflows = [];
  bool _isWorkflowLoading = false;
  int _workflowPage = 1;
  int _workflowTotalPages = 1;

  List<dynamic> get workflows => _workflows;
  bool get isWorkflowLoading => _isWorkflowLoading;
  int get workflowPage => _workflowPage;
  int get workflowTotalPages => _workflowTotalPages;

  Future<void> loadWorkflows({
    int page = 1,
    String module = '',
    String status = '',
    int centerId = -1,
    int regionId = 0,
  }) async {
    _isWorkflowLoading = true;
    notifyListeners();
    final result = await _service.getWorkflows(
      page: page,
      module: module,
      status: status,
      centerId: centerId,
      regionId: regionId,
    );
    if (result['success']) {
      _workflows = result['results'];
      _workflowPage = result['currentPage'];
      _workflowTotalPages = result['totalPages'];
    }
    _isWorkflowLoading = false;
    notifyListeners();
  }

  // ============================================================
  // 📌 Notifications
  // ============================================================
  List<dynamic> _notifications = [];
  bool _isNotificationLoading = false;
  int _unreadCount = 0;

  List<dynamic> get notifications => _notifications;
  bool get isNotificationLoading => _isNotificationLoading;
  int get unreadCount => _unreadCount;

  Future<void> loadNotifications({int page = 1}) async {
    _isNotificationLoading = true;
    notifyListeners();
    final result = await _service.getNotifications(page: page);
    if (result['success']) _notifications = result['results'];
    _isNotificationLoading = false;
    notifyListeners();
  }

  Future<void> loadUnreadCount() async {
    final result = await _service.getUnreadNotificationCount();
    if (result['success']) {
      _unreadCount = result['count'];
      notifyListeners();
    }
  }

  Future<bool> markAsRead(int id) async {
    final result = await _service.markNotificationRead(id);
    if (result['success']) {
      await loadUnreadCount();
      await loadNotifications();
      return true;
    }
    return false;
  }

  Future<bool> markAllAsRead() async {
    final result = await _service.markAllNotificationsRead();
    if (result['success']) {
      await loadUnreadCount();
      await loadNotifications();
      return true;
    }
    return false;
  }

  // ============================================================
  // 📌 Scheduler
  // ============================================================
  List<dynamic> _jobs = [];
  bool _isJobLoading = false;
  int _jobPage = 1;
  int _jobTotalPages = 1;

  List<dynamic> get jobs => _jobs;
  bool get isJobLoading => _isJobLoading;
  int get jobPage => _jobPage;
  int get jobTotalPages => _jobTotalPages;

  Future<void> loadJobs({int page = 1, String? status, String? jobType}) async {
    _isJobLoading = true;
    notifyListeners();
    final result = await _service.getSchedulerJobs(
      page: page,
      status: status,
      jobType: jobType,
    );
    if (result['success']) {
      _jobs = result['results'];
      _jobPage = result['currentPage'];
      _jobTotalPages = result['totalPages'];
    }
    _isJobLoading = false;
    notifyListeners();
  }

  Future<bool> retryJob(int id) async {
    final result = await _service.retryJob(id);
    if (result['success']) {
      await loadJobs(page: _jobPage);
      return true;
    }
    return false;
  }

  Future<bool> cancelJob(int id) async {
    final result = await _service.cancelJob(id);
    if (result['success']) {
      await loadJobs(page: _jobPage);
      return true;
    }
    return false;
  }

  Future<bool> executeAllJobs() async {
    final result = await _service.executeAllPendingJobs();
    if (result['success']) {
      await loadJobs(page: 1);
      return true;
    }
    return false;
  }

  // ============================================================
  // 📌 Score Templates
  // ============================================================
  List<ScoreTemplateModel> _scoreTemplates = [];
  bool _isScoreTemplateLoading = false;
  String? _scoreTemplateError;
  ScoreTemplateModel? _currentScoreTemplate;

  List<ScoreTemplateModel> get scoreTemplates => _scoreTemplates;
  bool get isScoreTemplateLoading => _isScoreTemplateLoading;
  String? get scoreTemplateError => _scoreTemplateError;
  ScoreTemplateModel? get currentScoreTemplate => _currentScoreTemplate;

  Future<void> loadScoreTemplates({int centerId = -1, int regionId = 0}) async {
    _isScoreTemplateLoading = true;
    _scoreTemplateError = null;
    notifyListeners();

    try {
      final result = await _service.getScoreTemplates(
        centerId: centerId,
        regionId: regionId,
      );

      if (result['success']) {
        final data = result['data'];
        // ✅ بررسی نوع داده
        if (data is List) {
          _scoreTemplates = data
              .map(
                (e) => ScoreTemplateModel.fromJson(e as Map<String, dynamic>),
              )
              .toList();
          _scoreTemplateError = null;
        } else if (data is Map) {
          // اگر دیتا به صورت Map برگشت (احتمالاً با کلید data یا results)
          final list = data['data'] ?? data['results'] ?? [];
          if (list is List) {
            _scoreTemplates = list
                .map(
                  (e) => ScoreTemplateModel.fromJson(e as Map<String, dynamic>),
                )
                .toList();
          } else {
            _scoreTemplates = [];
            _scoreTemplateError = 'داده‌های دریافتی نامعتبر است';
          }
        } else {
          _scoreTemplates = [];
          _scoreTemplateError = 'داده‌های دریافتی نامعتبر است';
        }
      } else {
        _scoreTemplateError =
            result['error']?.toString() ?? 'خطا در دریافت قالب‌ها';
        _scoreTemplates = [];
      }
    } catch (e) {
      _scoreTemplateError = e.toString();
      _scoreTemplates = [];
    }

    _isScoreTemplateLoading = false;
    notifyListeners();
  }

  Future<void> loadScoreTemplateDetail(int id) async {
    _isScoreTemplateLoading = true;
    _scoreTemplateError = null;
    notifyListeners();

    try {
      final result = await _service.getScoreTemplateDetail(id);
      if (result['success']) {
        _currentScoreTemplate = ScoreTemplateModel.fromJson(result['data']);
      } else {
        _scoreTemplateError =
            result['error']?.toString() ?? 'خطا در دریافت جزئیات قالب';
      }
    } catch (e) {
      _scoreTemplateError = e.toString();
    }

    _isScoreTemplateLoading = false;
    notifyListeners();
  }

  Future<bool> createScoreTemplate(Map<String, dynamic> data) async {
    try {
      _isScoreTemplateLoading = true;
      _scoreTemplateError = null;
      notifyListeners();

      final result = await _service.createScoreTemplate(data);
      if (result['success']) {
        await loadScoreTemplates();
        return true;
      } else {
        _scoreTemplateError =
            result['error']?.toString() ?? 'خطا در ایجاد قالب';
        _isScoreTemplateLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _scoreTemplateError = e.toString();
      _isScoreTemplateLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateScoreTemplate(int id, Map<String, dynamic> data) async {
    try {
      _isScoreTemplateLoading = true;
      _scoreTemplateError = null;
      notifyListeners();

      final result = await _service.updateScoreTemplate(id, data);
      if (result['success']) {
        await loadScoreTemplates();
        return true;
      } else {
        _scoreTemplateError =
            result['error']?.toString() ?? 'خطا در ویرایش قالب';
        _isScoreTemplateLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _scoreTemplateError = e.toString();
      _isScoreTemplateLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteScoreTemplate(int id) async {
    try {
      _isScoreTemplateLoading = true;
      _scoreTemplateError = null;
      notifyListeners();

      final result = await _service.deleteScoreTemplate(id);
      if (result['success']) {
        await loadScoreTemplates();
        return true;
      } else {
        _scoreTemplateError = result['error']?.toString() ?? 'خطا در حذف قالب';
        _isScoreTemplateLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _scoreTemplateError = e.toString();
      _isScoreTemplateLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 Score Rules
  // ============================================================
  List<ScoreRuleModel> _scoreRules = [];
  bool _isScoreRuleLoading = false;
  String? _scoreRuleError;

  List<ScoreRuleModel> get scoreRules => _scoreRules;
  bool get isScoreRuleLoading => _isScoreRuleLoading;
  String? get scoreRuleError => _scoreRuleError;

  Future<void> loadScoreRules(int templateId) async {
    _isScoreRuleLoading = true;
    _scoreRuleError = null;
    notifyListeners();

    try {
      final result = await _service.getScoreRules(templateId);

      if (result['success']) {
        final rules = result['data'] as List? ?? [];

        _scoreRules = rules.map((e) => ScoreRuleModel.fromJson(e)).toList();

        _scoreRuleError = null;
      } else {
        _scoreRuleError = result['error']?.toString() ?? 'خطا در دریافت قوانین';
        _scoreRules = [];
      }
    } catch (e) {
      _scoreRuleError = e.toString();
      _scoreRules = [];
    }

    _isScoreRuleLoading = false;
    notifyListeners();
  }

  Future<bool> createScoreRule(
    int templateId,
    Map<String, dynamic> data,
  ) async {
    try {
      _isScoreRuleLoading = true;
      _scoreRuleError = null;
      notifyListeners();

      final result = await _service.createScoreRule(templateId, data);
      if (result['success']) {
        await loadScoreRules(templateId);
        return true;
      } else {
        _scoreRuleError = result['error']?.toString() ?? 'خطا در ایجاد قانون';
        _isScoreRuleLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _scoreRuleError = e.toString();
      _isScoreRuleLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateScoreRule(int ruleId, Map<String, dynamic> data) async {
    try {
      _isScoreRuleLoading = true;
      _scoreRuleError = null;
      notifyListeners();

      final result = await _service.updateScoreRule(ruleId, data);
      if (result['success']) {
        if (_currentScoreTemplate != null) {
          await loadScoreRules(_currentScoreTemplate!.id);
        }
        return true;
      } else {
        _scoreRuleError = result['error']?.toString() ?? 'خطا در ویرایش قانون';
        _isScoreRuleLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _scoreRuleError = e.toString();
      _isScoreRuleLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteScoreRule(int ruleId) async {
    try {
      _isScoreRuleLoading = true;
      _scoreRuleError = null;
      notifyListeners();

      final result = await _service.deleteScoreRule(ruleId);
      if (result['success']) {
        if (_currentScoreTemplate != null) {
          await loadScoreRules(_currentScoreTemplate!.id);
        }
        return true;
      } else {
        _scoreRuleError = result['error']?.toString() ?? 'خطا در حذف قانون';
        _isScoreRuleLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _scoreRuleError = e.toString();
      _isScoreRuleLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<Map<String, dynamic>?> testScoreRule(Map<String, dynamic> data) async {
    try {
      final result = await _service.testScoreRule(data);
      if (result['success']) {
        return result['data'];
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<bool> applyRuleOnHistory(int ruleId) async {
    try {
      final result = await _service.applyRuleOnHistory(ruleId);
      return result['success'] ?? false;
    } catch (e) {
      return false;
    }
  }

  // ============================================================
  // 📌 User KPI
  // ============================================================
  Map<String, dynamic>? _userKPIs;
  bool _isUserKPILoading = false;

  Map<String, dynamic>? get userKPIs => _userKPIs;
  bool get isUserKPILoading => _isUserKPILoading;

  Future<void> loadUserKPIs(
    int userId, {
    int periodType = 1,
    String? periodDate,
    int centerId = -1,
    int regionId = 0,
  }) async {
    _isUserKPILoading = true;
    notifyListeners();

    try {
      final result = await _service.getUserKPIs(
        userId,
        periodType: periodType,
        periodDate: periodDate,
        centerId: centerId,
        regionId: regionId,
      );
      if (result['success']) {
        _userKPIs = result['data'];
      }
    } catch (e) {
      _userKPIs = null;
    }

    _isUserKPILoading = false;
    notifyListeners();
  }

  // ============================================================
  // 📌 User Score
  // ============================================================
  Map<String, dynamic>? _userScore;
  bool _isUserScoreLoading = false;

  Map<String, dynamic>? get userScore => _userScore;
  bool get isUserScoreLoading => _isUserScoreLoading;

  Future<void> loadUserScore(
    int userId, {
    int periodType = 1,
    String? periodDate,
    int centerId = -1,
    int regionId = 0,
  }) async {
    _isUserScoreLoading = true;
    notifyListeners();

    try {
      final result = await _service.getUserScore(
        userId,
        periodType: periodType,
        periodDate: periodDate,
        centerId: centerId,
        regionId: regionId,
      );
      if (result['success']) {
        _userScore = result['data'];
      }
    } catch (e) {
      _userScore = null;
    }

    _isUserScoreLoading = false;
    notifyListeners();
  }

  Future<void> loadMyScore({
    int periodType = 1,
    String? periodDate,
    int centerId = -1,
    int regionId = 0,
  }) async {
    _isUserScoreLoading = true;
    notifyListeners();

    try {
      final result = await _service.getMyScore(
        periodType: periodType,
        periodDate: periodDate,
        centerId: centerId,
        regionId: regionId,
      );
      if (result['success']) {
        _userScore = result['data'];
      }
    } catch (e) {
      _userScore = null;
    }

    _isUserScoreLoading = false;
    notifyListeners();
  }

  // ============================================================
  // 📌 Leaderboard
  // ============================================================
  Map<String, dynamic>? _leaderboardData;
  bool _isLeaderboardLoading = false;

  Map<String, dynamic>? get leaderboardData => _leaderboardData;
  bool get isLeaderboardLoading => _isLeaderboardLoading;

  Future<void> loadLeaderboard({
    int period = 3,
    String? date,
    int limit = 100,
    int offset = 0,
    int centerId = -1,
    int regionId = 0,
  }) async {
    _isLeaderboardLoading = true;
    notifyListeners();

    try {
      final result = await _service.getLeaderboard(
        period: period,
        date: date,
        limit: limit,
        offset: offset,
        centerId: centerId,
        regionId: regionId,
      );
      if (result['success']) {
        _leaderboardData = result['data'];
      }
    } catch (e) {
      _leaderboardData = null;
    }

    _isLeaderboardLoading = false;
    notifyListeners();
  }

  // ============================================================
  // 📌 My Rank
  // ============================================================
  Map<String, dynamic>? _myRank;
  bool _isMyRankLoading = false;

  Map<String, dynamic>? get myRank => _myRank;
  bool get isMyRankLoading => _isMyRankLoading;

  Future<void> loadMyRank({
    int period = 3,
    String? date,
    int centerId = -1,
    int regionId = 0,
  }) async {
    _isMyRankLoading = true;
    notifyListeners();

    try {
      final result = await _service.getMyRank(
        period: period,
        date: date,
        centerId: centerId,
        regionId: regionId,
      );
      if (result['success']) {
        _myRank = result['data'];
      }
    } catch (e) {
      _myRank = null;
    }

    _isMyRankLoading = false;
    notifyListeners();
  }

  // ============================================================
  // 📌 Recalculate
  // ============================================================
  Map<String, dynamic>? _recalculateResult;
  bool _isRecalculating = false;

  Map<String, dynamic>? get recalculateResult => _recalculateResult;
  bool get isRecalculating => _isRecalculating;

  Future<Map<String, dynamic>?> recalculatePreview(
    Map<String, dynamic> data,
  ) async {
    try {
      final result = await _service.recalculatePreview(data);
      if (result['success']) {
        return result['data'];
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<bool> recalculate(Map<String, dynamic> data) async {
    _isRecalculating = true;
    notifyListeners();

    try {
      final result = await _service.recalculate(data);
      if (result['success']) {
        _recalculateResult = result['data'];
        _isRecalculating = false;
        notifyListeners();
        return true;
      }
      _isRecalculating = false;
      notifyListeners();
      return false;
    } catch (e) {
      _isRecalculating = false;
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 Reset
  // ============================================================
  void reset() {
    _dashboardData = null;
    _auditLogs = [];
    _userSummaries = [];
    _workflows = [];
    _notifications = [];
    _jobs = [];
    _scoreTemplates = [];
    _scoreRules = [];
    _userKPIs = null;
    _userScore = null;
    _leaderboardData = null;
    _myRank = null;
    _recalculateResult = null;
    notifyListeners();
  }
}
