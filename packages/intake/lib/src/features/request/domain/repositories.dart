import "entities.dart";

abstract class IntakeRepository {
  Future<List<IntakeRequestData>> listRequests({
    required int centerId,
    required int regionId,
  });

  Future<IntakeRequestData> createRequest(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<IntakeRequestData> submitRequest(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<IntakeRequestData> assignRequest(
    int id,
    int providerId, {
    required int centerId,
    required int regionId,
  });
}

