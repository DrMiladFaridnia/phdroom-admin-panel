// lib/app/core/utils/response_helper.dart

/// ✅ کلاس کمکی برای تشخیص موفقیت پاسخ‌های API
///
/// پشتیبانی از:
/// ✅ پاسخ استاندارد پروژه: { success, status_code, message, data, errors }
/// ✅ پاسخ DRF Pagination: { results, count, total_pages, ... }
/// ✅ پاسخ DRF Retrieve: { id, field1, field2, ... }
/// ✅ پاسخ DRF List: [{...}, {...}]
/// ✅ پاسخ Empty: null, [], {}
/// ✅ پاسخ 204 No Content: null
class ResponseHelper {
  // ============================================================
  // 📌 تشخیص موفقیت
  // ============================================================

  static bool isSuccess(dynamic responseData) {
    // اگر پاسخ null باشد، به عنوان موفق در نظر بگیر
    if (responseData == null) return true;

    if (responseData is Map<String, dynamic>) {
      // ✅ شرط 1: پاسخ استاندارد پروژه
      if (responseData.containsKey('success')) {
        return responseData['success'] == true;
      }

      // ✅ شرط 2: DRF Pagination (دارای results)
      if (responseData.containsKey('results')) {
        return true;
      }

      // ✅ شرط 3: DRF Retrieve یا هر پاسخ Map معتبر
      if (responseData.isNotEmpty) {
        if (responseData.containsKey('error') &&
            responseData['error'] != null) {
          return false;
        }
        if (responseData.containsKey('errors') &&
            responseData['errors'] != null) {
          return false;
        }
        return true;
      }
    }

    if (responseData is List) {
      return true;
    }

    return false;
  }

  // ============================================================
  // 📌 استخراج داده خام
  // ============================================================

  static dynamic getRawData(dynamic responseData) {
    if (responseData == null) return null;

    // JSON maps are often Map<dynamic,dynamic>; normalize keys.
    final asMap = responseData is Map<String, dynamic>
        ? responseData
        : (responseData is Map
            ? <String, dynamic>{
                for (final e in responseData.entries) e.key.toString(): e.value,
              }
            : null);

    if (asMap != null) {
      // اولویت با data
      if (asMap.containsKey('data')) {
        return asMap['data'];
      }
      // سپس results / items (paginated or GHX staff envelopes)
      if (asMap.containsKey('results')) {
        return asMap['results'];
      }
      if (asMap.containsKey('items')) {
        return asMap['items'];
      }
      // در نهایت خود پاسخ
      return asMap;
    }

    return responseData;
  }

  static T? getData<T>(
    dynamic responseData, {
    T Function(Map<String, dynamic>)? fromJson,
  }) {
    final rawData = getRawData(responseData);
    if (rawData == null) return null;

    // وقتی پاسخ موفق باشد ولی data واقعی وجود نداشته باشد (مثلاً data=null)،
    // ResponseInterceptor آن را به {'message': ...} تبدیل می‌کند.
    // اینجا آن را به‌جای entity باگ‌دار، به null تبدیل می‌کنیم تا UI «ندارد» را بفهمد.
    if (rawData is Map<String, dynamic> &&
        rawData.length <= 1 &&
        rawData.containsKey('message')) {
      return null;
    }

    if (fromJson != null && rawData is Map<String, dynamic>) {
      return fromJson(rawData);
    }

    return rawData as T?;
  }

