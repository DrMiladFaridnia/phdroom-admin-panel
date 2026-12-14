import 'package:dio/dio.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';

class CentersApiRepository implements CentersRepository {
  CentersApiRepository(this._dio);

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
    // ResponseInterceptor already unwraps {success,data:[...]} → List.
    // Accept both the raw envelope and the unwrapped list.
    final data = res.data;
    if (data is List) return data;
    if (data is Map) {
      final inner = data['data'];
      if (inner is List) return inner;
      final results = data['results'];
      if (results is List) return results;
    }
    return const [];
  }

  @override
  Future<CenterMyContextData> getMyContext(int centerId) async {
    final res = await _dio.get('/api/v1/centers/$centerId/my-context/');
    return CenterMyContextData.fromJson(_data(res));
  }

  @override
  Future<CenterProfileData> getMe({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/centers/me/',
      queryParameters: _scope(centerId, regionId),
    );
    return CenterProfileData.fromJson(_data(res));
  }

  @override
  Future<CenterProfileData> patchMe(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.patch(
      '/api/v1/centers/me/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return CenterProfileData.fromJson(_data(res));
  }

  @override
  Future<List<BranchData>> listBranches({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/centers/branches/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => BranchData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<BranchData> createBranch(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/centers/branches/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return BranchData.fromJson(_data(res));
  }

  @override
  Future<BranchData> patchBranch(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.patch(
      '/api/v1/centers/branches/$id/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return BranchData.fromJson(_data(res));
  }

  @override
  Future<List<CenterModuleRow>> listModules({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/centers/modules/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => CenterModuleRow.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<List<CenterModuleRow>> putModules(
    List<CenterModuleRow> rows, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.put(
      '/api/v1/centers/modules/',
      data: rows.map((e) => e.toJson()).toList(),
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => CenterModuleRow.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<List<CenterRoleMappingRow>> listRoleMappings({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/centers/role-mappings/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => CenterRoleMappingRow.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<List<CenterRoleMappingRow>> putRoleMappings(
    List<CenterRoleMappingRow> rows, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.put(
      '/api/v1/centers/role-mappings/',
      data: {'mappings': rows.map((e) => e.toJson()).toList()},
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => CenterRoleMappingRow.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}
