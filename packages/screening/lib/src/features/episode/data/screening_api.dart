import "package:dio/dio.dart";

import "../domain/entities.dart";
import "../domain/repositories.dart";

class ScreeningApiRepository implements ScreeningRepository {
  ScreeningApiRepository(this._dio);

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
  Future<List<ScreeningEpisodeData>> listEpisodes({
    required int centerId,
    required int regionId,
    String? riskLevel,
  }) async {
    final query = _scope(centerId, regionId);
    if (riskLevel != null && riskLevel.isNotEmpty) {
      query["risk_level"] = riskLevel;
    }
    final res = await _dio.get(
      "/api/v1/screening/episodes/",
      queryParameters: query,
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => ScreeningEpisodeData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<ScreeningEpisodeData> getEpisode(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      "/api/v1/screening/episodes/$id/",
      queryParameters: _scope(centerId, regionId),
    );
    return ScreeningEpisodeData.fromJson(_data(res));
  }

  @override
  Future<ScreeningEpisodeData> createEpisode(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      "/api/v1/screening/episodes/",
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return ScreeningEpisodeData.fromJson(_data(res));
  }

  @override
  Future<ScreeningEpisodeData> acknowledgeEpisode(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      "/api/v1/screening/episodes/$id/acknowledge/",
      queryParameters: _scope(centerId, regionId),
    );
    return ScreeningEpisodeData.fromJson(_data(res));
  }

  @override
  Future<({ScreeningEpisodeData episode, int? referralId, int? caseId})>
      assignTriage(
    int id, {
    required int centerId,
    required int regionId,
    int? triagePriority,
    String? riskLevel,
    int? toProviderId,
  }) async {
    final body = <String, dynamic>{};
    if (triagePriority != null) body["triage_priority"] = triagePriority;
    if (riskLevel != null && riskLevel.isNotEmpty) {
      body["risk_level"] = riskLevel;
    }
    if (toProviderId != null) body["to_provider_id"] = toProviderId;
    final res = await _dio.post(
      "/api/v1/screening/episodes/$id/triage/",
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    final data = _data(res);
    final episodeMap = data["episode"] is Map
        ? Map<String, dynamic>.from(data["episode"] as Map)
        : data;
    return (
      episode: ScreeningEpisodeData.fromJson(episodeMap),
      referralId: (data["referral_id"] as num?)?.toInt(),
      caseId: (data["case_id"] as num?)?.toInt(),
    );
  }

  @override
  Future<List<CrisisProtocolData>> listProtocols({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      "/api/v1/screening/protocols/",
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => CrisisProtocolData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<CrisisProtocolData> patchProtocol(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.patch(
      "/api/v1/screening/protocols/$id/",
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return CrisisProtocolData.fromJson(_data(res));
  }
}
