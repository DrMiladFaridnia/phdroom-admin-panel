import 'package:dio/dio.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';

class ReportingApiRepository implements ReportingRepository {
  ReportingApiRepository(this._dio);

  final Dio _dio;

  Map<String, dynamic> _scope(int centerId, int regionId) => {
        'center_id': centerId,
        'region_id': regionId,
      };

  List<dynamic> _list(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is List) {
      return data['data'] as List;
    }
    return const [];
  }

  Map<String, dynamic> _item(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is Map) {
      return Map<String, dynamic>.from(data['data'] as Map);
    }
    return <String, dynamic>{};
  }

  @override
  Future<List<ReportDefinitionData>> listDefinitions({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/reporting/definitions/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => ReportDefinitionData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<List<IndicatorSnapshot>> dashboard({
    required int centerId,
    required int regionId,
    Map<String, dynamic>? filters,
  }) async {
    final params = <String, dynamic>{
      ..._scope(centerId, regionId),
      ...?filters,
    };
    final res = await _dio.get(
      '/api/v1/reporting/dashboard/',
      queryParameters: params,
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => IndicatorSnapshot.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<AnalyticsDashboardData> analytics({
    required int centerId,
    required int regionId,
    Map<String, dynamic>? filters,
  }) async {
    final params = <String, dynamic>{
      ..._scope(centerId, regionId),
      ...?filters,
    };
    final res = await _dio.get(
      '/api/v1/reporting/analytics/',
      queryParameters: params,
    );
    return AnalyticsDashboardData.fromJson(_item(res));
  }

  @override
  Future<List<ReportRunData>> listRuns({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/reporting/runs/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => ReportRunData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<ReportRunData> createRun({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '/api/v1/reporting/runs/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return ReportRunData.fromJson(_item(res));
  }

  @override
  Future<ReportRunData> getRun(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/reporting/runs/$id/',
      queryParameters: _scope(centerId, regionId),
    );
    return ReportRunData.fromJson(_item(res));
  }
}
