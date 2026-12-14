import "package:flutter_test/flutter_test.dart";
import "package:group_events/group_events.dart";

class _FakeRepo implements GroupEventsRepository {
  final List<GroupEventData> _events = [
    GroupEventData.fromJson({
      "id": 1,
      "title": "کارگاه مهارت",
      "service_id": 10,
      "capacity": 2,
      "price_per_person": 1000,
      "start_at": "2026-12-01T10:00:00Z",
      "end_at": "2026-12-01T12:00:00Z",
      "mode": "in_person",
      "center_id": 3,
      "region_id": 4,
      "seats_taken": 1,
      "seats_remaining": 1,
      "registrations": [
        {
          "id": 9,
          "event": 1,
          "client_id": 100,
          "status": "reserved",
          "attendance": "",
        },
      ],
      "sessions": const [],
    }),
  ];

  @override
  Future<List<GroupEventData>> listEvents({
    required int centerId,
    required int regionId,
    bool publishedOnly = false,
  }) async =>
      _events;

  @override
  Future<GroupEventData> getEvent(
    int eventId, {
    required int centerId,
    required int regionId,
  }) async =>
      _events.firstWhere((e) => e.id == eventId);

  @override
  Future<GroupEventData> createEvent({
    required Map<String, dynamic> body,
    required int centerId,
    required int regionId,
  }) async =>
      GroupEventData.fromJson({
        ...body,
        "id": 2,
        "center_id": centerId,
        "region_id": regionId,
        "seats_taken": 0,
        "seats_remaining": body["capacity"],
        "registrations": const [],
        "sessions": const [],
      });

  @override
  Future<GroupEventData> updateEvent(
    int eventId, {
    required Map<String, dynamic> body,
    required int centerId,
    required int regionId,
  }) async {
    final current = _events.firstWhere((e) => e.id == eventId);
    return GroupEventData.fromJson({
      "id": current.id,
      "title": body["title"] ?? current.title,
      "service_id": body["service_id"] ?? current.serviceId,
      "capacity": body["capacity"] ?? current.capacity,
      "price_per_person": body["price_per_person"] ?? current.pricePerPerson,
      "start_at": body["start_at"] ?? current.startAt,
      "end_at": body["end_at"] ?? current.endAt,
      "mode": body["mode"] ?? current.mode,
      "center_id": centerId,
      "region_id": regionId,
      "resource_id": body["resource_id"] ?? current.resourceId,
      "provider_id": body["provider_id"] ?? current.providerId,
      "description": body["description"] ?? current.description,
      "is_published": body["is_published"] ?? current.isPublished,
      "seats_taken": current.seatsTaken,
      "seats_remaining": current.seatsRemaining,
      "registrations": const [],
      "sessions": const [],
    });
  }

  @override
  Future<GroupSessionData> addSession(
    int eventId, {
    String? startAt,
    String? endAt,
    String notes = "",
    required int centerId,
    required int regionId,
  }) async =>
      GroupSessionData.fromJson({
        "id": 99,
        "event": eventId,
        "start_at": startAt,
        "end_at": endAt,
        "notes": notes,
      });

  @override
  Future<GroupRegistrationData> register(
    int eventId, {
    required int clientId,
    bool createOrder = true,
    required int centerId,
    required int regionId,
  }) async {
    final event = _events.first;
    if (event.isFull) {
      throw StateError(GroupEventsStrings.capacityFull);
    }
    return GroupRegistrationData.fromJson({
      "id": 11,
      "event": eventId,
      "client_id": clientId,
      "status": "reserved",
      "order_id": createOrder ? 55 : null,
    });
  }

  @override
  Future<GroupRegistrationData> cancelRegistration(
    int registrationId, {
    required int centerId,
    required int regionId,
  }) async =>
      GroupRegistrationData.fromJson({
        "id": registrationId,
        "event": 1,
        "client_id": 100,
        "status": "cancelled",
      });

  @override
  Future<GroupRegistrationData> markPaid(
    int registrationId, {
    int? orderId,
    required int centerId,
    required int regionId,
  }) async =>
      GroupRegistrationData.fromJson({
        "id": registrationId,
        "event": 1,
        "client_id": 100,
        "status": "paid",
        "order_id": orderId ?? 55,
      });

  @override
  Future<GroupRegistrationData> setAttendance(
    int registrationId, {
    required String attendance,
    int? sessionId,
    required int centerId,
    required int regionId,
  }) async =>
      GroupRegistrationData.fromJson({
        "id": registrationId,
        "event": 1,
        "client_id": 100,
        "status": "paid",
        "attendance": attendance,
        if (sessionId != null)
          "session_attendance": {"$sessionId": attendance},
      });

  @override
  Future<GroupSessionData> attachOnlineSession(
    int eventId, {
    int? onlineRoomId,
    required int centerId,
    required int regionId,
  }) async {
    if (onlineRoomId == null) {
      throw StateError(GroupEventsStrings.onlineNotConfigured);
    }
    return GroupSessionData.fromJson({
      "id": 3,
      "event": eventId,
      "online_room_id": onlineRoomId,
    });
  }
}

void main() {
  test("list and capacity helpers", () async {
    final list = await _FakeRepo().listEvents(centerId: 3, regionId: 4);
    expect(list, hasLength(1));
    expect(list.first.seatsRemaining, 1);
    expect(list.first.isFull, isFalse);
  });

  test("register keeps reserved until paid", () async {
    final reg = await _FakeRepo().register(
      1,
      clientId: 200,
      centerId: 3,
      regionId: 4,
    );
    expect(reg.isReserved, isTrue);
    expect(reg.orderId, 55);
  });

  test("cancel frees seat independently", () async {
    final reg = await _FakeRepo().cancelRegistration(
      9,
      centerId: 3,
      regionId: 4,
    );
    expect(reg.isCancelled, isTrue);
  });

  test("online attach fails closed without room", () async {
    expect(
      () => _FakeRepo().attachOnlineSession(1, centerId: 3, regionId: 4),
      throwsStateError,
    );
  });

  test("status and attendance labels", () {
    expect(GroupEventsStrings.statusLabel("paid"), "پرداخت‌شده");
    expect(GroupEventsStrings.attendanceLabel("present"), "حاضر");
    expect(GroupEventsStrings.modeLabel("online"), "آنلاین");
  });
}
