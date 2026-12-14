// lib/app/models/system_core_models.dart

// =============================================
// ✅ متدهای کمکی
// =============================================
int _toInt(dynamic value, {int defaultValue = 0}) {
  if (value == null) return defaultValue;
  if (value is int) return value;
  if (value is String) return int.tryParse(value) ?? defaultValue;
  if (value is double) return value.toInt();
  if (value is bool) return value ? 1 : 0;
  return defaultValue;
}

String _toString(dynamic value, {String defaultValue = ''}) {
  if (value == null) return defaultValue;
  if (value is String) return value;
  return value.toString();
}

bool _toBool(dynamic value, {bool defaultValue = true}) {
  if (value == null) return defaultValue;
  if (value is bool) return value;
  if (value is int) return value == 1;
  if (value is String) {
    final lower = value.toLowerCase();
    return lower == 'true' || lower == '1';
  }
  return defaultValue;
}

double _toDouble(dynamic value, {double defaultValue = 0.0}) {
  if (value == null) return defaultValue;
  if (value is double) return value;
  if (value is int) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? defaultValue;
  return defaultValue;
}

// ============================================================
// 📌 1. Dashboard Stats
// ============================================================
class DashboardStats {
  final int totalAuditLogs;
  final int activeWorkflows;
  final int pendingJobs;
  final int unreadNotifications;
  final int totalKpis;
  final int totalScoreTemplates;

  DashboardStats({
    required this.totalAuditLogs,
    required this.activeWorkflows,
    required this.pendingJobs,
    required this.unreadNotifications,
    required this.totalKpis,
    required this.totalScoreTemplates,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    return DashboardStats(
      totalAuditLogs: _toInt(json['total_audit_logs']),
      activeWorkflows: _toInt(json['active_workflows']),
      pendingJobs: _toInt(json['pending_jobs']),
      unreadNotifications: _toInt(json['unread_notifications']),
      totalKpis: _toInt(json['total_kpis']),
      totalScoreTemplates: _toInt(json['total_score_templates']),
    );
  }
}

// ============================================================
// 📌 2. Audit Log
// ============================================================
class AuditLogModel {
  final int id;
  final String? userName;
  final String module;
  final String entityType;
  final int? entityId;
  final String entityTitle;
  final String actionDisplay;
  final String statusDisplay;
  final String? description;
  final String createdAt;
  final Map<String, dynamic>? beforeData;
  final Map<String, dynamic>? afterData;

  bool isSelected;

  AuditLogModel({
    required this.id,
    this.userName,
    required this.module,
    required this.entityType,
    this.entityId,
    required this.entityTitle,
    required this.actionDisplay,
    required this.statusDisplay,
    this.description,
    required this.createdAt,
    this.beforeData,
    this.afterData,
    this.isSelected = false,
  });

  factory AuditLogModel.fromJson(Map<String, dynamic> json) {
    return AuditLogModel(
      id: _toInt(json['id']),
      userName: json['user_name']?.toString(),
      module: _toString(json['module']),
      entityType: _toString(json['entity_type']),
      entityId: json['entity_id'] != null ? _toInt(json['entity_id']) : null,
      entityTitle: _toString(json['entity_title']),
      actionDisplay: _toString(json['action_display']),
      statusDisplay: _toString(json['status_display']),
      description: json['description']?.toString(),
      createdAt: _toString(json['created_at']),
      beforeData: json['before_data'] is Map
          ? Map<String, dynamic>.from(json['before_data'])
          : null,
      afterData: json['after_data'] is Map
          ? Map<String, dynamic>.from(json['after_data'])
          : null,
    );
  }
}

// ============================================================
// 📌 3. User Audit Summary
// ============================================================
class UserAuditSummaryModel {
  final int userId;
  final String username;
  final String fullName;
  final String? firstLogin;
  final String? lastLogout;
  final String status;
  final int totalActivities;
  final int sessionCount;
  final String? endTime;
  final bool hasExplicitLogout;

