import 'package:dio/dio.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';

class AuditTrailApiRepository implements AuditTrailRepository {
  AuditTrailApiRepository(this._dio);

  final Dio _dio;

  Map<String, dynamic> _scope(int centerId, int regionId) => {
        'center_id': centerId,
        'region_id': regionId,
      };

  AuditPage<T> _page<T>(
    Response<dynamic> res,
    T Function(Map<String, dynamic>) map,
  ) {
    final data = res.data;
    if (data is! Map) {
      return AuditPage<T>(
        results: const [],
        count: 0,
        totalPages: 1,
        currentPage: 1,
        hasNext: false,
        hasPrevious: false,
      );
    }
    final inner = data['data'];
    if (inner is! Map) {
      return AuditPage<T>(
        results: const [],
        count: 0,
        totalPages: 1,
        currentPage: 1,
        hasNext: false,
        hasPrevious: false,
      );
    }
    final raw = inner['results'];
    final results = raw is List
        ? raw
            .whereType<Map>()
            .map((e) => map(Map<String, dynamic>.from(e)))
            .toList()
        : <T>[];
    return AuditPage<T>(
      results: results,
      count: (inner['count'] as num?)?.toInt() ?? results.length,
      totalPages: (inner['total_pages'] as num?)?.toInt() ?? 1,
      currentPage: (inner['current_page'] as num?)?.toInt() ?? 1,
      hasNext: inner['has_next'] == true,
      hasPrevious: inner['has_previous'] == true,
    );
  }

  Map<String, dynamic> _item(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is Map) {
      return Map<String, dynamic>.from(data['data'] as Map);
    }
    return <String, dynamic>{};
  }

  @override
  Future<AuditPage<DataAccessLogEntry>> listDataAccess({
    required int centerId,
    required int regionId,
    int page = 1,
    String? actorType,
    String? entityType,
    String? dataClass,
    String? dateFrom,
    String? dateTo,
  }) async {
    final res = await _dio.get(
      '/api/v1/audit-trail/data-access/',
      queryParameters: {
        ..._scope(centerId, regionId),
        'page': page,
        if (actorType != null && actorType.isNotEmpty) 'actor_type': actorType,
        if (entityType != null && entityType.isNotEmpty)
          'entity_type': entityType,
        if (dataClass != null && dataClass.isNotEmpty) 'data_class': dataClass,
        if (dateFrom != null && dateFrom.isNotEmpty) 'date_from': dateFrom,
        if (dateTo != null && dateTo.isNotEmpty) 'date_to': dateTo,
      },
    );
    return _page(res, DataAccessLogEntry.fromJson);
  }

  @override
  Future<AuditPage<SecurityEventEntry>> listSecurityEvents({
    required int centerId,
    required int regionId,
    int page = 1,
    String? eventType,
    String? severity,
    String? actorType,
    String? dateFrom,
    String? dateTo,
  }) async {
    final res = await _dio.get(
      '/api/v1/audit-trail/security-events/',
      queryParameters: {
        ..._scope(centerId, regionId),
        'page': page,
        if (eventType != null && eventType.isNotEmpty) 'event_type': eventType,
        if (severity != null && severity.isNotEmpty) 'severity': severity,
        if (actorType != null && actorType.isNotEmpty) 'actor_type': actorType,
        if (dateFrom != null && dateFrom.isNotEmpty) 'date_from': dateFrom,
        if (dateTo != null && dateTo.isNotEmpty) 'date_to': dateTo,
      },
    );
    return _page(res, SecurityEventEntry.fromJson);
  }

  @override
  Future<SecurityEventEntry> handleSecurityEvent(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/audit-trail/security-events/$id/handle/',
      data: _scope(centerId, regionId),
      queryParameters: _scope(centerId, regionId),
    );
    return SecurityEventEntry.fromJson(_item(res));
  }
}
