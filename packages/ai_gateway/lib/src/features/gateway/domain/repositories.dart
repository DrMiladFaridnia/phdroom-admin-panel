import "entities.dart";

abstract class AiGatewayRepository {
  Future<AiConfigData> getConfig({
    required int centerId,
    required int regionId,
  });

  Future<AiConfigData> updateConfig({
    required String name,
    String credentialsFileRef = "",
    bool isActive = true,
    required int centerId,
    required int regionId,
  });

  Future<List<AiCallLogData>> listLogs({
    required int centerId,
    required int regionId,
  });

  Future<List<AiDraftData>> listDrafts({
    bool pendingOnly = false,
    required int centerId,
    required int regionId,
  });

  Future<AiDraftData> approveDraft(
    int draftId, {
    required int centerId,
    required int regionId,
  });

  Future<AiDraftData> applyDraft(
    int draftId, {
    required int centerId,
    required int regionId,
  });
}
