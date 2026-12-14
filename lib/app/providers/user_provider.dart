// lib/providers/user_provider.dart

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/user_service.dart';

class UserProvider extends ChangeNotifier {
  final UserService _service = UserService();

  // ============================================================
  // 🟢 وضعیت‌های لیست
  // ============================================================
  List<UserModel> _users = [];
  bool _isLoadingList = false;
  int _currentPage = 1;
  int _totalPages = 1;
  int _totalCount = 0;
  String _searchQuery = '';
  String? _error;

  // ============================================================
  // 🟢 وضعیت‌های عملیات CRUD
  // ============================================================
  bool _isSubmitting = false;
  String? _submitError;

  // ============================================================
  // 🟢 وضعیت‌های مودال کد ملی
  // ============================================================
  bool _isCheckingNationalCode = false;
  String? _nationalCodeCheckResult;

  // ============================================================
  // 🟢 گترها
  // ============================================================
  List<UserModel> get users => _users;
  bool get isLoadingList => _isLoadingList;
  int get currentPage => _currentPage;
  int get totalPages => _totalPages;
  int get totalCount => _totalCount;
  String get searchQuery => _searchQuery;
  String? get error => _error;
  bool get isSubmitting => _isSubmitting;
  String? get submitError => _submitError;
  bool get isCheckingNationalCode => _isCheckingNationalCode;
  String? get nationalCodeCheckResult => _nationalCodeCheckResult;

  // ============================================================
  // 📌 بارگذاری لیست کاربران
  // ============================================================
  Future<void> loadUsers({
    int page = 1,
    String query = '',
    int centerId = -1,
    int regionId = -1,
  }) async {
    _isLoadingList = true;
    _error = null;
    notifyListeners();

    final result = await _service.getUsers(
      page: page,
      query: query,
      centerId: centerId,
      regionId: regionId,
    );

    if (result['success']) {
      _users = result['results'] ?? [];
      _currentPage = result['currentPage'] ?? 1;
      _totalPages = result['totalPages'] ?? 1;
      _totalCount = result['count'] ?? 0;
      _searchQuery = query;
    } else {
      _error = _extractErrorMessage(result['error']);
      _users = [];
    }

    _isLoadingList = false;
    notifyListeners();
  }

  Future<void> goToPage(
    int page, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    if (page < 1 || page > _totalPages) return;
    await loadUsers(
      page: page,
      query: _searchQuery,
      centerId: centerId,
      regionId: regionId,
    );
  }

  Future<void> search(
    String query, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    await loadUsers(
      page: 1,
      query: query,
      centerId: centerId,
      regionId: regionId,
    );
  }

