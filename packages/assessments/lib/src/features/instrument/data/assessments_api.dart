import "package:dio/dio.dart";

import "../domain/entities.dart";
import "../domain/repositories.dart";

class AssessmentsApiRepository implements AssessmentsRepository {
  AssessmentsApiRepository(this._dio);

  final Dio _dio;

  Map<String, dynamic> _scope(int centerId, int regionId, {String? reasonCode}) {
    final q = <String, dynamic>{
      "center_id": centerId,
      "region_id": regionId,
    };
    if (reasonCode != null && reasonCode.isNotEmpty) {
      q["reason_code"] = reasonCode;
    }
    return q;
  }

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
  Future<List<AssessmentInstrumentData>> listInstruments({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      "/api/v1/assessments/instruments/",
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map(
          (e) => AssessmentInstrumentData.fromJson(
            Map<String, dynamic>.from(e),
          ),
        )
        .toList();
  }

  @override
  Future<AssessmentInstrumentData> createInstrument(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      "/api/v1/assessments/instruments/",
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return AssessmentInstrumentData.fromJson(_data(res));
  }

  @override
  Future<AssessmentInstrumentData> updateInstrument(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.patch(
      "/api/v1/assessments/instruments/$id/",
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return AssessmentInstrumentData.fromJson(_data(res));
  }

  @override
  Future<void> deleteInstrument(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    await _dio.delete(
      "/api/v1/assessments/instruments/$id/",
      queryParameters: _scope(centerId, regionId),
    );
  }

  @override
  Future<List<AssessmentResultData>> listResults({
    required int clinicalCaseId,
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final q = _scope(centerId, regionId, reasonCode: reasonCode);
    q["clinical_case_id"] = clinicalCaseId;
    final res = await _dio.get(
      "/api/v1/assessments/results/",
      queryParameters: q,
    );
    return _list(res)
        .whereType<Map>()
        .map(
          (e) => AssessmentResultData.fromJson(Map<String, dynamic>.from(e)),
        )
        .toList();
  }

  @override
  Future<AssessmentResultData> administer(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final res = await _dio.post(
      "/api/v1/assessments/results/",
      data: body,
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return AssessmentResultData.fromJson(_data(res));
  }
}
