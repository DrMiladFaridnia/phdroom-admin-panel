import "package:dio/dio.dart";

import "../domain/entities.dart";
import "../domain/repositories.dart";

class IntakeApiRepository implements IntakeRepository {
  IntakeApiRepository(this._dio);

  final Dio _dio;

  Map<String, dynamic> _scope(int centerId, int regionId) => {
        "center_id": centerId,
        "region_id": regionId,
      };

  List<dynamic> _list(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data["data"] is List) {
      return data["data"] as List;
    }
    return const [];
  }

  Map<String, dynamic> _data(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data["data"] is Map) {
      return Map<String, dynamic>.from(data["data"] as Map);
    }
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  @override
  Future<List<IntakeRequestData>> listRequests({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      "/api/v1/intake/requests/",
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => IntakeRequestData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<IntakeRequestData> createRequest(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      "/api/v1/intake/requests/",
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return IntakeRequestData.fromJson(_data(res));
  }

  @override
  Future<IntakeRequestData> submitRequest(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      "/api/v1/intake/requests/$id/submit/",
      queryParameters: _scope(centerId, regionId),
    );
    return IntakeRequestData.fromJson(_data(res));
  }

  @override
  Future<IntakeRequestData> assignRequest(
    int id,
    int providerId, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      "/api/v1/intake/requests/$id/assign/",
      data: {"assigned_provider_id": providerId},
      queryParameters: _scope(centerId, regionId),
    );
    return IntakeRequestData.fromJson(_data(res));
  }
}

