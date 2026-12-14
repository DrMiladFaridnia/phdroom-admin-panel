import "package:dio/dio.dart";

import "../domain/entities.dart";
import "../domain/repositories.dart";

class ServiceSessionsApiRepository implements ServiceSessionsRepository {
  ServiceSessionsApiRepository(this._dio);

  final Dio _dio;

  static const _base = "/api/v1/service-sessions/";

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

  /// Host [ResponseInterceptor] unwraps `{success,data}` → payload.
  /// Accept both the raw envelope and the already-unwrapped body.
  List<dynamic> _list(Response<dynamic> res) {
    final data = res.data;
    if (data is List) return data;
    if (data is Map) {
      final inner = data["data"];
      if (inner is Map) {
        final nested = inner["results"];
        if (nested is List) return nested;
      }
      if (inner is List) return inner;
      final results = data["results"];
      if (results is List) return results;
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
  Future<List<ServiceSessionData>> listSessions({
    required int centerId,
    required int regionId,
    String? date,
    String? dateFrom,
    String? dateTo,
    int? providerId,
    int? caseId,
  }) async {
    final q = _scope(centerId, regionId);
    if (date != null && date.isNotEmpty) q["date"] = date;
    if (dateFrom != null && dateFrom.isNotEmpty) q["date_from"] = dateFrom;
    if (dateTo != null && dateTo.isNotEmpty) q["date_to"] = dateTo;
    if (providerId != null && providerId > 0) q["provider_id"] = providerId;
    if (caseId != null && caseId > 0) q["case_id"] = caseId;
    final res = await _dio.get(_base, queryParameters: q);
    return _list(res)
        .whereType<Map>()
        .map((e) => ServiceSessionData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<ServiceSessionData> getSession(
    int id, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final res = await _dio.get(
      "$_base$id/",
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return ServiceSessionData.fromJson(_data(res));
  }

  @override
  Future<ServiceSessionData> createFromBooking({
    required int bookingId,
    int? caseId,
    String mode = "in_person",
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final body = <String, dynamic>{
      "booking_id": bookingId,
      "mode": mode,
    };
    if (caseId != null) body["case_id"] = caseId;
    final res = await _dio.post(
      _base,
      data: body,
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return ServiceSessionData.fromJson(_data(res));
  }

  @override
  Future<ServiceSessionData> createDirect({
    required int clientId,
    required int providerId,
    required int serviceId,
    required String startAtIso,
    String mode = "in_person",
    int? caseId,
    int? resourceId,
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final body = <String, dynamic>{
      "client_id": clientId,
      "provider_id": providerId,
      "service_id": serviceId,
      "start_at": startAtIso,
      "mode": mode,
    };
    if (caseId != null) body["case_id"] = caseId;
    if (resourceId != null) body["resource_id"] = resourceId;
    final res = await _dio.post(
      _base,
      data: body,
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return ServiceSessionData.fromJson(_data(res));
  }

  @override
  Future<ServiceSessionData> reschedule(
    int id, {
    String? startAtIso,
    String? endAtIso,
    int? providerId,
    int? resourceId,
    String? mode,
    String? status,
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final body = <String, dynamic>{};
    if (startAtIso != null) body["start_at"] = startAtIso;
    if (endAtIso != null) body["end_at"] = endAtIso;
    if (providerId != null) body["provider_id"] = providerId;
    if (resourceId != null) body["resource_id"] = resourceId;
    if (mode != null) body["mode"] = mode;
    if (status != null) body["status"] = status;
    final res = await _dio.patch(
      "$_base$id/",
      data: body,
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return ServiceSessionData.fromJson(_data(res));
  }

  @override
  Future<ServiceSessionData> setAttendance(
    int id,
    String attendance, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final res = await _dio.post(
      "$_base$id/attendance/",
      data: {"attendance": attendance},
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return ServiceSessionData.fromJson(_data(res));
  }

  @override
  Future<ServiceSessionData> saveNote(
    int id,
    String body, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final res = await _dio.patch(
      "$_base$id/",
      data: {"note_body": body},
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return ServiceSessionData.fromJson(_data(res));
  }

  @override
  Future<ServiceSessionData> lock(
    int id, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final res = await _dio.post(
      "$_base$id/lock/",
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return ServiceSessionData.fromJson(_data(res));
  }
}
