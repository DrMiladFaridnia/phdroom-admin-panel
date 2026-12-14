import 'package:dio/dio.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';

class ClientSubscriptionsApiRepository implements ClientSubscriptionsRepository {
  ClientSubscriptionsApiRepository(this._dio);

  final Dio _dio;

  static const _base = '/api/v1/client-subscriptions';

  Map<String, dynamic> _scope(int centerId, int regionId) => {
        'center_id': centerId,
        'region_id': regionId,
      };

  List<dynamic> _list(Response<dynamic> res) {
    final data = res.data;
    if (data is List) return data;
    if (data is Map && data['data'] is List) return data['data'] as List;
    return const [];
  }

  Map<String, dynamic> _item(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is Map) {
      return Map<String, dynamic>.from(data['data'] as Map);
    }
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  List<T> _mapList<T>(
    Response<dynamic> res,
    T Function(Map<String, dynamic> json) parse,
  ) {
    return _list(res)
        .whereType<Map>()
        .map((e) => parse(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<List<ClientPlanData>> listPlans({
    required int centerId,
    required int regionId,
    String? status,
    String? planType,
  }) async {
    final params = <String, dynamic>{..._scope(centerId, regionId)};
    if (status != null && status.isNotEmpty) params['status'] = status;
    if (planType != null && planType.isNotEmpty) params['plan_type'] = planType;
    final res = await _dio.get('$_base/plans/', queryParameters: params);
    return _mapList(res, ClientPlanData.fromJson);
  }

  @override
  Future<ClientPlanData> getPlan(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '$_base/plans/$id/',
      queryParameters: _scope(centerId, regionId),
    );
    return ClientPlanData.fromJson(_item(res));
  }

  @override
  Future<ClientPlanData> createPlan({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '$_base/plans/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return ClientPlanData.fromJson(_item(res));
  }

  @override
  Future<ClientPlanData> updatePlan(
    int id, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.patch(
      '$_base/plans/$id/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return ClientPlanData.fromJson(_item(res));
  }

  @override
  Future<void> deletePlan(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    await _dio.delete(
      '$_base/plans/$id/',
      queryParameters: _scope(centerId, regionId),
    );
  }

  @override
  Future<PlanPreviewData> previewPlan(
    int pk, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '$_base/plans/$pk/preview/',
      queryParameters: _scope(centerId, regionId),
    );
    return PlanPreviewData.fromJson(_item(res));
  }

  @override
  Future<PlanPreviewData> previewPlanPayload({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '$_base/plans/preview/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return PlanPreviewData.fromJson(_item(res));
  }

  @override
  Future<List<ClientSubscriptionData>> listSubscriptions({
    required int centerId,
    required int regionId,
    String? status,
    int? planId,
    int? ownerCustomerId,
    bool expiringSoon = false,
    bool corporate = false,
    bool lowRemaining = false,
  }) async {
    final params = <String, dynamic>{..._scope(centerId, regionId)};
    if (status != null && status.isNotEmpty) params['status'] = status;
    if (planId != null) params['plan_id'] = planId;
    if (ownerCustomerId != null) params['owner_customer_id'] = ownerCustomerId;
    if (expiringSoon) params['expiring_soon'] = '1';
    if (corporate) params['corporate'] = '1';
    if (lowRemaining) params['low_remaining'] = '1';
    final res = await _dio.get(
      '$_base/subscriptions/',
      queryParameters: params,
    );
    return _mapList(res, ClientSubscriptionData.fromJson);
  }

  @override
  Future<ClientSubscriptionData> getSubscription(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '$_base/subscriptions/$id/',
      queryParameters: _scope(centerId, regionId),
    );
    return ClientSubscriptionData.fromJson(_item(res));
  }

  @override
  Future<ClientSubscriptionData> purchase({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '$_base/subscriptions/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return ClientSubscriptionData.fromJson(_item(res));
  }

  @override
  Future<List<SubscriptionLedgerEntryData>> getLedger(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '$_base/subscriptions/$id/ledger/',
      queryParameters: _scope(centerId, regionId),
    );
    return _mapList(res, SubscriptionLedgerEntryData.fromJson);
  }

  Future<ClientSubscriptionData> _postSub(
    String path, {
    required int centerId,
    required int regionId,
    Map<String, dynamic>? body,
  }) async {
    final res = await _dio.post(
      path,
      data: body ?? const <String, dynamic>{},
      queryParameters: _scope(centerId, regionId),
    );
    return ClientSubscriptionData.fromJson(_item(res));
  }

  @override
  Future<ClientSubscriptionData> renew(
    int id, {
    required int centerId,
    required int regionId,
  }) {
    return _postSub(
      '$_base/subscriptions/$id/renew/',
      centerId: centerId,
      regionId: regionId,
    );
  }

  @override
  Future<ClientSubscriptionData> freeze(
    int id, {
    required int centerId,
    required int regionId,
    required int days,
  }) {
    return _postSub(
      '$_base/subscriptions/$id/freeze/',
      centerId: centerId,
      regionId: regionId,
      body: {'days': days},
    );
  }

  @override
  Future<ClientSubscriptionData> unfreeze(
    int id, {
    required int centerId,
    required int regionId,
  }) {
    return _postSub(
      '$_base/subscriptions/$id/unfreeze/',
      centerId: centerId,
      regionId: regionId,
    );
  }

  @override
  Future<ClientSubscriptionData> extend(
    int id, {
    required int centerId,
    required int regionId,
    required int days,
  }) {
    return _postSub(
      '$_base/subscriptions/$id/extend/',
      centerId: centerId,
      regionId: regionId,
      body: {'days': days},
    );
  }

  @override
  Future<ClientSubscriptionData> setBeneficiaries(
    int id, {
    required int centerId,
    required int regionId,
    required List<int> beneficiaryCustomerIds,
  }) {
    return _postSub(
      '$_base/subscriptions/$id/beneficiaries/',
      centerId: centerId,
      regionId: regionId,
      body: {'beneficiary_customer_ids': beneficiaryCustomerIds},
    );
  }

  @override
  Future<ProrationPreviewData> planChangePreview(
    int id, {
    required int centerId,
    required int regionId,
    required int targetPlanId,
  }) async {
    final res = await _dio.post(
      '$_base/subscriptions/$id/plan-change/preview/',
      data: {'target_plan_id': targetPlanId},
      queryParameters: _scope(centerId, regionId),
    );
    return ProrationPreviewData.fromJson(_item(res));
  }

  @override
  Future<PlanChangeResult> planChange(
    int id, {
    required int centerId,
    required int regionId,
    required int targetPlanId,
  }) async {
    final res = await _dio.post(
      '$_base/subscriptions/$id/plan-change/',
      data: {'target_plan_id': targetPlanId},
      queryParameters: _scope(centerId, regionId),
    );
    final data = _item(res);
    final subRaw = data['subscription'];
    final proRaw = data['proration'];
    return PlanChangeResult(
      subscription: ClientSubscriptionData.fromJson(
        subRaw is Map ? Map<String, dynamic>.from(subRaw) : data,
      ),
      proration: ProrationPreviewData.fromJson(
        proRaw is Map ? Map<String, dynamic>.from(proRaw) : const {},
      ),
    );
  }

  @override
  Future<RefundPreviewData> cancelPreview(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '$_base/subscriptions/$id/cancel/preview/',
      queryParameters: _scope(centerId, regionId),
    );
    return RefundPreviewData.fromJson(_item(res));
  }

  @override
  Future<CancelSubscriptionResult> cancel(
    int id, {
    required int centerId,
    required int regionId,
    String reason = '',
    bool applyRefund = true,
  }) async {
    final res = await _dio.post(
      '$_base/subscriptions/$id/cancel/',
      data: {'reason': reason, 'apply_refund': applyRefund},
      queryParameters: _scope(centerId, regionId),
    );
    final data = _item(res);
    final subRaw = data['subscription'];
    final refundRaw = data['refund'];
    return CancelSubscriptionResult(
      subscription: ClientSubscriptionData.fromJson(
        subRaw is Map ? Map<String, dynamic>.from(subRaw) : data,
      ),
      refund: RefundPreviewData.fromJson(
        refundRaw is Map ? Map<String, dynamic>.from(refundRaw) : const {},
      ),
    );
  }

  @override
  Future<List<CorporateContractData>> listContracts({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '$_base/corporate-contracts/',
      queryParameters: _scope(centerId, regionId),
    );
    return _mapList(res, CorporateContractData.fromJson);
  }

  @override
  Future<CorporateContractData> createContract({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '$_base/corporate-contracts/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return CorporateContractData.fromJson(_item(res));
  }

  @override
  Future<CorporateContractData> patchContract(
    int id, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.patch(
      '$_base/corporate-contracts/$id/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return CorporateContractData.fromJson(_item(res));
  }

  Map<String, dynamic> _reportParams({
    required int centerId,
    required int regionId,
    String? dateFrom,
    String? dateTo,
    int? branchId,
  }) {
    final params = <String, dynamic>{..._scope(centerId, regionId)};
    if (dateFrom != null && dateFrom.isNotEmpty) params['date_from'] = dateFrom;
    if (dateTo != null && dateTo.isNotEmpty) params['date_to'] = dateTo;
    if (branchId != null && branchId > 0) params['branch_id'] = branchId;
    return params;
  }

  @override
  Future<SubscriptionReportData> getReport({
    required int centerId,
    required int regionId,
    String? dateFrom,
    String? dateTo,
    int? branchId,
  }) async {
    final res = await _dio.get(
      '$_base/reports/',
      queryParameters: _reportParams(
        centerId: centerId,
        regionId: regionId,
        dateFrom: dateFrom,
        dateTo: dateTo,
        branchId: branchId,
      ),
    );
    return SubscriptionReportData.fromJson(_item(res));
  }

  @override
  Future<List<int>> exportReportExcel({
    required int centerId,
    required int regionId,
    String? dateFrom,
    String? dateTo,
    int? branchId,
  }) async {
    final res = await _dio.get(
      '$_base/reports/export/',
      queryParameters: _reportParams(
        centerId: centerId,
        regionId: regionId,
        dateFrom: dateFrom,
        dateTo: dateTo,
        branchId: branchId,
      ),
      options: Options(responseType: ResponseType.bytes),
    );
    final data = res.data;
    if (data is List<int>) return data;
    if (data is List) return List<int>.from(data);
    return const [];
  }
}