  UserAuditSummaryModel({
    required this.userId,
    required this.username,
    required this.fullName,
    this.firstLogin,
    this.lastLogout,
    required this.status,
    required this.totalActivities,
    required this.sessionCount,
    this.endTime,
    this.hasExplicitLogout = false,
  });

  factory UserAuditSummaryModel.fromJson(Map<String, dynamic> json) {
    return UserAuditSummaryModel(
      userId: _toInt(json['user_id']),
      username: _toString(json['username']),
      fullName: _toString(json['full_name']),
      firstLogin: json['login_time']?.toString(),
      lastLogout: json['logout_time']?.toString(),
      status: _toString(json['status']),
      totalActivities: _toInt(json['total_activities']),
      sessionCount: _toInt(json['session_number'] ?? 1),
      endTime: json['end_time']?.toString(),
      hasExplicitLogout: json['has_explicit_logout'] ?? false,
    );
  }
}

// ============================================================
// 📌 4. Workflow Instance
// ============================================================
class WorkflowInstanceModel {
  final int id;
  final String module;
  final String entityType;
  final int entityId;
  final String currentStep;
  final String statusDisplay;
  final int status;
  final String? startedAt;
  final String? finishedAt;
  final String? createdByName;
  final int historyCount;
  final String createdAt;

  WorkflowInstanceModel({
    required this.id,
    required this.module,
    required this.entityType,
    required this.entityId,
    required this.currentStep,
    required this.statusDisplay,
    required this.status,
    this.startedAt,
    this.finishedAt,
    this.createdByName,
    required this.historyCount,
    required this.createdAt,
  });

  factory WorkflowInstanceModel.fromJson(Map<String, dynamic> json) {
    return WorkflowInstanceModel(
      id: _toInt(json['id']),
      module: _toString(json['module']),
      entityType: _toString(json['entity_type']),
      entityId: _toInt(json['entity_id']),
      currentStep: _toString(json['current_step']),
      statusDisplay: _toString(json['status_display']),
      status: _toInt(json['status']),
      startedAt: json['started_at']?.toString(),
      finishedAt: json['finished_at']?.toString(),
      createdByName: json['created_by_name']?.toString(),
      historyCount: _toInt(json['history_count']),
      createdAt: _toString(json['created_at']),
    );
  }

  String get entityDisplay => '$entityType #$entityId';
}

// ============================================================
// 📌 5. Notification
// ============================================================
class NotificationModel {
  final int id;
  final String title;
  final String message;
  final String typeDisplay;
  final int type;
  final bool isRead;
  final String? readAt;
  final Map<String, dynamic>? payload;
  final String createdAt;

  bool isSelected;

  NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.typeDisplay,
    required this.type,
    required this.isRead,
    this.readAt,
    this.payload,
    required this.createdAt,
    this.isSelected = false,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: _toInt(json['id']),
      title: _toString(json['title']),
      message: _toString(json['message']),
      typeDisplay: _toString(json['type_display']),
      type: _toInt(json['type']),
      isRead: _toBool(json['is_read']),
      readAt: json['read_at']?.toString(),
      payload: json['payload'] is Map
          ? json['payload'] as Map<String, dynamic>
          : null,
      createdAt: _toString(json['created_at']),
    );
  }
}

// ============================================================
// 📌 6. Scheduler Job
// ============================================================
class SchedulerJobModel {
  final int id;
  final String jobTypeDisplay;
  final int jobType;
  final Map<String, dynamic> payload;
  final String statusDisplay;
  final int status;
  final String priorityDisplay;
  final int priority;
  final String executeAt;
  final String? executedAt;
  final int retryCount;
  final int maxRetries;
  final String? lastError;
  final String createdAt;

