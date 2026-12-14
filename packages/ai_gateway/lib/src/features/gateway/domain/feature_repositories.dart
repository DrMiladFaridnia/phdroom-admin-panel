import "feature_entities.dart";

abstract class AiGatewayFeaturesRepository {
  Future<AiFeatureDraftResult> createBookingSuggestion({
    required int serviceId,
    required int providerId,
    String windowFrom = "",
    String windowTo = "",
    int durationMinutes = 50,
    String preferredNotes = "",
    required int centerId,
    required int regionId,
  });

  Future<AiFeatureDraftResult> createSessionNoteDraft({
    required int sessionId,
    String freeText = "",
    required int centerId,
    required int regionId,
  });

  Future<AiFeatureDraftResult> createReportNarrative({
    int? definitionId,
    required int centerId,
    required int regionId,
  });
}
