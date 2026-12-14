// lib/app/models/api_error.dart
import 'package:dio/dio.dart';

/// پیام قابل‌نمایش برای کاربر. بدنهٔ HTML (صفحهٔ ۵۰۰ nginx) و متن انگلیسیِ
/// Dio هرگز به توست نمی‌رود.
String userFacingApiMessage(String? raw, {int? statusCode}) {
  final text = (raw ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
  final lower = text.toLowerCase();
  final looksHtml = lower.contains('<html') ||
      lower.contains('<!doctype') ||
      lower.contains('<head') ||
      lower.contains('<body') ||
      lower.contains('<title') ||
      lower.contains('nginx') ||
      lower.contains('<table') ||
      lower.contains('traceback (most recent call last)');
  final looksEnglishDump = lower.contains('internal server error') ||
      lower.contains('this exception was thrown') ||
      lower.contains('bad gateway') ||
      lower.contains('gateway time-out') ||
      lower.contains('gateway timeout') ||
      lower.contains('programmingerror') ||
      lower.contains('operationalerror') ||
      lower.contains('does not exist') ||
      lower.contains('django version') ||
      lower.contains('exception type') ||
      lower.contains('exception value') ||
      lower.contains('request method') ||
      RegExp(r'\bat\s+/api/').hasMatch(lower);
  final hasPersian = RegExp(r'[\u0600-\u06FF]').hasMatch(text);
  final tooLong = text.length > (hasPersian ? 600 : 180);
  if (text.isEmpty || looksHtml || looksEnglishDump || tooLong) {
    if (statusCode != null && statusCode >= 500) {
      return 'خطای داخلی سرور؛ کمی بعد دوباره تلاش کنید.';
    }
    if (looksHtml || looksEnglishDump || tooLong) {
      return 'ارتباط با سرور برقرار نشد. کمی بعد دوباره تلاش کنید.';
    }
    return 'خطا در انجام عملیات';
  }
  return text;
}

class ApiError {
  final String message;
  final Map<String, dynamic>? errors;
  final int? statusCode;
  final dynamic data;

  ApiError({required this.message, this.errors, this.statusCode, this.data});

  /// پیام کاربرپسند از Dio — فقط برای قطع واقعی شبکه «ارتباط با سرور» می‌گوید.
  factory ApiError.fromDio(DioException e) {
    final status = e.response?.statusCode;
    final raw = e.response?.data;
    Map<String, dynamic>? errors;
    String? extracted;

    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      extracted = _stringifyMessage(
        map['detail'] ?? map['message'] ?? map['error'],
      );
      final errNode = map['errors'];
      if (errNode is Map) {
        errors = Map<String, dynamic>.from(errNode);
      }
      if ((extracted == null || extracted.isEmpty) && errors != null) {
        extracted = ApiError(
          message: '',
          errors: errors,
          statusCode: status,
        ).getFirstErrorMessage();
        if (extracted == 'خطا در انجام عملیات') extracted = null;
      }
    } else if (raw is List && raw.isNotEmpty) {
      extracted = _stringifyMessage(raw.first);
    } else if (raw is String && raw.trim().isNotEmpty) {
      final lower = raw.toLowerCase();
      final dumped = lower.contains('<html') ||
          lower.contains('<!doctype') ||
          lower.contains('<head') ||
          lower.contains('<body') ||
          lower.contains('nginx');
      extracted = dumped ? null : userFacingApiMessage(raw, statusCode: status);
    }

    if (extracted != null && extracted.isNotEmpty) {
      return ApiError(
        message: extracted,
        errors: errors,
        statusCode: status,
        data: raw,
      );
    }

    return ApiError(
      message: _networkFallback(e),
      errors: errors,
      statusCode: status,
      data: raw,
    );
  }

  static String? _stringifyMessage(dynamic value) {
    if (value == null) return null;
    if (value is String) {
      final t = value.trim();
      return t.isEmpty ? null : t;
    }
    if (value is List && value.isNotEmpty) {
      return _stringifyMessage(value.first);
    }
    if (value is Map) {
      for (final key in const ['message', 'detail', 'error']) {
        final nested = _stringifyMessage(value[key]);
        if (nested != null) return nested;
      }
    }
    final t = value.toString().trim();
    if (t.isEmpty || t == 'null') return null;
    return t;
  }

  static String _networkFallback(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return 'پاسخ سرور طول کشید؛ دوباره تلاش کنید';
      case DioExceptionType.connectionError:
        return 'ارتباط با سرور برقرار نشد';
      case DioExceptionType.badCertificate:
        return 'گواهی امنیتی سرور نامعتبر است';
      case DioExceptionType.cancel:
        return 'درخواست لغو شد';
      case DioExceptionType.badResponse:
        final code = e.response?.statusCode;
        if (code == 401 || code == 403) {
          return 'نشست شما منقضی شده؛ دوباره وارد شوید';
        }
        if (code == 404) return 'منبع درخواستی یافت نشد';
        if (code == 429) return 'تعداد درخواست‌ها زیاد است؛ کمی صبر کنید';
        if (code != null && code >= 500) {
          return 'خطای داخلی سرور؛ کمی بعد تلاش کنید';
        }
        return 'خطا در انجام عملیات';
      case DioExceptionType.unknown:
        final err = e.error?.toString() ?? '';
        if (err.contains('SocketException') ||
            err.contains('Failed host lookup') ||
            err.contains('Network is unreachable')) {
          return 'ارتباط با سرور برقرار نشد';
        }
        return 'خطا در انجام عملیات';
    }
  }

  factory ApiError.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? errors;
    if (json['errors'] != null) {
      final errorsData = json['errors'];
      if (errorsData is Map) {
        errors = {};
        errorsData.forEach((key, value) {
          if (value is List) {
            errors![key.toString()] = value.map((e) => e.toString()).toList();
          } else if (value is String) {
            errors![key.toString()] = [value];
          } else if (value is Map) {
            final nestedErrors = <String>[];
            _extractNestedErrors(value, nestedErrors);
            if (nestedErrors.isNotEmpty) {
              errors![key.toString()] = nestedErrors;
            }
          } else {
            errors![key.toString()] = value;
          }
        });
      } else if (errorsData is String) {
        errors = {
          'non_field_errors': [errorsData],
        };
      } else if (errorsData is List) {
        errors = {
          'non_field_errors': errorsData.map((e) => e.toString()).toList(),
        };
      }
    }

    String message =
        json['message'] ?? json['detail'] ?? json['error'] ?? 'خطای ناشناخته';

    return ApiError(
      message: message,
      errors: errors,
      statusCode: json['status_code'] ?? json['statusCode'],
      data: json,
    );
  }

  static void _extractNestedErrors(dynamic data, List<String> output) {
    if (data is Map) {
      data.forEach((key, value) {
        if (value is List) {
          output.addAll(value.map((e) => e.toString()));
        } else if (value is String) {
          output.add(value);
        } else if (value is Map) {
          _extractNestedErrors(value, output);
        }
      });
    } else if (data is List) {
      output.addAll(data.map((e) => e.toString()));
    } else if (data is String) {
      output.add(data);
    }
  }

  /// ✅ دریافت اولین پیام خطا
  String getFirstErrorMessage() {
    // 1. اگر پیام اصلی معتبر هست
    if (message.isNotEmpty && message != 'خطای ناشناخته') {
      return userFacingApiMessage(message, statusCode: statusCode);
    }

    // 2. اگر خطاهای فیلدی وجود داره
    if (errors != null && errors!.isNotEmpty) {
      // اولویت با فیلد name
      if (errors!.containsKey('name')) {
        final value = errors!['name'];
        if (value is List && value.isNotEmpty) {
          return value.first.toString();
        } else if (value is String) {
          return value;
        }
      }

      // فیلد domain
      if (errors!.containsKey('domain')) {
        final value = errors!['domain'];
        if (value is List && value.isNotEmpty) {
          return value.first.toString();
        } else if (value is String) {
          return value;
        }
      }

      // هر فیلد دیگه
      for (final entry in errors!.entries) {
        final value = entry.value;
        if (value is List && value.isNotEmpty) {
          return value.first.toString();
        } else if (value is String && value.trim().isNotEmpty) {
          return value;
        }
      }
    }

    return userFacingApiMessage('خطا در انجام عملیات', statusCode: statusCode);
  }

  /// ✅ دریافت کامل پیام خطا
  String getFullErrorMessage() {
    final buffer = <String>[];

    if (message.isNotEmpty && message != 'خطای ناشناخته') {
      buffer.add(message);
    }

    if (errors != null && errors!.isNotEmpty) {
      final allErrors = getAllErrorMessages();
      for (var error in allErrors) {
        if (!buffer.contains(error)) {
          buffer.add(error);
        }
      }
    }

    if (buffer.isEmpty) {
      return 'خطا در انجام عملیات';
    }

    return buffer.join('\n');
  }

  /// ✅ دریافت تمام خطاها به صورت لیست
  List<String> getAllErrorMessages() {
    final messages = <String>[];
    if (errors != null) {
      errors!.forEach((field, value) {
        final fieldName = _getFieldName(field);
        if (value is List) {
          for (var error in value) {
            messages.add('$fieldName: $error');
          }
        } else if (value is String) {
          messages.add('$fieldName: $value');
        }
      });
    }
    return messages;
  }

  /// ✅ دریافت خطاهای یک فیلد خاص
  List<String> getFieldErrors(String field) {
    if (errors != null && errors!.containsKey(field)) {
      final value = errors![field];
      if (value is List) {
        return value.map((e) => e.toString()).toList();
      } else if (value is String) {
        return [value];
      }
    }
    return [];
  }

  /// ✅ بررسی اینکه آیا خطای خاصی وجود دارد
  bool hasFieldError(String field) {
    return errors != null && errors!.containsKey(field);
  }

  /// ✅ بررسی وجود خطا
  bool get hasErrors {
    return errors != null && errors!.isNotEmpty;
  }

  /// ✅ دریافت نام فارسی فیلد
  String _getFieldName(String field) {
    final names = {
      'name': 'نام',
      'domain': 'دامنه',
      'description': 'توضیحات',
      'logo': 'لوگو',
      'address': 'آدرس',
      'expired_at': 'تاریخ انقضا',
      'is_active': 'وضعیت',
      'primary_color': 'رنگ اصلی',
      'social_media': 'شبکه‌های اجتماعی',
      'region_id': 'موسسه',
      'center_id': 'مرکز',
      'module': 'ماژول',
      'code_name': 'کد ماژول',
      'version': 'نسخه',
      'module_type': 'نوع ماژول',
      'app_name': 'نام اپلیکیشن',
      'non_field_errors': 'خطای کلی',
      'phone_number': 'شماره تلفن',
      'national_id': 'کد ملی',
      'email': 'ایمیل',
      'password1': 'رمز عبور',
      'password2': 'تکرار رمز عبور',
      'username': 'نام کاربری',
      'role': 'نقش',
      'title': 'عنوان',
      'url': 'مسیر',
      'icon': 'آیکن',
      'parent': 'والد',
      'order': 'ترتیب',
      'code': 'کد نقش',
      'set_center': 'همکار',
    };
    return names[field] ?? field;
  }

  @override
  String toString() {
    return 'ApiError(message: $message, errors: $errors, statusCode: $statusCode)';
  }
}

// ============================================================
// 📌 Extension برای DioException
// ============================================================

extension DioExceptionExt on DioException {
  bool get isApiError => error is ApiError;

  ApiError? get apiError {
    if (error is ApiError) {
      return error as ApiError;
    }
    return null;
  }

  String get friendlyMessage {
    if (error is ApiError) {
      return (error as ApiError).getFirstErrorMessage();
    }
    return ApiError.fromDio(this).getFirstErrorMessage();
  }

  Map<String, dynamic>? get fieldErrors {
    if (error is ApiError) {
      return (error as ApiError).errors;
    }
    return null;
  }

  List<String> getFieldErrors(String field) {
    if (error is ApiError) {
      return (error as ApiError).getFieldErrors(field);
    }
    return [];
  }

  bool hasFieldError(String field) {
    if (error is ApiError) {
      return (error as ApiError).hasFieldError(field);
    }
    return false;
  }

  bool get hasErrors {
    if (error is ApiError) {
      return (error as ApiError).hasErrors;
    }
    return false;
  }

  String getFullErrorMessage() {
    if (error is ApiError) {
      return (error as ApiError).getFullErrorMessage();
    }
    return ApiError.fromDio(this).getFullErrorMessage();
  }
}
