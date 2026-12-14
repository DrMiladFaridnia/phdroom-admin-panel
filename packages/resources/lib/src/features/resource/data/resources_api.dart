import 'package:dio/dio.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';

/// Dio client must be injected by host (no `Dio(` here).
class ResourcesApiRepository implements ResourcesRepository {
  ResourcesApiRepository(this._dio);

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
    // ResponseInterceptor may already unwrap {data: [...]} → bare List.
    if (data is List) return data;
    if (data is Map && data['data'] is List) {
      return data['data'] as List;
    }
    return const [];
  }

  Options _jsonUtf8() => Options(
        contentType: 'application/json; charset=utf-8',
        headers: const {
          'Accept': 'application/json',
          'Accept-Charset': 'utf-8',
        },
      );

  @override
  Future<List<ResourceTypeData>> listTypes({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/resources/types/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => ResourceTypeData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<List<ResourceData>> listResources({
    required int centerId,
    required int regionId,
    int? branchId,
  }) async {
    final params = <String, dynamic>{
      ..._scope(centerId, regionId),
      if (branchId != null) 'branch_id': branchId,
    };
    final res = await _dio.get(
      '/api/v1/resources/',
      queryParameters: params,
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => ResourceData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<ResourceData> createResource(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/resources/',
      data: body,
      queryParameters: _scope(centerId, regionId),
      options: _jsonUtf8(),
    );
    return ResourceData.fromJson(_data(res));
  }

  @override
  Future<ResourceData> patchResource(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    bool confirm = false,
  }) async {
    final res = await _dio.patch(
      '/api/v1/resources/$id/',
      data: body,
      queryParameters: {
        ..._scope(centerId, regionId),
        if (confirm) 'confirm': '1',
      },
      options: _jsonUtf8(),
    );
    return ResourceData.fromJson(_data(res));
  }

  @override
  Future<void> deleteResource(
    int id, {
    required int centerId,
    required int regionId,
    bool confirm = false,
  }) async {
    await _dio.delete(
      '/api/v1/resources/$id/',
      queryParameters: {
        ..._scope(centerId, regionId),
        if (confirm) 'confirm': '1',
      },
    );
  }

  @override
  Future<ResourceImpactData> resourceImpact(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/resources/$id/impact/',
      queryParameters: _scope(centerId, regionId),
    );
    return ResourceImpactData.fromJson(_data(res));
  }

  @override
  Future<ResourceTimelineData> resourceTimeline(
    int id, {
    required int centerId,
    required int regionId,
    String? startAt,
    String? endAt,
  }) async {
    final res = await _dio.get(
      '/api/v1/resources/$id/timeline/',
      queryParameters: {
        ..._scope(centerId, regionId),
        if (startAt != null) 'start_at': startAt,
        if (endAt != null) 'end_at': endAt,
      },
    );
    return ResourceTimelineData.fromJson(_data(res));
  }

  @override
  Future<List<ResourceUnavailabilityData>> listUnavailability(
    int resourceId, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/resources/$resourceId/unavailability/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map(
          (e) => ResourceUnavailabilityData.fromJson(
            Map<String, dynamic>.from(e),
          ),
        )
        .toList();
  }

  @override
  Future<ResourceUnavailabilityData> createUnavailability(
    int resourceId,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/resources/$resourceId/unavailability/',
      data: body,
      queryParameters: _scope(centerId, regionId),
      options: _jsonUtf8(),
    );
    return ResourceUnavailabilityData.fromJson(_data(res));
  }

  @override
  Future<void> deleteUnavailability(
    int resourceId,
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    await _dio.delete(
      '/api/v1/resources/$resourceId/unavailability/$id/',
      queryParameters: _scope(centerId, regionId),
    );
  }

  @override
  Future<UnavailabilityImpactData> unavailabilityImpact(
    int resourceId, {
    required int centerId,
    required int regionId,
    required String startAt,
    required String endAt,
  }) async {
    final res = await _dio.get(
      '/api/v1/resources/$resourceId/unavailability/impact/',
      queryParameters: {
        ..._scope(centerId, regionId),
        'start_at': startAt,
        'end_at': endAt,
      },
    );
    return UnavailabilityImpactData.fromJson(_data(res));
  }

  @override
  Future<List<ResourcePoolData>> listPools({
    required int centerId,
    required int regionId,
    int? branchId,
  }) async {
    final res = await _dio.get(
      '/api/v1/resources/pools/',
      queryParameters: {
        ..._scope(centerId, regionId),
        if (branchId != null) 'branch_id': branchId,
      },
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => ResourcePoolData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<ResourcePoolData> createPool(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/resources/pools/',
      data: body,
      queryParameters: _scope(centerId, regionId),
      options: _jsonUtf8(),
    );
    return ResourcePoolData.fromJson(_data(res));
  }

  @override
  Future<ResourcePoolData> patchPool(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    bool confirm = false,
  }) async {
    final res = await _dio.patch(
      '/api/v1/resources/pools/$id/',
      data: body,
      queryParameters: {
        ..._scope(centerId, regionId),
        if (confirm) 'confirm': '1',
      },
      options: _jsonUtf8(),
    );
    return ResourcePoolData.fromJson(_data(res));
  }

  @override
  Future<void> deletePool(
    int id, {
    required int centerId,
    required int regionId,
    bool confirm = false,
  }) async {
    await _dio.delete(
      '/api/v1/resources/pools/$id/',
      queryParameters: {
        ..._scope(centerId, regionId),
        if (confirm) 'confirm': '1',
      },
    );
  }

  @override
  Future<ResourceImpactData> poolImpact(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/resources/pools/$id/impact/',
      queryParameters: _scope(centerId, regionId),
    );
    return ResourceImpactData.fromJson(_data(res));
  }

  @override
  Future<FreeResourcesResult> listFreeResources({
    required int centerId,
    required int regionId,
    required String startAt,
    required String endAt,
    int? branchId,
    int? poolId,
    bool suggest = false,
  }) async {
    final params = <String, dynamic>{
      ..._scope(centerId, regionId),
      'start_at': startAt,
      'end_at': endAt,
      if (branchId != null) 'branch_id': branchId,
      if (poolId != null) 'pool_id': poolId,
      if (suggest) 'suggest': '1',
    };
    final res = await _dio.get(
      '/api/v1/resources/free/',
      queryParameters: params,
    );
    return FreeResourcesResult.fromJson(_data(res));
  }
}