  SchedulerJobModel({
    required this.id,
    required this.jobTypeDisplay,
    required this.jobType,
    required this.payload,
    required this.statusDisplay,
    required this.status,
    required this.priorityDisplay,
    required this.priority,
    required this.executeAt,
    this.executedAt,
    required this.retryCount,
    required this.maxRetries,
    this.lastError,
    required this.createdAt,
  });

  factory SchedulerJobModel.fromJson(Map<String, dynamic> json) {
    return SchedulerJobModel(
      id: _toInt(json['id']),
      jobTypeDisplay: _toString(json['job_type_display']),
      jobType: _toInt(json['job_type']),
      payload: json['payload'] is Map
          ? Map<String, dynamic>.from(json['payload'])
          : {},
      statusDisplay: _toString(json['status_display']),
      status: _toInt(json['status']),
      priorityDisplay: _toString(json['priority_display']),
      priority: _toInt(json['priority']),
      executeAt: _toString(json['execute_at']),
      executedAt: json['executed_at']?.toString(),
      retryCount: _toInt(json['retry_count']),
      maxRetries: _toInt(json['max_retries']),
      lastError: json['last_error']?.toString(),
      createdAt: _toString(json['created_at']),
    );
  }
}

// ============================================================
// 📌 7. Score Template
// ============================================================
class ScoreTemplateModel {
  final int id;
  final String title;
  final String? description;
  final int centerId;
  final int regionId;
  final bool isDefault;
  final bool isActive;
  final String? createdByName;
  final int rulesCount;
  final String createdAt;
  final String updatedAt;
  final Map<String, dynamic> kpiConfig;
  final Map<String, dynamic> categoryConfig;
  final Map<String, dynamic> weightConfig;

  ScoreTemplateModel({
    required this.id,
    required this.title,
    this.description,
    required this.centerId,
    required this.regionId,
    required this.isDefault,
    required this.isActive,
    this.createdByName,
    required this.rulesCount,
    required this.createdAt,
    required this.updatedAt,
    this.kpiConfig = const {},
    this.categoryConfig = const {},
    this.weightConfig = const {},
  });

  factory ScoreTemplateModel.fromJson(Map<String, dynamic> json) {
    return ScoreTemplateModel(
      id: _toInt(json['id']),
      title: _toString(json['title']),
      description: json['description']?.toString(),
      centerId: _toInt(json['center_id']),
      regionId: _toInt(json['region_id']),
      isDefault: _toBool(json['is_default'], defaultValue: false),
      isActive: _toBool(json['is_active'], defaultValue: true),
      createdByName: json['created_by_name']?.toString(),
      rulesCount: _toInt(json['rules_count']),
      createdAt: _toString(json['created_at']),
      updatedAt: _toString(json['updated_at']),
      kpiConfig: json['kpi_config'] is Map
          ? Map<String, dynamic>.from(json['kpi_config'])
          : {},
      categoryConfig: json['category_config'] is Map
          ? Map<String, dynamic>.from(json['category_config'])
          : {},
      weightConfig: json['weight_config'] is Map
          ? Map<String, dynamic>.from(json['weight_config'])
          : {},
    );
  }

  // ✅ اضافه کردن getter module (برای سازگاری)
  String get module => '';

  // ✅ getter moduleDisplay
  String get moduleDisplay {
    const map = {
      'blog': 'وبلاگ',
      'shop': 'فروشگاه',
      'user': 'مدیریت کاربران',
      'role': 'مدیریت نقش‌ها',
      'comment': 'نظرات',
      'order': 'سفارشات',
      'product': 'محصولات',
      'content': 'محتوای آموزشی',
      'event': 'رویدادها',
      'course': 'دوره‌ها',
      'system': 'سیستم',
      'workflow': 'گردش کار',
      'kpi': 'شاخص‌های عملکرد',
      'score': 'امتیازات',
      'notification': 'اعلان‌ها',
      'scheduler': 'زمانبندی',
      'audit': 'گزارش‌ها',
      'dashboard': 'داشبورد',
      'access_control': 'مدیریت دسترسی',
      'cloud': 'ابر',
    };
    return map[module.toLowerCase()] ?? module;
  }

