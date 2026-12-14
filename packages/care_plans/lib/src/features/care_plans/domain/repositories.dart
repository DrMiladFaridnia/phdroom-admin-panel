import "entities.dart";

abstract class CarePlansRepository {
  Future<List<CarePlan>> listPlans({
    required int centerId,
    required int regionId,
    int? caseId,
  });

  Future<CarePlan> getPlan({
    required int centerId,
    required int regionId,
    required int planId,
  });

  Future<CarePlan> createPlan({
    required int centerId,
    required int regionId,
    required int caseId,
    required String title,
    String status = "active",
    String? periodStart,
    String? periodEnd,
    String periodLabel = "",
    String clinicalSummary = "",
    String techniques = "",
    String frequency = "",
    int plannedSessions = 0,
    int sessionsDone = 0,
    int? remainingSessions,
    int? serviceId,
    int? preferredProviderId,
    String deliveryMode = "",
    List<String> goals = const [],
  });

  Future<CarePlan> updatePlan({
    required int centerId,
    required int regionId,
    required int planId,
    String? title,
    String? status,
    String? periodStart,
    String? periodEnd,
    String? periodLabel,
    String? clinicalSummary,
    String? techniques,
    String? frequency,
    int? plannedSessions,
    int? sessionsDone,
    int? remainingSessions,
    int? serviceId,
    int? preferredProviderId,
    String? deliveryMode,
  });

  Future<CarePlan> closePlan({
    required int centerId,
    required int regionId,
    required int planId,
    String note = "",
  });

  /// چیدن جلسات — creates a planning request for remaining sessions.
  Future<CarePlan> scheduleSessions({
    required int centerId,
    required int regionId,
    required int planId,
  });

  Future<List<CareGoal>> listGoals({
    required int centerId,
    required int regionId,
    required int planId,
  });

  Future<CareGoal> createGoal({
    required int centerId,
    required int regionId,
    required int planId,
    required String title,
    required String description,
    bool isClinical = true,
    bool visibleToClient = false,
    int progress = 0,
  });

  Future<CareGoal> updateGoal({
    required int centerId,
    required int regionId,
    required int planId,
    required int goalId,
    String? title,
    String? description,
    int? progress,
    String? status,
    bool? visibleToClient,
  });

  Future<List<CareHomework>> listPlanHomework({
    required int centerId,
    required int regionId,
    required int planId,
  });

  Future<List<CareHomework>> listTherapistHomework({
    required int centerId,
    required int regionId,
    String? status,
  });

  Future<List<CareHomework>> listMyHomework({
    required int centerId,
    required int regionId,
    String? status,
  });

  Future<CareHomework> createHomework({
    required int centerId,
    required int regionId,
    required int planId,
    required String title,
    required String body,
    String therapistNote = "",
    String? dueAt,
    int? sessionId,
    bool visibleToClient = true,
  });

  Future<CareHomework> completeHomework({
    required int centerId,
    required int regionId,
    required int planId,
    required int homeworkId,
    String? clientResponse,
  });
}
