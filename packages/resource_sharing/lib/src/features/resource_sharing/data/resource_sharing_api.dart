import 'package:dio/dio.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';

class ResourceSharingApiRepository implements ResourceSharingRepository {
  ResourceSharingApiRepository(this._dio);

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
  Future<List<SharingAgreementData>> listAgreements({
    required int centerId,
    required int regionId,
    String asRole = 'host',
  }) async {
    final res = await _dio.get(
      '/api/v1/resource-sharing/agreements/',
      queryParameters: {
        ..._scope(centerId, regionId),
        'as': asRole,
      },
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => SharingAgreementData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<SharingAgreementData> createAgreement({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '/api/v1/resource-sharing/agreements/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return SharingAgreementData.fromJson(_item(res));
  }

  @override
  Future<SharingAgreementData> activateAgreement(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/resource-sharing/agreements/$id/activate/',
      data: const {},
      queryParameters: _scope(centerId, regionId),
    );
    return SharingAgreementData.fromJson(_item(res));
  }

  @override
  Future<List<SharingUsageData>> listUsages({
    required int centerId,
    required int regionId,
    int? agreementId,
  }) async {
    final q = _scope(centerId, regionId);
    if (agreementId != null) {
      q['agreement_id'] = agreementId;
    }
    final res = await _dio.get(
      '/api/v1/resource-sharing/usages/',
      queryParameters: q,
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => SharingUsageData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<SharingUsageData> recordUsage({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '/api/v1/resource-sharing/usages/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return SharingUsageData.fromJson(_item(res));
  }
}
