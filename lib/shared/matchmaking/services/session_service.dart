// lib/app/services/matchmaking/session_service.dart

import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/response_helper.dart';
import 'package:smart_admin_app/shared/matchmaking/models/mediator_session_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/counselor_session_model.dart';

class SessionService {
  final ApiClient _apiClient = ApiClient();

  // ============================================================
  // 📌 جلسه واسط
  // ============================================================

  Future<Map<String, dynamic>> getMediatorSession({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/cases/$caseId/mediator-session/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final session = ResponseHelper.getData<MediatorSessionModel>(
          data,
          fromJson: (json) => MediatorSessionModel.fromJson(json),
        );

        return {'success': true, 'data': session};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error':
            e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> createMediatorSession({
    required int caseId,
    required DateTime scheduledAt,
    String? location,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/cases/$caseId/mediator-session/create/',
        data: {
          'scheduled_at': scheduledAt.toIso8601String(),
          if (location != null && location.isNotEmpty) 'location': location,
          if (note != null && note.isNotEmpty) 'note': note,
        },
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final session = ResponseHelper.getData<MediatorSessionModel>(
          data,
          fromJson: (json) => MediatorSessionModel.fromJson(json),
        );

        return {'success': true, 'data': session};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error':
            e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> completeMediatorSession({
    required int sessionId, // ✅ changed from caseId to sessionId
    Map<String, dynamic>? assessmentData,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/mediator-session/$sessionId/complete/', // ✅ استفاده از sessionId
        data: {if (assessmentData != null) 'assessment_data': assessmentData},
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final session = ResponseHelper.getData<MediatorSessionModel>(
          data,
          fromJson: (json) => MediatorSessionModel.fromJson(json),
        );

        return {'success': true, 'data': session};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error':
            e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> cancelMediatorSession({
    required int sessionId, // ✅ changed from caseId to sessionId
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/mediator-session/$sessionId/cancel/', // ✅ استفاده از sessionId
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        return {'success': true};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error':
            e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 جلسه مشاور
  // ============================================================

  Future<Map<String, dynamic>> getCounselorSession({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/cases/$caseId/counselor-session/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final session = ResponseHelper.getData<CounselorSessionModel>(
          data,
          fromJson: (json) => CounselorSessionModel.fromJson(json),
        );

        return {'success': true, 'data': session};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error':
            e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> createCounselorSession({
    required int caseId,
    required DateTime scheduledAt,
    String? location,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/cases/$caseId/counselor-session/create/',
        data: {
          'scheduled_at': scheduledAt.toIso8601String(),
          if (location != null && location.isNotEmpty) 'location': location,
          if (note != null && note.isNotEmpty) 'note': note,
        },
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final session = ResponseHelper.getData<CounselorSessionModel>(
          data,
          fromJson: (json) => CounselorSessionModel.fromJson(json),
        );

        return {'success': true, 'data': session};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error':
            e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> completeCounselorSession({
    required int sessionId, // ✅ changed from caseId to sessionId
    Map<String, dynamic>? assessmentData,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/counselor-session/$sessionId/complete/', // ✅ استفاده از sessionId
        data: {if (assessmentData != null) 'assessment_data': assessmentData},
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final session = ResponseHelper.getData<CounselorSessionModel>(
          data,
          fromJson: (json) => CounselorSessionModel.fromJson(json),
        );

        return {'success': true, 'data': session};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error':
            e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> cancelCounselorSession({
    required int sessionId, // ✅ changed from caseId to sessionId
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/counselor-session/$sessionId/cancel/', // ✅ استفاده از sessionId
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        return {'success': true};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error':
            e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 جلسات اضافه پرونده (واسط/مشاور/بالینی)
  // ============================================================

  Future<Map<String, dynamic>> getCaseSessions({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/cases/$caseId/sessions/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {
          'success': true,
          'data': ResponseHelper.getRawData(data),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error':
            e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> createCaseSession({
    required int caseId,
    required String sessionType,
    String? scheduledAt,
    int? heldById,
    String? location,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final data = <String, dynamic>{
        'session_type': sessionType,
        if (scheduledAt != null && scheduledAt.isNotEmpty)
          'scheduled_at': scheduledAt,
        'held_by_id': ?heldById,
        if (location != null && location.isNotEmpty) 'location': location,
        if (note != null && note.isNotEmpty) 'note': note,
      };
      final response = await _apiClient.dio.post(
        '/matchmaking/cases/$caseId/sessions/create/',
        data: data,
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      final respData = response.data;
      if (ResponseHelper.isSuccess(respData)) {
        return {
          'success': true,
          'data': ResponseHelper.getRawData(respData),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(respData)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error':
            e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> completeCaseSession({
    required int sessionId,
    required String note,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/sessions/$sessionId/complete/',
        data: {'note': note},
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error':
            e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> cancelCaseSession({
    required int sessionId,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/sessions/$sessionId/cancel/',
        data: {if (note != null && note.isNotEmpty) 'note': note},
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error':
            e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// ویرایش کامل جلسه پرونده (CaseSession) — زمان/محل/یادداشت
  Future<Map<String, dynamic>> updateCaseSession({
    required int sessionId,
    String? scheduledAt,
    String? location,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final data = <String, dynamic>{
        if (scheduledAt != null && scheduledAt.isNotEmpty)
          'scheduled_at': scheduledAt,
        if (location != null) 'location': location,
        if (note != null) 'note': note,
      };
      final response = await _apiClient.dio.patch(
        '/matchmaking/sessions/$sessionId/update/',
        data: data,
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      final respData = response.data;
      if (ResponseHelper.isSuccess(respData)) {
        return {
          'success': true,
          'data': ResponseHelper.getRawData(respData),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(respData)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error':
            e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// ویرایش زمان جلسه واسط (مدل قدیمی)
  Future<Map<String, dynamic>> updateMediatorSession({
    required int sessionId,
    required String scheduledAt,
    String? location,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.patch(
        '/matchmaking/mediator-session/$sessionId/update/',
        data: {
          'scheduled_at': scheduledAt,
          if (location != null) 'location': location,
          if (note != null) 'note': note,
        },
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error':
            e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// ویرایش زمان جلسه مشاور (مدل قدیمی)
  Future<Map<String, dynamic>> updateCounselorSession({
    required int sessionId,
    required String scheduledAt,
    String? location,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.patch(
        '/matchmaking/counselor-session/$sessionId/update/',
        data: {
          'scheduled_at': scheduledAt,
          if (location != null) 'location': location,
          if (note != null) 'note': note,
        },
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error':
            e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// ویرایش محل جلسه پرونده (CaseSession)
  Future<Map<String, dynamic>> updateCaseSessionLocation({
    required int sessionId,
    required String location,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.patch(
        '/matchmaking/sessions/$sessionId/update-location/',
        data: {'location': location},
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error':
            e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }
}
