// lib/app/providers/role_provider.dart

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/role_service.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/response_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';

class RoleProvider extends ChangeNotifier {
  final RoleService _service = RoleService();

  // ============================================================
  // 🟢 وضعیت‌های لیست
  // ============================================================
  List<RoleModel> _roles = [];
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
  // 🟢 گترها
  // ============================================================
  List<RoleModel> get roles => _roles;
  bool get isLoadingList => _isLoadingList;
  int get currentPage => _currentPage;
  int get totalPages => _totalPages;
  int get totalCount => _totalCount;
  String get searchQuery => _searchQuery;
  String? get error => _error;
  bool get isSubmitting => _isSubmitting;
  String? get submitError => _submitError;

  // ============================================================
  // 📌 بارگذاری لیست نقش‌ها
  // ============================================================
  Future<void> loadRoles({
    int page = 1,
    String query = '',
    int centerId = -1,
    int regionId = -1,
  }) async {
    _isLoadingList = true;
    _error = null;
    notifyListeners();

    final result = await _service.getRoles(
      page: page,
      query: query,
      centerId: centerId,
      regionId: regionId,
    );

    if (result['success']) {
      _roles = result['results'] ?? [];
      _currentPage = result['currentPage'] ?? 1;
      _totalPages = result['totalPages'] ?? 1;
      _totalCount = result['count'] ?? 0;
      _searchQuery = query;
    } else {
      _error = result['error'] ?? 'خطا در دریافت نقش‌ها';
      _roles = [];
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
    await loadRoles(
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
    await loadRoles(
      page: 1,
      query: query,
      centerId: centerId,
      regionId: regionId,
    );
  }

  // ============================================================
  // 📌 ایجاد نقش جدید
  // ============================================================
  Future<bool> createRole(
    Map<String, dynamic> data, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    _isSubmitting = true;
    _submitError = null;
    notifyListeners();

    final result = await _service.createRole(
      data,
      centerId: centerId,
      regionId: regionId,
    );

    _isSubmitting = false;
    if (result['success']) {
      await loadRoles(
        page: _currentPage,
        query: _searchQuery,
        centerId: centerId,
        regionId: regionId,
      );
      notifyListeners();
      return true;
    } else {
      _submitError = result['error'] ?? 'خطا در ایجاد نقش';
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 ویرایش نقش
  // ============================================================
  Future<bool> updateRole(
    int id,
    Map<String, dynamic> data, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    _isSubmitting = true;
    _submitError = null;
    notifyListeners();

    final result = await _service.updateRole(
      id,
      data,
      centerId: centerId,
      regionId: regionId,
    );

    _isSubmitting = false;
    if (result['success']) {
      await loadRoles(
        page: _currentPage,
        query: _searchQuery,
        centerId: centerId,
        regionId: regionId,
      );
      notifyListeners();
      return true;
    } else {
      _submitError = result['error'] ?? 'خطا در ویرایش نقش';
      notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 حذف نقش
  // ============================================================
  Future<bool> deleteRole(
    int id, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    _isSubmitting = true;
    _submitError = null;
    notifyListeners();

    final result = await _service.deleteRole(
      id,
      centerId: centerId,
      regionId: regionId,
    );

    _isSubmitting = false;
    if (result['success']) {
      await loadRoles(
        page: _currentPage,
        query: _searchQuery,
        centerId: centerId,
        regionId: regionId,
      );
      notifyListeners();
      return true;
    } else {
      _submitError = result['error'] ?? 'خطا در حذف نقش';
      notifyListeners();
      return false;
    }
  }

  Future<RoleModel?> getRole(
    int id, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final result = await _service.getRole(
        id,
        centerId: centerId,
        regionId: regionId,
      );
      return result;
    } catch (e) {
      return null;
    }
  }

  // ============================================================
  // 📌 پاک کردن خطاها
  // ============================================================
  void clearError() {
    _error = null;
    _submitError = null;
    notifyListeners();
  }

  // ============================================================
  // 📌 ریست
  // ============================================================
  void reset() {
    _roles = [];
    _isLoadingList = false;
    _currentPage = 1;
    _totalPages = 1;
    _totalCount = 0;
    _searchQuery = '';
    _error = null;
    _isSubmitting = false;
    _submitError = null;
    notifyListeners();
  }
}
