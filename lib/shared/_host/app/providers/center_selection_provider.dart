// lib/app/providers/center_selection_provider.dart

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/cloud_service.dart';
import 'package:smart_admin_app/shared/_host/app/models/selection_option.dart';

class CenterSelectionProvider extends ChangeNotifier {
  final CloudService _cloudService = CloudService();

  List<SelectionOption> _options = [];
  SelectionOption? _selectedOption;
  bool _isLoading = false;
  bool _hasMultiple = false;
  String? _error;
  bool _isInitialized = false;

  // ============================================================
  //  Getters
  // ============================================================
  List<SelectionOption> get options => _options;
  SelectionOption? get selectedOption => _selectedOption;
  bool get isLoading => _isLoading;
  bool get hasMultiple => _hasMultiple;
  String? get error => _error;
  bool get isInitialized => _isInitialized;

  // ============================================================
  //  بارگذاری گزینه‌ها
  // ============================================================
  Future<void>? _loading;

  Future<void> loadOptions({
    required int currentCenterId,
    required int currentRegionId,
  }) {
    return _loading ??= _performLoad(
      currentCenterId: currentCenterId,
      currentRegionId: currentRegionId,
    ).whenComplete(() => _loading = null);
  }

  Future<void> _performLoad({
    required int currentCenterId,
    required int currentRegionId,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _cloudService.getCenterOptions();

      if (result['success']) {
        final rawOptions = result['options'] as List<Map<String, dynamic>>;

        _options = rawOptions.map((item) {
          return SelectionOption(
            id: item['id'] ?? 0,
            regionId: item['region_id'] ?? 0,
            centerId: item['center_id'] ?? -1,
            title: item['title'] ?? '',
            type: item['type'] ?? '',
            primaryColor: item['primary_color'],
            role: item['role'],
            logoUrl: item['logo_url']?.toString() ?? item['logo']?.toString(),
          );
        }).toList();

        _hasMultiple = _options.length > 1;
        _isInitialized = true;

        if (_options.isNotEmpty) {
          _selectedOption = _findOptionByCenterAndRegion(
            centerId: currentCenterId,
            regionId: currentRegionId,
          );
          // Never fall back to options.first — that made the badge say «تابان»
          // while CenterProvider stayed on مدیریت کل (-1,0) and calendar failed.
        }

        _error = null;
      } else {
        _error = result['error'] ?? 'خطا در دریافت اطلاعات';
        _options = [];
        _hasMultiple = false;
      }
    } catch (e) {
      _error = e.toString();
      _options = [];
      _hasMultiple = false;
    } finally {
      _isLoading = false;
      _isInitialized = true;
      notifyListeners();
    }
  }

  // ============================================================
  //  انتخاب گزینه
  // ============================================================
  Future<Map<String, dynamic>> selectOption({
    required SelectionOption option,
    String? nextUrl,
    required int centerId,
    required int regionId,
  }) async {
    if (_isLoading) {
      return {'success': false, 'error': 'در حال بارگذاری...'};
    }

    _isLoading = true;
    notifyListeners();

    try {
      final result = await _cloudService.setCenter(
        centerId: centerId,
        regionId: regionId,
        nextUrl: nextUrl ?? '/dashboard',
      );

      if (result['success']) {
        _selectedOption = option;
        _isLoading = false;
        notifyListeners();

        return {
          'success': true,
          'token': result['token'],
          'redirect_url': result['redirect_url'],
        };
      } else {
        _isLoading = false;
        notifyListeners();
        return {
          'success': false,
          'error': result['error'] ?? 'خطا در تنظیم مرکز',
        };
      }
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  //  متدهای کمکی
  // ============================================================

  SelectionOption? _findOptionByCenterAndRegion({
    required int centerId,
    required int regionId,
  }) {
    try {
      return _options.firstWhere((option) {
        if (centerId == -1 && regionId == 0) {
          return option.isGlobal;
        } else if (centerId == -1 && regionId > 0) {
          return option.isRegion && option.regionId == regionId;
        } else if (centerId > 0) {
          // region ممکن است واقعی (>0) یا -1 باشد؛ فقط مرکز را تطبیق بده.
          return option.isCenter && option.centerId == centerId;
        }
        return false;
      });
    } catch (_) {
      return null;
    }
  }

  // ============================================================
  //  ✅ Reset - برای لاگ‌اوت
  // ============================================================
  void reset() {
    debugPrint('🔵 CenterSelectionProvider.reset: resetting all values');
    _options = [];
    _selectedOption = null;
    _isLoading = false;
    _hasMultiple = false;
    _error = null;
    _isInitialized = false;
    notifyListeners();
  }

  // ============================================================
  //  Cleanup
  // ============================================================
  @override
  void dispose() {
    _options.clear();
    _selectedOption = null;
    super.dispose();
  }
}
