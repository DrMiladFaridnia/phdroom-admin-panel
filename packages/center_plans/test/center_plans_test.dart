import 'package:center_plans/center_plans.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeCenterPlansRepository implements CenterPlansRepository {
  final plans = <CenterPlanData>[
    const CenterPlanData(
      id: 1,
      name: 'Basic',
      moduleNames: ['booking', 'scheduling'],
      durationDays: 30,
      status: 'active',
      centerId: -1,
      regionId: 0,
      maxCounselors: 5,
      maxBranches: 2,
      monthlySessionQuota: 100,
      documentStorageQuotaMb: 512,
    ),
  ];

  final subs = <CenterSubscriptionData>[];

  @override
  Future<CenterPlanData> createPlan({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final plan = CenterPlanData(
      id: plans.length + 1,
      name: body['name']?.toString() ?? '',
      moduleNames: (body['module_names'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      durationDays: (body['duration_days'] as num?)?.toInt() ?? 30,
      status: body['status']?.toString() ?? 'active',
      centerId: centerId,
      regionId: regionId,
      maxCounselors: (body['max_counselors'] as num?)?.toInt(),
      maxBranches: (body['max_branches'] as num?)?.toInt(),
      monthlySessionQuota: (body['monthly_session_quota'] as num?)?.toInt(),
      documentStorageQuotaMb:
          (body['document_storage_quota_mb'] as num?)?.toInt(),
    );
    plans.add(plan);
    return plan;
  }

  @override
  Future<CenterPlanData> updatePlan(
    int id, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final idx = plans.indexWhere((p) => p.id == id);
    final prev = plans[idx];
    final updated = CenterPlanData(
      id: prev.id,
      name: body['name']?.toString() ?? prev.name,
      moduleNames: (body['module_names'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          prev.moduleNames,
      durationDays:
          (body['duration_days'] as num?)?.toInt() ?? prev.durationDays,
      status: body['status']?.toString() ?? prev.status,
      centerId: prev.centerId,
      regionId: prev.regionId,
      maxCounselors:
          (body['max_counselors'] as num?)?.toInt() ?? prev.maxCounselors,
      maxBranches: (body['max_branches'] as num?)?.toInt() ?? prev.maxBranches,
      monthlySessionQuota: (body['monthly_session_quota'] as num?)?.toInt() ??
          prev.monthlySessionQuota,
      documentStorageQuotaMb:
          (body['document_storage_quota_mb'] as num?)?.toInt() ??
              prev.documentStorageQuotaMb,
    );
    plans[idx] = updated;
    return updated;
  }

  @override
  Future<void> deletePlan(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    plans.removeWhere((p) => p.id == id);
  }

  @override
  Future<CenterSubscriptionData> createSubscription({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final planId = (body['plan'] as num?)?.toInt() ?? 0;
    final plan = plans.firstWhere((p) => p.id == planId, orElse: () => plans.first);
    final sub = CenterSubscriptionData(
      id: subs.length + 1,
      planId: plan.id,
      planName: plan.name,
      planModuleNames: plan.moduleNames,
      status: 'active',
      startsAt: '2026-11-30T00:00:00Z',
      endsAt: '2026-12-30T00:00:00Z',
      centerId: centerId,
      regionId: regionId,
    );
    subs.add(sub);
    return sub;
  }

  @override
  Future<void> cancelSubscription(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    subs.removeWhere((s) => s.id == id);
  }

  @override
  Future<List<CenterPlanData>> listPlans({
    required int centerId,
    required int regionId,
  }) async =>
      List<CenterPlanData>.from(plans);

  @override
  Future<List<CenterSubscriptionData>> listSubscriptions({
    required int centerId,
    required int regionId,
    bool currentOnly = false,
  }) async {
    if (currentOnly) {
      return subs.where((s) => s.isLive).toList();
    }
    return List<CenterSubscriptionData>.from(subs);
  }
}

void main() {
  test('fake list plans', () async {
    final repo = _FakeCenterPlansRepository();
    final rows = await repo.listPlans(centerId: 1, regionId: 1);
    expect(rows.single.name, 'Basic');
    expect(rows.single.moduleNames, contains('booking'));
    expect(rows.single.maxCounselors, 5);
  });

  test('create and update plan with quotas', () async {
    final repo = _FakeCenterPlansRepository();
    final created = await repo.createPlan(
      centerId: 46,
      regionId: 34,
      body: {
        'name': 'Taban Pro',
        'module_names': ['desk', 'booking'],
        'duration_days': 30,
        'max_counselors': 12,
        'max_branches': 3,
        'monthly_session_quota': 200,
        'document_storage_quota_mb': 1024,
      },
    );
    expect(created.maxCounselors, 12);
    final patched = await repo.updatePlan(
      created.id,
      centerId: 46,
      regionId: 34,
      body: {'max_counselors': 15},
    );
    expect(patched.maxCounselors, 15);
  });

  test('create then cancel subscription', () async {
    final repo = _FakeCenterPlansRepository();
    final sub = await repo.createSubscription(
      centerId: 1,
      regionId: 1,
      body: {'plan': 1},
    );
    expect(sub.isLive, isTrue);
    await repo.cancelSubscription(sub.id, centerId: 1, regionId: 1);
    final left = await repo.listSubscriptions(centerId: 1, regionId: 1);
    expect(left, isEmpty);
  });
}
