import 'package:dio/dio.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';

class CenterPlansApiRepository implements CenterPlansRepository {
  CenterPlansApiRepository(this._dio);

  final Dio _dio;

  Map<String, dynamic> _scope(int centerId, int regionId) => {
        'center_id': centerId,
        'region_id': regionId,
      };

  List<dynamic> _list(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is List) {
      return data['data'] as List;
    }
    return const [];
  }

  Map<String, dynamic> _item(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is Map) {
      return Map<String, dynamic>.from(data['data'] as Map);
    }
    return <String, dynamic>{};
  }

  @override
  Future<List<CenterPlanData>> listPlans({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/center-plans/plans/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => CenterPlanData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<CenterPlanData> createPlan({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '/api/v1/center-plans/plans/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return CenterPlanData.fromJson(_item(res));
  }

  @override
  Future<CenterPlanData> updatePlan(
    int id, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.patch(
      '/api/v1/center-plans/plans/$id/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return CenterPlanData.fromJson(_item(res));
  }

  @override
  Future<void> deletePlan(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    await _dio.delete(
      '/api/v1/center-plans/plans/$id/',
      queryParameters: _scope(centerId, regionId),
    );
  }

  @override
  Future<List<CenterSubscriptionData>> listSubscriptions({
    required int centerId,
    required int regionId,
    bool currentOnly = false,
  }) async {
    final params = <String, dynamic>{..._scope(centerId, regionId)};
    if (currentOnly) {
      params['current'] = '1';
    }
    final res = await _dio.get(
      '/api/v1/center-plans/subscriptions/',
      queryParameters: params,
    );
    return _list(res)
        .whereType<Map>()
        .map(
          (e) => CenterSubscriptionData.fromJson(Map<String, dynamic>.from(e)),
        )
        .toList();
  }

  @override
  Future<CenterSubscriptionData> createSubscription({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '/api/v1/center-plans/subscriptions/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return CenterSubscriptionData.fromJson(_item(res));
  }

  @override
  Future<void> cancelSubscription(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    await _dio.delete(
      '/api/v1/center-plans/subscriptions/$id/',
      queryParameters: _scope(centerId, regionId),
    );
  }
}
