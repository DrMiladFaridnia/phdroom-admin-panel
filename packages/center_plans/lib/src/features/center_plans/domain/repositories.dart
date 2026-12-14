import 'entities.dart';

abstract class CenterPlansRepository {
  Future<List<CenterPlanData>> listPlans({
    required int centerId,
    required int regionId,
  });

  Future<CenterPlanData> createPlan({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<CenterPlanData> updatePlan(
    int id, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<void> deletePlan(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<List<CenterSubscriptionData>> listSubscriptions({
    required int centerId,
    required int regionId,
    bool currentOnly = false,
  });

  Future<CenterSubscriptionData> createSubscription({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<void> cancelSubscription(
    int id, {
    required int centerId,
    required int regionId,
  });
}
