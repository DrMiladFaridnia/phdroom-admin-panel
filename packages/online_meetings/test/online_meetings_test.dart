import "package:flutter_test/flutter_test.dart";
import "package:online_meetings/online_meetings.dart";

class _FakeRepo implements OnlineMeetingsRepository {
  Map<String, dynamic> _room(int id, {bool configured = true}) => {
        "id": id,
        "session_id": 11,
        "provider_room_id": configured ? "fake-room" : null,
        "status": "waiting",
        "waiting_room_enabled": true,
        "center_id": 3,
        "region_id": 4,
        "configured": configured,
        "attendances": const [],
      };

  @override
  Future<List<OnlineRoomData>> listRooms({
    required int centerId,
    required int regionId,
    String? status,
  }) async =>
      [OnlineRoomData.fromJson(_room(1))];

  @override
  Future<OnlineRoomData> createRoom({
    required int sessionId,
    bool waitingRoomEnabled = true,
    required int centerId,
    required int regionId,
  }) async =>
      OnlineRoomData.fromJson(_room(1));

  @override
  Future<OnlineRoomData> getRoom(
    int roomId, {
    required int centerId,
    required int regionId,
  }) async =>
      OnlineRoomData.fromJson(_room(roomId));

  @override
  Future<JoinTokenData> issueJoinToken(
    int roomId, {
    required String role,
    String displayName = "",
    int? customerId,
    required int centerId,
    required int regionId,
  }) async =>
      JoinTokenData.fromJson({
        "token": "opaque-token",
        "join_url": "https://meetings.example.invalid/r/fake?t=x",
        "role": role,
        "room": _room(roomId),
        "attendance": {
          "id": 9,
          "room": roomId,
          "role": role,
          "waiting_status": role == "client" ? "pending" : "approved",
        },
      });

  @override
  Future<WaitingListData> listWaiting(
    int roomId, {
    required int centerId,
    required int regionId,
  }) async =>
      WaitingListData.fromJson({
        "room": _room(roomId),
        "waiting": [
          {
            "id": 9,
            "room": roomId,
            "role": "client",
            "waiting_status": "pending",
          },
        ],
      });

  @override
  Future<OnlineAttendanceData> approveWaiting(
    int roomId, {
    required int attendanceId,
    bool approve = true,
    required int centerId,
    required int regionId,
  }) async =>
      OnlineAttendanceData.fromJson({
        "id": attendanceId,
        "room": roomId,
        "role": "client",
        "waiting_status": approve ? "approved" : "denied",
        "joined_at": approve ? "2026-01-01T10:00:00Z" : null,
      });
}

void main() {
  test("fake repository creates joinable room", () async {
    final room = await _FakeRepo().createRoom(
      sessionId: 11,
      centerId: 3,
      regionId: 4,
    );
    expect(room.canJoin, isTrue);
    expect(room.isWaiting, isTrue);
    expect(room.centerId, 3);
  });

  test("client join token starts pending in waiting room", () async {
    final join = await _FakeRepo().issueJoinToken(
      1,
      role: "client",
      centerId: 3,
      regionId: 4,
    );
    expect(join.token, isNotEmpty);
    expect(join.attendance?.isPending, isTrue);
  });

  test("approve waiting marks attendance approved", () async {
    final row = await _FakeRepo().approveWaiting(
      1,
      attendanceId: 9,
      centerId: 3,
      regionId: 4,
    );
    expect(row.isApproved, isTrue);
    expect(row.joinedAt, isNotNull);
  });

  test("status and role labels are localized", () {
    expect(OnlineMeetingsStrings.statusLabel("live"), "زنده");
    expect(OnlineMeetingsStrings.roleLabel("specialist"), "متخصص");
    expect(OnlineMeetingsStrings.waitingLabel("pending"), "در انتظار");
    expect(OnlineMeetingsStrings.notConfigured, contains("پیکربندی"));
  });
}
