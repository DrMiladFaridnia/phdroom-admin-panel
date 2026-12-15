import 'package:dio/dio.dart';

/// API کارکنان برای وزن‌های نسخه‌دار و بازبینی انسانی (C-09).
/// منوی سطح‌بالای جدید ندارد؛ از مسیر `/organizations` موجود استفاده می‌شود.
class GhadirMatchingApi {
  GhadirMatchingApi(this._dio);

  final Dio _dio;

  static const _base = '/api/v1/ghadir-matching';

  Map<String, dynamic> _scope(int centerId, int regionId) => {
        'center_id': centerId,
        'region_id': regionId,
      };

  Map<String, dynamic> _data(Response<dynamic> res) {
    final body = res.data;
    if (body is Map && body['data'] is Map) {
      return Map<String, dynamic>.from(body['data'] as Map);
    }
    return <String, dynamic>{};
  }

  Future<Map<String, dynamic>> listWeights({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '$_base/weights/',
      queryParameters: _scope(centerId, regionId),
    );
    return _data(res);
  }

  Future<Map<String, dynamic>> createWeightSet({
    required int centerId,
    required int regionId,
    required String version,
    required Map<String, int> weights,
    String label = '',
    bool activate = false,
    String notes = '',
  }) async {
    final res = await _dio.post(
      '$_base/weights/',
      queryParameters: _scope(centerId, regionId),
      data: {
        'version': version,
        'label': label,
        'weights': weights,
        'activate': activate,
        'notes': notes,
      },
    );
    return _data(res);
  }

  Future<Map<String, dynamic>> createRun({
    required int centerId,
    required int regionId,
    required int dossierId,
    String direction = 'dossier_to_jobs',
    String targetType = 'job_opportunity',
    int? targetId,
  }) async {
    final res = await _dio.post(
      '$_base/runs/',
      queryParameters: _scope(centerId, regionId),
      data: {
        'direction': direction,
        'target_type': targetType,
        'dossier_id': dossierId,
        if (targetId != null) 'target_id': targetId,
      },
    );
    return _data(res);
  }

  Future<Map<String, dynamic>> runDetail(
    int runId, {
    required int centerId,
    required int regionId,
    bool includeIneligible = false,
  }) async {
    final res = await _dio.get(
      '$_base/runs/$runId/',
      queryParameters: {
        ..._scope(centerId, regionId),
        if (includeIneligible) 'include_ineligible': '1',
      },
    );
    return _data(res);
  }

  /// GHX-05 · فهرست پیشنهادها (فیلتر review_status اختیاری).
  Future<Map<String, dynamic>> listSuggestions({
    required int centerId,
    required int regionId,
    String? reviewStatus,
    int? runId,
  }) async {
    final res = await _dio.get(
      '$_base/suggestions/',
      queryParameters: {
        ..._scope(centerId, regionId),
        if (reviewStatus != null && reviewStatus.isNotEmpty)
          'review_status': reviewStatus,
        if (runId != null) 'run_id': runId,
      },
    );
    return _data(res);
  }

  /// review_status: pending|approved|adjusted|rejected
  Future<Map<String, dynamic>> reviewScore(
    int scoreId, {
    required int centerId,
    required int regionId,
    required String reviewStatus,
    String reviewNote = '',
    num? adjustedScore,
  }) async {
    final res = await _dio.post(
      '$_base/scores/$scoreId/review/',
      queryParameters: _scope(centerId, regionId),
      data: {
        'review_status': reviewStatus,
        'review_note': reviewNote,
        if (adjustedScore != null) 'adjusted_score': adjustedScore,
      },
    );
    return _data(res);
  }

  Future<Map<String, dynamic>> introduceScore(
    int scoreId, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '$_base/scores/$scoreId/introduce/',
      queryParameters: _scope(centerId, regionId),
      data: const {},
    );
    return _data(res);
  }
}
