// GHX-05 · staff question bank + exam sessions + education surveys.
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/api_list_payload.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class GhadirQuestionExamService {
  GhadirQuestionExamService({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  final Dio _dio;
  static const _assess = '/api/v1/assessments';
  static const _forms = '/api/v1/form-builder';

  Future<List<Map<String, dynamic>>> listBanks({
    required int centerId,
    required int regionId,
    String? category,
  }) async {
    final res = await _dio.get(
      '$_assess/question-banks/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
        if (category != null && category.isNotEmpty) 'category': category,
      },
    );
    return apiListPayload(res.data);
  }

  Future<Map<String, dynamic>> createBank({
    required int centerId,
    required int regionId,
    required String name,
    String category = '',
    List<Map<String, dynamic>> questions = const [],
  }) async {
    final res = await _dio.post(
      '$_assess/question-banks/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
      data: {
        'name': name,
        'category': category,
        'questions': questions,
        'is_active': true,
      },
    );
    return apiMapPayload(res.data);
  }

  Future<Map<String, dynamic>> updateBank({
    required int id,
    required int centerId,
    required int regionId,
    required Map<String, dynamic> data,
  }) async {
    final res = await _dio.patch(
      '$_assess/question-banks/$id/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
      data: data,
    );
    return apiMapPayload(res.data);
  }

  Future<void> deleteBank({
    required int id,
    required int centerId,
    required int regionId,
  }) async {
    await _dio.delete(
      '$_assess/question-banks/$id/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
    );
  }

  Future<Map<String, dynamic>> addQuestion({
    required int bankId,
    required int centerId,
    required int regionId,
    required Map<String, dynamic> question,
  }) async {
    final res = await _dio.post(
      '$_assess/question-banks/$bankId/questions/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
      data: question,
    );
    return apiMapPayload(res.data);
  }

  Future<List<Map<String, dynamic>>> listExamSessions({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '$_assess/exam-sessions/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
    );
    return apiListPayload(res.data);
  }

  Future<Map<String, dynamic>> createExamSession({
    required int centerId,
    required int regionId,
    required int courseId,
    required int syllabusId,
    required int questionBankId,
    List<String> selectedQuestionIds = const [],
    int durationMinutes = 30,
    num minPassPercent = 60,
    int maxAttempts = 3,
  }) async {
    final res = await _dio.post(
      '$_assess/exam-sessions/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
      data: {
        'course_id': courseId,
        'syllabus_id': syllabusId,
        'question_bank_id': questionBankId,
        'selected_question_ids': selectedQuestionIds,
        'duration_minutes': durationMinutes,
        'min_pass_percent': minPassPercent,
        'max_attempts': maxAttempts,
        'is_active': true,
      },
    );
    return apiMapPayload(res.data);
  }

  Future<List<Map<String, dynamic>>> listSurveys({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '$_forms/forms/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
        'purpose': 'survey',
      },
    );
    return apiListPayload(res.data);
  }

  Future<Map<String, dynamic>> createSurvey({
    required int centerId,
    required int regionId,
    required String code,
    required String titleFa,
    Map<String, dynamic>? schema,
  }) async {
    final res = await _dio.post(
      '$_forms/forms/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
      data: {
        'code': code,
        'title_fa': titleFa,
        'purpose': 'survey',
        'schema': schema ??
            {
              'fields': [
                {
                  'id': 'q1',
                  'type': 'text',
                  'label': 'نظر شما',
                  'required': true,
                },
              ],
            },
        'is_active': true,
      },
    );
    return apiMapPayload(res.data);
  }

  Future<Map<String, dynamic>> publishSurvey({
    required int id,
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '$_forms/forms/$id/publish/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
      data: const {},
    );
    return apiMapPayload(res.data);
  }

  Future<Map<String, dynamic>> surveyResults({
    required int id,
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '$_forms/forms/$id/survey-results/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
    );
    return apiMapPayload(res.data);
  }
}
