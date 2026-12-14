import "entities.dart";

abstract class OnlineMeetingsRepository {
  Future<List<OnlineRoomData>> listRooms({
    required int centerId,
    required int regionId,
    String? status,
  });

  Future<OnlineRoomData> createRoom({
    required int sessionId,
    bool waitingRoomEnabled = true,
    required int centerId,
    required int regionId,
  });

  Future<OnlineRoomData> getRoom(
    int roomId, {
    required int centerId,
    required int regionId,
  });

  Future<JoinTokenData> issueJoinToken(
    int roomId, {
    required String role,
    String displayName = "",
    int? customerId,
    required int centerId,
    required int regionId,
  });

  Future<WaitingListData> listWaiting(
    int roomId, {
    required int centerId,
    required int regionId,
  });

  Future<OnlineAttendanceData> approveWaiting(
    int roomId, {
    required int attendanceId,
    bool approve = true,
    required int centerId,
    required int regionId,
  });
}
