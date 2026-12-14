import 'package:dio/dio.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';

class IntegrationsApiRepository implements IntegrationsRepository {
  IntegrationsApiRepository(this._dio);

  final Dio _dio;

  Map<String, dynamic> _scope(int centerId, int regionId) => {
        'center_id': centerId,
        'region_id': regionId,
      };

  Map<String, dynamic> _item(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is Map) {
      return Map<String, dynamic>.from(data['data'] as Map);
    }
    return <String, dynamic>{};
  }

  List<dynamic> _list(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is List) {
      return data['data'] as List;
    }
    return const [];
  }

  @override
  Future<PartnerLinkData> getMyHatefLink({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/integrations/hatef/link/',
      queryParameters: _scope(centerId, regionId),
    );
    return PartnerLinkData.fromJson(_item(res));
  }

  @override
  Future<PartnerLinkData> startHatefLink({
    required int centerId,
    required int regionId,
    required bool consent,
    List<String>? scopes,
    String policyVersion = '',
  }) async {
    final body = <String, dynamic>{
      'consent': consent,
      'center_id': centerId,
      'region_id': regionId,
      if (policyVersion.isNotEmpty) 'policy_version': policyVersion,
      if (scopes != null) 'scopes': scopes,
    };
    final res = await _dio.post(
      '/api/v1/integrations/hatef/link/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return PartnerLinkData.fromJson(_item(res));
  }

  @override
  Future<PartnerLinkData> revokeHatefLink({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/integrations/hatef/link/revoke/',
      data: _scope(centerId, regionId),
      queryParameters: _scope(centerId, regionId),
    );
    return PartnerLinkData.fromJson(_item(res));
  }

  @override
  Future<List<PartnerLinkData>> listCenterLinks({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/integrations/hatef/links/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => PartnerLinkData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<PartnerSyncData> syncHatef({
    required int centerId,
    required int regionId,
    required String idempotencyKey,
    int? customerId,
    int? linkId,
  }) async {
    final body = <String, dynamic>{
      'idempotency_key': idempotencyKey,
      'center_id': centerId,
      'region_id': regionId,
      if (customerId != null) 'customer_id': customerId,
      if (linkId != null) 'link_id': linkId,
    };
    final res = await _dio.post(
      '/api/v1/integrations/hatef/sync/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return PartnerSyncData.fromJson(_item(res));
  }
}
