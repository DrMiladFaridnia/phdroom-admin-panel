import "package:dio/dio.dart";

import "../domain/entities.dart";
import "../domain/repositories.dart";

class AiGatewayApiRepository implements AiGatewayRepository {
  AiGatewayApiRepository(this._dio);

  final Dio _dio;

  static const _base = "/api/v1/ai-gateway/";

  Map<String, dynamic> _scope(int centerId, int regionId) => {
        "center_id": centerId,
        "region_id": regionId,
      };

  Map<String, dynamic> _dataMap(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data["data"] is Map) {
      return Map<String, dynamic>.from(data["data"] as Map);
    }
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  List<Map<String, dynamic>> _dataList(Response<dynamic> res) {
    final data = res.data;
    final raw = data is Map ? data["data"] : data;
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  @override
  Future<AiConfigData> getConfig({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      "${_base}config/",
      queryParameters: _scope(centerId, regionId),
    );
    return AiConfigData.fromJson(_dataMap(res));
  }

  @override
  Future<AiConfigData> updateConfig({
    required String name,
    String credentialsFileRef = "",
    bool isActive = true,
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.put(
      "${_base}config/",
      data: {
        "name": name,
        "credentials_file_ref": credentialsFileRef,
        "is_active": isActive,
      },
      queryParameters: _scope(centerId, regionId),
    );
    return AiConfigData.fromJson(_dataMap(res));
  }

  @override
  Future<List<AiCallLogData>> listLogs({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      "${_base}logs/",
      queryParameters: _scope(centerId, regionId),
    );
    return _dataList(res).map(AiCallLogData.fromJson).toList();
  }

  @override
  Future<List<AiDraftData>> listDrafts({
    bool pendingOnly = false,
    required int centerId,
    required int regionId,
  }) async {
    final qp = _scope(centerId, regionId);
    if (pendingOnly) qp["pending"] = "1";
    final res = await _dio.get(
      "${_base}drafts/",
      queryParameters: qp,
    );
    return _dataList(res).map(AiDraftData.fromJson).toList();
  }

  @override
  Future<AiDraftData> approveDraft(
    int draftId, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      "${_base}drafts/$draftId/approve/",
      data: const {},
      queryParameters: _scope(centerId, regionId),
    );
    return AiDraftData.fromJson(_dataMap(res));
  }

  @override
  Future<AiDraftData> applyDraft(
    int draftId, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      "${_base}drafts/$draftId/apply/",
      data: const {},
      queryParameters: _scope(centerId, regionId),
    );
    return AiDraftData.fromJson(_dataMap(res));
  }
}
