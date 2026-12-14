class CarePlan {
  const CarePlan({
    required this.id,
    required this.caseId,
    required this.title,
    required this.status,
    this.periodStart,
    this.periodEnd,
    this.periodLabel = "",
    this.clinicalSummary,
    this.goalsCount = 0,
    this.homeworkCount = 0,
    this.remainingSessions = 0,
    this.serviceId,
    this.preferredProviderId,
    this.deliveryMode = "",
    this.techniques = "",
    this.frequency = "",
    this.plannedSessions = 0,
    this.sessionsDone = 0,
    this.planningRequestId,
    this.planningRequestStatus = "",
    this.counselorName = "",
  });

  final int id;
  final int caseId;
  final String title;
  final String status;
  final String? periodStart;
  final String? periodEnd;
  final String periodLabel;
  final String? clinicalSummary;
  final int goalsCount;
  final int homeworkCount;
  final int remainingSessions;
  final int? serviceId;
  final int? preferredProviderId;
  final String deliveryMode;
  final String techniques;
  final String frequency;
  final int plannedSessions;
  final int sessionsDone;
  final int? planningRequestId;
  final String planningRequestStatus;
  final String counselorName;

  /// Progress label: sessions done / planned.
  String get progressLabel {
    final planned = plannedSessions;
    final done = sessionsDone;
    if (planned <= 0 && done <= 0) return "۰/۰";
    return "$done/$planned";
  }

  bool get isClosed => status == "completed" || status == "archived";

  factory CarePlan.fromJson(Map<String, dynamic> json) => CarePlan(
        id: (json["id"] as num).toInt(),
        caseId: (json["case_id"] as num).toInt(),
        title: (json["title"] ?? "").toString(),
        status: (json["status"] ?? "active").toString(),
        periodStart: json["period_start"]?.toString(),
        periodEnd: json["period_end"]?.toString(),
        periodLabel: (json["period_label"] ?? "").toString(),
        clinicalSummary: json["clinical_summary"]?.toString(),
        goalsCount: (json["goals_count"] as num?)?.toInt() ?? 0,
        homeworkCount: (json["homework_count"] as num?)?.toInt() ?? 0,
        remainingSessions: (json["remaining_sessions"] as num?)?.toInt() ?? 0,
        serviceId: (json["service_id"] as num?)?.toInt(),
        preferredProviderId: (json["preferred_provider_id"] as num?)?.toInt(),
        deliveryMode: (json["delivery_mode"] ?? "").toString(),
        techniques: (json["techniques"] ?? "").toString(),
        frequency: (json["frequency"] ?? "").toString(),
        plannedSessions: (json["planned_sessions"] as num?)?.toInt() ?? 0,
        sessionsDone: (json["sessions_done"] as num?)?.toInt() ?? 0,
        planningRequestId: (json["planning_request_id"] as num?)?.toInt(),
        planningRequestStatus:
            (json["planning_request_status"] ?? "").toString(),
        counselorName: (json["counselor_name"] ?? "").toString(),
      );
}

class CareGoal {
  const CareGoal({
    required this.id,
    required this.planId,
    required this.title,
    required this.description,
    required this.progress,
    required this.status,
    this.isClinical = true,
    this.visibleToClient = false,
    this.sortOrder = 0,
  });

  final int id;
  final int planId;
  final String title;
  final String description;
  final int progress;
  final String status;
  final bool isClinical;
  final bool visibleToClient;
  final int sortOrder;

  factory CareGoal.fromJson(Map<String, dynamic> json) => CareGoal(
        id: (json["id"] as num).toInt(),
        planId: (json["plan_id"] as num).toInt(),
        title: (json["title"] ?? "").toString(),
        description: (json["description"] ?? "").toString(),
        progress: (json["progress"] as num?)?.toInt() ?? 0,
        status: (json["status"] ?? "active").toString(),
        isClinical: json["is_clinical"] == true,
        visibleToClient: json["visible_to_client"] == true,
        sortOrder: (json["sort_order"] as num?)?.toInt() ?? 0,
      );
}

class CareHomework {
  const CareHomework({
    required this.id,
    required this.planId,
    required this.title,
    required this.body,
    required this.status,
    this.sessionId,
    this.therapistNote,
    this.dueAt,
    this.visibleToClient = true,
    this.completedAt,
    this.clientResponse = "",
  });

  final int id;
  final int? planId;
  final int? sessionId;
  final String title;
  final String body;
  final String? therapistNote;
  final String? dueAt;
  final String status;
  final bool visibleToClient;
  final String? completedAt;
  final String clientResponse;

  bool get isDone => status == "done";

  factory CareHomework.fromJson(Map<String, dynamic> json) => CareHomework(
        id: (json["id"] as num).toInt(),
        planId: (json["plan_id"] as num?)?.toInt(),
        sessionId: (json["session_id"] as num?)?.toInt(),
        title: (json["title"] ?? "").toString(),
        body: (json["body"] ?? "").toString(),
        therapistNote: json["therapist_note"]?.toString(),
        dueAt: json["due_at"]?.toString(),
        status: (json["status"] ?? "assigned").toString(),
        visibleToClient: json["visible_to_client"] != false,
        completedAt: json["completed_at"]?.toString(),
        clientResponse: (json["client_response"] ?? "").toString(),
      );
}
