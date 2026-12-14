class AssessmentInstrumentData {
  const AssessmentInstrumentData({
    required this.id,
    required this.name,
    required this.version,
    required this.scoringSchema,
    required this.dataClass,
    required this.isActive,
    required this.centerId,
    required this.regionId,
    this.deliveryModes = const [],
    this.resourceRequirements = const [],
    this.needsResourceCompletion = false,
    this.resourceCompletionStatus,
  });

  final int id;
  final String name;
  final int version;
  final Map<String, dynamic> scoringSchema;
  final String dataClass;
  final bool isActive;
  final int centerId;
  final int regionId;
  final List<String> deliveryModes;
  final List<Map<String, dynamic>> resourceRequirements;
  final bool needsResourceCompletion;
  final String? resourceCompletionStatus;

  factory AssessmentInstrumentData.fromJson(Map<String, dynamic> json) {
    final schema = json["scoring_schema"];
    final modes = json["delivery_modes"];
    final reqs = json["resource_requirements"];
    return AssessmentInstrumentData(
      id: (json["id"] as num?)?.toInt() ?? 0,
      name: (json["name"] as String?) ?? "",
      version: (json["version"] as num?)?.toInt() ?? 1,
      scoringSchema: schema is Map
          ? Map<String, dynamic>.from(schema)
          : <String, dynamic>{},
      dataClass: (json["data_class"] as String?) ?? "clinical",
      isActive: json["is_active"] as bool? ?? true,
      centerId: (json["center_id"] as num?)?.toInt() ?? -1,
      regionId: (json["region_id"] as num?)?.toInt() ?? -1,
      deliveryModes: modes is List
          ? modes.map((e) => '$e').toList()
          : const [],
      resourceRequirements: reqs is List
          ? [
              for (final e in reqs)
                if (e is Map) Map<String, dynamic>.from(e),
            ]
          : const [],
      needsResourceCompletion: json["needs_resource_completion"] == true,
      resourceCompletionStatus:
          json["resource_completion_status"] as String?,
    );
  }
}

class AssessmentResultData {
  const AssessmentResultData({
    required this.id,
    required this.clinicalCaseId,
    required this.instrumentId,
    this.instrumentName,
    required this.instrumentVersion,
    required this.answers,
    required this.score,
    required this.takenAt,
    required this.centerId,
    required this.regionId,
  });

  final int id;
  final int clinicalCaseId;
  final int instrumentId;
  final String? instrumentName;
  final int instrumentVersion;
  final Map<String, dynamic> answers;
  final Map<String, dynamic> score;
  final String takenAt;
  final int centerId;
  final int regionId;

  double? get totalScore {
    final total = score["total"];
    if (total is num) return total.toDouble();
    final scales = score["scales"];
    if (scales is Map && scales["total"] is num) {
      return (scales["total"] as num).toDouble();
    }
    return null;
  }

  factory AssessmentResultData.fromJson(Map<String, dynamic> json) {
    final answers = json["answers"];
    final score = json["score"];
    return AssessmentResultData(
      id: (json["id"] as num?)?.toInt() ?? 0,
      clinicalCaseId: (json["clinical_case"] as num?)?.toInt() ?? 0,
      instrumentId: (json["instrument"] as num?)?.toInt() ?? 0,
      instrumentName: json["instrument_name"] as String?,
      instrumentVersion: (json["instrument_version"] as num?)?.toInt() ?? 0,
      answers: answers is Map
          ? Map<String, dynamic>.from(answers)
          : <String, dynamic>{},
      score: score is Map
          ? Map<String, dynamic>.from(score)
          : <String, dynamic>{},
      takenAt: json["taken_at"]?.toString() ?? "",
      centerId: (json["center_id"] as num?)?.toInt() ?? -1,
      regionId: (json["region_id"] as num?)?.toInt() ?? -1,
    );
  }
}
