import 'package:dio/dio.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';

class ProviderServicesApiRepository implements ProviderServicesRepository {
  ProviderServicesApiRepository(this._dio);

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
    if (data is Map && data['data'] is Map) {
      final inner = data['data'] as Map;
      final results = inner['results'];
      if (results is List) return results;
    }
    return const [];
  }

  @override
  Future<List<ProviderServiceLink>> listServices(
    int providerId, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/providers/$providerId/services/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => ProviderServiceLink.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<List<ProviderServiceLink>> putServices(
    int providerId,
    List<ProviderServiceLink> links, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.put(
      '/api/v1/providers/$providerId/services/',
      data: {'services': links.map((e) => e.toJson()).toList()},
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => ProviderServiceLink.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<List<ExpiringLicenseRow>> listExpiringLicenses({
    required int centerId,
    required int regionId,
    int withinDays = 30,
  }) async {
    final res = await _dio.get(
      '/api/v1/providers/expiring-licenses/',
      queryParameters: {
        ..._scope(centerId, regionId),
        'within_days': withinDays,
      },
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => ExpiringLicenseRow.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}
