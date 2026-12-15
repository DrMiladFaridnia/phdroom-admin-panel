// GHX-05 · staff matching weights + suggestions + review (C-09).
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/api_list_payload.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class GhadirMatchingService {
  GhadirMatchingService({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  final Dio _dio;
  static const _base = '/api/v1/ghadir-matching';

  Future<Map<String, dynamic>> listWeights({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '$_base/weights/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
    );
    return apiMapPayload(res.data);
  }

  Future<Map<String, dynamic>> createWeightSet({
    required int centerId,
    required int regionId,
    required String version,
    required Map<String, int> weights,
    String label = '',
    bool activate = true,
    String notes = '',
  }) async {
    final res = await _dio.post(
      '$_base/weights/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
      data: {
        'version': version,
        'label': label,
        'weights': weights,
        'activate': activate,
        'notes': notes,
      },
    );
    return apiMapPayload(res.data);
  }

  Future<List<Map<String, dynamic>>> listSuggestions({
    required int centerId,
    required int regionId,
    String? reviewStatus,
  }) async {
    final res = await _dio.get(
      '$_base/suggestions/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
        if (reviewStatus != null && reviewStatus.isNotEmpty)
          'review_status': reviewStatus,
      },
    );
    return apiListPayload(res.data);
  }

  Future<Map<String, dynamic>> reviewScore({
    required int scoreId,
    required int centerId,
    required int regionId,
    required String reviewStatus,
    String reviewNote = '',
    num? adjustedScore,
  }) async {
    final res = await _dio.post(
      '$_base/scores/$scoreId/review/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
      data: {
        'review_status': reviewStatus,
        'review_note': reviewNote,
        'adjusted_score': ?adjustedScore,
      },
    );
    return apiMapPayload(res.data);
  }

  Future<Map<String, dynamic>> introduceScore({
    required int scoreId,
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '$_base/scores/$scoreId/introduce/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
      data: const {},
    );
    return apiMapPayload(res.data);
  }
}
