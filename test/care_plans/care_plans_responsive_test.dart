import 'package:care_plans/care_plans.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/app/admin/features/care_plans/pages/my_homework_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/care_plans/pages/therapist_homework_list_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/care_plan/care_plan_tab.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:provider/provider.dart' as p;
import 'package:tenancy/tenancy.dart';

class _StubRepo implements CarePlansRepository {
  CarePlan _plan = const CarePlan(
    id: 1,
    caseId: 42,
    title: 'برنامه آزمایشی',
    status: 'active',
    counselorName: 'مشاور تست',
    plannedSessions: 8,
    sessionsDone: 2,
    remainingSessions: 6,
    serviceId: 1,
    preferredProviderId: 1,
    goalsCount: 1,
  );

  @override
  Future<CareHomework> completeHomework({
    required int centerId,
    required int regionId,
    required int planId,
    required int homeworkId,
    String? clientResponse,
  }) async =>
      const CareHomework(
        id: 1,
        planId: 1,
        title: 'تمرین',
        body: 'متن',
        status: 'done',
      );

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
  }) async =>
      CareGoal(
        id: 1,
        planId: planId,
        title: title,
        description: description,
        progress: progress,
        status: 'active',
      );

  @override
  Future<CareHomework> createHomework({
    required int centerId,
    required int regionId,
    required int planId,
    required String title,
    required String body,
    String therapistNote = '',
    String? dueAt,
    int? sessionId,
    bool visibleToClient = true,
  }) async =>
      const CareHomework(
        id: 1,
        planId: 1,
        title: 'تمرین',
        body: 'متن',
        status: 'assigned',
      );

  @override
  Future<CarePlan> createPlan({
    required int centerId,
    required int regionId,
    required int caseId,
    required String title,
    String status = 'active',
    String? periodStart,
    String? periodEnd,
    String periodLabel = '',
    String clinicalSummary = '',
    String techniques = '',
    String frequency = '',
    int plannedSessions = 0,
    int sessionsDone = 0,
    int? remainingSessions,
    int? serviceId,
    int? preferredProviderId,
    String deliveryMode = '',
    List<String> goals = const [],
  }) async {
    _plan = CarePlan(
      id: 2,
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
      remainingSessions: remainingSessions ?? plannedSessions,
      serviceId: serviceId,
      preferredProviderId: preferredProviderId,
      deliveryMode: deliveryMode,
      goalsCount: goals.length,
    );
    return _plan;
  }

  @override
  Future<CarePlan> closePlan({
    required int centerId,
    required int regionId,
    required int planId,
    String note = '',
  }) async {
    _plan = CarePlan(
      id: _plan.id,
      caseId: _plan.caseId,
      title: _plan.title,
      status: 'completed',
      counselorName: _plan.counselorName,
      plannedSessions: _plan.plannedSessions,
      sessionsDone: _plan.sessionsDone,
      remainingSessions: _plan.remainingSessions,
      serviceId: _plan.serviceId,
      preferredProviderId: _plan.preferredProviderId,
      goalsCount: _plan.goalsCount,
      planningRequestId: _plan.planningRequestId,
      planningRequestStatus: _plan.planningRequestStatus,
    );
    return _plan;
  }

  @override
  Future<CarePlan> scheduleSessions({
    required int centerId,
    required int regionId,
    required int planId,
  }) async {
    _plan = CarePlan(
      id: _plan.id,
      caseId: _plan.caseId,
      title: _plan.title,
      status: _plan.status,
      counselorName: _plan.counselorName,
      plannedSessions: _plan.plannedSessions,
      sessionsDone: _plan.sessionsDone,
      remainingSessions: _plan.remainingSessions,
      serviceId: _plan.serviceId,
      preferredProviderId: _plan.preferredProviderId,
      goalsCount: _plan.goalsCount,
      planningRequestId: 99,
      planningRequestStatus: 'open',
    );
    return _plan;
  }

  @override
  Future<CarePlan> getPlan({
    required int centerId,
    required int regionId,
    required int planId,
  }) async =>
      _plan;

  @override
  Future<List<CareGoal>> listGoals({
    required int centerId,
    required int regionId,
    required int planId,
  }) async =>
      const [
        CareGoal(
          id: 1,
          planId: 1,
          title: 'هدف نمونه',
          description: '',
          progress: 40,
          status: 'active',
        ),
      ];

  @override
  Future<List<CareHomework>> listMyHomework({
    required int centerId,
    required int regionId,
    String? status,
  }) async =>
      const [
        CareHomework(
          id: 1,
          planId: 1,
          title: 'تکلیف من',
          body: 'تمرین روزانه',
          status: 'assigned',
        ),
      ];

  @override
  Future<List<CareHomework>> listPlanHomework({
    required int centerId,
    required int regionId,
    required int planId,
  }) async =>
      const [];

  @override
  Future<List<CarePlan>> listPlans({
    required int centerId,
    required int regionId,
    int? caseId,
  }) async =>
      [_plan];

  @override
  Future<List<CareHomework>> listTherapistHomework({
    required int centerId,
    required int regionId,
    String? status,
  }) async =>
      const [];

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
  }) async =>
      CareGoal(
        id: goalId,
        planId: planId,
        title: title ?? 'هدف',
        description: description ?? 'شرح',
        progress: progress ?? 50,
        status: status ?? 'active',
      );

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
    _plan = CarePlan(
      id: _plan.id,
      caseId: _plan.caseId,
      title: title ?? _plan.title,
      status: status ?? _plan.status,
      periodStart: periodStart ?? _plan.periodStart,
      periodEnd: periodEnd ?? _plan.periodEnd,
      periodLabel: periodLabel ?? _plan.periodLabel,
      clinicalSummary: clinicalSummary ?? _plan.clinicalSummary,
      techniques: techniques ?? _plan.techniques,
      frequency: frequency ?? _plan.frequency,
      plannedSessions: plannedSessions ?? _plan.plannedSessions,
      sessionsDone: sessionsDone ?? _plan.sessionsDone,
      remainingSessions: remainingSessions ?? _plan.remainingSessions,
      serviceId: serviceId ?? _plan.serviceId,
      preferredProviderId: preferredProviderId ?? _plan.preferredProviderId,
      deliveryMode: deliveryMode ?? _plan.deliveryMode,
      counselorName: _plan.counselorName,
      planningRequestId: _plan.planningRequestId,
      planningRequestStatus: _plan.planningRequestStatus,
      goalsCount: _plan.goalsCount,
    );
    return _plan;
  }
}

