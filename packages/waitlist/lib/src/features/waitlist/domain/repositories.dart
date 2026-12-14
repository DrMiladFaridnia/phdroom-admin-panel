import 'entities.dart';

abstract class WaitlistRepository {
  Future<List<WaitlistEntryData>> listEntries({
    required int centerId,
    required int regionId,
    String? status,
    int? serviceId,
  });

  Future<WaitlistEntryData> join({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<WaitlistEntryData> leave(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<WaitlistAcceptResult> acceptOffer(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<WaitlistEntryData> updateFollowUpNote(
    int id, {
    required int centerId,
    required int regionId,
    required String note,
  });
}
