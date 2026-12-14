import 'package:dio/dio.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';

class ServiceCatalogApiRepository implements ServiceCatalogRepository {
  ServiceCatalogApiRepository(this._dio);

  final Dio _dio;

  Map<String, dynamic> _scope(int centerId, int regionId) => {
        'center_id': centerId,
        'region_id': regionId,
      };

  Map<String, dynamic> _data(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is Map) {
      return Map<String, dynamic>.from(data['data'] as Map);
    }
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  List<dynamic> _list(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is List) {
      return data['data'] as List;
    }
    return const [];
  }

  @override
  Future<List<ServiceData>> listServices({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/service-catalog/services/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => ServiceData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<ServiceData> createService(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/service-catalog/services/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return ServiceData.fromJson(_data(res));
  }

  @override
  Future<ServiceData> patchService(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.patch(
      '/api/v1/service-catalog/services/$id/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return ServiceData.fromJson(_data(res));
  }

  @override
  Future<List<ServiceData>> listPublic({required int centerId}) async {
    final res = await _dio.get(
      '/api/v1/service-catalog/public/',
      queryParameters: {'center_id': centerId},
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => ServiceData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}
