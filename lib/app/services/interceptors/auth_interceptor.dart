// lib/app/services/interceptors/auth_interceptor.dart

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/storage_service.dart';

class AuthInterceptor extends Interceptor {
  final StorageService _storage;

  /// ارجاع به Dio اصلی (ApiClient) برای retry بعد از refresh —
  /// retry حتماً باید از همان زنجیره interceptorها رد شود تا پاکت
  /// پاسخ مثل حالت عادی unwrap شود. (closure برای self-reference)
  final Dio Function()? client;

  static const _publicPaths = [
    'send-otp/',
    'verify-otp/',
    'fallback-login/',
    'api/token/',
    'api/token/refresh/',
    'api/v1/auth-policy/',
    // ⚠️ api/blog/public/ عمداً این لیست نیست: توکن باید فرستاده شود تا
    //    بک‌اند دامنهٔ واقعی مشتری را از خود توکن بخواند (read_scope →
    //    customer_scope) و ادعای query نتواند جعل/جابجا شود. view این مسیرها
    //    @authentication_classes([]) + AllowAny است، پس توکن کهنه هیچ ۴۰۱ی
    //    نمی‌سازد؛ get_customer_from_request هم توکن نامعتبر را None می‌گیرد.
    //    نتیجه: محتوای مرکزِ مشتری حتی وقتی اپ ادعا را گم کرده هم درست است.
  ];

  /// علامت «این درخواست قبلاً یک‌بار retry شده» — جلوی حلقه 401
  static const _retriedKey = 'auth_retried';

  /// single-flight: اگر چند درخواست هم‌زمان 401 بگیرند، فقط یک refresh
  /// انجام می‌شود (ROTATE_REFRESH_TOKENS=True + blacklist یعنی refresh
  /// دوم با توکن قدیمی حتماً شکست می‌خورد).
  Future<String?>? _refreshFuture;

  AuthInterceptor(this._storage, {this.client});