  // ============================================================
  // 📌 ایجاد کاربر
  // ============================================================
  Future<bool> createUser(
    Map<String, dynamic> data, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    _isSubmitting = true;
    _submitError = null;
    notifyListeners();

    final result = await _service.createUser(
      data,
      centerId: centerId,
      regionId: regionId,
    );

    _isSubmitting = false;
    if (result['success']) {
      await loadUsers(page: _currentPage, query: _searchQuery);
      notifyListeners();
      return true;
    } else {
      _submitError = _extractErrorMessage(result['error']);
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 ویرایش کاربر
  // ============================================================
  Future<bool> updateUser(
    int id,
    Map<String, dynamic> data, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    _isSubmitting = true;
    _submitError = null;
    notifyListeners();

    // ✅ لاگ برای دیباگ
    print('===== داده‌های ارسالی به Provider =====');
    data.forEach((key, value) {
      print('  $key: $value (${value.runtimeType})');
    });
    print('========================================');

    final result = await _service.updateUser(
      id,
      data,
      centerId: centerId,
      regionId: regionId,
    );

    _isSubmitting = false;

    if (result['success']) {
      await loadUsers(page: _currentPage, query: _searchQuery);
      notifyListeners();
      return true;
    } else {
      _submitError = _extractErrorMessage(result['error']);
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 تغییر رمز
  // ============================================================
  Future<bool> changePassword(
    int id,
    String password1,
    String password2, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    _isSubmitting = true;
    _submitError = null;
    notifyListeners();

    final result = await _service.changePassword(
      id,
      password1,
      password2,
      centerId: centerId,
      regionId: regionId,
    );

    _isSubmitting = false;
    if (result['success']) {
      notifyListeners();
      return true;
    } else {
      _submitError = _extractErrorMessage(result['error']);
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 حذف کاربر
  // ============================================================
  Future<bool> deleteUser(
    int id, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    _isSubmitting = true;
    _submitError = null;
    notifyListeners();

    final result = await _service.deleteUser(
      id,
      centerId: centerId,
      regionId: regionId,
    );

    _isSubmitting = false;
    if (result['success']) {
      await loadUsers(page: _currentPage, query: _searchQuery);
      notifyListeners();
      return true;
    } else {
      _submitError = _extractErrorMessage(result['error']);
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 بررسی کد ملی
  // ============================================================
  Future<Map<String, dynamic>> checkNationalCode(
    String nationalCode, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    _isCheckingNationalCode = true;
    _nationalCodeCheckResult = null;
    _error = null;
    notifyListeners();

    final result = await _service.checkNationalCode(
      nationalCode,
      centerId: centerId,
      regionId: regionId,
    );

    _isCheckingNationalCode = false;

    if (result['success']) {
      final data = result['data'];
      if (data['status'] == 'exists') {
        _nationalCodeCheckResult = 'exists';
      } else if (data['status'] == 'not_found') {
        _nationalCodeCheckResult = 'not_found';
      } else {
        _nationalCodeCheckResult = 'error';
        _error = data['message'] ?? 'خطا در بررسی کد ملی';
      }
      notifyListeners();
      return {'success': true, 'data': data};
    } else {
      _nationalCodeCheckResult = 'error';
      _error = _extractErrorMessage(result['error']);
      notifyListeners();
      return {'success': false, 'error': _error};
    }
  }

  // ============================================================
  // 📌 افزودن نقش به کاربر
  // ============================================================
  Future<Map<String, dynamic>> addUserRole(
    String nationalCode,
    int roleId, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    _isSubmitting = true;
    _submitError = null;
    notifyListeners();

    final result = await _service.addUserRole(
      nationalCode,
      roleId,
      centerId: centerId,
      regionId: regionId,
    );

    _isSubmitting = false;

    if (result['success']) {
      // ✅ اگر نیاز به انتخاب مرکز/منطقه نبود، لیست را به‌روز کن
      if (result['need_selection'] != true) {
        await loadUsers(page: _currentPage, query: _searchQuery);
      }
      notifyListeners();
      return result;
    } else {
      _submitError = _extractErrorMessage(result['error']);
      notifyListeners();
      return result;
    }
  }

  // ============================================================
  // 📌 ذخیره نقش با مرکز/منطقه
  // ============================================================
  Future<Map<String, dynamic>> saveRoleWithCenter({
    required String mode,
    required String nationalCode,
    required int roleId,
    required int userId,
    int? selectedRegion,
    int? selectedCenter,
    int centerId = -1,
    int regionId = -1,
  }) async {
    _isSubmitting = true;
    _submitError = null;
    notifyListeners();

    final result = await _service.saveRoleWithCenter(
      mode: mode,
      nationalCode: nationalCode,
      roleId: roleId,
      userId: userId,
      selectedRegion: selectedRegion,
      selectedCenter: selectedCenter,
      centerId: centerId,
      regionId: regionId,
    );

    _isSubmitting = false;

    if (result['success']) {
      // ✅ بعد از موفقیت، لیست را به‌روز کن
      await loadUsers(page: _currentPage, query: _searchQuery);
      notifyListeners();
      return result;
    } else {
      _submitError = _extractErrorMessage(result['error']);
      notifyListeners();
      return result;
    }
  }

  // ============================================================
  // 📌 دریافت اطلاعات کاربر جاری
  // ============================================================
  Future<Map<String, dynamic>> getCurrentUser() async {
    _isLoadingList = true;
    _error = null;
    notifyListeners();

    final result = await _service.getCurrentUser();

    _isLoadingList = false;
    if (result['success']) {
      notifyListeners();
      return result;
    } else {
      _error = _extractErrorMessage(result['error']);
      notifyListeners();
      return result;
    }
  }

  // ============================================================
  // 📌 دریافت نقش‌های کاربر جاری
  // ============================================================
  Future<List<RoleModel>> getUserRoles(int userId) async {
    try {
      return await _service.getUserRoles(userId);
    } catch (e) {
      return [];
    }
  }

  // ============================================================
  // 📌 Helper برای استخراج پیام خطا
  // ============================================================
  String _extractErrorMessage(dynamic error) {
    if (error == null) return 'خطای ناشناخته';

    if (error is String) {
      // ✅ اگر خطا یک رشته بود، همان را برگردان
      if (error.isNotEmpty) return error;
      return 'خطای ناشناخته';
    }

    if (error is Map<String, dynamic>) {
      // ✅ اگر errors وجود داشت (ساختار DRF)
      if (error.containsKey('errors')) {
        final errors = error['errors'];
        if (errors is Map<String, dynamic>) {
          // اولین خطا را پیدا کن
          for (var entry in errors.entries) {
            final value = entry.value;
            if (value is List && value.isNotEmpty) {
              final msg = value.first.toString();
              if (msg.isNotEmpty) return msg;
            }
            if (value is String && value.isNotEmpty) {
              return value;
            }
          }
        }
        if (errors is List && errors.isNotEmpty) {
          final msg = errors.first.toString();
          if (msg.isNotEmpty) return msg;
        }
        if (errors is String && errors.isNotEmpty) {
          return errors;
        }
      }

      // ✅ اگر detail وجود داشت
      if (error.containsKey('detail')) {
        final msg = error['detail'].toString();
        if (msg.isNotEmpty) return msg;
      }

      // ✅ اگر message وجود داشت
      if (error.containsKey('message')) {
        final msg = error['message'].toString();
        if (msg.isNotEmpty) return msg;
      }

      // ✅ اگر error وجود داشت
      if (error.containsKey('error')) {
        final msg = error['error'].toString();
        if (msg.isNotEmpty) return msg;
      }

      // ✅ اگر فیلد خاصی خطا داشت (مثل name, email, ...)
      for (var entry in error.entries) {
        final value = entry.value;
        if (value is List && value.isNotEmpty) {
          final msg = value.first.toString();
          if (msg.isNotEmpty) return msg;
        }
        if (value is String && value.isNotEmpty) {
          return value;
        }
      }

      // اگر هیچ کدام نبود، کل Map را به String تبدیل کن
      return error.toString();
    }

    return error.toString();
  }

  // ============================================================
  // 📌 پاک کردن خطاها
  // ============================================================
  void clearError() {
    _error = null;
    _submitError = null;
    notifyListeners();
  }

  void clearSubmitError() {
    _submitError = null;
    notifyListeners();
  }

  // ============================================================
  // 📌 ریست
  // ============================================================
  void reset() {
    _users = [];
    _isLoadingList = false;
    _currentPage = 1;
    _totalPages = 1;
    _totalCount = 0;
    _searchQuery = '';
    _error = null;
    _isSubmitting = false;
    _submitError = null;
    _isCheckingNationalCode = false;
    _nationalCodeCheckResult = null;
    notifyListeners();
  }
}
