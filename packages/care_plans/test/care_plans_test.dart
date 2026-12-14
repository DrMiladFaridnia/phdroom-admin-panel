import "package:care_plans/care_plans.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

class _FakeCarePlansRepository implements CarePlansRepository {
  final List<CarePlan> _plans = [
    const CarePlan(
      id: 1,
      caseId: 10,
      title: "برنامه ۱۲ هفته‌ای",
      status: "active",
      periodLabel: "۱۲ هفته",
      goalsCount: 1,
      homeworkCount: 1,
      plannedSessions: 12,
      sessionsDone: 3,
      remainingSessions: 9,
      counselorName: "مشاور نمونه",
    ),
  ];

  final List<CareGoal> _goals = [
    const CareGoal(
      id: 100,
      planId: 1,
      title: "بهبود خواب",
      description: "تنظیم ساعت خواب",
      progress: 40,
      status: "active",
      isClinical: false,
      visibleToClient: true,
    ),
  ];

  final List<CareHomework> _homework = [
    const CareHomework(
      id: 200,
      planId: 1,
      title: "تمرین تنفس",
      body: "روزی ۱۰ دقیقه تمرین تنفس",
      status: "assigned",
      visibleToClient: true,
    ),
    const CareHomework(
      id: 201,
      planId: 1,
      title: "تکلیف داخلی",
      body: "یادداشت درمانگر",
      status: "assigned",
      visibleToClient: false,
    ),
  ];

  @override
  Future<List<CarePlan>> listPlans({
    required int centerId,
    required int regionId,
    int? caseId,
  }) async =>
      _plans;

  @override
  Future<CarePlan> getPlan({
    required int centerId,
    required int regionId,
    required int planId,
  }) async =>
      _plans.firstWhere((p) => p.id == planId);

