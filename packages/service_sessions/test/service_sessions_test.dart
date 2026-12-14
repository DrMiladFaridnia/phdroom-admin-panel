import "package:flutter_test/flutter_test.dart";
import "package:service_sessions/service_sessions.dart";

class _FakeRepo implements ServiceSessionsRepository {
  Map<String, dynamic> _row(int id, String status, {Map<String, dynamic>? note}) =>
      {
        "id": id,
        "booking_id": 4,
        "case_id": 9,
        "provider_id": 7,
        "start_at": "2026-01-01T10:00:00Z",
        "end_at": "2026-01-01T11:00:00Z",
        "mode": "online",
        "attendance": "present",
        "status": status,
        "data_class": "clinical",
        "center_id": 3,
        "region_id": 4,
        if (status == "locked") "locked_at": "2026-01-01T12:00:00Z",
        if (note != null) "note": note,
      };

  @override
  Future<List<ServiceSessionData>> listSessions({
    required int centerId,
    required int regionId,
    String? date,
    String? dateFrom,
    String? dateTo,
    int? providerId,
    int? caseId,
  }) async =>
      [ServiceSessionData.fromJson(_row(1, "scheduled"))];

  @override
  Future<ServiceSessionData> getSession(
    int id, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      ServiceSessionData.fromJson(_row(id, "in_progress"));

  @override
  Future<ServiceSessionData> createFromBooking({
    required int bookingId,
    int? caseId,
    String mode = "in_person",
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      ServiceSessionData.fromJson(_row(2, "scheduled"));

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
  }) async =>
      ServiceSessionData.fromJson(_row(3, "scheduled"));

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
  }) async =>
      ServiceSessionData.fromJson(_row(id, "scheduled"));

  @override
  Future<ServiceSessionData> setAttendance(
    int id,
    String attendance, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      ServiceSessionData.fromJson(_row(id, "in_progress"));

  @override
  Future<ServiceSessionData> saveNote(
    int id,
    String body, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      ServiceSessionData.fromJson(
        _row(id, "documented", note: {"id": 1, "session": id, "body": body}),
      );

  @override
  Future<ServiceSessionData> lock(
    int id, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      ServiceSessionData.fromJson(
        _row(id, "locked", note: {"id": 1, "session": id, "body": "x"}),
      );
}

void main() {
  test("fake repository lists sessions with scope", () async {
    final rows = await _FakeRepo().listSessions(centerId: 3, regionId: 4);
    expect(rows.single.centerId, 3);
    expect(rows.single.isEditable, isTrue);
    expect(rows.single.mode, "online");
  });

  test("documented session carries note and is not yet locked", () async {
    final s = await _FakeRepo().saveNote(1, "body", centerId: 3, regionId: 4);
    expect(s.isDocumented, isTrue);
    expect(s.hasNote, isTrue);
    expect(s.isLocked, isFalse);
  });

  test("locked session is not editable", () async {
    final s = await _FakeRepo().lock(1, centerId: 3, regionId: 4);
    expect(s.isLocked, isTrue);
    expect(s.isEditable, isFalse);
    expect(s.lockedAt, isNotNull);
  });

  test("session parses counselor, room, and coverage", () {
    final row = ServiceSessionData.fromJson({
      "id": 1,
      "booking_id": 4,
      "case_id": 9,
      "provider_id": 7,
      "provider_name": "دکتر رضایی",
      "resource_name": "اتاق ۲",
      "coverage_label": "بسته ۸ جلسه‌ای",
      "start_at": "2026-01-01T10:00:00Z",
      "end_at": "2026-01-01T11:00:00Z",
      "mode": "in_person",
      "attendance": "unknown",
      "status": "scheduled",
      "data_class": "clinical",
      "center_id": 3,
      "region_id": 4,
    });
    expect(row.providerName, "دکتر رضایی");
    expect(row.resourceName, "اتاق ۲");
    expect(row.coverageLabel, "بسته ۸ جلسه‌ای");
  });

  test("status labels are localized", () {
    expect(ServiceSessionsStrings.statusLabel("locked"), "قفل‌شده");
    expect(ServiceSessionsStrings.modeLabel("phone"), "تلفنی");
    expect(ServiceSessionsStrings.attendanceLabel("present"), "حاضر");
  });
}