class _AllowAllChecker implements ActionChecker {
  @override
  bool can(String actionCode) => true;
}

Widget _wrap(Widget child) {
  return ProviderScope(
    overrides: [
      carePlansRepositoryProvider.overrideWithValue(_StubRepo()),
      actionCheckerProvider.overrideWithValue(_AllowAllChecker()),
    ],
    child: p.ChangeNotifierProvider<CenterProvider>(
      create: (_) => CenterProvider()
        ..setCenter(centerId: 1, regionId: 1),
      child: MaterialApp(home: Scaffold(body: child)),
    ),
  );
}

void main() {
  testWidgets('TherapistHomeworkListResponsiveView renders', (tester) async {
    await tester.pumpWidget(_wrap(const TherapistHomeworkListResponsiveView()));
    await tester.pumpAndSettle();
    expect(find.byType(TherapistHomeworkListResponsiveView), findsOneWidget);
  });

  testWidgets('MyHomeworkResponsiveView renders client homework',
      (tester) async {
    await tester.pumpWidget(_wrap(const MyHomeworkResponsiveView()));
    await tester.pumpAndSettle();
    expect(find.text('تکلیف من'), findsOneWidget);
  });

  testWidgets('CarePlanTab lists title counselor status progress and actions',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        const SingleChildScrollView(
          child: CarePlanTab(caseId: 42, caseLabel: 'پرونده تست'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('برنامه آزمایشی'), findsOneWidget);
    expect(find.textContaining('مشاور تست'), findsOneWidget);
    expect(find.textContaining('2/8'), findsOneWidget);
    expect(find.text(CarePlansStrings.scheduleSessions), findsOneWidget);
    expect(find.text(CarePlansStrings.closePlan), findsOneWidget);
    expect(find.text(CarePlansStrings.goalProgress), findsOneWidget);
    expect(find.text(CarePlansStrings.createPlan), findsOneWidget);
  });
}
