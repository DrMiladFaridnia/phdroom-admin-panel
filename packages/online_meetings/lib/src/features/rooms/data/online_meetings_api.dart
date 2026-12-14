import "package:dio/dio.dart";

import "../domain/entities.dart";
import "../domain/repositories.dart";

class OnlineMeetingsApiRepository implements OnlineMeetingsRepository {
  OnlineMeetingsApiRepository(this._dio);

  final Dio _dio;

  static const _base = "/api/v1/online-meetings/";

  Map<String, dynamic> _scope(int centerId, int regionId) => {
        "center_id": centerId,
        "region_id": regionId,
      };

  Map<String, dynamic> _data(Response<dynamic> res) {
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
  Future<List<OnlineRoomData>> listRooms({
    required int centerId,
    required int regionId,
    String? status,
  }) async {
    final qp = _scope(centerId, regionId);
    if (status != null && status.isNotEmpty) qp["status"] = status;
    final res = await _dio.get(
      "${_base}rooms/",
      queryParameters: qp,
    );
    return _dataList(res).map(OnlineRoomData.fromJson).toList();
  }

  @override
  Future<OnlineRoomData> createRoom({
    required int sessionId,
    bool waitingRoomEnabled = true,
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      "${_base}rooms/",
      data: {
        "session_id": sessionId,
        "waiting_room_enabled": waitingRoomEnabled,
      },
      queryParameters: _scope(centerId, regionId),
    );
    return OnlineRoomData.fromJson(_data(res));
  }

  @override
  Future<OnlineRoomData> getRoom(
    int roomId, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      "${_base}rooms/$roomId/",
      queryParameters: _scope(centerId, regionId),
    );
    return OnlineRoomData.fromJson(_data(res));
  }

  @override
  Future<JoinTokenData> issueJoinToken(
    int roomId, {
    required String role,
    String displayName = "",
    int? customerId,
    required int centerId,
    required int regionId,
  }) async {
    final body = <String, dynamic>{
      "role": role,
      "display_name": displayName,
    };
    if (customerId != null) body["customer_id"] = customerId;
    final res = await _dio.post(
      "${_base}rooms/$roomId/join-token/",
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return JoinTokenData.fromJson(_data(res));
  }

  @override
  Future<WaitingListData> listWaiting(
    int roomId, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      "${_base}rooms/$roomId/waiting/",
      queryParameters: _scope(centerId, regionId),
    );
    return WaitingListData.fromJson(_data(res));
  }

  @override
  Future<OnlineAttendanceData> approveWaiting(
    int roomId, {
    required int attendanceId,
    bool approve = true,
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      "${_base}rooms/$roomId/waiting/",
      data: {"attendance_id": attendanceId, "approve": approve},
      queryParameters: _scope(centerId, regionId),
    );
    return OnlineAttendanceData.fromJson(_data(res));
  }
}
