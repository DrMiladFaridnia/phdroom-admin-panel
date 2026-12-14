import "entities.dart";

/// Result of a catalog feature draft call (booking / session note / report).
class AiFeatureDraftResult {
  const AiFeatureDraftResult({
    required this.draft,
    this.log,
    this.isDraft = true,
    this.autoApplied = false,
  });

  final AiDraftData draft;
  final AiCallLogData? log;
  final bool isDraft;
  final bool autoApplied;

  factory AiFeatureDraftResult.fromJson(Map<String, dynamic> json) {
    final draftRaw = json["draft"];
    final logRaw = json["log"];
    return AiFeatureDraftResult(
      draft: AiDraftData.fromJson(
        draftRaw is Map
            ? Map<String, dynamic>.from(draftRaw)
            : <String, dynamic>{},
      ),
      log: logRaw is Map
          ? AiCallLogData.fromJson(Map<String, dynamic>.from(logRaw))
          : null,
      isDraft: json["is_draft"] as bool? ?? true,
      autoApplied: json["auto_applied"] as bool? ?? false,
    );
  }
}
