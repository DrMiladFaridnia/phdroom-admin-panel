import 'package:dio/dio.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';

class ReferralsApiRepository implements ReferralsRepository {
  ReferralsApiRepository(this._dio);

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
  Future<List<ReferralData>> list({
    required int centerId,
    required int regionId,
    String? status,
    bool inbox = false,
    int? caseId,
  }) async {
    final params = <String, dynamic>{..._scope(centerId, regionId)};
    if (status != null && status.isNotEmpty) {
      params['status'] = status;
    }
    if (inbox) {
      params['inbox'] = '1';
    }
    if (caseId != null) {
      params['case_id'] = caseId;
    }
    final res = await _dio.get(
      '/api/v1/referrals/',
      queryParameters: params,
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => ReferralData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<ReferralData> create({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '/api/v1/referrals/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return ReferralData.fromJson(_item(res));
  }

  @override
  Future<ReferralData> send(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/referrals/$id/send/',
      data: const {},
      queryParameters: _scope(centerId, regionId),
    );
    return ReferralData.fromJson(_item(res));
  }

  @override
  Future<ReferralData> accept(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/referrals/$id/accept/',
      data: const {},
      queryParameters: _scope(centerId, regionId),
    );
    return ReferralData.fromJson(_item(res));
  }

  @override
  Future<ReferralData> reject(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/referrals/$id/reject/',
      data: const {},
      queryParameters: _scope(centerId, regionId),
    );
    return ReferralData.fromJson(_item(res));
  }

  @override
  Future<ReferralData> recordOutcome(
    int id, {
    required int centerId,
    required int regionId,
    required String outcomeSummary,
  }) async {
    final res = await _dio.post(
      '/api/v1/referrals/$id/outcome/',
      data: {'outcome_summary': outcomeSummary},
      queryParameters: _scope(centerId, regionId),
    );
    return ReferralData.fromJson(_item(res));
  }
}
