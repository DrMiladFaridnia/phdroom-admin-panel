// lib/app/services/services/system_core_service.dart
import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class SystemCoreService {
  final Dio _dio = ApiClient().dio;

  String _extractErrorData(DioException e) {
    final status = e.response?.statusCode;
    final data = e.response?.data;
    if (data is Map) {
      final message = data['message'] ?? data['detail'];
      if (message is String && message.trim().isNotEmpty) return message;
      if (message is List && message.isNotEmpty) return message.first.toString();
    } else if (data is String && data.trim().isNotEmpty && !data.trim().startsWith('{')) {
      return data;
    }
    if (status == 401 || status == 403) return 'دسترسی به این بخش را ندارید';
    return 'خطا در ارتباط با سرور';
  }

  // ============================================================
  // 📌 1. Dashboard
  // ============================================================
  Future<Map<String, dynamic>> getDashboardSummary({
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _dio.get(
        '/system/dashboard/summary/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      if (response.statusCode == 200) {
        final data = response.data;
        return {
          'success': true,
          'stats': data['stats'] ?? {},
          'recent_logs': data['recent_logs'] ?? [],
          'active_workflows': data['active_workflows'] ?? [],
          'pending_jobs': data['pending_jobs'] ?? [],
          'notifications': data['notifications'] ?? [],
        };
      }
      return {'success': false, 'error': 'خطا در دریافت داشبورد'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  // ============================================================
  // 📌 2. Audit Logs
  // ============================================================
  Future<Map<String, dynamic>> getAuditLogs({
    int page = 1,
    String module = '',
    String action = '',
    String entityType = '',
    int? userId,
    int centerId = -1,
    int regionId = 0,
    // ✅ فیلترهای مدیریتی پیشرفته
    String status = '',
    String search = '',
    String dateFrom = '', // فرمت شمسی: YYYY-MM-DD
    String dateTo = '', // فرمت شمسی: YYYY-MM-DD
    int? filterCenterId, // محدودسازی دستی مرکز وقتی دسترسی کل مراکز فعال است
    int? filterRegionId, // محدودسازی دستی منطقه وقتی دسترسی کل مناطق فعال است
  }) async {
    try {
      final response = await _dio.get(
        '/system/audit/',
        queryParameters: {
          'page': page,
          'center_id': centerId,
          'region_id': regionId,
          if (module.isNotEmpty) 'module': module,
          if (action.isNotEmpty) 'action': action,
          if (entityType.isNotEmpty) 'entity_type': entityType,
          if (userId != null) 'user_id': userId,
          if (status.isNotEmpty) 'status': status,
          if (search.isNotEmpty) 'search': search,
          if (dateFrom.isNotEmpty) 'date_from': dateFrom,
          if (dateTo.isNotEmpty) 'date_to': dateTo,
          if (filterCenterId != null) 'filter_center_id': filterCenterId,
          if (filterRegionId != null) 'filter_region_id': filterRegionId,
        },
      );
      if (response.statusCode == 200) {
        return {
          'success': true,
          'results': response.data['results'] ?? [],
          'count': response.data['count'] ?? 0,
          'totalPages': response.data['total_pages'] ?? 1,
          'currentPage': response.data['current_page'] ?? 1,
        };
      }
      return {'success': false, 'error': 'خطا در دریافت گزارش‌ها'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  // ✅ گزینه‌های فیلتر پیشرفته (ماژول‌ها، انواع عملیات، وضعیت‌ها، مراکز و مناطق)
  Future<Map<String, dynamic>> getAuditLogFilterOptions() async {
    try {
      final response = await _dio.get('/system/audit/filter-options/');
      if (response.statusCode == 200) {
        final data = response.data ?? {};
        return {
          'success': true,
          'modules': data['modules'] ?? [],
          'entityTypes': data['entity_types'] ?? [],
          'centers': data['centers'] ?? [],
          'regions': data['regions'] ?? [],
          'actions': data['actions'] ?? [],
          'statuses': data['statuses'] ?? [],
        };
      }
      return {'success': false, 'error': 'خطا در دریافت گزینه‌های فیلتر'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> getAuditLogDetail(int pk) async {
    try {
      final response = await _dio.get('/system/audit/$pk/');
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': response.data ?? {},
        };
      }
      return {'success': false, 'error': 'خطا در دریافت جزئیات گزارش'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  // ============================================================
  // 📌 3. User Audit Summary
  // ============================================================
  Future<Map<String, dynamic>> getUserAuditSummary({
    String date = '',
    int centerId = -1,
    int regionId = 0,
  }) async {
    try {
      final response = await _dio.get(
        '/system/audit/user-summary/',
        queryParameters: {
          'center_id': centerId,
          'region_id': regionId,
          if (date.isNotEmpty) 'date': date,
        },
      );
      if (response.statusCode == 200) {
        final data = response.data;
        return {
          'success': true,
          'sessions': data['sessions'] ?? <dynamic>[],
          'total_sessions': data['total_sessions'] ?? 0,
        };
      }
      return {'success': false, 'error': 'خطا در دریافت خلاصه کاربران'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> getUserActivityDetail({
    required int userId,
    String? loginTime,
    String? logoutTime,
    int centerId = -1,
    int regionId = 0,
  }) async {
    try {
      final response = await _dio.get(
        '/system/audit/user-activity/$userId/',
        queryParameters: {
          'center_id': centerId,
          'region_id': regionId,
          if (loginTime != null) 'login_time': loginTime,
          if (logoutTime != null) 'logout_time': logoutTime,
        },
      );
      if (response.statusCode == 200) {
        return {
          'success': true,
          'user': response.data['user'] ?? {},
          'session': response.data['session'] ?? {},
          'activities': response.data['activities'] ?? [],
          'total': response.data['total'] ?? 0,
        };
      }
      return {'success': false, 'error': 'خطا در دریافت فعالیت کاربر'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> getActivityDetail(int auditId) async {
    try {
      final response = await _dio.get(
        '/system/audit/activity-detail/$auditId/',
      );
      if (response.statusCode == 200) {
        return {
          'success': true,
          'description': response.data['description'] ?? '',
          'audit': response.data['audit'] ?? {},
        };
      }
      return {'success': false, 'error': 'خطا در دریافت جزئیات'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  // ============================================================
  // 📌 4. Workflows
  // ============================================================
  Future<Map<String, dynamic>> getWorkflows({
    int page = 1,
    String module = '',
    String status = '',
    int centerId = -1,
    int regionId = 0,
  }) async {
    try {
      final response = await _dio.get(
        '/system/workflows/',
        queryParameters: {
          'page': page,
          'center_id': centerId,
          'region_id': regionId,
          if (module.isNotEmpty) 'module': module,
          if (status.isNotEmpty) 'status': status,
        },
      );
      if (response.statusCode == 200) {
        return {
          'success': true,
          'results': response.data['results'] ?? [],
          'count': response.data['count'] ?? 0,
          'totalPages': response.data['total_pages'] ?? 1,
          'currentPage': response.data['current_page'] ?? 1,
        };
      }
      return {'success': false, 'error': 'خطا در دریافت گردش کارها'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> getWorkflowHistory(int workflowId) async {
    try {
      final response = await _dio.get('/system/workflows/$workflowId/history/');
      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data};
      }
      return {'success': false, 'error': 'خطا در دریافت تاریخچه'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  // ============================================================
  // 📌 5. Notifications
  // ============================================================
  Future<Map<String, dynamic>> getNotifications({
    int page = 1,
    String? isRead,
    int? afterId,
  }) async {
    try {
      final response = await _dio.get(
        '/system/notifications/',
        queryParameters: {
          'page': page,
          if (isRead != null) 'is_read': isRead,
          if (afterId != null && afterId > 0) 'after_id': afterId,
        },
      );
      if (response.statusCode == 200) {
        return {
          'success': true,
          'results': response.data['results'] ?? [],
          'count': response.data['count'] ?? 0,
          'totalPages': response.data['total_pages'] ?? 1,
          'currentPage': response.data['current_page'] ?? 1,
        };
      }
      return {'success': false, 'error': 'خطا در دریافت اعلان‌ها'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> markNotificationRead(int id) async {
    try {
      final response = await _dio.post('/system/notifications/$id/read/');
      if (response.statusCode == 200) return {'success': true};
      return {'success': false, 'error': 'خطا در علامت‌گذاری'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  /// وضعیت لحظه‌ای یک درخواست معرفی — برای کلیک روی اعلانِ زنگوله.
  /// کارکنان از مسیر staff و متقاضی از مسیر my- استفاده می‌کند.
  Future<Map<String, dynamic>> getRequestStatus(
    int requestId, {
    required bool customerScope,
  }) async {
    final path = customerScope
        ? '/matchmaking/my-acquaintance/requests/$requestId/status/'
        : '/matchmaking/acquaintance/requests/$requestId/status/';
    try {
      final response = await _dio.get(path);
      if (response.statusCode == 200) {
        final data = response.data['data'];
        return {'success': true, 'data': data is Map<String, dynamic> ? data : const {}};
      }
      return {'success': false, 'error': 'خطا در دریافت وضعیت درخواست'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> markAllNotificationsRead() async {
    try {
      final response = await _dio.post('/system/notifications/read-all/');
      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data};
      }
      return {'success': false, 'error': 'خطا در علامت‌گذاری همه'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> getUnreadNotificationCount() async {
    try {
      final response = await _dio.get('/system/notifications/unread-count/');
      if (response.statusCode == 200) {
        return {
          'success': true,
          'count': response.data['unread_count'] ?? 0,
        };
      }
      return {'success': false, 'error': 'خطا در دریافت تعداد'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> deleteNotification(int id) async {
    try {
      final response = await _dio.delete('/system/notifications/$id/');
      if (response.statusCode == 200 || response.statusCode == 204) {
        return {'success': true};
      }
      return {'success': false, 'error': 'خطا در حذف اعلان'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> getNotificationPreferences() async {
    try {
      final response = await _dio.get('/system/notifications/preferences/');
      if (response.statusCode == 200) {
        // ResponseInterceptor معمولاً `data` را unwrap می‌کند
        final raw = response.data;
        Map<String, dynamic> data = {};
        if (raw is Map<String, dynamic>) {
          data = raw['data'] is Map<String, dynamic>
              ? Map<String, dynamic>.from(raw['data'] as Map)
              : Map<String, dynamic>.from(raw);
        }
        return {'success': true, 'data': data};
      }
      return {'success': false, 'error': 'خطا در دریافت تنظیمات'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> updateNotificationPreferences(
    Map<String, dynamic> body,
  ) async {
    try {
      final response = await _dio.patch(
        '/system/notifications/preferences/',
        data: body,
      );
      if (response.statusCode == 200) {
        final raw = response.data;
        Map<String, dynamic> data = {};
        if (raw is Map<String, dynamic>) {
          data = raw['data'] is Map<String, dynamic>
              ? Map<String, dynamic>.from(raw['data'] as Map)
              : Map<String, dynamic>.from(raw);
        }
        return {'success': true, 'data': data};
      }
      return {'success': false, 'error': 'خطا در ذخیره تنظیمات'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  // ============================================================
  // 📌 6. Scheduler
  // ============================================================
  Future<Map<String, dynamic>> getSchedulerJobs({
    int page = 1,
    String? status,
    String? jobType,
  }) async {
    try {
      final response = await _dio.get(
        '/system/scheduler/',
        queryParameters: {
          'page': page,
          if (status != null) 'status': status,
          if (jobType != null) 'job_type': jobType,
        },
      );
      if (response.statusCode == 200) {
        return {
          'success': true,
          'results': response.data['results'] ?? [],
          'count': response.data['count'] ?? 0,
          'totalPages': response.data['total_pages'] ?? 1,
          'currentPage': response.data['current_page'] ?? 1,
        };
      }
      return {'success': false, 'error': 'خطا در دریافت کارها'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> retryJob(int id) async {
    try {
      final response = await _dio.post('/system/scheduler/$id/retry/');
      if (response.statusCode == 200) return {'success': true};
      return {'success': false, 'error': 'خطا در تلاش مجدد'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> cancelJob(int id) async {
    try {
      final response = await _dio.post('/system/scheduler/$id/cancel/');
      if (response.statusCode == 200) return {'success': true};
      return {'success': false, 'error': 'خطا در لغو کار'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> executeAllPendingJobs() async {
    try {
      final response = await _dio.post('/system/scheduler/execute-now/');
      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data};
      }
      return {'success': false, 'error': 'خطا در اجرای کارها'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  // ============================================================
  // 📌 7. Score Templates (قالب‌های امتیازی)
  // ============================================================
  Future<Map<String, dynamic>> getScoreTemplates({
    int centerId = -1,
    int regionId = 0,
  }) async {
    try {
      final response = await _dio.get(
        '/system/score/templates/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': response.data ?? [],
        };
      }

      return {'success': false, 'error': 'خطا در دریافت قالب‌ها'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> getScoreTemplateDetail(int id) async {
    try {
      final response = await _dio.get('/system/score/templates/$id/detail/');
      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data ?? {}};
      }
      return {'success': false, 'error': 'خطا در دریافت جزئیات قالب'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> createScoreTemplate(
    Map<String, dynamic> data, {
    int centerId = -1,
    int regionId = 0,
  }) async {
    try {
      final response = await _dio.post(
        '/system/score/templates/create/',
        data: data,
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      if (response.statusCode == 201) {
        return {
          'success': true,
          'data': response.data,
          'message': response.data['message'] ?? 'قالب با موفقیت ایجاد شد',
        };
      }
      return {'success': false, 'error': 'خطا در ایجاد قالب'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> updateScoreTemplate(
    int id,
    Map<String, dynamic> data, {
    int centerId = -1,
    int regionId = 0,
  }) async {
    try {
      final response = await _dio.put(
        '/system/score/templates/$id/edit/',
        data: data,
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': response.data,
          'message': response.data['message'] ?? 'قالب با موفقیت ویرایش شد',
        };
      }
      return {'success': false, 'error': 'خطا در ویرایش قالب'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> deleteScoreTemplate(
    int id, {
    int centerId = -1,
    int regionId = 0,
  }) async {
    try {
      final response = await _dio.delete(
        '/system/score/templates/$id/delete/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': response.data['message'] ?? 'قالب با موفقیت حذف شد',
        };
      }
      return {'success': false, 'error': 'خطا در حذف قالب'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  // ============================================================
  // 📌 8. Score Rules (قوانین امتیازی)
  // ============================================================
  Future<Map<String, dynamic>> getScoreRules(
    int templateId, {
    int centerId = -1,
    int regionId = 0,
  }) async {
    try {
      final response = await _dio.get(
        '/system/score/templates/$templateId/rules/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'template': response.data['template'] ?? {},
          'data': response.data['rules'] ?? [], // ✅ اینجا
        };
      }

      return {'success': false, 'error': 'خطا در دریافت قوانین'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> createScoreRule(
    int templateId,
    Map<String, dynamic> data, {
    int centerId = -1,
    int regionId = 0,
  }) async {
    try {
      final response = await _dio.post(
        '/system/score/templates/$templateId/rules/create/',
        data: data,
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      if (response.statusCode == 201) {
        return {
          'success': true,
          'data': response.data,
          'message': response.data['message'] ?? 'قانون با موفقیت ایجاد شد',
        };
      }
      return {'success': false, 'error': 'خطا در ایجاد قانون'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> updateScoreRule(
    int ruleId,
    Map<String, dynamic> data, {
    int centerId = -1,
    int regionId = 0,
  }) async {
    try {
      final response = await _dio.put(
        '/system/score/rules/$ruleId/edit/',
        data: data,
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': response.data,
          'message': response.data['message'] ?? 'قانون با موفقیت ویرایش شد',
        };
      }
      return {'success': false, 'error': 'خطا در ویرایش قانون'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> deleteScoreRule(
    int ruleId, {
    int centerId = -1,
    int regionId = 0,
  }) async {
    try {
      final response = await _dio.delete(
        '/system/score/rules/$ruleId/delete/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': response.data['message'] ?? 'قانون با موفقیت حذف شد',
        };
      }
      return {'success': false, 'error': 'خطا در حذف قانون'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  // ============================================================
  // 📌 9. Test & Apply Rule
  // ============================================================
  Future<Map<String, dynamic>> testScoreRule(Map<String, dynamic> data) async {
    try {
      final response = await _dio.post('/system/score/rules/test/', data: data);
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': response.data ?? {},
          'message': response.data['message'] ?? 'تست قانون با موفقیت انجام شد',
        };
      }
      return {'success': false, 'error': 'خطا در تست قانون'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> applyRuleOnHistory(
    int ruleId, {
    int centerId = -1,
    int regionId = 0,
  }) async {
    try {
      final response = await _dio.post(
        '/system/score/rules/$ruleId/apply-history/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': response.data,
          'message':
              response.data['message'] ??
              'اعمال بر روی تاریخچه با موفقیت انجام شد',
        };
      }
      return {'success': false, 'error': 'خطا در اعمال بر روی تاریخچه'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  // ============================================================
  // 📌 10. User KPIs
  // ============================================================
  Future<Map<String, dynamic>> getUserKPIs(
    int userId, {
    int periodType = 1,
    String? periodDate,
    int centerId = -1,
    int regionId = 0,
  }) async {
    try {
      final response = await _dio.get(
        '/system/score/users/$userId/kpis/',
        queryParameters: {
          'period_type': periodType,
          if (periodDate != null) 'period_date': periodDate,
          'center_id': centerId,
          'region_id': regionId,
        },
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data};
      }
      return {'success': false, 'error': 'خطا در دریافت KPIهای کاربر'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  // ============================================================
  // 📌 11. User Score
  // ============================================================
  Future<Map<String, dynamic>> getUserScore(
    int userId, {
    int periodType = 1,
    String? periodDate,
    int centerId = -1,
    int regionId = 0,
  }) async {
    try {
      final response = await _dio.get(
        '/system/score/users/$userId/score/',
        queryParameters: {
          'period_type': periodType,
          if (periodDate != null) 'period_date': periodDate,
          'center_id': centerId,
          'region_id': regionId,
        },
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data};
      }
      return {'success': false, 'error': 'خطا در دریافت امتیاز کاربر'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> getMyScore({
    int periodType = 1,
    String? periodDate,
    int centerId = -1,
    int regionId = 0,
  }) async {
    try {
      final response = await _dio.get(
        '/system/score/mine/',
        queryParameters: {
          'period_type': periodType,
          if (periodDate != null) 'period_date': periodDate,
          'center_id': centerId,
          'region_id': regionId,
        },
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data};
      }
      return {'success': false, 'error': 'خطا در دریافت امتیاز'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  // ============================================================
  // 📌 12. Leaderboard & Rank
  // ============================================================
  Future<Map<String, dynamic>> getLeaderboard({
    int period = 3, // ✅ استفاده از period
    String? date,
    int limit = 100,
    int offset = 0,
    int centerId = -1,
    int regionId = 0,
  }) async {
    try {
      final response = await _dio.get(
        '/system/score/leaderboard/',
        queryParameters: {
          'period': period, // ✅ period
          if (date != null) 'date': date,
          'limit': limit,
          'offset': offset,
          'center_id': centerId,
          'region_id': regionId,
        },
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data ?? {}};
      }
      return {'success': false, 'error': 'خطا در دریافت جدول امتیازات'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> getMyRank({
    int period = 3,
    String? date,
    int centerId = -1,
    int regionId = 0,
  }) async {
    try {
      final response = await _dio.get(
        '/system/score/rank/',
        queryParameters: {
          'period': period,
          if (date != null) 'date': date,
          'center_id': centerId,
          'region_id': regionId,
        },
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data ?? {}};
      }
      return {'success': false, 'error': 'خطا در دریافت رتبه'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  // ============================================================
  // 📌 13. Recalculate
  // ============================================================
  Future<Map<String, dynamic>> recalculatePreview(
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _dio.post(
        '/system/score/recalculate/preview/',
        data: data,
      );
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': response.data,
          'message':
              response.data['message'] ??
              'پیش‌نمایش بازسازی با موفقیت انجام شد',
        };
      }
      return {'success': false, 'error': 'خطا در پیش‌نمایش بازسازی'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }

  Future<Map<String, dynamic>> recalculate(Map<String, dynamic> data) async {
    try {
      final response = await _dio.post(
        '/system/score/recalculate/',
        data: data,
      );
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': response.data,
          'message': response.data['message'] ?? 'بازسازی با موفقیت انجام شد',
        };
      }
      return {'success': false, 'error': 'خطا در بازسازی'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    }
  }
}
