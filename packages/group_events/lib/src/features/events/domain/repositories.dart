import "entities.dart";

abstract class GroupEventsRepository {
  Future<List<GroupEventData>> listEvents({
    required int centerId,
    required int regionId,
    bool publishedOnly = false,
  });

  Future<GroupEventData> getEvent(
    int eventId, {
    required int centerId,
    required int regionId,
  });

  Future<GroupEventData> createEvent({
    required Map<String, dynamic> body,
    required int centerId,
    required int regionId,
  });

  Future<GroupEventData> updateEvent(
    int eventId, {
    required Map<String, dynamic> body,
    required int centerId,
    required int regionId,
  });

  Future<GroupSessionData> addSession(
    int eventId, {
    String? startAt,
    String? endAt,
    String notes = "",
    required int centerId,
    required int regionId,
  });

  Future<GroupRegistrationData> register(
    int eventId, {
    required int clientId,
    bool createOrder = true,
    required int centerId,
    required int regionId,
  });

  Future<GroupRegistrationData> cancelRegistration(
    int registrationId, {
    required int centerId,
    required int regionId,
  });

  Future<GroupRegistrationData> markPaid(
    int registrationId, {
    int? orderId,
    required int centerId,
    required int regionId,
  });

  Future<GroupRegistrationData> setAttendance(
    int registrationId, {
    required String attendance,
    int? sessionId,
    required int centerId,
    required int regionId,
  });

  Future<GroupSessionData> attachOnlineSession(
    int eventId, {
    int? onlineRoomId,
    required int centerId,
    required int regionId,
  });
}
