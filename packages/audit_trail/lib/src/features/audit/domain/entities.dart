class AuditPage<T> {
  const AuditPage({
    required this.results,
    required this.count,
    required this.totalPages,
    required this.currentPage,
    required this.hasNext,
    required this.hasPrevious,
  });

  final List<T> results;
  final int count;
  final int totalPages;
  final int currentPage;
  final bool hasNext;
  final bool hasPrevious;
}

class DataAccessLogEntry {
  const DataAccessLogEntry({
    required this.id,
    required this.actorType,
    required this.module,
    required this.entityType,
    required this.entityId,
    required this.dataClass,
    required this.accessType,
    required this.createdAt,
    this.caseId = '',
    this.reasonCode = '',
  });

  final int id;
  final String actorType;
  final String module;
  final String entityType;
  final String entityId;
  final String caseId;
  final String dataClass;
  final String accessType;
  final String reasonCode;
  final String createdAt;

  factory DataAccessLogEntry.fromJson(Map<String, dynamic> json) {
    return DataAccessLogEntry(
      id: (json['id'] as num?)?.toInt() ?? 0,
      actorType: json['actor_type']?.toString() ?? '',
      module: json['module']?.toString() ?? '',
      entityType: json['entity_type']?.toString() ?? '',
      entityId: json['entity_id']?.toString() ?? '',
      caseId: json['case_id']?.toString() ?? '',
      dataClass: json['data_class']?.toString() ?? '',
      accessType: json['access_type']?.toString() ?? '',
      reasonCode: json['reason_code']?.toString() ?? '',
      createdAt: json['created_at']?.toString() ?? '',
    );
  }
}

class SecurityEventEntry {
  const SecurityEventEntry({
    required this.id,
    required this.eventType,
    required this.severity,
    required this.actorType,
    required this.createdAt,
    this.details = const {},
    this.handledAt = '',
    this.handledBy,
  });

  final int id;
  final String eventType;
  final String severity;
  final String actorType;
  final Map<String, dynamic> details;
  final String createdAt;
  final String handledAt;
  final int? handledBy;

  bool get isHandled => handledAt.trim().isNotEmpty;

  factory SecurityEventEntry.fromJson(Map<String, dynamic> json) {
    final rawDetails = json['details'];
    return SecurityEventEntry(
      id: (json['id'] as num?)?.toInt() ?? 0,
      eventType: json['event_type']?.toString() ?? '',
      severity: json['severity']?.toString() ?? '',
      actorType: json['actor_type']?.toString() ?? '',
      details: rawDetails is Map
          ? Map<String, dynamic>.from(rawDetails)
          : const {},
      createdAt: json['created_at']?.toString() ?? '',
      handledAt: json['handled_at']?.toString() ?? '',
      handledBy: (json['handled_by'] as num?)?.toInt(),
    );
  }
}