  @override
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
  }) async {
    final p = CarePlan(
      id: _plans.length + 1,
      caseId: caseId,
      title: title,
      status: status,
      periodStart: periodStart,
      periodEnd: periodEnd,
      periodLabel: periodLabel,
      clinicalSummary: clinicalSummary,
      techniques: techniques,
      frequency: frequency,
      plannedSessions: plannedSessions,
      sessionsDone: sessionsDone,
      remainingSessions:
          remainingSessions ?? (plannedSessions - sessionsDone).clamp(0, 999),
      serviceId: serviceId,
      preferredProviderId: preferredProviderId,
      deliveryMode: deliveryMode,
      goalsCount: goals.length,
    );
    _plans.add(p);
    for (var i = 0; i < goals.length; i++) {
      _goals.add(
        CareGoal(
          id: 100 + _goals.length,
          planId: p.id,
          title: goals[i],
          description: "",
          progress: 0,
          status: "active",
        ),
      );
    }
    return p;
  }

  @override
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
  }) async {
    final idx = _plans.indexWhere((p) => p.id == planId);
    final old = _plans[idx];
    final planned = plannedSessions ?? old.plannedSessions;
    final done = sessionsDone ?? old.sessionsDone;
    final updated = CarePlan(
      id: old.id,
      caseId: old.caseId,
      title: title ?? old.title,
      status: status ?? old.status,
      periodStart: periodStart ?? old.periodStart,
      periodEnd: periodEnd ?? old.periodEnd,
      periodLabel: periodLabel ?? old.periodLabel,
      clinicalSummary: clinicalSummary ?? old.clinicalSummary,
      techniques: techniques ?? old.techniques,
      frequency: frequency ?? old.frequency,
      plannedSessions: planned,
      sessionsDone: done,
      remainingSessions:
          remainingSessions ?? (planned - done).clamp(0, 999),
      serviceId: serviceId ?? old.serviceId,
      preferredProviderId: preferredProviderId ?? old.preferredProviderId,
      deliveryMode: deliveryMode ?? old.deliveryMode,
      counselorName: old.counselorName,
      planningRequestId: old.planningRequestId,
      planningRequestStatus: old.planningRequestStatus,
      goalsCount: old.goalsCount,
      homeworkCount: old.homeworkCount,
    );
    _plans[idx] = updated;
    return updated;
  }

  @override
  Future<CarePlan> closePlan({
    required int centerId,
    required int regionId,
    required int planId,
    String note = "",
  }) async {
    return updatePlan(
      centerId: centerId,
      regionId: regionId,
      planId: planId,
      status: "completed",
    );
  }

  @override
  Future<CarePlan> scheduleSessions({
    required int centerId,
    required int regionId,
    required int planId,
  }) async {
    final idx = _plans.indexWhere((p) => p.id == planId);
    final old = _plans[idx];
    if (old.remainingSessions <= 0) {
      throw StateError("no remaining sessions");
    }
    if (old.serviceId == null) {
      throw StateError("service required");
    }
    final updated = CarePlan(
      id: old.id,
      caseId: old.caseId,
      title: old.title,
      status: old.status,
      periodStart: old.periodStart,
      periodEnd: old.periodEnd,
      periodLabel: old.periodLabel,
      clinicalSummary: old.clinicalSummary,
      techniques: old.techniques,
      frequency: old.frequency,
      plannedSessions: old.plannedSessions,
      sessionsDone: old.sessionsDone,
      remainingSessions: old.remainingSessions,
      serviceId: old.serviceId,
      preferredProviderId: old.preferredProviderId,
      deliveryMode: old.deliveryMode,
      counselorName: old.counselorName,
      planningRequestId: 77,
      planningRequestStatus: "open",
      goalsCount: old.goalsCount,
      homeworkCount: old.homeworkCount,
    );
    _plans[idx] = updated;
    return updated;
  }

  @override
  Future<List<CareGoal>> listGoals({
    required int centerId,
    required int regionId,
    required int planId,
  }) async =>
      _goals.where((g) => g.planId == planId).toList();

  @override
  Future<CareGoal> createGoal({
    required int centerId,
    required int regionId,
    required int planId,
    required String title,
    required String description,
    bool isClinical = true,
    bool visibleToClient = false,
    int progress = 0,
  }) async {
    final g = CareGoal(
      id: 100 + _goals.length,
      planId: planId,
      title: title,
      description: description,
      progress: progress,
      status: "active",
      isClinical: isClinical,
      visibleToClient: isClinical ? false : visibleToClient,
    );
    _goals.add(g);
    return g;
  }

  @override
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
  }) async {
    final idx = _goals.indexWhere((g) => g.id == goalId);
    final old = _goals[idx];
    final updated = CareGoal(
      id: old.id,
      planId: old.planId,
      title: title ?? old.title,
      description: description ?? old.description,
      progress: progress ?? old.progress,
      status: status ?? old.status,
      isClinical: old.isClinical,
      visibleToClient: visibleToClient ?? old.visibleToClient,
    );
    _goals[idx] = updated;
    return updated;
  }

  @override
  Future<List<CareHomework>> listPlanHomework({
    required int centerId,
    required int regionId,
    required int planId,
  }) async =>
      _homework.where((h) => h.planId == planId).toList();

  @override
  Future<List<CareHomework>> listTherapistHomework({
    required int centerId,
    required int regionId,
    String? status,
  }) async =>
      status == null
          ? List.of(_homework)
          : _homework.where((h) => h.status == status).toList();

  @override
  Future<List<CareHomework>> listMyHomework({
    required int centerId,
    required int regionId,
    String? status,
  }) async =>
      _homework
          .where((h) =>
              h.visibleToClient && (status == null || h.status == status))
          .toList();

  @override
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
  }) async {
    final hw = CareHomework(
      id: 200 + _homework.length,
      planId: planId,
      sessionId: sessionId,
      title: title,
      body: body,
      therapistNote: therapistNote,
      dueAt: dueAt,
      status: "assigned",
      visibleToClient: visibleToClient,
    );
    _homework.add(hw);
    return hw;
  }

  @override
  Future<CareHomework> completeHomework({
    required int centerId,
    required int regionId,
    required int planId,
    required int homeworkId,
    String? clientResponse,
  }) async {
    final idx = _homework.indexWhere((h) => h.id == homeworkId);
    final old = _homework[idx];
    if (old.isDone) return old;
    final done = CareHomework(
      id: old.id,
      planId: old.planId,
      sessionId: old.sessionId,
      title: old.title,
      body: old.body,
      status: "done",
      visibleToClient: old.visibleToClient,
      completedAt: "2026-11-30T10:00:00Z",
      clientResponse: clientResponse ?? old.clientResponse,
    );
    _homework[idx] = done;
    return done;
  }
}