  String get isDefaultDisplay => isDefault ? 'بله' : 'خیر';
  String get isActiveDisplay => isActive ? 'فعال' : 'غیرفعال';
}

// ============================================================
// 📌 8. Score Rule
// ============================================================
class ScoreRuleModel {
  final int id;
  final int templateId;
  final String templateTitle;
  final String title;
  final String event;
  final String eventDisplay;
  final double score;
  final int priority;
  final int sortOrder;
  final bool isActive;
  final bool applyOnHistory;
  final int? centerId;
  final int? regionId;
  final int executionCount;
  final String? lastExecutedAt;
  final String createdAt;

  ScoreRuleModel({
    required this.id,
    required this.templateId,
    required this.templateTitle,
    required this.title,
    required this.event,
    required this.eventDisplay,
    required this.score,
    required this.priority,
    required this.sortOrder,
    required this.isActive,
    required this.applyOnHistory,
    this.centerId,
    this.regionId,
    required this.executionCount,
    this.lastExecutedAt,
    required this.createdAt,
  });

  factory ScoreRuleModel.fromJson(Map<String, dynamic> json) {
    return ScoreRuleModel(
      id: _toInt(json['id']),
      templateId: _toInt(json['template']),
      templateTitle: _toString(json['template_title']),
      title: _toString(json['title']),
      event: _toString(json['event']),
      eventDisplay: _toString(json['event_display']),
      score: _toDouble(json['score']),
      priority: _toInt(json['priority']),
      sortOrder: _toInt(json['sort_order']),
      isActive: _toBool(json['is_active'], defaultValue: true),
      applyOnHistory: _toBool(json['apply_on_history'], defaultValue: false),
      centerId: json['center_id'] != null ? _toInt(json['center_id']) : null,
      regionId: json['region_id'] != null ? _toInt(json['region_id']) : null,
      executionCount: _toInt(json['execution_count']),
      lastExecutedAt: json['last_executed_at']?.toString(),
      createdAt: _toString(json['created_at']),
    );
  }

  String get isActiveDisplay => isActive ? 'فعال' : 'غیرفعال';
}

// ============================================================
// 📌 9. User KPI
// ============================================================
class UserKPIModel {
  final int id;
  final int userId;
  final String userName;
  final String kpiCode;
  final String category;
  final String categoryDisplay;
  final double rawValue;
  final double normalizedValue;
  final double weight;
  final double weightedScore;
  final String status;
  final String statusDisplay;
  final int periodType;
  final String periodDate;
  final int centerId;
  final int regionId;
  final String calculatedAt;

  UserKPIModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.kpiCode,
    required this.category,
    required this.categoryDisplay,
    required this.rawValue,
    required this.normalizedValue,
    required this.weight,
    required this.weightedScore,
    required this.status,
    required this.statusDisplay,
    required this.periodType,
    required this.periodDate,
    required this.centerId,
    required this.regionId,
    required this.calculatedAt,
  });

  factory UserKPIModel.fromJson(Map<String, dynamic> json) {
    return UserKPIModel(
      id: _toInt(json['id']),
      userId: _toInt(json['user']),
      userName: _toString(json['user_name']),
      kpiCode: _toString(json['kpi_code']),
      category: _toString(json['category']),
      categoryDisplay: _toString(json['category_display']),
      rawValue: _toDouble(json['raw_value']),
      normalizedValue: _toDouble(json['normalized_value']),
      weight: _toDouble(json['weight']),
      weightedScore: _toDouble(json['weighted_score']),
      status: _toString(json['status']),
      statusDisplay: _toString(json['status_display']),
      periodType: _toInt(json['period_type']),
      periodDate: _toString(json['period_date']),
      centerId: _toInt(json['center_id']),
      regionId: _toInt(json['region_id']),
      calculatedAt: _toString(json['calculated_at']),
    );
  }
}

