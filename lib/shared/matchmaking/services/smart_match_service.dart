// lib/app/services/services/matchmaking/smart_match_service.dart
//
// سرویس جستجوی هوشمند همسان‌گزینی
// - مشتری: فقط خودش (customers/smart-search/)
// - واسط/مدیر: انتخاب متقاضی و جستجوی کامل (customers/admin/smart-search/)

import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/response_helper.dart';
import 'package:smart_admin_app/shared/matchmaking/models/smart_match_model.dart';

String _errorCode(DioException e) {
  final err = e.error;
  if (err is ApiError && err.errors is Map) {
    final c = (err.errors as Map)['code'];
    if (c is String) return c;
  }
  final data = e.response?.data;
  if (data is Map) {
    final errors = data['errors'];
    if (errors is Map && errors['code'] is String) {
      return errors['code'] as String;
    }
    if (data['code'] is String) return data['code'] as String;
  }
  return '';
}

/// `details` خطای بک‌اند (مثلاً `next_available_at` در SUBSCRIPTION_COOLDOWN).
Map<String, dynamic> _errorDetails(DioException e) {
  final err = e.error;
  if (err is ApiError && err.errors is Map) {
    return Map<String, dynamic>.from(err.errors as Map);
  }
  final data = e.response?.data;
  if (data is Map && data['errors'] is Map) {
    return Map<String, dynamic>.from(data['errors'] as Map);
  }
  return const {};
}

class SmartMatchService {
  final ApiClient _apiClient = ApiClient();

  // ============================================================
  // 📌 جستجوی هوشمند برای خود متقاضی
  // ============================================================

