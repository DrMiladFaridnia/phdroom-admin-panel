// lib/app/services/services/commerce/commerce_base_service.dart
// پایه مشترک سرویس‌های Commerce + استخراج کد خطای ماشین‌خوان (Â§45).

import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/response_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

// خطای Commerce â€” علاوه بر پیام، `code` ماشین‌خوان بک‌اند را نگه می‌دارد.
class CommerceApiException implements Exception {
  final String code;
  final String message;
  final Map<String, dynamic> details;
  final int? statusCode;

  CommerceApiException({
    required this.code,
    required this.message,
    this.details = const {},
    this.statusCode,
  });

  factory CommerceApiException.from(DioException e) {
    final apiError = e.apiError;
    final errors = apiError?.errors;
    var code = '';
    if (errors != null && errors['code'] is String) {
      code = errors['code'] as String;
    } else {
      final data = apiError?.data;
      if (data is Map<String, dynamic> && data['code'] is String) {
        code = data['code'] as String;
      }
    }
    final details = <String, dynamic>{
      if (errors != null) ...Map<String, dynamic>.from(errors),
    }..remove('code');
    final status = apiError?.statusCode ?? e.response?.statusCode;
    final body = e.response?.data;
    final raw = apiError?.getFirstErrorMessage() ??
        e.message ??
        (body is String ? body : null);
    return CommerceApiException(
      code: code.isEmpty ? _codeFromDio(e) : code,
      message: userFacingApiMessage(raw, statusCode: status),
      details: details,
      statusCode: status,
    );
  }

  static String _codeFromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return 'NETWORK_TIMEOUT';
      case DioExceptionType.connectionError:
        return 'NETWORK_UNREACHABLE';
      default:
        final status = e.response?.statusCode ?? 0;
        if (status == 401 || status == 403) return 'PERMISSION_DENIED';
        if (status >= 500) return 'SERVER_ERROR';
        return 'REQUEST_FAILED';
    }
  }

  @override
  String toString() => 'CommerceApiException($code): $message';
}

class CommerceBaseService {
  final Dio dio = ApiClient().dio;

  dynamic unwrap(Response response) => ResponseHelper.getRawData(response.data);

  /// تبدیل DioException به CommerceApiException (کد + پیام).
  Never fail(Object e) {
    if (e is DioException) throw CommerceApiException.from(e);
    throw e;
  }
}
