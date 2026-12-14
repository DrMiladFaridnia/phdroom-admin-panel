// lib/app/services/services/matchmaking/acquaintance_service.dart

import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/response_helper.dart';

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

class AcquaintanceService {
  final ApiClient _apiClient = ApiClient();

  Future<Map<String, dynamic>> myRequests() async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/my-acquaintance/requests/',
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> myMeetings() async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/my-acquaintance/meetings/',
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 تقویم کامل متقاضی (جلسات دیدار + جلسات واسط/مشاور/بالینی)
  // ============================================================
  Future<Map<String, dynamic>> myCalendarEvents() async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/my-calendar/events/',
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> myCreateRequest({
    required int targetCaseId,
    String? note,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/my-acquaintance/requests/create/',
        data: {
          'target_case_id': targetCaseId,
          if (note != null && note.isNotEmpty) 'note': note,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> myDecideRequest({
    required int requestId,
    required String action,
    String? decisionNote,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/my-acquaintance/requests/$requestId/decide/',
        data: {
          'action': action,
          if (decisionNote != null && decisionNote.isNotEmpty)
            'decision_note': decisionNote,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> myGetFeedbackQuestions({
    required int meetingId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/my-acquaintance/meetings/$meetingId/questions/',
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> mySubmitFeedback({
    required int meetingId,
    String? note,
    Map<String, dynamic>? answers,
    String decision = 'continue',
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/my-acquaintance/meetings/$meetingId/feedback/',
        data: {
          if (note != null && note.isNotEmpty) 'note': note,
          'answers': ?answers,
          'decision': decision,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> myRecordResult({
    required int requestId,
    required String status,
    String? reportText,
    int? meetingId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/my-acquaintance/requests/$requestId/result/',
        data: {
          'status': status,
          if (reportText != null && reportText.isNotEmpty)
            'report_text': reportText,
          'meeting_id': ?meetingId,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> staffCreateRequest({
    required int caseId,
    required int targetCaseId,
    String? note,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/acquaintance/requests/create/',
        data: {
          'case_id': caseId,
          'target_case_id': targetCaseId,
          if (note != null && note.isNotEmpty) 'note': note,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> staffApprove({
    required int requestId,
    String? note,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/acquaintance/requests/$requestId/approve/',
        data: {
          'request_id': requestId,
          if (note != null && note.isNotEmpty) 'decision_note': note,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> staffReject({
    required int requestId,
    String? note,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/acquaintance/requests/$requestId/reject/',
        data: {
          'request_id': requestId,
          if (note != null && note.isNotEmpty) 'decision_note': note,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> staffMediatorApprove({
    required int requestId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/acquaintance/requests/$requestId/mediator-approve/',
        data: {'request_id': requestId},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> staffMediatorReject({
    required int requestId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/acquaintance/requests/$requestId/mediator-reject/',
        data: {'request_id': requestId},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> staffCancel({
    required int requestId,
    String? note,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/acquaintance/requests/$requestId/cancel/',
        data: {
          'request_id': requestId,
          if (note != null && note.isNotEmpty) 'note': note,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// ثبت نتیجه نهایی آشنایی توسط کارشناس (واسط/مدیر) — ازدواج یا عدم ازدواج
  Future<Map<String, dynamic>> staffRecordResult({
    required int requestId,
    required String status,
    required String reportText,
    int? meetingId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/acquaintance/requests/$requestId/result/',
        data: {
          'status': status,
          'report_text': reportText,
          'meeting_id': ?meetingId,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> staffRestore({
    required int requestId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/acquaintance/requests/$requestId/restore/',
        data: {'request_id': requestId},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> staffScheduleMeeting({
    required int requestId,
    required String scheduledAt,
    String? location,
    String? note,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/acquaintance/meetings/create/',
        data: {
          'request_id': requestId,
          'scheduled_at': scheduledAt,
          if (location != null && location.isNotEmpty) 'location': location,
          if (note != null && note.isNotEmpty) 'note': note,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> staffRescheduleMeeting({
    required int meetingId,
    required String scheduledAt,
    String? location,
    String? note,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/acquaintance/meetings/$meetingId/reschedule/',
        data: {
          'scheduled_at': scheduledAt,
          if (location != null && location.isNotEmpty) 'location': location,
          if (note != null && note.isNotEmpty) 'note': note,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> staffCompleteMeeting({
    required int meetingId,
    required String status,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/acquaintance/meetings/$meetingId/complete/',
        data: {'status': status},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> staffGetQuestions({
    required int meetingId,
    required int caseId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/acquaintance/meetings/$meetingId/questions/',
        queryParameters: {'case_id': caseId},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> caseAcquaintanceStatus({
    required int caseId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/cases/$caseId/acquaintance-status/',
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> pairStatus({
    required int customerAId,
    required int customerBId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/acquaintance/pair-status/',
        queryParameters: {
          'customer_a': customerAId,
          'customer_b': customerBId,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> pairSendRequest({
    required int customerAId,
    required int customerBId,
    String? note,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/acquaintance/pair-request/',
        data: {
          'customer_a_id': customerAId,
          'customer_b_id': customerBId,
          if (note != null && note.isNotEmpty) 'note': note,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> caseSearchHistory({
    required int caseId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/cases/$caseId/search-history/',
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> caseCancelledRequests({
    required int caseId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/cases/$caseId/cancelled-requests/',
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> caseSearchBlocks({
    required int caseId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/cases/$caseId/search-blocks/',
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 گزارش معرفی‌های خود متقاضی (توکن مشتری — پروندهٔ خودش)
  // ============================================================

  Future<Map<String, dynamic>> myCaseAcquaintanceStatus() async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/my-case/acquaintance-status/',
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> myCancelledRequests() async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/my-case/cancelled-requests/',
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> mySearchBlocks() async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/my-case/search-blocks/',
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// سابقهٔ جستجوی هوشمندِ خود متقاضی (توکن مشتری).
  /// برخلاف نسخهٔ کارشناس، کاندیداهای هر جستجو در پاسخ نیستند؛
  /// فقط خلاصهٔ تعداد تطابق/فیلتر و تاریخ برگردانده می‌شود.
  Future<Map<String, dynamic>> mySearchHistory() async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/my-case/search-history/',
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> caseCreateBlock({
    required int caseId,
    int? targetCaseId,
    int? targetCustomerId,
    String? note,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/cases/$caseId/search-blocks/',
        data: {
          'target_case_id': ?targetCaseId,
          'target_customer_id': ?targetCustomerId,
          if (note != null && note.isNotEmpty) 'note': note,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> caseRemoveBlock({
    required int caseId,
    required int blockId,
  }) async {
    try {
      final response = await _apiClient.dio.delete(
        '/matchmaking/cases/$caseId/search-blocks/',
        data: {'block_id': blockId},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// آزادسازی یک مسدود توسط خود متقاضی (توکن مشتری) — همان مسیر
  /// my-case/search-blocks که لیست مسدودها از آن خوانده می‌شود.
  Future<Map<String, dynamic>> myRemoveBlock({
    required int blockId,
  }) async {
    try {
      final response = await _apiClient.dio.delete(
        '/matchmaking/my-case/search-blocks/',
        data: {'block_id': blockId},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در ارتباط با سرور',
              'code': _errorCode(e),
              'details': _errorDetails(e),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }
}