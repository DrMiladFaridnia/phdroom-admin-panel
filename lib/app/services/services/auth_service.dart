// lib/app/services/services/auth_service.dart

import 'package:auth_policy/auth_policy.dart';
import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/biometric_auth_service.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/center_model.dart';

class AuthService {
  final Dio _dio = ApiClient().dio;

  /// W0-06: 403 با code شناخته‌شده → مسیر /auth-policy/...
  Map<String, dynamic>? _authPolicyBranch(DioException e) {
    if (e.response?.statusCode != 403) return null;
    final challenge = AuthPolicyChallenge.tryFromResponseBody(
      e.response?.data,
    );
    if (challenge == null) return null;
    AuthPolicyHost.emit(challenge);
    return {
      'success': false,
      'code': challenge.code.wire,
      'mfa_ticket': challenge.mfaTicket,
      'error': challenge.message ?? challenge.code.wire,
      'statusCode': 403,
      'auth_policy': true,
    };
  }

  // ============================================================
  // 📌 Helper برای استخراج پیام خطا از DioException
  // ============================================================
  dynamic _extractErrorData(DioException e) {
    final data = e.response?.data;
    if (data != null) {
      if (data is Map<String, dynamic>) {
        // اگر «errors» واقعاً مقداری داشته باشد، کل پاسخ را برمی‌گردانیم تا
        // خطاهای فیلدی هم قابل دسترسی باشد؛ در غیر این صورت فقط پیام را برمی‌گردانیم.
        final errors = data['errors'];
        if (errors != null) {
          return data;
        }
        for (final key in const ['message', 'detail', 'error']) {
          final value = data[key];
          if (value is String && _isValidMessage(value)) {
            return value;
          }
        }
        return data;
      }
      return data;
    }
    return ApiError.fromDio(e).message;
  }

  /// بررسی می‌کند که پیام استخراج‌شده معنی‌دار باشد (خالی یا "null" نباشد)
  bool _isValidMessage(String message) {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return false;
    if (trimmed.toLowerCase() == 'null') return false;
    return true;
  }

  /// تبدیل یک خطای DioException به ساختار یکدست نتیجه
  Map<String, dynamic> _errorResult(DioException e) {
    // ✅ لاگ کامل خطای شبکه (CORS، قطع اتصال، تایم‌اوت و ...)
    // تا خطاها بی‌صدا به «خطا در ارتباط با سرور» تبدیل نشوند
    print(
      '❌ AuthService DioException: type=${e.type} '
      'path=${e.requestOptions.path} '
      'statusCode=${e.response?.statusCode} '
      'response=${e.response?.data} '
      'error=${e.error}',
    );

    final errorData = _extractErrorData(e);

    if (errorData is Map<String, dynamic>) {
      final errors = errorData['errors'];
      if (errors != null) {
        return {
          'success': false,
          'error': errorData,
          'errors': errors,
          'statusCode': e.response?.statusCode,
        };
      }
      for (final key in const ['message', 'detail', 'error']) {
        final value = errorData[key];
        if (value is String && _isValidMessage(value)) {
          return {
            'success': false,
            'error': value,
            'statusCode': e.response?.statusCode,
          };
        }
      }
    }

    if (errorData is String && _isValidMessage(errorData)) {
      return {
        'success': false,
        'error': errorData,
        'statusCode': e.response?.statusCode,
      };
    }

    return {
      'success': false,
      'error': ApiError.fromDio(e).message,
      'statusCode': e.response?.statusCode,
    };
  }

