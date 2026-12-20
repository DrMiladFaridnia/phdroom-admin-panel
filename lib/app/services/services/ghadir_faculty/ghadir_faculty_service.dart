// GHX-03 · بانک اساتید (staff) + پنل مدرس (scoped).
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/api_list_payload.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class GhadirFacultyService {
  GhadirFacultyService({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  final Dio _dio;

  Future<Map<String, dynamic>> createInstructor({
    required int userId,
    required int centerId,
    required int regionId,
    String status = 'active',
    List<String> fields = const [],
    String bio = '',
  }) async {
    final res = await _dio.post(
      '/api/v1/profiles/instructors/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
      data: {
        'user_id': userId,
        'status': status,
        'fields': fields,
        'bio': bio,
      },
    );
    return apiMapPayload(res.data);
  }

  Future<List<Map<String, dynamic>>> listInstructors({
    required int centerId,
    required int regionId,
    String q = '',
    String specialty = '',
    String status = '',
  }) async {
    final res = await _dio.get(
      '/api/v1/profiles/instructors/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
        if (q.isNotEmpty) 'q': q,
        if (specialty.isNotEmpty) 'specialty': specialty,
        if (status.isNotEmpty) 'status': status,
      },
    );
    return apiListPayload(res.data);
  }

  Future<Map<String, dynamic>> instructorDetail({
    required int id,
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/profiles/instructors/$id/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
      },
    );
    return apiMapPayload(res.data);
  }

  Future<Map<String, dynamic>> linkCourse({
    required int instructorId,
    required int courseId,
    required int centerId,
    required int regionId,
    String role = 'assistant',
  }) async {
    final res = await _dio.post(
      '/api/v1/profiles/instructors/$instructorId/link-course/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
      },
      data: {'course_id': courseId, 'role': role},
    );
    return apiMapPayload(res.data);
  }

  Future<Map<String, dynamic>> facultyMe({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/profiles/faculty/me/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
      },
    );
    return apiMapPayload(res.data);
  }

  Future<List<Map<String, dynamic>>> facultyCourses({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/profiles/faculty/courses/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
      },
    );
    return apiListPayload(res.data);
  }

  Future<List<Map<String, dynamic>>> facultySchedule({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/profiles/faculty/schedule/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
      },
    );
    return apiListPayload(res.data);
  }

  Future<List<Map<String, dynamic>>> facultyStudents({
    required int centerId,
    required int regionId,
    int? courseId,
  }) async {
    final res = await _dio.get(
      '/api/v1/profiles/faculty/students/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
        'course_id': ?courseId,
      },
    );
    return apiListPayload(res.data);
  }

  Future<List<Map<String, dynamic>>> facultySubmissions({
    required int centerId,
    required int regionId,
    int? courseId,
  }) async {
    final res = await _dio.get(
      '/api/v1/profiles/faculty/submissions/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
        'course_id': ?courseId,
      },
    );
    return apiListPayload(res.data);
  }

  Future<Map<String, dynamic>> gradeSubmission({
    required int submissionId,
    required num score,
    required int centerId,
    required int regionId,
    String feedback = '',
  }) async {
    final res = await _dio.post(
      '/api/v1/profiles/faculty/submissions/$submissionId/grade/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
      },
      data: {'score': score, 'feedback': feedback},
    );
    return apiMapPayload(res.data);
  }

  Future<Map<String, dynamic>> markAttendance({
    required int enrollmentId,
    required String status,
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/profiles/faculty/attendance/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
      },
      data: {'enrollment_id': enrollmentId, 'status': status},
    );
    return apiMapPayload(res.data);
  }

  Future<List<Map<String, dynamic>>> facultyPublications({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/profiles/faculty/publications/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
      },
    );
    return apiListPayload(res.data);
  }
}
