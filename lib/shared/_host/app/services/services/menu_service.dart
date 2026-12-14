// lib/app/services/services/menu_service.dart

import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/models/menu_model.dart'; // ✅ فقط ایمپورت از اینجا

class MenuService {
  final Dio _dio = ApiClient().dio;

  // ============================================================
  // 📌 Helper برای استخراج پیام خطا از DioException
  // ============================================================
  dynamic _extractErrorData(DioException e) {
    if (e.response?.data != null) {
      final data = e.response!.data;
      if (data is Map<String, dynamic>) {
        if (data.containsKey('errors')) {
          return data;
        }
        if (data.containsKey('detail')) {
          return data['detail'];
        }
        if (data.containsKey('message')) {
          return data['message'];
        }
        if (data.containsKey('error')) {
          return data['error'];
        }
        return data;
      }
      return data;
    }
    return e.message ?? 'خطا در ارتباط با سرور';
  }

  // ============================================================
  // 📌 دریافت منوهای سایدبار
  // ============================================================
  Future<Map<String, dynamic>> getSidebarMenus({
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _dio.get(
        'menus/sidebar/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      if (response.statusCode == 200) {
        final data = response.data;
        final menus = data['menus'] as List? ?? [];
        return {
          'success': true,
          'menus': menus,
          'current_center_id': data['current_center_id'] ?? centerId,
          'current_region_id': data['current_region_id'] ?? regionId,
        };
      }
      return {'success': false, 'menus': [], 'error': 'خطا در دریافت منوها'};
    } on DioException catch (e) {
      return {
        'success': false,
        'menus': [],
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {
        'success': false,
        'menus': [],
        'error': 'خطای غیرمنتظره: ${e.toString()}',
      };
    }
  }

  // ============================================================
  // 📌 دریافت منوهای سایدبار متقاضی (customer)
  // ============================================================
  Future<Map<String, dynamic>> getCustomerSidebarMenus({
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _dio.get(
        'menus/customer-sidebar/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      if (response.statusCode == 200) {
        final data = response.data;
        final menus = data['menus'] as List? ?? [];
        return {
          'success': true,
          'menus': menus,
          'current_center_id': data['current_center_id'] ?? centerId,
          'current_region_id': data['current_region_id'] ?? regionId,
        };
      }
      return {'success': false, 'menus': [], 'error': 'خطا در دریافت منوها'};
    } on DioException catch (e) {
      return {
        'success': false,
        'menus': [],
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {
        'success': false,
        'menus': [],
        'error': 'خطای غیرمنتظره: ${e.toString()}',
      };
    }
  }

  // ============================================================
  // 📌 دریافت منوهای قابل دسترس
  // ============================================================
  Future<Map<String, dynamic>> getAccessibleMenus({
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _dio.get(
        'menus/accessible/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      if (response.statusCode == 200) {
        final data = response.data;
        return {'success': true, 'menus': data as List};
      }
      return {'success': false, 'error': 'خطا در دریافت منوها'};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 دریافت لیست منوها
  // ============================================================
  Future<Map<String, dynamic>> getMenus({
    int page = 1,
    String query = '',
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _dio.get(
        'menus/',
        queryParameters: {
          'page': page,
          if (query.isNotEmpty) 'q': query,
          'center_id': centerId,
          'region_id': regionId,
        },
      );

      if (response.statusCode == 200) {
        final data = response.data;
        final results = (data['results'] as List)
            .map((json) => MenuModel.fromJson(json))
            .toList();

        return {
          'success': true,
          'results': results,
          'count': data['count'] ?? 0,
          'totalPages': data['total_pages'] ?? 0,
          'currentPage': data['current_page'] ?? 1,
          'hasNext': data['has_next'] ?? false,
          'hasPrevious': data['has_previous'] ?? false,
        };
      }
      return {'success': false, 'error': 'خطا در دریافت منوها'};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 دریافت یک منو
  // ============================================================
  Future<MenuModel?> getMenu(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _dio.get(
        'menus/$id/edit/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      if (response.statusCode == 200) {
        return MenuModel.fromJson(response.data);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // ============================================================
  // 📌 ایجاد منو
  // ============================================================
  Future<Map<String, dynamic>> createMenu(
    MenuCreateModel menu, {
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _dio.post(
        'menus/create/',
        data: menu.toJson(),
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        return {
          'success': true,
          'menu': MenuModel.fromJson(response.data['menu']),
          'message': response.data['detail'] ?? 'منو با موفقیت ایجاد شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در ایجاد منو',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 ویرایش منو
  // ============================================================
  Future<Map<String, dynamic>> updateMenu(
    int id,
    MenuCreateModel menu, {
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _dio.put(
        'menus/$id/edit/',
        data: menu.toJson(),
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'menu': MenuModel.fromJson(response.data['menu']),
          'message': response.data['detail'] ?? 'منو با موفقیت ویرایش شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در ویرایش منو',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 حذف منو
  // ============================================================
  Future<Map<String, dynamic>> deleteMenu(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _dio.delete(
        'menus/$id/delete/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        return {
          'success': true,
          'message': response.data?['detail'] ?? 'منو با موفقیت حذف شد',
        };
      }

      return {
        'success': false,
        'error': 'خطا در حذف منو (کد وضعیت: ${response.statusCode})',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      if (e.response?.statusCode != null &&
          e.response!.statusCode! >= 200 &&
          e.response!.statusCode! < 300) {
        return {
          'success': true,
          'message': e.response?.data?['detail'] ?? 'منو با موفقیت حذف شد',
        };
      }

      final errorData = _extractErrorData(e);

      if (errorData is Map<String, dynamic> &&
          errorData.containsKey('errors')) {
        return {
          'success': false,
          'error': errorData,
          'errors': errorData['errors'],
          'statusCode': e.response?.statusCode,
        };
      }

      return {
        'success': false,
        'error': errorData,
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 انتخاب‌های فرم
  // ============================================================
  Future<List<PathChoice>> getPathChoices() async {
    try {
      final response = await _dio.get('menus/path-choices/');
      if (response.statusCode == 200) {
        final data = response.data as List;
        return data.map((json) => PathChoice.fromJson(json)).toList();
      }
      return _defaultPathChoices();
    } catch (e) {
      return _defaultPathChoices();
    }
  }

  /// `withFallback: false` برای انتخابگرهایی است که باید خطای واقعی را نشان
  /// دهند، نه فهرست نمونهٔ پایینِ فایل را.
  Future<List<ParentChoice>> getParentChoices({
    int? excludeId,
    int? centerId,
    int? regionId,
    bool withFallback = true,
  }) async {
    try {
      final params = {
        if (excludeId != null) 'exclude': excludeId,
        if (centerId != null) 'center_id': centerId,
        if (regionId != null) 'region_id': regionId,
      };
      final response = await _dio.get(
        'menus/parent-choices/',
        queryParameters: params,
      );
      if (response.statusCode == 200) {
        final data = response.data as List;
        return data.map((json) => ParentChoice.fromJson(json)).toList();
      }
      if (!withFallback) return const [];
      return _defaultParentChoices();
    } catch (e) {
      if (!withFallback) rethrow;
      return _defaultParentChoices();
    }
  }

  Future<List<Map<String, String>>> getIconChoices() async {
    try {
      final response = await _dio.get('menus/icon-choices/');
      if (response.statusCode == 200) {
        final data = response.data as List;
        return data.map((json) {
          return {
            'value': json['value']?.toString() ?? '',
            'label': json['label']?.toString() ?? '',
          };
        }).toList();
      }
      return _defaultIconChoices();
    } catch (e) {
      return _defaultIconChoices();
    }
  }

  Future<List<Map<String, String>>> getModuleChoices() async {
    try {
      final response = await _dio.get('menus/module-choices/');
      if (response.statusCode == 200) {
        final data = response.data as List;
        return data.map((json) {
          return {
            'value': json['value']?.toString() ?? '',
            'label': json['label']?.toString() ?? '',
          };
        }).toList();
      }
      return _defaultModuleChoices();
    } catch (e) {
      return _defaultModuleChoices();
    }
  }

  // lib/app/services/services/menu_service.dart

  // ============================================================
  // 📌 به‌روزرسانی ترتیب منو (Order)
  // ============================================================
  Future<Map<String, dynamic>> updateMenuOrder(
    int id,
    int newOrder, {
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _dio.patch(
        'menus/$id/update-order/',
        data: {'order': newOrder},
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message':
              response.data?['message'] ??
              response.data?['detail'] ??
              'ترتیب منو با موفقیت به‌روزرسانی شد',
          'data': response.data,
        };
      }

      return {
        'success': false,
        'error': 'خطا در به‌روزرسانی ترتیب (کد وضعیت: ${response.statusCode})',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      // پردازش خطاهای Dio
      if (e.response?.statusCode != null &&
          e.response!.statusCode! >= 200 &&
          e.response!.statusCode! < 300) {
        return {
          'success': true,
          'message':
              e.response?.data?['detail'] ??
              e.response?.data?['message'] ??
              'ترتیب منو با موفقیت به‌روزرسانی شد',
        };
      }

      final errorData = _extractErrorData(e);

      if (errorData is Map<String, dynamic> &&
          errorData.containsKey('errors')) {
        return {
          'success': false,
          'error': errorData,
          'errors': errorData['errors'],
          'statusCode': e.response?.statusCode,
        };
      }

      return {
        'success': false,
        'error': errorData,
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 تغییر وضعیت فعال/غیرفعال منو (Toggle Status)
  // ============================================================
  Future<Map<String, dynamic>> toggleMenuStatus(
    int id,
    bool isActive, {
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _dio.patch(
        'menus/$id/toggle-status/',
        data: {'is_active': isActive},
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      if (response.statusCode == 200) {
        final statusText = isActive ? 'فعال' : 'غیرفعال';
        return {
          'success': true,
          'message':
              response.data?['message'] ??
              response.data?['detail'] ??
              'وضعیت منو با موفقیت به «$statusText» تغییر یافت',
          'data': response.data,
        };
      }

      return {
        'success': false,
        'error': 'خطا در تغییر وضعیت (کد وضعیت: ${response.statusCode})',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      // پردازش خطاهای Dio
      if (e.response?.statusCode != null &&
          e.response!.statusCode! >= 200 &&
          e.response!.statusCode! < 300) {
        final statusText = isActive ? 'فعال' : 'غیرفعال';
        return {
          'success': true,
          'message':
              e.response?.data?['detail'] ??
              e.response?.data?['message'] ??
              'وضعیت منو با موفقیت به «$statusText» تغییر یافت',
        };
      }

      final errorData = _extractErrorData(e);

      if (errorData is Map<String, dynamic> &&
          errorData.containsKey('errors')) {
        return {
          'success': false,
          'error': errorData,
          'errors': errorData['errors'],
          'statusCode': e.response?.statusCode,
        };
      }

      return {
        'success': false,
        'error': errorData,
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 دیتای پیش‌فرض
  // ============================================================
  List<PathChoice> _defaultPathChoices() => [
    PathChoice(value: '', label: 'انتخاب مسیر...'),
    PathChoice(value: '#', label: '— بدون لینک (فقط والد/بازکردن زیرمنو) —'),
    PathChoice(value: '/dashboard/', label: 'داشبورد'),
    PathChoice(value: '/users/', label: 'مدیریت کاربران'),
    PathChoice(value: '/users/list/', label: 'لیست کاربران'),
    PathChoice(value: '/access/roles/', label: 'مدیریت نقش‌ها'),
    PathChoice(value: '/cloud/centers/', label: 'مدیریت مراکز'),
    PathChoice(value: '/cloud/regions/', label: 'مدیریت موسسه‌ها'),
    PathChoice(value: '/cloud/modules/', label: 'ماژول‌ها'),
    PathChoice(value: '/settings/', label: 'تنظیمات'),
  ];

  List<ParentChoice> _defaultParentChoices() => [
    ParentChoice(id: null, title: '— بدون والد —', label: '— بدون والد —'),
    ParentChoice(id: 1, title: 'داشبورد', label: 'داشبورد'),
    ParentChoice(id: 2, title: 'مدیریت کاربران', label: '— مدیریت کاربران'),
    ParentChoice(id: 3, title: 'نقش‌ها', label: '— — نقش‌ها'),
    ParentChoice(id: 4, title: 'مراکز', label: '— — مراکز'),
  ];

  List<Map<String, String>> _defaultModuleChoices() => [
    {'value': '', 'label': 'خودکار (بر اساس مسیر)'},
    {'value': 'dashboard', 'label': 'داشبورد'},
    {'value': 'accounts', 'label': 'حساب ها'},
    {'value': 'access_control', 'label': 'دسترسی ها'},
    {'value': 'menus', 'label': 'منوها'},
    {'value': 'cloud', 'label': 'مراکز'},
    {'value': 'calendarhub', 'label': 'تقویم'},
    {'value': 'blog', 'label': 'بلاگ'},
    {'value': 'tickets', 'label': 'تیکت'},
    {'value': 'support', 'label': 'پشتیبانی و تیکت'},
    {'value': 'shop', 'label': 'فروشگاه'},
    {'value': 'commerce', 'label': 'تجارت'},
    {'value': 'course', 'label': 'مدیریت دوره‌ها (LMS)'},
    {'value': 'matchmaking', 'label': 'همسان‌گزینی'},
    {'value': 'personality_tests', 'label': 'تست‌های شخصیت'},
    {'value': 'wallet', 'label': 'کیف پول'},
    {'value': 'payments', 'label': 'پرداخت‌ها'},
    {'value': 'discounts', 'label': 'تخفیف‌ها'},
    {'value': 'campaigns', 'label': 'کمپین‌ها'},
    {'value': 'stories', 'label': 'استوری‌ها'},
    {'value': 'subscriptions', 'label': 'اشتراک‌ها'},
    {'value': 'customer_portal', 'label': 'پورتال متقاضی'},
  ];

  List<Map<String, String>> _defaultIconChoices() => [
    {'value': '', 'label': 'بدون آیکن'},
    {'value': 'bi bi-house', 'label': 'خانه'},
    {'value': 'bi bi-speedometer2', 'label': 'داشبورد'},
    {'value': 'bi bi-grid', 'label': 'شبکه/داشبورد'},
    {'value': 'bi bi-list', 'label': 'فهرست'},
    {'value': 'bi bi-gear', 'label': 'تنظیمات'},
    {'value': 'bi bi-people', 'label': 'کاربران'},
    {'value': 'bi bi-person', 'label': 'کاربر'},
    {'value': 'bi bi-shield-lock', 'label': 'امنیت/نقش‌ها'},
    {'value': 'bi bi-key', 'label': 'کلید/دسترسی'},
    {'value': 'bi bi-bell', 'label': 'اعلان'},
    {'value': 'bi bi-search', 'label': 'جستجو'},
    {'value': 'bi bi-trash', 'label': 'حذف'},
    {'value': 'bi bi-pencil', 'label': 'ویرایش'},
    {'value': 'bi bi-plus-lg', 'label': 'افزودن'},
    {'value': 'bi bi-cloud', 'label': 'ابر'},
    {'value': 'bi bi-server', 'label': 'سرور'},
    {'value': 'bi bi-database', 'label': 'دیتابیس'},
    {'value': 'bi bi-graph-up', 'label': 'رشد'},
    {'value': 'bi bi-file-text', 'label': 'سند'},
    {'value': 'bi bi-folder', 'label': 'پوشه'},
    {'value': 'bi bi-image', 'label': 'تصویر'},
    {'value': 'bi bi-calendar-event', 'label': 'رویداد'},
    {'value': 'bi bi-clock', 'label': 'ساعت'},
    {'value': 'bi bi-geo-alt', 'label': 'مکان'},
    {'value': 'bi bi-star', 'label': 'ستاره'},
    {'value': 'bi bi-heart', 'label': 'علاقه‌مندی'},
    {'value': 'bi bi-bag', 'label': 'سفارشات'},
    {'value': 'bi bi-cash-stack', 'label': 'مالی'},
    {'value': 'bi bi-info-circle', 'label': 'اطلاعات'},
    {'value': 'bi bi-question-circle', 'label': 'راهنما'},
  ];
}
