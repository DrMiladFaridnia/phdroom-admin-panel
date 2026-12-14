class GroupRegistrationData {
  const GroupRegistrationData({
    required this.id,
    required this.eventId,
    required this.clientId,
    required this.status,
    this.orderId,
    this.attendance = "",
    this.sessionAttendance = const {},
    this.cancelledAt,
  });

  final int id;
  final int eventId;
  final int clientId;
  final String status;
  final int? orderId;
  final String attendance;
  /// Per-session matrix: sessionId → present|absent|"".
  final Map<String, String> sessionAttendance;
  final String? cancelledAt;

  bool get isReserved => status == "reserved";
  bool get isPaid => status == "paid";
  bool get isCancelled => status == "cancelled";
  bool get isActive => isReserved || isPaid;

  String attendanceForSession(int sessionId) {
    final key = '$sessionId';
    final mapped = sessionAttendance[key];
    if (mapped != null && mapped.isNotEmpty) return mapped;
    return attendance;
  }

  factory GroupRegistrationData.fromJson(Map<String, dynamic> json) {
    final rawMap = json["session_attendance"];
    final map = <String, String>{};
    if (rawMap is Map) {
      rawMap.forEach((k, v) {
        map['$k'] = '$v';
      });
    }
    return GroupRegistrationData(
      id: (json["id"] as num?)?.toInt() ?? 0,
      eventId: (json["event"] as num?)?.toInt() ?? 0,
      clientId: (json["client_id"] as num?)?.toInt() ?? 0,
      status: (json["status"] as String?) ?? "reserved",
      orderId: (json["order_id"] as num?)?.toInt(),
      attendance: (json["attendance"] as String?) ?? "",
      sessionAttendance: map,
      cancelledAt: json["cancelled_at"]?.toString(),
    );
  }
}

class GroupSessionData {
  const GroupSessionData({
    required this.id,
    required this.eventId,
    this.onlineRoomId,
    this.startAt,
    this.endAt,
    this.notes = "",
  });

  final int id;
  final int eventId;
  final int? onlineRoomId;
  final String? startAt;
  final String? endAt;
  final String notes;

  bool get hasOnlineRoom => (onlineRoomId ?? 0) > 0;

  factory GroupSessionData.fromJson(Map<String, dynamic> json) {
    return GroupSessionData(
      id: (json["id"] as num?)?.toInt() ?? 0,
      eventId: (json["event"] as num?)?.toInt() ?? 0,
      onlineRoomId: (json["online_room_id"] as num?)?.toInt(),
      startAt: json["start_at"]?.toString(),
      endAt: json["end_at"]?.toString(),
      notes: (json["notes"] as String?) ?? "",
    );
  }
}

int _asInt(dynamic value, [int fallback = 0]) {
  if (value == null) return fallback;
  if (value is num) return value.toInt();
  if (value is String) {
    return int.tryParse(value.trim()) ??
        double.tryParse(value.trim())?.toInt() ??
        fallback;
  }
  return fallback;
}

int? _asIntOrNull(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toInt();
  if (value is String) {
    final t = value.trim();
    if (t.isEmpty) return null;
    return int.tryParse(t) ?? double.tryParse(t)?.toInt();
  }
  return null;
}

class GroupEventData {
  const GroupEventData({
    required this.id,
    required this.title,
    required this.serviceId,
    required this.capacity,
    required this.pricePerPerson,
    required this.startAt,
    required this.endAt,
    required this.mode,
    required this.centerId,
    required this.regionId,
    this.resourceId,
    this.providerId,
    this.description = "",
    this.isPublished = true,
    this.resourceRequirements = const [],
    this.needsResourceCompletion = false,
    this.resourceCompletionStatus,
    this.seatsTaken = 0,
    this.seatsRemaining = 0,
    this.registrations = const [],
    this.sessions = const [],
  });

  final int id;
  final String title;
  final int serviceId;
  final int capacity;
  final int pricePerPerson;
  final String startAt;
  final String endAt;
  final String mode;
  final int centerId;
  final int regionId;
  final int? resourceId;
  final int? providerId;
  final String description;
  final bool isPublished;
  final List<Map<String, dynamic>> resourceRequirements;
  final bool needsResourceCompletion;
  final String? resourceCompletionStatus;
  final int seatsTaken;
  final int seatsRemaining;
  final List<GroupRegistrationData> registrations;
  final List<GroupSessionData> sessions;

  bool get isFull => seatsRemaining <= 0;
  bool get isOnline => mode == "online" || mode == "hybrid";

  factory GroupEventData.fromJson(Map<String, dynamic> json) {
    final rawRegs = json["registrations"];
    final rawSessions = json["sessions"];
    return GroupEventData(
      id: _asInt(json["id"]),
      title: (json["title"] as String?) ?? "",
      serviceId: _asInt(json["service_id"]),
      capacity: _asInt(json["capacity"]),
      // DRF DecimalField serializes as string ("0") — never cast with `as num?`.
      pricePerPerson: _asInt(json["price_per_person"]),
      startAt: json["start_at"]?.toString() ?? "",
      endAt: json["end_at"]?.toString() ?? "",
      mode: (json["mode"] as String?) ?? "in_person",
      centerId: _asInt(json["center_id"], -1),
      regionId: _asInt(json["region_id"], -1),
      resourceId: _asIntOrNull(json["resource_id"]),
      providerId: _asIntOrNull(json["provider_id"]),
      description: (json["description"] as String?) ?? "",
      isPublished: json["is_published"] as bool? ?? true,
      resourceRequirements: () {
        final raw = json["resource_requirements"];
        if (raw is! List) return const <Map<String, dynamic>>[];
        return [
          for (final e in raw)
            if (e is Map) Map<String, dynamic>.from(e),
        ];
      }(),
      needsResourceCompletion: json["needs_resource_completion"] == true,
      resourceCompletionStatus:
          json["resource_completion_status"] as String?,
      seatsTaken: _asInt(json["seats_taken"]),
      seatsRemaining: _asInt(json["seats_remaining"]),
      registrations: rawRegs is List
          ? rawRegs
              .whereType<Map>()
              .map(
                (e) => GroupRegistrationData.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
          : const [],
      sessions: rawSessions is List
          ? rawSessions
              .whereType<Map>()
              .map(
                (e) => GroupSessionData.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
          : const [],
    );
  }
}
