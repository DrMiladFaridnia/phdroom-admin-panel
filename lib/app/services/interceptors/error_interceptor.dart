// lib/app/services/interceptors/error_interceptor.dart

import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';

/// فقط نرمال‌سازی خطا به ApiError.
///
/// ⚠️ تلاشِ refresh/توکن این اینترسپتور عمداً حذف شد: زنجیرهٔ واقعیِ
/// refresh در `AuthInterceptor` است که از `StorageService` (روی وب
/// SharedPreferences/localStorage) خوانده و می‌نویسد. این اینترسپتور قبلاً
/// مستقیم از `FlutterSecureStorage` می‌خواند که روی وب همیشه خالی است؛ پس در
/// اولین ۴۰۱ توکن را «پیدا نمی‌کرد»، توکن‌ها را پاک می‌کرد و نشست را نابود
/// می‌نمود — همان چیزی که باعث می‌شد کلیکِ منو به صفحهٔ ورود برگرود.
class ErrorInterceptor extends Interceptor {
  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.error is! ApiError) {
      return handler.next(
        DioException(
          requestOptions: err.requestOptions,
          response: err.response,
          type: err.type,
          error: ApiError.fromDio(err),
        ),
      );
    }

    handler.next(err);
  }
}
