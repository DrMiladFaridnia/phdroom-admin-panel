class ScreeningEpisodeData {
  const ScreeningEpisodeData({
    required this.id,
    this.intakeRequestId,
    this.clientId,
    required this.formResponseId,
    required this.score,
    required this.riskLevel,
    required this.triagePriority,
    this.acknowledgedAt,
    this.acknowledgedById,
    this.crisisAlertedAt,
    required this.centerId,
    required this.regionId,
    this.clientName = '',
    this.formTitle = '',
  });

  final int id;
  final int? intakeRequestId;
  final int? clientId;
  final String clientName;
  final String formTitle;
  final int formResponseId;
  final double score;
  final String riskLevel;
  final int triagePriority;
  final String? acknowledgedAt;
  final int? acknowledgedById;
  final String? crisisAlertedAt;
  final int centerId;
  final int regionId;

  bool get isCrisis => riskLevel == "crisis";
  bool get isAcknowledged => acknowledgedAt != null && acknowledgedAt!.isNotEmpty;

  factory ScreeningEpisodeData.fromJson(Map<String, dynamic> json) {
    return ScreeningEpisodeData(
      id: (json["id"] as num?)?.toInt() ?? 0,
      intakeRequestId: (json["intake_request"] as num?)?.toInt(),
      clientId: (json["client"] as num?)?.toInt(),
      formResponseId: (json["form_response"] as num?)?.toInt() ??
          (json["form_response_id"] as num?)?.toInt() ??
          0,
      score: (json["score"] as num?)?.toDouble() ?? 0,
      riskLevel: (json["risk_level"] as String?) ?? "low",
      triagePriority: (json["triage_priority"] as num?)?.toInt() ?? 0,
      acknowledgedAt: json["acknowledged_at"]?.toString(),
      acknowledgedById: (json["acknowledged_by"] as num?)?.toInt(),
      crisisAlertedAt: json["crisis_alerted_at"]?.toString(),
      centerId: (json["center_id"] as num?)?.toInt() ?? -1,
      regionId: (json["region_id"] as num?)?.toInt() ?? -1,
      clientName: (json["client_name"] as String?) ?? "",
      formTitle: (json["form_title"] as String?) ?? "",
    );
  }
}

class CrisisProtocolData {
  const CrisisProtocolData({
    required this.id,
    required this.name,
    required this.ruleKind,
    required this.rule,
    required this.alertRoles,
    required this.isActive,
    required this.sortOrder,
    required this.centerId,
    required this.regionId,
  });

  final int id;
  final String name;
  final String ruleKind;
  final Map<String, dynamic> rule;
  final List<String> alertRoles;
  final bool isActive;
  final int sortOrder;
  final int centerId;
  final int regionId;

  factory CrisisProtocolData.fromJson(Map<String, dynamic> json) {
    final rawRoles = json["alert_roles"];
    return CrisisProtocolData(
      id: (json["id"] as num?)?.toInt() ?? 0,
      name: (json["name"] as String?) ?? "",
      ruleKind: (json["rule_kind"] as String?) ?? "score",
      rule: json["rule"] is Map
          ? Map<String, dynamic>.from(json["rule"] as Map)
          : <String, dynamic>{},
      alertRoles: rawRoles is List
          ? rawRoles.map((e) => e.toString()).toList()
          : const <String>[],
      isActive: json["is_active"] == true,
      sortOrder: (json["sort_order"] as num?)?.toInt() ?? 100,
      centerId: (json["center_id"] as num?)?.toInt() ?? -1,
      regionId: (json["region_id"] as num?)?.toInt() ?? -1,
    );
  }
}