  // ============================================================
  // 📌 ارسال درخواست OTP (یکپارچه - ادمین + مشتری)
  // ============================================================
  Future<Map<String, dynamic>> sendOTP(String phoneNumber) async {
    try {
      final normalized = DigitNormalizer.onlyLatinDigits(phoneNumber);
      final response = await _dio.post(
        'customers/auth/send-otp/',
        data: {'phone_number': normalized},
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'user_type': response.data['user_type'],
          'accounts': response.data['accounts'] ?? null,
          'message': response.data['message'] ?? 'کد تأیید ارسال شد',
        };
      }

      return {
        'success': false,
        'error': response.data?['message'] ?? 'خطا در ارسال کد',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return _errorResult(e);
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 تأیید OTP (یکپارچه - ادمین + مشتری)
  // ============================================================
  Future<Map<String, dynamic>> verifyOTP(String phoneNumber, String otp) async {
    try {
      final phone = DigitNormalizer.onlyLatinDigits(phoneNumber);
      final code = DigitNormalizer.onlyLatinDigits(otp);
      final response = await _dio.post(
        'customers/auth/verify-otp/',
        data: {'phone_number': phone, 'otp': code},
      );

      if (response.statusCode == 200) {
        final data = response.data;
        return {
          'success': true,
          'user_type': data['user_type'],
          'access': data['access'],
          'refresh': data['refresh'],
          'user': data['user'],
          'accounts': data['accounts'] ?? null,
          'phone': data['phone'] ?? null,
        };
      }

      return {
        'success': false,
        'error': response.data?['message'] ?? 'خطا در تأیید کد',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return _authPolicyBranch(e) ?? _errorResult(e);
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 انتخاب حساب (حالت both)
  // ============================================================
  Future<Map<String, dynamic>> selectAccount(
    String phoneNumber,
    String accountType,
  ) async {
    try {
      final response = await _dio.post(
        'customers/auth/select-account/',
        data: {'phone_number': phoneNumber, 'account_type': accountType},
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'user_type': response.data['user_type'],
          'access': response.data['access'],
          'refresh': response.data['refresh'],
          'user': response.data['user'],
        };
      }

      return {
        'success': false,
        'error': response.data?['message'] ?? 'خطا در انتخاب حساب',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return _authPolicyBranch(e) ?? _errorResult(e);
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 آیا همین شخص حساب دوم (متقاضی/همکار) دارد؟
  // ============================================================
  Future<Map<String, dynamic>> accountLink() async {
    try {
      final response = await _dio.get('customers/auth/switch-account/');
      final data = response.data;
      if (data is Map) {
        return {'success': true, ...Map<String, dynamic>.from(data)};
      }
      return {'success': false, 'error': 'پاسخ تعویض نقش نامعتبر است'};
    } on DioException catch (e) {
      return _errorResult(e);
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 تعویض نقش بدون ورود دوباره
  // ============================================================
  Future<Map<String, dynamic>> switchAccount() async {
    try {
      final response = await _dio.post('customers/auth/switch-account/');
      final data = response.data;
      if (data is Map) {
        final map = Map<String, dynamic>.from(data);
        return {
          'success': true,
          'user_type': map['user_type'],
          'access': map['access'],
          'refresh': map['refresh'],
          'user': map['user'],
        };
      }
      return {'success': false, 'error': 'پاسخ تعویض نقش نامعتبر است'};
    } on DioException catch (e) {
      return _authPolicyBranch(e) ?? _errorResult(e);
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 ثبت‌نام بدون کد پیامکی (وقتی OTP به دست کاربر نمی‌رسد)
  // ============================================================
  Future<Map<String, dynamic>> preSignup(String phoneNumber) async {
    try {
      final response = await _dio.post(
        'customers/auth/pre-signup/',
        data: {'phone_number': phoneNumber},
      );

      if (response.statusCode == 200) {
        final data = response.data;
        return {
          'success': true,
          'user_type': data['user_type'],
          'access': data['access'],
          'phone': data['phone'],
        };
      }

      return {
        'success': false,
        'error': response.data?['message'] ?? 'خطا در ثبت‌نام',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return _errorResult(e);
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 تکمیل اطلاعات (pre_auth) ✅ جدید
  // ============================================================
  Future<Map<String, dynamic>> completeProfile({
    required String phone,
    required String firstName,
    required String lastName,
    required String nationalId,
    required String gender,
    required String birthDate,
  }) async {
    try {
      final response = await _dio.post(
        'customers/auth/complete-profile/',
        data: {
          'phone_number': phone,
          'first_name': firstName,
          'last_name': lastName,
          'national_id': nationalId,
          'gender': gender,
          'birth_date': birthDate,
        },
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'user_type': response.data['user_type'],
          'access': response.data['access'],
          'user': response.data['user'],
        };
      }

      return {
        'success': false,
        'error': response.data?['message'] ?? 'خطا در تکمیل اطلاعات',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return _errorResult(e);
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 لاگین فالبک با کد ملی و شماره تلفن (ادمین + مشتری)
  // ============================================================
  Future<Map<String, dynamic>> fallbackLogin(
    String nationalId,
    String phoneNumber, {
    String? accountType,
  }) async {
    try {
      // ارقام فارسی/عربی و فرمت موبایل قبل از ارسال نرمال می‌شوند
      // (هم‌تراز با BiometricAuthService و اعتبارسنج بک‌اند).
      final nid = biometricNormalizeNationalId(nationalId);
      final phone = biometricNormalizePhone(phoneNumber);
      final body = <String, dynamic>{
        'national_id': nid,
        'phone_number': phone,
      };
      if (accountType == 'staff' || accountType == 'customer') {
        body['account_type'] = accountType;
      }
      final response = await _dio.post(
        'accounts/fallback-login/',
        data: body,
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'user_type': response.data['user_type'],
          'access': response.data['access'],
          'refresh': response.data['refresh'],
          'user': response.data['user'],
        };
      }

      return {
        'success': false,
        'error': response.data?['message'] ?? 'خطا در ورود با کد ملی',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return _authPolicyBranch(e) ?? _errorResult(e);
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 لاگین با نام کاربری و رمز عبور (قدیمی)
  // ============================================================
  Future<Map<String, dynamic>> login({
    required String username,
    required String password,
  }) async {
    try {
      final response = await _dio.post(
        'api/token/',
        data: {'username': username, 'password': password},
      );
      if (response.statusCode == 200) {
        return {
          'success': true,
          'access': response.data['access'],
          'refresh': response.data['refresh'],
        };
      }
      return {
        'success': false,
        'error': 'خطا در ورود',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return _authPolicyBranch(e) ?? _errorResult(e);
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 تمدید توکن
  // ============================================================
  Future<Map<String, dynamic>> refreshToken(String refreshToken) async {
    try {
      final response = await _dio.post(
        'api/token/refresh/',
        data: {'refresh': refreshToken},
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data};
      }
      return {
        'success': false,
        'error': 'خطا در تمدید توکن',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return _errorResult(e);
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 دریافت اطلاعات کاربر فعلی (پروفایل)
  // ============================================================
  Future<UserModel?> getCurrentUser() async {
    try {
      final response = await _dio.get('accounts/users/me/');
      if (response.statusCode == 200 && response.data is Map) {
        // ResponseInterceptor پوشش {success,data} را باز کرده
        return UserModel.fromJson(
          Map<String, dynamic>.from(response.data as Map),
        );
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// ویرایش پروفایل خودِ متقاضی — PATCH /customers/me/
  Future<Map<String, dynamic>> updateCustomerMe(
    Map<String, dynamic> fields,
  ) async {
    try {
      final response = await _dio.patch('customers/me/', data: fields);
      if (response.statusCode == 200) {
        final payload = response.data is Map
            ? Map<String, dynamic>.from(response.data as Map)
            : <String, dynamic>{};
        return {
          'success': true,
          'data': payload,
          'message': '',
        };
      }
      return {
        'success': false,
        'error': response.data?['message'] ?? 'خطا در ذخیره اطلاعات',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return _errorResult(e);
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  /// ویرایش پروفایل خودِ کارمند — PATCH /accounts/users/me/
  Future<Map<String, dynamic>> updateStaffMe(
    Map<String, dynamic> fields,
  ) async {
    try {
      final response = await _dio.patch('accounts/users/me/', data: fields);
      if (response.statusCode == 200) {
        final payload = response.data is Map
            ? Map<String, dynamic>.from(response.data as Map)
            : <String, dynamic>{};
        return {
          'success': true,
          'data': payload,
          'message': '',
        };
      }
      return {
        'success': false,
        'error': response.data?['message'] ?? 'خطا در ذخیره اطلاعات',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return _errorResult(e);
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 دریافت نقش‌های کاربر با توجه به مرکز/منطقه
  // ============================================================
  Future<List<RoleModel>> getUserRoles() async {
    try {
      final response = await _dio.get('accounts/users/user-roles/');
      if (response.statusCode == 200) {
        final data = response.data['results'] as List;
        return data.map((json) => RoleModel.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // ============================================================
  // 📌 دریافت مراکز قابل دسترس کاربر
  // ============================================================
  Future<List<CenterModel>> getUserCenters() async {
    return [];
  }

  // ============================================================
  // 📌 خروج از حساب
  // ============================================================
  Future<void> logout() async {
    print('🔵 AuthService.logout: starting...');

    try {
      final token = await ApiClient().getToken();
      print('🔵 Token exists: ${token != null}');

      if (token != null && token.isNotEmpty) {
        try {
          await _dio.post(
            'accounts/logout/',
            options: Options(
              headers: {
                'Authorization': 'Bearer $token',
                'Content-Type': 'application/json',
              },
            ),
          );
          print('✅ Logout API called successfully');
        } on DioException catch (e) {
          if (e.response?.statusCode == 401 || e.response?.statusCode == 403) {
            print('⚠️ Token expired or invalid, skipping logout API call');
          } else {
            print('⚠️ Logout API error: ${e.message}');
          }
        } catch (e) {
          print('⚠️ Logout API error: $e');
        }
      } else {
        print('⚠️ No token found, skipping logout API call');
      }
    } catch (e) {
      print('⚠️ Error during logout: $e');
    } finally {
      await ApiClient().clearTokens();
      print('✅ Tokens cleared');
    }
  }
}
