// lib/app/services/services/matchmaking/marriage_service.dart
//
// سرویس «پروندهٔ زوج» (ازدواج‌کرده‌ها) — خواندن لیست، جزئیات تاریخچه و ثبت جدایی/فسخ.
// از الگوی احراز هویت/پاسخ CaseService پیروی می‌کند (ApiClient + ResponseHelper).

import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/response_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/matchmaking/models/marriage_model.dart';

class MarriageService {
  final ApiClient _apiClient = ApiClient();

  // ============================================================
  // 📌 لیست ازدواج‌کرده‌ها
  // ============================================================

  Future<Map<String, dynamic>> getMarriages({
    required int page,
    required int centerId,
    required int regionId,
    String? status,
    String? search,
    int pageSize = 20,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/marriages/',
        queryParameters: {
          'page': page,
          'page_size': pageSize,
          'center_id': centerId,
          'region_id': regionId,
          if (status != null && status.isNotEmpty) 'status': status,
          if (search != null && search.isNotEmpty) 'search': search,
        },
        options: Options(receiveTimeout: const Duration(seconds: 20)),
      );

      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        final List<MarriageRow> rows = ResponseHelper.getList<MarriageRow>(
          data,
          fromJson: (json) => MarriageRow.fromJson(json),
        );
        return {
          'success': true,
          'results': rows,
          'count': ResponseHelper.getCount(data) ?? 0,
          'totalPages': ResponseHelper.getTotalPages(data) ?? 1,
          'currentPage': data['current_page'] ?? page,
          'hasNext': data['has_next'] ?? false,
          'hasPrevious': data['has_previous'] ?? false,
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _errorMessage(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 جزئیات کامل یک زوج + تاریخچه
  // ============================================================

  /// جزئیات زوج. در خطا `success: false` + پیام؛ دیگر 403 خاموش به null تبدیل نمی‌شود.
  Future<Map<String, dynamic>> getMarriageDetail({
    required int marriageId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/marriages/$marriageId/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        final raw = ResponseHelper.getRawData(data);
        if (raw is Map<String, dynamic>) {
          return {
            'success': true,
            'data': MarriageDetail.fromJson(raw),
          };
        }
      }
      final message = ResponseHelper.getMessage(data);
      return {
        'success': false,
        'error': message.isEmpty
            ? 'امکان بارگذاری اطلاعات این زوج وجود ندارد.'
            : message,
      };
    } on DioException catch (e) {
      return {'success': false, 'error': _errorMessage(e)};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 ثبت جدایی/فسخ
  // ============================================================

  Future<Map<String, dynamic>> recordSeparation({
    required int marriageId,
    required int centerId,
    required int regionId,
    required String status, // divorced | annulled
    String note = '',
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/marriages/$marriageId/separation/',
        data: {'status': status, if (note.isNotEmpty) 'note': note},
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {'success': false, 'error': _errorMessage(e)};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  String _errorMessage(DioException e) => e.friendlyMessage;
}
