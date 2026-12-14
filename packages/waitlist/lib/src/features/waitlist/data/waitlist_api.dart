import 'package:dio/dio.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';

class WaitlistApiRepository implements WaitlistRepository {
  WaitlistApiRepository(this._dio);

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
  Future<List<WaitlistEntryData>> listEntries({
    required int centerId,
    required int regionId,
    String? status,
    int? serviceId,
  }) async {
    final params = <String, dynamic>{..._scope(centerId, regionId)};
    if (status != null && status.isNotEmpty) {
      params['status'] = status;
    }
    if (serviceId != null) {
      params['service_id'] = serviceId;
    }
    final res = await _dio.get(
      '/api/v1/waitlist/',
      queryParameters: params,
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => WaitlistEntryData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<WaitlistEntryData> join({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '/api/v1/waitlist/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return WaitlistEntryData.fromJson(_item(res));
  }

  @override
  Future<WaitlistEntryData> leave(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.delete(
      '/api/v1/waitlist/$id/',
      queryParameters: _scope(centerId, regionId),
    );
    return WaitlistEntryData.fromJson(_item(res));
  }

  @override
  Future<WaitlistAcceptResult> acceptOffer(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/waitlist/$id/offer/accept/',
      data: const {},
      queryParameters: _scope(centerId, regionId),
    );
    return WaitlistAcceptResult.fromJson(_item(res));
  }

  @override
  Future<WaitlistEntryData> updateFollowUpNote(
    int id, {
    required int centerId,
    required int regionId,
    required String note,
  }) async {
    final res = await _dio.patch(
      '/api/v1/waitlist/$id/',
      data: {'follow_up_note': note},
      queryParameters: _scope(centerId, regionId),
    );
    return WaitlistEntryData.fromJson(_item(res));
  }
}
