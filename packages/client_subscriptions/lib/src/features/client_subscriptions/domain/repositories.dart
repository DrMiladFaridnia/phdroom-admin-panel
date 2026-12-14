import 'entities.dart';

abstract class ClientSubscriptionsRepository {
  Future<List<ClientPlanData>> listPlans({
    required int centerId,
    required int regionId,
    String? status,
    String? planType,
  });

  Future<ClientPlanData> getPlan(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<ClientPlanData> createPlan({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<ClientPlanData> updatePlan(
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

  Future<PlanPreviewData> previewPlan(
    int pk, {
    required int centerId,
    required int regionId,
  });

  Future<PlanPreviewData> previewPlanPayload({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<List<ClientSubscriptionData>> listSubscriptions({
    required int centerId,
    required int regionId,
    String? status,
    int? planId,
    int? ownerCustomerId,
    bool expiringSoon = false,
    bool corporate = false,
    bool lowRemaining = false,
  });

  Future<ClientSubscriptionData> getSubscription(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<ClientSubscriptionData> purchase({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<List<SubscriptionLedgerEntryData>> getLedger(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<ClientSubscriptionData> renew(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<ClientSubscriptionData> freeze(
    int id, {
    required int centerId,
    required int regionId,
    required int days,
  });

  Future<ClientSubscriptionData> unfreeze(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<ClientSubscriptionData> extend(
    int id, {
    required int centerId,
    required int regionId,
    required int days,
  });

  Future<ClientSubscriptionData> setBeneficiaries(
    int id, {
    required int centerId,
    required int regionId,
    required List<int> beneficiaryCustomerIds,
  });

  Future<ProrationPreviewData> planChangePreview(
    int id, {
    required int centerId,
    required int regionId,
    required int targetPlanId,
  });

  Future<PlanChangeResult> planChange(
    int id, {
    required int centerId,
    required int regionId,
    required int targetPlanId,
  });

  Future<RefundPreviewData> cancelPreview(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<CancelSubscriptionResult> cancel(
    int id, {
    required int centerId,
    required int regionId,
    String reason = '',
    bool applyRefund = true,
  });

  Future<List<CorporateContractData>> listContracts({
    required int centerId,
    required int regionId,
  });

  Future<CorporateContractData> createContract({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<CorporateContractData> patchContract(
    int id, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<SubscriptionReportData> getReport({
    required int centerId,
    required int regionId,
    String? dateFrom,
    String? dateTo,
    int? branchId,
  });

  Future<List<int>> exportReportExcel({
    required int centerId,
    required int regionId,
    String? dateFrom,
    String? dateTo,
    int? branchId,
  });
}
