// lib/app/services/interceptors/response_interceptor.dart

import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';

/// JSON گاهی `Map<dynamic, dynamic>` است؛ چک `Map<String, dynamic>` خطاها را می‌اندازد.
Map<String, dynamic>? _stringKeyMap(dynamic raw) {
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) {
    return {for (final e in raw.entries) e.key.toString(): e.value};
  }
  return null;
}

/// ✅ اینترسپتور برای یکدست‌سازی پاسخ‌ها
class ResponseInterceptor extends Interceptor {
  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    // Dio may hand Map<dynamic,dynamic> — do not require Map<String,dynamic>.
    final data = _stringKeyMap(response.data);
    if (data != null) {
      // ✅ اگر success = false، تبدیل به DioException با ApiError
      if (data['success'] == false) {
        final rawMessage = data['message'];
        final errorMessage = (rawMessage is String &&
                rawMessage.trim().isNotEmpty &&
                rawMessage.trim().toLowerCase() != 'null')
            ? rawMessage.trim()
            : userFacingApiMessage(
                rawMessage?.toString(),
                statusCode: data['status_code'] ?? response.statusCode,
              );
        final statusCode = data['status_code'] ?? response.statusCode;

        return handler.reject(
          DioException(
            requestOptions: response.requestOptions,
            response: response,
            error: ApiError(
              message: errorMessage,
              errors: _stringKeyMap(data['errors']),
              statusCode: statusCode is num ? statusCode.toInt() : statusCode,
            ),
            type: DioExceptionType.badResponse,
          ),
        );
      }

      // ✅ اگر success = true، data رو استخراج کن
      // پوشش استاندارد {success,data} → مقدار data. اما پاسخ‌های flat
      // (مثل by-keys که کلیدها را کنار success می‌گذارد) نباید از دست
      // بروند؛ قبلاً کل بدنه با {'message': …} جایگزین می‌شد و می‌سوخت.
      if (data['success'] == true) {
        if (data['data'] != null) {
          response.data = data['data'];
        }
      }
    }

    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final body = err.response?.data;
    final status = err.response?.statusCode ?? 0;
    if (body is String &&
        err.error is! ApiError &&
        (status >= 500 || body.toLowerCase().contains('<html') ||
            body.toLowerCase().contains('nginx'))) {
      return handler.next(
        DioException(
          requestOptions: err.requestOptions,
          response: err.response,
          error: ApiError(
            message: userFacingApiMessage(body, statusCode: status),
            statusCode: status,
          ),
          type: err.type,
        ),
      );
    }

    if (err.response?.data is Map<String, dynamic>) {
      final data = err.response!.data as Map<String, dynamic>;

      if (data.containsKey('success') && data['success'] == false) {
        if (err.error is! ApiError) {
          final rawMessage = data['message'];
          final safeMessage = (rawMessage is String &&
                  rawMessage.trim().isNotEmpty &&
                  rawMessage.trim().toLowerCase() != 'null')
              ? rawMessage.trim()
              : userFacingApiMessage(
                  rawMessage?.toString(),
                  statusCode: err.response?.statusCode,
                );
          final apiError = ApiError(
            message: safeMessage,
            errors: _stringKeyMap(data['errors']),
            statusCode: err.response?.statusCode,
          );

          return handler.next(
            DioException(
              requestOptions: err.requestOptions,
              response: err.response,
              error: apiError,
              type: err.type,
            ),
          );
        }
      }

      // ✅ پردازش خطاهای اعتبارسنجی (400)
      if (err.response?.statusCode == 400 && err.error is! ApiError) {
        final errors = data['errors'] ?? data;
        final message =
            data['message'] ?? data['detail'] ?? 'خطا در اعتبارسنجی داده‌ها';

        if (errors is Map && errors.isNotEmpty) {
          String firstError = message;
          for (final entry in errors.entries) {
            final value = entry.value;
            if (value is List && value.isNotEmpty) {
              firstError = value.first.toString();
              break;
            } else if (value is String && value.trim().isNotEmpty) {
              firstError = value;
              break;
            }
          }

          final apiError = ApiError(
            message: firstError,
            errors: _stringKeyMap(errors),
            statusCode: err.response?.statusCode,
          );

          return handler.next(
            DioException(
              requestOptions: err.requestOptions,
              response: err.response,
              error: apiError,
              type: err.type,
            ),
          );
        }
      }
    }

    handler.next(err);
  }
}