void main() {
  test("CarePlan JSON parsing includes progress and counselor fields", () {
    final plan = CarePlan.fromJson({
      "id": 5,
      "case_id": 12,
      "title": "برنامه",
      "status": "active",
      "period_label": "۶ هفته",
      "planned_sessions": 8,
      "sessions_done": 2,
      "remaining_sessions": 6,
      "counselor_name": "سارا",
      "techniques": "CBT\nمواجهه",
      "frequency": "weekly",
      "planning_request_status": "open",
    });
    expect(plan.id, 5);
    expect(plan.clinicalSummary, isNull);
    expect(plan.progressLabel, "2/8");
    expect(plan.counselorName, "سارا");
    expect(plan.frequency, "weekly");
    expect(
      CarePlansStrings.planningRequestStatusLabel(plan.planningRequestStatus),
      "در انتظار برنامه‌ریزی",
    );
  });

  test("Fake repository filters private homework and is idempotent on complete",
      () async {
    final repo = _FakeCarePlansRepository();
    final container = ProviderContainer(
      overrides: [carePlansRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    final r = container.read(carePlansRepositoryProvider);
    final clientList = await r.listMyHomework(centerId: 1, regionId: 1);
    expect(clientList.length, 1);
    expect(clientList.first.id, 200);

    final firstDone = await r.completeHomework(
      centerId: 1,
      regionId: 1,
      planId: 1,
      homeworkId: 200,
      clientResponse: "انجام شد",
    );
    final secondDone = await r.completeHomework(
      centerId: 1,
      regionId: 1,
      planId: 1,
      homeworkId: 200,
    );
    expect(firstDone.isDone, isTrue);
    expect(secondDone.completedAt, firstDone.completedAt);
  });

  test("Clinical goal never becomes visible to client", () async {
    final repo = _FakeCarePlansRepository();
    final g = await repo.createGoal(
      centerId: 1,
      regionId: 1,
      planId: 1,
      title: "هدف بالینی",
      description: "توضیح محرمانه",
      isClinical: true,
      visibleToClient: true,
    );
    expect(g.visibleToClient, isFalse);
  });

  test("createPlan stores goals/frequency and scheduleSessions sets request",
      () async {
    final repo = _FakeCarePlansRepository();
    final created = await repo.createPlan(
      centerId: 1,
      regionId: 1,
      caseId: 10,
      title: "برنامه جدید",
      techniques: "CBT",
      frequency: "weekly",
      plannedSessions: 6,
      serviceId: 3,
      preferredProviderId: 9,
      goals: ["هدف الف", "هدف ب"],
    );
    expect(created.plannedSessions, 6);
    expect(created.remainingSessions, 6);
    expect(created.goalsCount, 2);
    expect(created.frequency, "weekly");

    final scheduled = await repo.scheduleSessions(
      centerId: 1,
      regionId: 1,
      planId: created.id,
    );
    expect(scheduled.planningRequestId, 77);
    expect(scheduled.planningRequestStatus, "open");

    final closed = await repo.closePlan(
      centerId: 1,
      regionId: 1,
      planId: created.id,
    );
    expect(closed.status, "completed");
    expect(closed.isClosed, isTrue);
  });

  test("updateGoal records progress", () async {
    final repo = _FakeCarePlansRepository();
    final g = await repo.updateGoal(
      centerId: 1,
      regionId: 1,
      planId: 1,
      goalId: 100,
      progress: 80,
      status: "active",
    );
    expect(g.progress, 80);
  });
}
