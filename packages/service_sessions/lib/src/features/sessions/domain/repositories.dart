import "entities.dart";

abstract class ServiceSessionsRepository {
  /// [date] is an ISO date (yyyy-MM-dd); omit to list all visible sessions.
  /// Optional [dateFrom]/[dateTo]/[providerId] support calendar range queries.
  Future<List<ServiceSessionData>> listSessions({
    required int centerId,
    required int regionId,
    String? date,
    String? dateFrom,
    String? dateTo,
    int? providerId,
    int? caseId,
  });

  Future<ServiceSessionData> getSession(
    int id, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  });

  Future<ServiceSessionData> createFromBooking({
    required int bookingId,
    int? caseId,
    String mode = "in_person",
    required int centerId,
    required int regionId,
    String? reasonCode,
  });

  /// Direct/walk-in admin session: backend auto-creates booking + case when needed.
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
  });

  /// Drag-reschedule / reassign: PATCH with live conflict validation.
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
  });

  Future<ServiceSessionData> setAttendance(
    int id,
    String attendance, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  });

  Future<ServiceSessionData> saveNote(
    int id,
    String body, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  });

  Future<ServiceSessionData> lock(
    int id, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  });
}
