import "entities.dart";

abstract class ScreeningRepository {
  Future<List<ScreeningEpisodeData>> listEpisodes({
    required int centerId,
    required int regionId,
    String? riskLevel,
  });

  Future<ScreeningEpisodeData> getEpisode(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<ScreeningEpisodeData> createEpisode(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<ScreeningEpisodeData> acknowledgeEpisode(
    int id, {
    required int centerId,
    required int regionId,
  });

  /// Reception triage: set priority/risk and optionally refer to a counselor.
  Future<({ScreeningEpisodeData episode, int? referralId, int? caseId})>
      assignTriage(
    int id, {
    required int centerId,
    required int regionId,
    int? triagePriority,
    String? riskLevel,
    int? toProviderId,
  });

  Future<List<CrisisProtocolData>> listProtocols({
    required int centerId,
    required int regionId,
  });

  Future<CrisisProtocolData> patchProtocol(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });
}
