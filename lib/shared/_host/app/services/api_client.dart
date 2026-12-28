// lib/app/services/api_client.dart

import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:smart_admin_app/shared/_host/app/services/storage_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/interceptors/auth_interceptor.dart';
import 'package:smart_admin_app/shared/_host/app/services/interceptors/error_interceptor.dart';
import 'package:smart_admin_app/shared/_host/app/services/interceptors/response_interceptor.dart';

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;

  late Dio _dio;
  final StorageService _storage = StorageService();
  late final AuthInterceptor _authInterceptor;

  ApiClient._internal() {
    // Timeout کوتاه برای بوت/منو/جدول — قبلاً connect=۶۰ و receive=۳۰۰ بود؛
    // اگر سرور/CDN از ایران نرسید، ۲–۳ درخواست متوالی = صفحه سفید چند دقیقه.
    // برای LLM/استریم در همان سرویس با Options(receiveTimeout: …) override کنید.
    _dio = Dio(
      BaseOptions(
        baseUrl: '${AppConfig.apiBaseUrl}/',
        // شبکهٔ ایران تا سرور عملیاتی گاهی کند است؛ ۵ثانیه = خطای کاذب زیاد.
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 45),
        sendTimeout: const Duration(seconds: 45),
        headers: {
          // charset=utf-8 end-to-end — prevents Persian name mojibake on write.
          'Content-Type': 'application/json; charset=utf-8',
          'Accept': 'application/json',
          'Accept-Charset': 'utf-8',
        },
      ),
    );

    // FormData نباید با Content-Type پیش‌فرض application/json برود —
    // در غیر این صورت Django فایل را در FILES نمی‌بیند و خطای
    // «دیتای ارسال‌شده فایل نیست» می‌دهد.
    _authInterceptor = AuthInterceptor(_storage, client: () => _dio);
    _dio.interceptors.add(_FormDataContentTypeInterceptor());
    _dio.interceptors.add(_authInterceptor);
    _dio.interceptors.add(ResponseInterceptor());
    _dio.interceptors.add(ErrorInterceptor());
    _dio.interceptors.add(_StreamAwareLogInterceptor());
  }

  Dio get dio => _dio;

  /// قبل از آپلود/انتشار سنگین — تمدید access اگر نزدیک انقضا باشد.
  Future<bool> ensureFreshAccessToken({
    Duration skew = const Duration(minutes: 3),
  }) =>
      _authInterceptor.ensureFreshAccessToken(skew: skew);

  Future<void> setToken(String token) async {
    await _storage.write('access_token', token);
  }

  Future<void> setRefreshToken(String token) async {
    await _storage.write('refresh_token', token);
  }

  Future<String?> getToken() async {
    return await _storage.read('access_token');
  }

  Future<String?> getRefreshToken() async {
    return await _storage.read('refresh_token');
  }

  Future<void> clearTokens() async {
    await _storage.delete('access_token');
    await _storage.delete('refresh_token');
  }
}

/// وقتی بدنه FormData است، Content-Type را به multipart می‌سپارد تا Dio
/// boundary را خودش بگذارد (و application/json پیش‌فرض را حذف کند).
class _FormDataContentTypeInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.data is FormData) {
      options.headers.remove(Headers.contentTypeHeader);
      options.contentType = 'multipart/form-data';
    }
    handler.next(options);
  }
}

/// لاگ‌کنندهٔ امن: هدرهای احراز هرگز چاپ نمی‌شوند و بدنهٔ پاسخ
/// اندپوینت‌های آدرس‌ساز پخش (که نشانی امضاشده برمی‌گردانند) لاگ نمی‌شود.
class _StreamAwareLogInterceptor extends LogInterceptor {
  _StreamAwareLogInterceptor()
      : super(
          request: true,
          requestHeader: false,
          requestBody: true,
          responseHeader: false,
          responseBody: true,
          error: true,
        );

  static bool _isSensitive(String path) =>
      path.contains('/stream-url/') || path.contains('/media/stream/') ||
      path.contains('/phdroom-institutes/') ||
      path.contains('/phdroom-home/');

  /// ۴۲۹ (throttle) پدیده‌ای طراحی‌شده است نه خطای کد: کلاینت fallback دارد و
  /// چاپ کامل DioException + بدنهٔ پاسخ فقط لاگ را اشغال می‌کند.
  static bool _isThrottled(DioException err) =>
      err.response?.statusCode == 429;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.path.contains('/phdroom-institutes/') ||
        options.path.contains('/phdroom-home/')) {
      return handler.next(options);
    }
    super.onRequest(options, handler);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (_isSensitive(response.requestOptions.path)) {
      return handler.next(response);
    }
    super.onResponse(response, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (_isSensitive(err.requestOptions.path) || _isThrottled(err)) {
      return handler.next(err);
    }
    super.onError(err, handler);
  }
}
