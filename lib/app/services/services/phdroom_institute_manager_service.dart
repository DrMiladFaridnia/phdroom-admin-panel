import 'dart:async';
import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

/// Explicit owner-only PhD Room flow; enabled after the corresponding API rollout.
const phdRoomInstitutePeopleEnabled = bool.fromEnvironment('PHDROOM_INSTITUTE_PEOPLE');

class PhdRoomInstituteManagerService {
  PhdRoomInstituteManagerService({Dio? dio}) : _dio = dio ?? ApiClient().dio;
  final Dio _dio;

  Future<int> assignExisting({required int instituteId, required int userId}) =>
      _assign(instituteId, {'user_id': userId}, expectedUserId: userId);

  Future<int> createAndAssign({
    required int instituteId,
    required String firstName,
    required String lastName,
    required String phone,
    required String nationalId,
    String email = '',
  }) =>
      _assign(instituteId, {
        'first_name': firstName,
        'last_name': lastName,
        'phone': phone,
        'national_id': nationalId,
        if (email.isNotEmpty) 'email': email,
      });

  Future<int> _assign(int instituteId, Map<String, dynamic> body,
      {int? expectedUserId}) async {
    if (instituteId <= 0 || (expectedUserId != null && expectedUserId <= 0)) {
      throw const PhdRoomManagerException('شناسهٔ مؤسسه یا حساب نامعتبر است.');
    }
    try {
      final result = await _dio.post(
        'api/accounts/phdroom-institutes/$instituteId/manager/',
        data: body,
        options: Options(sendTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 20)),
      ).timeout(const Duration(seconds: 30));
      final raw = result.data;
      if (result.statusCode != 200 || raw is! Map) {
        throw const PhdRoomManagerException('تأیید انتساب از سرور دریافت نشد.');
      }
      final data = raw['data'] is Map ? raw['data'] as Map : raw;
      final managerId = data['manager_id'];
      if (data['institute_id'] != instituteId || managerId is! int ||
          managerId <= 0 || (expectedUserId != null && managerId != expectedUserId)) {
        throw const PhdRoomManagerException('تأیید انتساب با درخواست مطابقت ندارد.');
      }
      return managerId;
    } on TimeoutException {
      throw const PhdRoomManagerException('پاسخ سرور به‌موقع نرسید. ثبت مجدد همین مشخصات، حساب تکراری ایجاد نمی‌کند.');
    } on DioException catch (error) {
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        throw const PhdRoomManagerException('ارتباط با سرور کامل نشد. ثبت مجدد همین مشخصات، حساب تکراری ایجاد نمی‌کند.');
      }
      final status = error.response?.statusCode;
      throw PhdRoomManagerException(switch (status) {
        400 || 422 => 'اطلاعات یا شرایط حساب معتبر نیست؛ مشخصات را بررسی کنید.',
        401 || 403 => 'شما مجوز تعیین مدیر این مؤسسه را ندارید یا نشست منقضی شده است.',
        404 => 'مؤسسه یا حساب واجد شرایط یافت نشد.',
        409 => 'حساب یا تخصیص متعارض است؛ اطلاعات را بررسی کنید.',
        _ => 'ثبت مدیر انجام نشد. دوباره تلاش کنید.',
      });
    }
  }
}

class PhdRoomManagerException implements Exception {
  const PhdRoomManagerException(this.message);
  final String message;
}