// ============================================================
// 📌 10. Category Score
// ============================================================
class CategoryScoreModel {
  final int id;
  final int userId;
  final String userName;
  final String category;
  final String categoryDisplay;
  final double score;
  final double weight;
  final double weightedScore;
  final int periodType;
  final String periodDate;
  final int centerId;
  final int regionId;
  final String calculatedAt;

  CategoryScoreModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.category,
    required this.categoryDisplay,
    required this.score,
    required this.weight,
    required this.weightedScore,
    required this.periodType,
    required this.periodDate,
    required this.centerId,
    required this.regionId,
    required this.calculatedAt,
  });

  factory CategoryScoreModel.fromJson(Map<String, dynamic> json) {
    return CategoryScoreModel(
      id: _toInt(json['id']),
      userId: _toInt(json['user']),
      userName: _toString(json['user_name']),
      category: _toString(json['category']),
      categoryDisplay: _toString(json['category_display']),
      score: _toDouble(json['score']),
      weight: _toDouble(json['weight']),
      weightedScore: _toDouble(json['weighted_score']),
      periodType: _toInt(json['period_type']),
      periodDate: _toString(json['period_date']),
      centerId: _toInt(json['center_id']),
      regionId: _toInt(json['region_id']),
      calculatedAt: _toString(json['calculated_at']),
    );
  }
}

// ============================================================
// 📌 11. User Score
// ============================================================
class UserScoreModel {
  final int id;
  final int userId;
  final String userName;
  final int templateId;
  final String templateTitle;
  final int periodType;
  final String periodTypeDisplay;
  final String periodStart;
  final String periodEnd;
  final double kpiScore;
  final double ruleScore;
  final double finalScore;
  final int centerId;
  final int regionId;
  final String calculatedAt;
  final List<UserKPIModel>? kpis;
  final List<CategoryScoreModel>? categories;

  UserScoreModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.templateId,
    required this.templateTitle,
    required this.periodType,
    required this.periodTypeDisplay,
    required this.periodStart,
    required this.periodEnd,
    required this.kpiScore,
    required this.ruleScore,
    required this.finalScore,
    required this.centerId,
    required this.regionId,
    required this.calculatedAt,
    this.kpis,
    this.categories,
  });

  factory UserScoreModel.fromJson(Map<String, dynamic> json) {
    final score = json['score'] ?? json;
    return UserScoreModel(
      id: _toInt(score['id']),
      userId: _toInt(score['user'] ?? json['user_id']),
      userName: _toString(score['user_name'] ?? json['user_name']),
      templateId: _toInt(score['template']),
      templateTitle: _toString(score['template_title']),
      periodType: _toInt(score['period_type']),
      periodTypeDisplay: _toString(score['period_type_display']),
      periodStart: _toString(score['period_start']),
      periodEnd: _toString(score['period_end']),
      kpiScore: _toDouble(score['kpi_score']),
      ruleScore: _toDouble(score['rule_score']),
      finalScore: _toDouble(score['final_score']),
      centerId: _toInt(score['center_id']),
      regionId: _toInt(score['region_id']),
      calculatedAt: _toString(score['calculated_at']),
      kpis: json['kpis'] is List
          ? (json['kpis'] as List).map((e) => UserKPIModel.fromJson(e)).toList()
          : null,
      categories: json['categories'] is List
          ? (json['categories'] as List)
                .map((e) => CategoryScoreModel.fromJson(e))
                .toList()
          : null,
    );
  }
}

// ============================================================
// 📌 12. Leaderboard Item
// ============================================================
class LeaderboardItemModel {
  final int rank;
  final int userId;
  final String username;
  final String fullName;
  final double finalScore;
  final double kpiScore;
  final double ruleScore;
  final int totalActivity;
  final double successRate;
  final int centerId;
  final int regionId;
  final String calculatedAt;