  /// قبل از عملیات طولانی (آپلود دوره/انتشار): اگر access نزدیک انقضا است،
  /// بی‌صدا refresh کن تا وسط ذخیره به ۴۰۱ نرسیم.
  Future<bool> ensureFreshAccessToken({
    Duration skew = const Duration(minutes: 3),
  }) async {
    final access = await _storage.getAccessToken();
    if (access == null || access.isEmpty) return false;
    final exp = _jwtExpSeconds(access);
    if (exp != null) {
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      if (exp - now > skew.inSeconds) return true;
    }
    final refresh = await _storage.getRefreshToken();
    if (refresh == null || refresh.isEmpty) return false;
    try {
      final newToken = await (_refreshFuture ??=
          _performRefresh(refresh).whenComplete(() {
        _refreshFuture = null;
      }));
      return newToken != null && newToken.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static int? _jwtExpSeconds(String token) {
    try {
      final parts = token.split('.');
      if (parts.length < 2) return null;
      final normalized = base64Url.normalize(parts[1]);
      final payload =
          jsonDecode(utf8.decode(base64Url.decode(normalized)));
      if (payload is Map && payload['exp'] != null) {
        return int.tryParse(payload['exp'].toString());
      }
    } catch (_) {}
    return null;
  }

  Future<void> _forceSessionExpired() async {
    await _storage.clearTokens();
    await AuthProvider.active?.markSessionExpired();
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final isPublic = _publicPaths.any((path) => options.path.contains(path));

    if (!isPublic) {
      final token = await _storage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
        if (kDebugMode) {
          debugPrint('🔑 [AuthInterceptor] Token attached to ${options.path}');
        }
      } else {
        if (kDebugMode) {
          debugPrint('⚠️ [AuthInterceptor] No token for ${options.path}');
        }
      }
    }

    // Active panel center → every API call (calendar/workshops/plans).
    // Prefer AuthProvider session scope; never invent a center for customers.
    // GHX-FIX1: institute scope sends X-Center-Id: -1 so backend keeps region.
    final auth = AuthProvider.active;
    if (auth != null && auth.isAuthenticated && !(auth.userType == 'customer')) {
      final cid = auth.currentCenterId;
      final rid = auth.currentRegionId;
      if (cid > 0 || (cid == -1 && rid > 0)) {
        options.headers['X-Center-Id'] = cid.toString();
      }
      if (rid >= 0) {
        options.headers['X-Region-Id'] = rid.toString();
      }
    }

    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    handler.next(response);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final status = err.response?.statusCode;
    final alreadyRetried =
        err.requestOptions.extra.containsKey(_retriedKey);

    if (status == 401 && !alreadyRetried) {
      final path = err.requestOptions.path;
      // باگ قدیمی dual-auth اعلان: JWTAuthentication دوم برای توکن مشتری
      // ۴۰۱ می‌داد و بدون refresh (یا با refresh نامعتبر مشتری) کل نشست می‌مرد.
      final userType = await _storage.getUserType();
      final softNotif401 = path.contains('/system/notifications') &&
          userType == 'customer';
      // صفحهٔ کارکنان برای متقاضی ۴۰۱ می‌دهد؛ این نشستِ منقضی نیست.
      final customerStaff401 = userType == 'customer' &&
          (path.contains('orders/admin') ||
              path.contains('ops/fulfillment'));

      final refreshToken = await _storage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        if (!softNotif401 && !customerStaff401) {
          await _forceSessionExpired();
        }
        return handler.next(err);
      }

      String? newToken;
      try {
        // single-flight — همه 401های هم‌زمان منتظر یک refresh مشترک
        newToken = await (_refreshFuture ??=
            _performRefresh(refreshToken).whenComplete(() {
          _refreshFuture = null;
        }));
      } catch (_) {
        newToken = null;
      }

      // فقط وقتی خودِ refresh شکست بخورد نشست را تمام کن —
      // شکست retry (مثلاً FormData مصرف‌شده) نباید کاربر را لاگ‌اوت کند.
      if (newToken == null || newToken.isEmpty) {
        if (!softNotif401 && !customerStaff401) {
          await _forceSessionExpired();
        }
        return handler.next(err);
      }

      try {
        final request = err.requestOptions;
        request.extra[_retriedKey] = true;
        request.headers['Authorization'] = 'Bearer $newToken';

        // FormData بعد از ارسال اول finalize می‌شود؛ برای retry کلون لازم است.
        final data = request.data;
        if (data is FormData) {
          try {
            request.data = data.clone();
          } catch (_) {}
        }

        final dio = client?.call();
        final retryResponse = dio != null
            ? await dio.fetch(request)
            : await Dio(BaseOptions(baseUrl: request.baseUrl)).fetch(request);
        return handler.resolve(retryResponse);
      } catch (retryErr) {
        if (retryErr is DioException) {
          return handler.next(retryErr);
        }
        return handler.next(
          DioException(
            requestOptions: err.requestOptions,
            error: retryErr,
            type: DioExceptionType.unknown,
          ),
        );
      }
    }

    handler.next(err);
  }

  /// فراخوانی /api/token/refresh/ با URL کامل + ذخیره access جدید
  /// و refresh چرخیده (ROTATE_REFRESH_TOKENS).
  Future<String?> _performRefresh(String refreshToken) async {
    final dio = Dio(
      BaseOptions(
        baseUrl: '${AppConfig.apiBaseUrl}/',
        connectTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    try {
      final response = await dio.post(
        'api/token/refresh/',
        data: {'refresh': refreshToken},
      );

      if (response.statusCode == 200) {
        final body = response.data;
        // هم پاسخ خام SimpleJWT و هم پوشش {data:{access,...}}
        final Map raw = body is Map
            ? (body['data'] is Map
                ? Map<String, dynamic>.from(body['data'] as Map)
                : Map<String, dynamic>.from(body))
            : const {};
        final access = raw['access']?.toString();
        final rotatedRefresh = raw['refresh']?.toString();
        if (access == null || access.isEmpty) return null;

        // نوشتن در کلیدِ درستِ همان نوع حساب
        final userType = await _storage.getUserType();
        await _storage.saveTokens(
          access: access,
          refresh:
              (rotatedRefresh != null && rotatedRefresh.isNotEmpty)
                  ? rotatedRefresh
                  : null,
          userType: userType,
        );
        return access;
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
