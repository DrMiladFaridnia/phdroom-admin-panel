import "package:dio/dio.dart";

import "../domain/feature_entities.dart";
import "../domain/feature_repositories.dart";

class AiGatewayFeaturesApiRepository implements AiGatewayFeaturesRepository {
  AiGatewayFeaturesApiRepository(this._dio);

  final Dio _dio;

  static const _base = "/api/v1/ai-gateway/features/";

  Map<String, dynamic> _scope(int centerId, int regionId) => {
        "center_id": centerId,
        "region_id": regionId,
      };

  Map<String, dynamic> _dataMap(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data["data"] is Map) {
      return Map<String, dynamic>.from(data["data"] as Map);
    }
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  @override
  Future<AiFeatureDraftResult> createBookingSuggestion({
    required int serviceId,
    required int providerId,
    String windowFrom = "",
    String windowTo = "",
    int durationMinutes = 50,
    String preferredNotes = "",
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      "${_base}booking-suggestions/",
      data: {
        "service_id": serviceId,
        "provider_id": providerId,
        if (windowFrom.isNotEmpty) "window_from": windowFrom,
        if (windowTo.isNotEmpty) "window_to": windowTo,
        "duration_minutes": durationMinutes,
        if (preferredNotes.isNotEmpty) "preferred_notes": preferredNotes,
      },
      queryParameters: _scope(centerId, regionId),
    );
    return AiFeatureDraftResult.fromJson(_dataMap(res));
  }

  @override
  Future<AiFeatureDraftResult> createSessionNoteDraft({
    required int sessionId,
    String freeText = "",
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      "${_base}session-note-drafts/",
      data: {
        "session_id": sessionId,
        if (freeText.isNotEmpty) "free_text": freeText,
      },
      queryParameters: _scope(centerId, regionId),
    );
    return AiFeatureDraftResult.fromJson(_dataMap(res));
  }

  @override
  Future<AiFeatureDraftResult> createReportNarrative({
    int? definitionId,
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      "${_base}report-narrative/",
      data: {
        if (definitionId != null) "definition_id": definitionId,
      },
      queryParameters: _scope(centerId, regionId),
    );
    return AiFeatureDraftResult.fromJson(_dataMap(res));
  }

  @override
  Future<AiFeatureDraftResult> createPortalAssistantDraft({
    required String question,
    String topic = "",
    String notes = "",
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      "${_base}portal-assistant/",
      data: {
        "question": question,
        if (topic.isNotEmpty) "topic": topic,
        if (notes.isNotEmpty) "notes": notes,
      },
      queryParameters: _scope(centerId, regionId),
    );
    return AiFeatureDraftResult.fromJson(_dataMap(res));
  }

  @override
  Future<AiFeatureDraftResult> createLetterDraft({
    required int letterId,
    String brief = "",
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      "${_base}letter-drafts/",
      data: {
        "letter_id": letterId,
        if (brief.isNotEmpty) "brief": brief,
      },
      queryParameters: _scope(centerId, regionId),
    );
    return AiFeatureDraftResult.fromJson(_dataMap(res));
  }
}