  static List<T> getList<T>(
    dynamic responseData, {
    T Function(Map<String, dynamic>)? fromJson,
  }) {
    final rawData = getRawData(responseData);
    if (rawData == null) return [];

    Map<String, dynamic>? asMap(dynamic v) {
      if (v is Map<String, dynamic>) return v;
      if (v is Map) {
        return {for (final e in v.entries) e.key.toString(): e.value};
      }
      return null;
    }

    // اگر پاسخ موفق فقط شامل پیام باشد (data اصلی null بوده)، لیست خالی برگردان
    final rawMap = asMap(rawData);
    if (rawMap != null &&
        rawMap.length <= 1 &&
        rawMap.containsKey('message')) {
      return [];
    }

    List listData = [];

    if (rawData is List) {
      listData = rawData;
    } else if (rawMap != null) {
      // Nested paginated / items after unwrap (or still-wrapped)
      final nested = rawMap['results'] ?? rawMap['items'] ?? rawMap['data'];
      if (nested is List) {
        listData = nested;
      } else if (nested is Map) {
        final n = asMap(nested);
        final inner = n?['results'] ?? n?['items'];
        if (inner is List) {
          listData = inner;
        } else {
          listData = [rawMap];
        }
      } else {
        listData = [rawMap];
      }
    } else {
      return [];
    }

    if (fromJson != null) {
      return listData
          .map(asMap)
          .whereType<Map<String, dynamic>>()
          .map(fromJson)
          .toList();
    }

    return listData.cast<T>();
  }

  // ============================================================
  // 📌 پیام خطا از بدنهٔ پاسخ — بدون پرت
  // ============================================================

  /// نوشتن `body['message']` وقتی بدنه رشته است (HTML صفحهٔ ۵۰۰ یا ریدایرکت
  /// لاگین) روی `String.operator[]` می‌نشیند و TypeError می‌دهد. اگر همان‌جا،
  /// داخل `catch` سرویس، پرت شود، `await` فراخوان هرگز کامل نمی‌شود و
  /// `loading` صفحه تا ابد true می‌ماند — همان اسپینر بی‌پایان.
  static String extractError(
    dynamic body, {
    String fallback = 'خطا در ارتباط با سرور',
  }) {
    if (body is Map) {
      final msg = body['message'] ?? body['detail'] ?? body['error'];
      if (msg is String && msg.trim().isNotEmpty) return msg;
      if (msg != null) return msg.toString();
      final errors = body['errors'];
      if (errors != null) return errors.toString();
    }
    if (body is String && body.trim().isNotEmpty) {
      return 'پاسخ غیرمنتظره از سرور';
    }
    return fallback;
  }

  // ============================================================
  // 📌 استخراج متادیتا
  // ============================================================

  static String getMessage(dynamic responseData) {
    if (responseData is Map<String, dynamic>) {
      if (responseData.containsKey('message')) {
        final msg = responseData['message'];
        if (msg is List) {
          return msg.isNotEmpty ? msg.first.toString() : 'عملیات با موفقیت انجام شد';
        }
        return msg?.toString() ?? 'عملیات با موفقیت انجام شد';
      }
      if (responseData.containsKey('error')) {
        final err = responseData['error'];
        if (err is List) {
          return err.isNotEmpty ? err.first.toString() : 'خطا در انجام عملیات';
        }
        return err?.toString() ?? 'خطا در انجام عملیات';
      }
      if (responseData.containsKey('detail')) {
        return responseData['detail']?.toString() ?? 'خطا در انجام عملیات';
      }
    }
    return 'عملیات با موفقیت انجام شد';
  }

  static dynamic getErrors(dynamic responseData) {
    if (responseData is Map<String, dynamic>) {
      if (responseData.containsKey('errors')) {
        return responseData['errors'];
      }
      if (responseData.containsKey('error')) {
        return responseData['error'];
      }
    }
    return null;
  }

  static int? getStatusCode(dynamic responseData) {
    if (responseData is Map<String, dynamic>) {
      return responseData['status_code'];
    }
    return null;
  }

  static int? getCount(dynamic responseData) {
    if (responseData is Map<String, dynamic>) {
      return responseData['count'] as int?;
    }
    return null;
  }

  static int? getTotalPages(dynamic responseData) {
    if (responseData is Map<String, dynamic>) {
      return responseData['total_pages'] as int?;
    }
    return null;
  }

  static bool isPagination(dynamic responseData) {
    if (responseData is Map<String, dynamic>) {
      return responseData.containsKey('results') &&
          responseData.containsKey('count');
    }
    return false;
  }
}
