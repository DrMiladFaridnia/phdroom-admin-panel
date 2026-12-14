class OnlineAttendanceData {
  const OnlineAttendanceData({
    required this.id,
    required this.roomId,
    required this.role,
    required this.waitingStatus,
    this.userId,
    this.customerId,
    this.joinedAt,
    this.leftAt,
  });

  final int id;
  final int roomId;
  final String role;
  final String waitingStatus;
  final int? userId;
  final int? customerId;
  final String? joinedAt;
  final String? leftAt;

  bool get isPending => waitingStatus == "pending";
  bool get isApproved => waitingStatus == "approved";

  factory OnlineAttendanceData.fromJson(Map<String, dynamic> json) {
    return OnlineAttendanceData(
      id: (json["id"] as num?)?.toInt() ?? 0,
      roomId: (json["room"] as num?)?.toInt() ?? 0,
      role: (json["role"] as String?) ?? "client",
      waitingStatus: (json["waiting_status"] as String?) ?? "pending",
      userId: (json["user"] as num?)?.toInt(),
      customerId: (json["customer_id"] as num?)?.toInt(),
      joinedAt: json["joined_at"]?.toString(),
      leftAt: json["left_at"]?.toString(),
    );
  }
}

class OnlineRoomData {
  const OnlineRoomData({
    required this.id,
    required this.sessionId,
    required this.status,
    required this.waitingRoomEnabled,
    required this.centerId,
    required this.regionId,
    this.providerRoomId,
    this.startedAt,
    this.endedAt,
    this.configured = true,
    this.attendances = const [],
  });

  final int id;
  final int sessionId;
  final String status;
  final bool waitingRoomEnabled;
  final int centerId;
  final int regionId;
  final String? providerRoomId;
  final String? startedAt;
  final String? endedAt;
  final bool configured;
  final List<OnlineAttendanceData> attendances;

  bool get isWaiting => status == "waiting";
  bool get isLive => status == "live";
  bool get isEnded => status == "ended";
  bool get canJoin => configured && !isEnded && (providerRoomId ?? "").isNotEmpty;

  factory OnlineRoomData.fromJson(Map<String, dynamic> json) {
    final rawAtt = json["attendances"];
    return OnlineRoomData(
      id: (json["id"] as num?)?.toInt() ?? 0,
      sessionId: (json["session_id"] as num?)?.toInt() ?? 0,
      status: (json["status"] as String?) ?? "waiting",
      waitingRoomEnabled: json["waiting_room_enabled"] as bool? ?? true,
      centerId: (json["center_id"] as num?)?.toInt() ?? -1,
      regionId: (json["region_id"] as num?)?.toInt() ?? -1,
      providerRoomId: json["provider_room_id"]?.toString(),
      startedAt: json["started_at"]?.toString(),
      endedAt: json["ended_at"]?.toString(),
      configured: json["configured"] as bool? ?? true,
      attendances: rawAtt is List
          ? rawAtt
              .whereType<Map>()
              .map(
                (e) => OnlineAttendanceData.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
          : const [],
    );
  }
}

class JoinTokenData {
  const JoinTokenData({
    required this.token,
    required this.joinUrl,
    required this.role,
    this.room,
    this.attendance,
  });

  final String token;
  final String joinUrl;
  final String role;
  final OnlineRoomData? room;
  final OnlineAttendanceData? attendance;

  factory JoinTokenData.fromJson(Map<String, dynamic> json) {
    final rawRoom = json["room"];
    final rawAtt = json["attendance"];
    return JoinTokenData(
      token: (json["token"] as String?) ?? "",
      joinUrl: (json["join_url"] as String?) ?? "",
      role: (json["role"] as String?) ?? "client",
      room: rawRoom is Map
          ? OnlineRoomData.fromJson(Map<String, dynamic>.from(rawRoom))
          : null,
      attendance: rawAtt is Map
          ? OnlineAttendanceData.fromJson(Map<String, dynamic>.from(rawAtt))
          : null,
    );
  }
}

class WaitingListData {
  const WaitingListData({
    required this.room,
    required this.waiting,
  });

  final OnlineRoomData room;
  final List<OnlineAttendanceData> waiting;

  factory WaitingListData.fromJson(Map<String, dynamic> json) {
    final rawWaiting = json["waiting"];
    final rawRoom = json["room"];
    return WaitingListData(
      room: rawRoom is Map
          ? OnlineRoomData.fromJson(Map<String, dynamic>.from(rawRoom))
          : OnlineRoomData(
              id: 0,
              sessionId: 0,
              status: "waiting",
              waitingRoomEnabled: true,
              centerId: -1,
              regionId: -1,
              configured: false,
            ),
      waiting: rawWaiting is List
          ? rawWaiting
              .whereType<Map>()
              .map(
                (e) => OnlineAttendanceData.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
          : const [],
    );
  }
}
