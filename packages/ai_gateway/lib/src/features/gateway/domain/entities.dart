class AiUsageData {
  const AiUsageData({
    required this.periodKey,
    required this.callCount,
    required this.promptTokens,
    required this.completionTokens,
    required this.estimatedCostUnits,
  });

  final String periodKey;
  final int callCount;
  final int promptTokens;
  final int completionTokens;
  final int estimatedCostUnits;

  factory AiUsageData.fromJson(Map<String, dynamic> json) {
    return AiUsageData(
      periodKey: (json["period_key"] as String?) ?? "",
      callCount: (json["call_count"] as num?)?.toInt() ?? 0,
      promptTokens: (json["prompt_tokens"] as num?)?.toInt() ?? 0,
      completionTokens: (json["completion_tokens"] as num?)?.toInt() ?? 0,
      estimatedCostUnits: (json["estimated_cost_units"] as num?)?.toInt() ?? 0,
    );
  }
}

class AiConfigData {
  const AiConfigData({
    required this.name,
    required this.isActive,
    required this.credentialsFileRef,
    required this.credentialsConfigured,
    required this.baseUrlConfigured,
    required this.providerReady,
    required this.waitingForOperator,
    this.id,
    this.usage,
  });

  final int? id;
  final String name;
  final bool isActive;
  final String credentialsFileRef;
  final bool credentialsConfigured;
  final bool baseUrlConfigured;
  final bool providerReady;
  final bool waitingForOperator;
  final AiUsageData? usage;

  factory AiConfigData.fromJson(Map<String, dynamic> json) {
    final rawUsage = json["usage"];
    return AiConfigData(
      id: (json["id"] as num?)?.toInt(),
      name: (json["name"] as String?) ?? "",
      isActive: json["is_active"] as bool? ?? false,
      credentialsFileRef: (json["credentials_file_ref"] as String?) ?? "",
      credentialsConfigured: json["credentials_configured"] as bool? ?? false,
      baseUrlConfigured: json["base_url_configured"] as bool? ?? false,
      providerReady: json["provider_ready"] as bool? ?? false,
      waitingForOperator: json["waiting_for_operator"] as bool? ?? true,
      usage: rawUsage is Map
          ? AiUsageData.fromJson(Map<String, dynamic>.from(rawUsage))
          : null,
    );
  }
}

class AiCallLogData {
  const AiCallLogData({
    required this.id,
    required this.templateCode,
    required this.templateVersion,
    required this.requestRedacted,
    required this.responseRedacted,
    required this.modelName,
    required this.status,
    required this.promptTokens,
    required this.completionTokens,
    this.createdAt,
  });

  final int id;
  final String templateCode;
  final int templateVersion;
  final String requestRedacted;
  final String responseRedacted;
  final String modelName;
  final String status;
  final int promptTokens;
  final int completionTokens;
  final String? createdAt;

  factory AiCallLogData.fromJson(Map<String, dynamic> json) {
    return AiCallLogData(
      id: (json["id"] as num?)?.toInt() ?? 0,
      templateCode: (json["template_code"] as String?) ?? "",
      templateVersion: (json["template_version"] as num?)?.toInt() ?? 1,
      requestRedacted: (json["request_redacted"] as String?) ?? "",
      responseRedacted: (json["response_redacted"] as String?) ?? "",
      modelName: (json["model_name"] as String?) ?? "",
      status: (json["status"] as String?) ?? "",
      promptTokens: (json["prompt_tokens"] as num?)?.toInt() ?? 0,
      completionTokens: (json["completion_tokens"] as num?)?.toInt() ?? 0,
      createdAt: json["created_at"]?.toString(),
    );
  }
}

class AiDraftData {
  const AiDraftData({
    required this.id,
    required this.targetType,
    required this.targetId,
    required this.body,
    required this.isApproved,
    this.templateCode,
    this.templateVersion,
    this.humanApprovedAt,
    this.appliedAt,
    this.callId,
  });

  final int id;
  final String targetType;
  final int targetId;
  final String body;
  final bool isApproved;
  final String? templateCode;
  final int? templateVersion;
  final String? humanApprovedAt;
  final String? appliedAt;
  final int? callId;

  bool get isPending => !isApproved;

  factory AiDraftData.fromJson(Map<String, dynamic> json) {
    return AiDraftData(
      id: (json["id"] as num?)?.toInt() ?? 0,
      targetType: (json["target_type"] as String?) ?? "",
      targetId: (json["target_id"] as num?)?.toInt() ?? 0,
      body: (json["body"] as String?) ?? "",
      isApproved: json["is_approved"] as bool? ??
          (json["human_approved_at"] != null),
      templateCode: json["template_code"]?.toString(),
      templateVersion: (json["template_version"] as num?)?.toInt(),
      humanApprovedAt: json["human_approved_at"]?.toString(),
      appliedAt: json["applied_at"]?.toString(),
      callId: (json["call"] as num?)?.toInt(),
    );
  }
}