  LeaderboardItemModel({
    required this.rank,
    required this.userId,
    required this.username,
    required this.fullName,
    required this.finalScore,
    required this.kpiScore,
    required this.ruleScore,
    required this.totalActivity,
    required this.successRate,
    required this.centerId,
    required this.regionId,
    required this.calculatedAt,
  });

  factory LeaderboardItemModel.fromJson(Map<String, dynamic> json) {
    return LeaderboardItemModel(
      rank: _toInt(json['rank']),
      userId: _toInt(json['user_id']),
      username: _toString(json['username']),
      fullName: _toString(json['full_name']),
      finalScore: _toDouble(json['final_score']),
      kpiScore: _toDouble(json['kpi_score']),
      ruleScore: _toDouble(json['rule_score']),
      totalActivity: _toInt(json['total_activity']),
      successRate: _toDouble(json['success_rate']),
      centerId: _toInt(json['center_id']),
      regionId: _toInt(json['region_id']),
      calculatedAt: _toString(json['calculated_at']),
    );
  }
}

// ============================================================
// 📌 13. Leaderboard Data
// ============================================================
class LeaderboardData {
  final int periodType;
  final String periodDate;
  final String periodStart;
  final String periodEnd;
  final int centerId;
  final int regionId;
  final int totalCount;
  final int limit;
  final int offset;
  final bool hasNext;
  final bool hasPrevious;
  final List<LeaderboardItemModel> leaderboard;

  LeaderboardData({
    required this.periodType,
    required this.periodDate,
    required this.periodStart,
    required this.periodEnd,
    required this.centerId,
    required this.regionId,
    required this.totalCount,
    required this.limit,
    required this.offset,
    required this.hasNext,
    required this.hasPrevious,
    required this.leaderboard,
  });

  factory LeaderboardData.fromJson(Map<String, dynamic> json) {
    return LeaderboardData(
      periodType: _toInt(json['period_type']),
      periodDate: _toString(json['period_date']),
      periodStart: _toString(json['period_start']),
      periodEnd: _toString(json['period_end']),
      centerId: _toInt(json['center_id']),
      regionId: _toInt(json['region_id']),
      totalCount: _toInt(json['total_count']),
      limit: _toInt(json['limit']),
      offset: _toInt(json['offset']),
      hasNext: _toBool(json['has_next'], defaultValue: false),
      hasPrevious: _toBool(json['has_previous'], defaultValue: false),
      leaderboard: (json['leaderboard'] as List? ?? [])
          .map((e) => LeaderboardItemModel.fromJson(e))
          .toList(),
    );
  }
}

// ============================================================
// 📌 14. Rank Data
// ============================================================
class RankData {
  final int userId;
  final String username;
  final String fullName;
  final int rank;
  final double finalScore;
  final double kpiScore;
  final double ruleScore;
  final int totalUsers;
  final double percentile;
  final int periodType;
  final String periodDate;
  final int centerId;
  final int regionId;

  RankData({
    required this.userId,
    required this.username,
    required this.fullName,
    required this.rank,
    required this.finalScore,
    required this.kpiScore,
    required this.ruleScore,
    required this.totalUsers,
    required this.percentile,
    required this.periodType,
    required this.periodDate,
    required this.centerId,
    required this.regionId,
  });

  factory RankData.fromJson(Map<String, dynamic> json) {
    return RankData(
      userId: _toInt(json['user_id']),
      username: _toString(json['username']),
      fullName: _toString(json['full_name']),
      rank: _toInt(json['rank']),
      finalScore: _toDouble(json['final_score']),
      kpiScore: _toDouble(json['kpi_score']),
      ruleScore: _toDouble(json['rule_score']),
      totalUsers: _toInt(json['total_users']),
      percentile: _toDouble(json['percentile']),
      periodType: _toInt(json['period_type']),
      periodDate: _toString(json['period_date']),
      centerId: _toInt(json['center_id']),
      regionId: _toInt(json['region_id']),
    );
  }
}
