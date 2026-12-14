import "package:dio/dio.dart";

import "../domain/entities.dart";
import "../domain/repositories.dart";

class GroupEventsApiRepository implements GroupEventsRepository {
  GroupEventsApiRepository(this._dio);

  final Dio _dio;

  static const _base = "/api/v1/group-events/";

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
    if (raw is! List) return const [];
    final out = <Map<String, dynamic>>[];
    for (final e in raw) {
      if (e is Map) {
        out.add(
          e is Map<String, dynamic>
              ? e
              : <String, dynamic>{
                  for (final entry in e.entries) entry.key.toString(): entry.value,
                },
        );
      }
    }
    return out;
  }

  @override
  Future<List<GroupEventData>> listEvents({
    required int centerId,
    required int regionId,
    bool publishedOnly = false,
  }) async {
    final qp = _scope(centerId, regionId);
    if (publishedOnly) qp["published"] = "1";
    final res = await _dio.get(_base, queryParameters: qp);
    final out = <GroupEventData>[];
    for (final row in _dataList(res)) {
      try {
        out.add(GroupEventData.fromJson(row));
      } catch (_) {
        // Skip malformed rows so one bad Decimal/string field cannot blank the tab.
      }
    }
    return out;
  }

  @override
  Future<GroupEventData> getEvent(
    int eventId, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      "$_base$eventId/",
      queryParameters: _scope(centerId, regionId),
    );
    return GroupEventData.fromJson(_dataMap(res));
  }

  @override
  Future<GroupEventData> createEvent({
    required Map<String, dynamic> body,
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      _base,
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return GroupEventData.fromJson(_dataMap(res));
  }

  @override
  Future<GroupEventData> updateEvent(
    int eventId, {
    required Map<String, dynamic> body,
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.patch(
      "$_base$eventId/",
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return GroupEventData.fromJson(_dataMap(res));
  }

  @override
  Future<GroupSessionData> addSession(
    int eventId, {
    String? startAt,
    String? endAt,
    String notes = "",
    required int centerId,
    required int regionId,
  }) async {
    final body = <String, dynamic>{"notes": notes};
    if (startAt != null) body["start_at"] = startAt;
    if (endAt != null) body["end_at"] = endAt;
    final res = await _dio.post(
      "$_base$eventId/sessions/",
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return GroupSessionData.fromJson(_dataMap(res));
  }

  @override
  Future<GroupRegistrationData> register(
    int eventId, {
    required int clientId,
    bool createOrder = true,
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      "$_base$eventId/register/",
      data: {"client_id": clientId, "create_order": createOrder},
      queryParameters: _scope(centerId, regionId),
    );
    return GroupRegistrationData.fromJson(_dataMap(res));
  }

  @override
  Future<GroupRegistrationData> cancelRegistration(
    int registrationId, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      "${_base}registrations/$registrationId/cancel/",
      queryParameters: _scope(centerId, regionId),
    );
    return GroupRegistrationData.fromJson(_dataMap(res));
  }

  @override
  Future<GroupRegistrationData> markPaid(
    int registrationId, {
    int? orderId,
    required int centerId,
    required int regionId,
  }) async {
    final body = <String, dynamic>{};
    if (orderId != null) body["order_id"] = orderId;
    final res = await _dio.post(
      "${_base}registrations/$registrationId/mark-paid/",
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return GroupRegistrationData.fromJson(_dataMap(res));
  }

  @override
  Future<GroupRegistrationData> setAttendance(
    int registrationId, {
    required String attendance,
    int? sessionId,
    required int centerId,
    required int regionId,
  }) async {
    final body = <String, dynamic>{"attendance": attendance};
    if (sessionId != null) body["session_id"] = sessionId;
    final res = await _dio.post(
      "${_base}registrations/$registrationId/attendance/",
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return GroupRegistrationData.fromJson(_dataMap(res));
  }

  @override
  Future<GroupSessionData> attachOnlineSession(
    int eventId, {
    int? onlineRoomId,
    required int centerId,
    required int regionId,
  }) async {
    final body = <String, dynamic>{};
    if (onlineRoomId != null) body["online_room_id"] = onlineRoomId;
    final res = await _dio.post(
      "$_base$eventId/online-session/",
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return GroupSessionData.fromJson(_dataMap(res));
  }
}
