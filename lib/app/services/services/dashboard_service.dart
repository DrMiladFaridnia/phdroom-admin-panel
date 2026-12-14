// lib/app/services/services/dashboard_service.dart
//
// سرویس داشبورد — فقط خواندنی، یک endpoint برای هر ویت (lazy-load).
// هیچ endpoint یکجایی که همهٔ داده‌ها را برگرداند وجود ندارد و هیچ شناسهٔ
// مالکیتی از کلاینت فرستاده نمی‌شود؛ center_id/region_id ادعای دامنه‌اند و
// سرور مستقل اعتبارسنجی‌شان می‌کند.

import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class DashboardApiException implements Exception {
  DashboardApiException(this.message, {this.allowed = const {}, this.statusCode});

  final String message;

  /// برای خطاهای تحلیلی: {"datasets": [...]} / {"dimensions": [...]} ...
  final Map<String, dynamic> allowed;
  final int? statusCode;

  @override
  String toString() => message;
}

class DashboardService {
  DashboardService({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  final Dio _dio;

  static const _base = 'api/v1/dashboard/';

  Future<DashboardContextModel> fetchContext({
    int centerId = -1,
    int regionId = -1,
  }) async {
    final data = await _get(
      '${_base}context/',
      {'center_id': '$centerId', 'region_id': '$regionId'},
    );
    return DashboardContextModel.fromJson(_asMap(data));
  }

  Future<List<KpiItem>> fetchKpis(
    String group,
    Map<String, String> query,
  ) async {
    final data = await _get('${_base}summary/', {...query, 'group': group});
    final items = _asMap(data)['items'] as List? ?? const [];
    return items
        .whereType<Map>()
        .map((e) => KpiItem.fromJson(e.cast<String, dynamic>()))
        .toList(growable: false);
  }

  Future<TablePayload> fetchTable(
    String key,
    Map<String, String> query, {
    int page = 1,
    String? search,
  }) async {
    final data = await _get('${_base}table/$key/', {
      ...query,
      'page': '$page',
      if (search != null && search.isNotEmpty) 'search': search,
    });
    return TablePayload.fromJson(_asMap(data));
  }

  Future<List<DashboardEvent>> fetchSessions(
    String key,
    Map<String, String> query,
  ) async {
    final data = await _get('${_base}calendar/$key/', query);
    final events = _asMap(data)['events'] as List? ?? const [];
    return events
        .whereType<Map>()
        .map((e) => DashboardEvent.fromJson(e.cast<String, dynamic>()))
        .toList(growable: false);
  }

  Future<ActivityPayload> fetchActivity(
    String key,
    Map<String, String> query, {
    int page = 1,
  }) async {
    final data = await _get('${_base}activity/$key/', {...query, 'page': '$page'});
    return ActivityPayload.fromJson(_asMap(data));
  }

  Future<MapPayload> fetchMap(Map<String, String> query) async {
    final data = await _get('${_base}map/', query);
    return MapPayload.fromJson(_asMap(data));
  }

  Future<AnalyticsResult> fetchAnalytics({
    required String dataset,
    required String x,
    String? series,
    String? metric,
    required Map<String, String> query,
  }) async {
    final data = await _get('${_base}analytics/', {
      ...query,
      'dataset': dataset,
      'x': x,
      if (series != null && series.isNotEmpty) 'series': series,
      if (metric != null && metric.isNotEmpty) 'metric': metric,
    });
    return AnalyticsResult.fromJson(_asMap(data));
  }

  /// گزینه‌های مرکزِ همان ادعای دامنه — cascade بعد از تغییر منطقه.
  Future<List<DashboardScopeOption>> fetchCenters(
    Map<String, String> query,
  ) async {
    final data = await _get('${_base}centers/', query);
    final centers = _asMap(data)['centers'] as List? ?? const [];
    return centers
        .whereType<Map>()
        .map((e) => DashboardScopeOption.fromJson(e.cast<String, dynamic>()))
        .toList(growable: false);
  }

  /// ویت متقاضی: هویت از توکن مشتری می‌آید، پس هیچ شناسه‌ای فرستاده نمی‌شود.
  Future<CustomerPayload> fetchCustomerWidget(
    String key, {
    Map<String, String> query = const {},
  }) async {
    final data = await _get('${_base}customer/$key/', query);
    return CustomerPayload.fromJson(_asMap(data));
  }

  /// جمع‌بندی سریع — کاشی‌های جمله با عدد و رنگ هشدار.
  Future<QuickInsightsPayload> fetchInsights(Map<String, String> query) async {
    final data = await _get('${_base}insights/', query);
    return QuickInsightsPayload.fromJson(_asMap(data));
  }

  /// داشبورد مدیر — payload یکپارچهٔ چیدمان Hatef.
  Future<Map<String, dynamic>> fetchManagerDashboard(
    Map<String, String> query,
  ) async {
    final data = await _get('${_base}manager/', query);
    return _asMap(data);
  }

  /// گزارش‌گیری پیشرفته — KPI + تب‌ها + نمودارهای پهن‌شده.
  Future<Map<String, dynamic>> fetchAdvancedReports(
    Map<String, String> query,
  ) async {
    final data = await _get('${_base}advanced-reports/', query);
    return _asMap(data);
  }

  /// داشبورد متقاضی — payload یکپارچهٔ خانهٔ آشنایی و یادگیری.
  /// هویت از توکن مشتری می‌آید؛ هیچ شناسه‌ای فرستاده نمی‌شود.
  Future<Map<String, dynamic>> fetchApplicantDashboard({
    CancelToken? cancelToken,
  }) async {
    final data = await _get(
      '${_base}applicant/',
      const {},
      cancelToken: cancelToken,
    );
    return _asMap(data);
  }

  // ------------------------------------------------------------------ helpers

  Future<dynamic> _get(
    String path,
    Map<String, String> query, {
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get(
        path,
        queryParameters: query,
        cancelToken: cancelToken,
      );
      final body = response.data;
      if (body is Map<String, dynamic>) {
        if (body['success'] == false) {
          throw DashboardApiException(
            (body['message'] ?? 'خطای نامشخص').toString(),
            allowed: (body['errors'] as Map?)?.cast<String, dynamic>() ?? const {},
            statusCode: (body['status_code'] as num?)?.toInt(),
          );
        }
        return body.containsKey('data') ? body['data'] : body;
      }
      return body;
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      final body = e.response?.data;
      if (body is Map<String, dynamic>) {
        throw DashboardApiException(
          (body['message'] ?? e.message ?? 'خطای ارتباط با سرور').toString(),
          allowed: (body['errors'] as Map?)?.cast<String, dynamic>() ?? const {},
          statusCode: e.response?.statusCode,
        );
      }
      throw DashboardApiException(
        e.message ?? 'خطای ارتباط با سرور',
        statusCode: e.response?.statusCode,
      );
    }
  }

  Map<String, dynamic> _asMap(dynamic value) =>
      value is Map ? value.cast<String, dynamic>() : <String, dynamic>{};
}