  Future<Map<String, dynamic>> mySmartSearch({int topN = 5}) async {
    try {
      final response = await _apiClient.dio.post(
        '/customers/smart-search/',
        data: {'top_n': topN},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final result = ResponseHelper.getData<SmartSearchResponse>(
          data,
          fromJson: (json) => SmartSearchResponse.fromJson(json),
        );
        return {'success': true, 'data': result};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': ResponseHelper.extractError(e.response?.data),
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 لیست متقاضیان برای انتخاب (واسط/مدیر)
  // ============================================================

  Future<Map<String, dynamic>> getAvailableCustomers({
    String query = '',
    String gender = 'male',
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/customers/admin/smart-search/available/',
        queryParameters: {
          if (query.isNotEmpty) 'q': query,
          'gender': gender,
        },
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final customers = ResponseHelper.getList<AdminCandidateOption>(
          data,
          fromJson: (json) => AdminCandidateOption.fromJson(json),
        );
        return {'success': true, 'data': customers};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': ResponseHelper.extractError(e.response?.data),
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 جستجوی هوشمند کامل توسط واسط/مدیر
  // ============================================================

  Future<Map<String, dynamic>> adminSmartSearch({
    required int customerId,
    int topN = 5,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/customers/admin/smart-search/',
        data: {'customer_id': customerId, 'top_n': topN},
        queryParameters: {
          if (centerId != null) 'center_id': centerId,
          if (regionId != null) 'region_id': regionId,
        },
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final result = ResponseHelper.getData<SmartSearchResponse>(
          data,
          fromJson: (json) => SmartSearchResponse.fromJson(json),
        );
        return {'success': true, 'data': result};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': ResponseHelper.extractError(e.response?.data),
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 تحلیل کامل دو نفره توسط واسط/مشاور/مدیر
  // ============================================================

  Future<Map<String, dynamic>> pairAnalysis({
    required int customerAId,
    required int customerBId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/customers/admin/pair-analysis/',
        data: {'customer_a_id': customerAId, 'customer_b_id': customerBId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final result = ResponseHelper.getData<PairAnalysisResponse>(
          data,
          fromJson: (json) => PairAnalysisResponse.fromJson(json),
        );
        return {'success': true, 'data': result};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': ResponseHelper.extractError(e.response?.data),
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 گزارش تحلیلی هوش مصنوعی برای دو نفر (LLM)
  // ============================================================

  Future<Map<String, dynamic>> aiPairReport({
    required int customerAId,
    required int customerBId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/customers/admin/pair-analysis/ai-report/',
        data: {'customer_a_id': customerAId, 'customer_b_id': customerBId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final result = ResponseHelper.getData<Map<String, dynamic>>(
          data,
          fromJson: (json) => json,
        );
        return {'success': true, 'data': result};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': ResponseHelper.extractError(e.response?.data),
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 مشاهده جزئیات یک کاندیدا (متقاضی لاگین‌شده)
  // ============================================================

  Future<Map<String, dynamic>> mySmartSearchDetail({
    required int candidateId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/customers/smart-search/detail/',
        data: {'candidate_id': candidateId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final result = ResponseHelper.getData<Map<String, dynamic>>(
          data,
          fromJson: (json) => json,
        );
        return {'success': true, 'data': result};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': ResponseHelper.extractError(e.response?.data),
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 رد/بلاک یک کاندیدا در جستجو (متقاضی لاگین‌شده)
  // ============================================================

  Future<Map<String, dynamic>> mySmartSearchSkip({
    required int candidateId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/customers/smart-search/skip/',
        data: {'candidate_id': candidateId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': ResponseHelper.extractError(e.response?.data),
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 لیست بلاک‌ها (متقاضی لاگین‌شده)
  // ============================================================

  Future<Map<String, dynamic>> myBlockedMatches() async {
    try {
      final response = await _apiClient.dio.get(
        '/customers/smart-search/blocked/',
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': ResponseHelper.extractError(e.response?.data),
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 تشخیص سخت‌گیری متقاضی (کدام اولویت بیشترین کیس را حذف کرده)
  // ============================================================

  Future<Map<String, dynamic>> redlineDiagnosis({
    required int customerId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/customers/admin/redline-diagnosis/',
        data: {'customer_id': customerId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final result = ResponseHelper.getData<RedlineDiagnosisResponse>(
          data,
          fromJson: (json) => RedlineDiagnosisResponse.fromJson(json),
        );
        return {'success': true, 'data': result};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': ResponseHelper.extractError(e.response?.data),
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// تشخیص سخت‌گیری برای خود متقاضی (توکن مشتری — فقط دادهٔ خودش)
  Future<Map<String, dynamic>> myRedlineDiagnosis() async {
    try {
      final response = await _apiClient.dio.post(
        '/customers/my/redline-diagnosis/',
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final result = ResponseHelper.getData<RedlineDiagnosisResponse>(
          data,
          fromJson: (json) => RedlineDiagnosisResponse.fromJson(json),
        );
        return {'success': true, 'data': result};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': ResponseHelper.extractError(e.response?.data),
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 لیست صفحه‌بندی‌شده کاربران حذف‌شده برای «یک» معیار (۱۰تایی)
  // ============================================================

  Future<Map<String, dynamic>> redlineDiagnosisUsers({
    required int customerId,
    required String direction,
    String? key,
    int page = 1,
    int pageSize = 10,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/customers/admin/redline-users/',
        data: {
          'customer_id': customerId,
          'direction': direction,
          'page': page,
          'page_size': pageSize,
          if (key != null) 'key': key,
        },
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final raw = ResponseHelper.getRawData(data);
        List<RedlineRemovedUser> users() =>
            (raw is Map && raw['users'] is List)
                ? (raw['users'] as List)
                    .whereType<Map<String, dynamic>>()
                    .map(RedlineRemovedUser.fromJson)
                    .toList()
                : <RedlineRemovedUser>[];
        final total = (raw is Map && raw['total'] is num)
            ? (raw['total'] as num).toInt()
            : 0;
        final hasMore = raw is Map && raw['has_more'] == true;
        return {
          'success': true,
          'data': {
            'users': users(),
            'total': total,
            'has_more': hasMore,
          },
        };
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': ResponseHelper.extractError(e.response?.data),
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// لیست کاربران حذف‌شده برای «یک» معیار — خود متقاضی (توکن مشتری)
  Future<Map<String, dynamic>> myRedlineDiagnosisUsers({
    required String direction,
    String? key,
    int page = 1,
    int pageSize = 10,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/customers/my/redline-users/',
        data: {
          'direction': direction,
          'page': page,
          'page_size': pageSize,
          if (key != null) 'key': key,
        },
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final raw = ResponseHelper.getRawData(data);
        List<RedlineRemovedUser> users() =>
            (raw is Map && raw['users'] is List)
                ? (raw['users'] as List)
                    .whereType<Map<String, dynamic>>()
                    .map(RedlineRemovedUser.fromJson)
                    .toList()
                : <RedlineRemovedUser>[];
        final total = (raw is Map && raw['total'] is num)
            ? (raw['total'] as num).toInt()
            : 0;
        final hasMore = raw is Map && raw['has_more'] == true;
        return {
          'success': true,
          'data': {
            'users': users(),
            'total': total,
            'has_more': hasMore,
          },
        };
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': ResponseHelper.extractError(e.response?.data),
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }
}
