// lib/app/providers/role_menu_access_provider.dart

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/access_service.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_menu_access_response.dart';

class RoleMenuAccessProvider extends ChangeNotifier {
  final AccessService _accessService = AccessService();

  // ========== وضعیت‌ها ==========
  List<RoleModel> _roles = [];
  RoleModel? _selectedRole;
  RoleMenuAccessResponse? _accessData;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _error;
  String? _successMessage;
  int? _currentCenterId;
  int? _currentRegionId;
  bool _isDisposed = false;

  // ========== گترها ==========
  List<RoleModel> get roles => _roles;
  RoleModel? get selectedRole => _selectedRole;
  RoleMenuAccessResponse? get accessData => _accessData;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get error => _error;
  String? get successMessage => _successMessage;

  // ============================================================
  // 📌 dispose
  // ============================================================
  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  // ============================================================
  // 📌 بارگذاری لیست نقش‌ها
  // ============================================================
  Future<void> loadRoles({required int centerId, required int regionId}) async {
    if (_isDisposed) return;

    _isLoading = true;
    _error = null;
    _currentCenterId = centerId;
    _currentRegionId = regionId;
    if (!_isDisposed) notifyListeners();

    try {
      final result = await _accessService.getRoles(
        centerId: centerId,
        regionId: regionId,
      );

      if (_isDisposed) return;

      if (result['success']) {
        _roles = result['results'] ?? [];
      } else {
        _error = result['error'];
      }
    } catch (e) {
      if (_isDisposed) return;
      _error = 'خطا در دریافت نقش‌ها';
    } finally {
      _isLoading = false;
      if (!_isDisposed) notifyListeners();
    }
  }

  // ============================================================
  // 📌 انتخاب نقش و بارگذاری دسترسی‌های آن
  // ============================================================
  Future<void> selectRole({
    required RoleModel role,
    required int centerId,
    required int regionId,
  }) async {
    if (_isDisposed) return;

    _selectedRole = role;
    _isLoading = true;
    _error = null;
    _accessData = null;
    _currentCenterId = centerId;
    _currentRegionId = regionId;
    if (!_isDisposed) notifyListeners();

    try {
      int finalCenterId = centerId;
      int finalRegionId = regionId;

      if (role.setCenter) {
        if (centerId == -1 && regionId == 0) {
          finalCenterId = -1;
          finalRegionId = 0;
        } else if (centerId == -1 && regionId > 0) {
          finalCenterId = -1;
          finalRegionId = regionId;
        } else if (centerId > 0 && regionId == -1) {
          finalCenterId = centerId;
          finalRegionId = -1;
        } else {
          if (regionId == -1) {
            finalRegionId = 0;
          }
        }
      }

      debugPrint('📤 انتخاب نقش: ${role.name} (setCenter: ${role.setCenter})');
      debugPrint('📤 centerId: $finalCenterId, regionId: $finalRegionId');

      final result = await _accessService.getRoleMenuAccess(
        roleId: role.id,
        centerId: finalCenterId,
        regionId: finalRegionId,
      );

      if (_isDisposed) return;

      if (result['success']) {
        _accessData = RoleMenuAccessResponse.fromJson(result['data']);
        debugPrint('✅ داده‌های دسترسی دریافت شد: ${_accessData?.listType}');
        debugPrint('✅ تعداد کارت‌ها: ${_accessData?.cardMenus?.length ?? 0}');
        debugPrint('✅ تعداد منوهای تخت: ${_accessData?.flatMenus.length ?? 0}');
        debugPrint('✅ تعداد آیتم‌ها: ${_accessData?.items.length ?? 0}');
      } else {
        _error = result['error'];
      }
    } catch (e) {
      if (_isDisposed) return;
      _error = 'خطا در بارگذاری دسترسی‌ها: ${e.toString()}';
      debugPrint('❌ خطا: $e');
    } finally {
      _isLoading = false;
      if (!_isDisposed) notifyListeners();
    }
  }

  // ============================================================
  // 📌 تغییر وضعیت انتخاب یک کارت (فقط برای همکارها)
  // ============================================================
  void toggleCardSelection(int cardId) {
    if (_isDisposed || _accessData == null) return;

    final index = _accessData!.items.indexWhere((i) => i.id == cardId);
    if (index == -1) return;

    final item = _accessData!.items[index];
    final newItem = AccessItem(
      id: item.id,
      name: item.name,
      logo: item.logo,
      selected: !item.selected,
    );
    final newItems = List<AccessItem>.from(_accessData!.items);
    newItems[index] = newItem;

    _accessData = RoleMenuAccessResponse(
      listType: _accessData!.listType,
      items: newItems,
      flatMenus: _accessData!.flatMenus,
      cardMenus: _accessData!.cardMenus,
      centerSelectedMap: _accessData!.centerSelectedMap,
      regionKey: _accessData!.regionKey,
      selectedRole: _accessData!.selectedRole,
      menuId: _accessData!.menuId,
      actions: _accessData!.actions,
    );
    if (!_isDisposed) notifyListeners();
  }

  // ============================================================
  // 📌 انتخاب/لغو همه کارت‌ها
  // ============================================================
  void selectAllCards(bool select) {
    if (_isDisposed || _accessData == null) return;

    final newItems = _accessData!.items.map((item) {
      return AccessItem(
        id: item.id,
        name: item.name,
        logo: item.logo,
        selected: select,
      );
    }).toList();

    _accessData = RoleMenuAccessResponse(
      listType: _accessData!.listType,
      items: newItems,
      flatMenus: _accessData!.flatMenus,
      cardMenus: _accessData!.cardMenus,
      centerSelectedMap: _accessData!.centerSelectedMap,
      regionKey: _accessData!.regionKey,
      selectedRole: _accessData!.selectedRole,
      menuId: _accessData!.menuId,
      actions: _accessData!.actions,
    );
    if (!_isDisposed) notifyListeners();
  }


  void toggleActionAllowed({
    required int actionId,
    required bool value,
  }) {
    if (_isDisposed || _accessData == null) return;
    // Same AccessAction may nest under multiple menus (shared code hash).
    var touched = false;
    for (final a in _accessData!.actions) {
      if (a.menuId == actionId) {
        a.canView = value;
        touched = true;
      }
    }
    if (!touched) return;
    if (!_isDisposed) notifyListeners();
  }

  // ============================================================
  // 📌 تغییر وضعیت چک‌باکس منو در حالت جدول ساده
  // ============================================================
  void toggleFlatMenuPermission({
    required int menuId,
    required String permission,
    required bool value,
  }) {
    if (_isDisposed || _accessData == null) return;

    final index = _accessData!.flatMenus.indexWhere((m) => m.menuId == menuId);
    if (index == -1) return;

    final menu = _accessData!.flatMenus[index];
    switch (permission) {
      case 'view':
        menu.canView = value;
        break;
      case 'add':
        menu.canAdd = value;
        break;
      case 'edit':
        menu.canEdit = value;
        break;
      case 'delete':
        menu.canDelete = value;
        break;
    }
    if (!_isDisposed) notifyListeners();
  }

  // ============================================================
  // 📌 تغییر وضعیت چک‌باکس منو در حالت کارت
  // ============================================================
  void toggleCardMenuPermission({
    required int cardId,
    required int menuId,
    required String permission,
    required bool value,
  }) {
    if (_isDisposed || _accessData?.cardMenus == null) return;

    final menus = _accessData!.cardMenus![cardId];
    if (menus == null) return;

    final index = menus.indexWhere((m) => m.menuId == menuId);
    if (index == -1) return;

    final menu = menus[index];
    switch (permission) {
      case 'view':
        menu.canView = value;
        break;
      case 'add':
        menu.canAdd = value;
        break;
      case 'edit':
        menu.canEdit = value;
        break;
      case 'delete':
        menu.canDelete = value;
        break;
    }
    if (!_isDisposed) notifyListeners();
  }

  // ============================================================
  // 📌 انتخاب/لغو همه دسترسی‌های یک کارت
  // ============================================================
  void toggleAllPermissionsInCard(int cardId, bool value) {
    if (_isDisposed || _accessData?.cardMenus == null) return;

    final menus = _accessData!.cardMenus![cardId];
    if (menus == null) return;

    for (var menu in menus) {
      menu.canView = value;
      menu.canAdd = value;
      menu.canEdit = value;
      menu.canDelete = value;
    }
    if (!_isDisposed) notifyListeners();
  }

  // ============================================================
  // 📌 انتخاب/لغو همه دسترسی‌های یک ستون در جدول ساده
  // ============================================================
  void toggleAllFlatPermissions(String permission, bool value) {
    if (_isDisposed || _accessData == null) return;

    for (var menu in _accessData!.flatMenus) {
      switch (permission) {
        case 'view':
          menu.canView = value;
          break;
        case 'add':
          menu.canAdd = value;
          break;
        case 'edit':
          menu.canEdit = value;
          break;
        case 'delete':
          menu.canDelete = value;
          break;
      }
    }
    if (!_isDisposed) notifyListeners();
  }

  // ============================================================
  // 📌 بازنشانی همه دسترسی‌ها
  // ============================================================
  void resetAllPermissions() {
    if (_isDisposed || _accessData == null) return;

    for (var menu in _accessData!.flatMenus) {
      menu.canView = false;
      menu.canAdd = false;
      menu.canEdit = false;
      menu.canDelete = false;
    }

    if (_accessData!.cardMenus != null) {
      for (var menus in _accessData!.cardMenus!.values) {
        for (var menu in menus) {
          menu.canView = false;
          menu.canAdd = false;
          menu.canEdit = false;
          menu.canDelete = false;
        }
      }
    }

    for (final action in _accessData!.actions) {
      action.canView = false;
    }

    if (!_isDisposed) notifyListeners();
  }

  // ============================================================
  // 📌 ساخت payload برای ذخیره‌سازی
  // ============================================================
  Map<String, dynamic> _buildPayload() {
    final payload = <String, dynamic>{};

    if (_accessData!.listType == 'menus') {
      for (var menu in _accessData!.flatMenus) {
        final menuId = menu.menuId;
        if (menu.canView) payload['perm_view_$menuId'] = 'on';
        if (menu.canAdd) payload['perm_add_$menuId'] = 'on';
        if (menu.canEdit) payload['perm_edit_$menuId'] = 'on';
        if (menu.canDelete) payload['perm_delete_$menuId'] = 'on';
      }
    } else {
      if (_accessData!.cardMenus != null) {
        for (var entry in _accessData!.cardMenus!.entries) {
          final cardId = entry.key;
          for (var menu in entry.value) {
            final menuId = menu.menuId;
            final baseKey = '${menuId}_$cardId';
            if (menu.canView) payload['perm_view_$baseKey'] = 'on';
            if (menu.canAdd) payload['perm_add_$baseKey'] = 'on';
            if (menu.canEdit) payload['perm_edit_$baseKey'] = 'on';
            if (menu.canDelete) payload['perm_delete_$baseKey'] = 'on';
          }
        }
      }

      final selectedIds = _accessData!.items
          .where((i) => i.selected)
          .map((i) => i.id)
          .toList();
      if (selectedIds.isNotEmpty) {
        payload['selected_items'] = selectedIds.join(',');
      }
    }

    return payload;
  }

  // ============================================================
  // ✅ 📌 بارگذاری دسترسی‌های یک نقش با roleId (بدون سلکت‌باکس)
  // ============================================================
  Future<void> loadRoleAccessDetail({
    required int roleId,
    required int centerId,
    required int regionId,
  }) async {
    if (_isDisposed) return;

    _isLoading = true;
    _error = null;
    _accessData = null;
    _currentCenterId = centerId;
    _currentRegionId = regionId;
    if (!_isDisposed) notifyListeners();

    try {
      final result = await _accessService.getRoleAccessDetail(
        roleId: roleId,
        centerId: centerId,
        regionId: regionId,
      );

      if (_isDisposed) return;

      if (result['success']) {
        final data = result['data'];

        // دریافت selected_role از دیتا
        if (data['selected_role'] != null) {
          _selectedRole = RoleModel.fromJson(data['selected_role']);
        } else {
          // اگر selected_role در دیتا نبود، یک RoleModel ساده بساز
          _selectedRole = RoleModel(
            id: roleId,
            name: 'نقش $roleId',
            code: '',
            isActive: true,
            centerId: centerId,
            regionId: regionId,
            setCenter: false,
            createdAt: DateTime.now(),
          );
        }

        _accessData = RoleMenuAccessResponse.fromJson(data);
        debugPrint('✅ داده‌های دسترسی دریافت شد: ${_accessData?.listType}');
        debugPrint('✅ تعداد کارت‌ها: ${_accessData?.cardMenus?.length ?? 0}');
        debugPrint('✅ تعداد منوهای تخت: ${_accessData?.flatMenus.length ?? 0}');
        debugPrint('✅ تعداد آیتم‌ها: ${_accessData?.items.length ?? 0}');
      } else {
        _error = result['error'];
      }
    } catch (e) {
      if (_isDisposed) return;
      _error = 'خطا در بارگذاری دسترسی‌ها: ${e.toString()}';
      debugPrint('❌ خطا: $e');
    } finally {
      _isLoading = false;
      if (!_isDisposed) notifyListeners();
    }
  }

  // ============================================================
  // ✅ 📌 ذخیره دسترسی‌های نقش با roleId (بدون سلکت‌باکس)
  // ============================================================
  Future<bool> saveRoleAccessDetail({
    required int roleId,
    required int centerId,
    required int regionId,
  }) async {
    if (_isDisposed) return false;

    if (_selectedRole == null || _accessData == null) {
      _error = 'نقش یا داده‌های دسترسی موجود نیست.';
      if (!_isDisposed) notifyListeners();
      return false;
    }

    _isSaving = true;
    _error = null;
    _successMessage = null;
    if (!_isDisposed) notifyListeners();

    try {
      final payload = _buildPayload();

      int finalCenterId = centerId;
      int finalRegionId = regionId;

      if (_selectedRole!.setCenter && finalRegionId == -1) {
        if (finalCenterId == -1) {
          finalRegionId = 0;
        }
      }

      debugPrint('📤 ارسال payload: $payload');
      debugPrint('📤 roleId: $roleId');
      debugPrint('📤 centerId: $finalCenterId, regionId: $finalRegionId');

      final result = await _accessService.saveRoleAccessDetail(
        roleId: roleId,
        payload: payload,
        centerId: finalCenterId,
        regionId: finalRegionId,
      );

      if (_isDisposed) return false;

      if (result['success'] && _accessData!.actions.isNotEmpty) {
        // Deduplicate by action code (multi-menu nesting of the same grant).
        final byCode = <String, bool>{};
        for (final a in _accessData!.actions) {
          byCode[a.url] = a.canView;
        }
        final actionPayload = byCode.entries
            .map((e) => {'code': e.key, 'allowed': e.value})
            .toList();
        final actionResult = await _accessService.saveRoleActionsBulk(
          roleId: roleId,
          actions: actionPayload,
          centerId: finalCenterId,
          regionId: finalRegionId,
        );
        if (_isDisposed) return false;
        if (actionResult['success'] != true) {
          _isSaving = false;
          _error = actionResult['error']?.toString() ?? 'خطا در ذخیره اکشن‌ها';
          if (!_isDisposed) notifyListeners();
          return false;
        }
      }

      _isSaving = false;

      if (result['success']) {
        _successMessage = result['message'];
        if (!_isDisposed) notifyListeners();
        return true;
      } else {
        _error = result['error'];
        if (!_isDisposed) notifyListeners();
        return false;
      }
    } catch (e) {
      if (_isDisposed) return false;
      _isSaving = false;
      _error = 'خطا در ذخیره‌سازی: ${e.toString()}';
      if (!_isDisposed) notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 ذخیره دسترسی‌ها در سرور
  // ============================================================
  Future<bool> saveAccess({
    required int centerId,
    required int regionId,
  }) async {
    if (_isDisposed) return false;

    if (_selectedRole == null || _accessData == null) {
      _error = 'نقش یا داده‌های دسترسی موجود نیست.';
      if (!_isDisposed) notifyListeners();
      return false;
    }

    _isSaving = true;
    _error = null;
    _successMessage = null;
    if (!_isDisposed) notifyListeners();

    try {
      final payload = _buildPayload();

      int finalCenterId = centerId;
      int finalRegionId = regionId;

      if (_selectedRole!.setCenter && finalRegionId == -1) {
        if (finalCenterId == -1) {
          finalRegionId = 0;
        }
      }

      debugPrint('📤 ارسال payload: $payload');
      debugPrint('📤 roleId: ${_selectedRole!.id}');
      debugPrint('📤 centerId: $finalCenterId, regionId: $finalRegionId');

      final result = await _accessService.saveRoleMenuAccess(
        roleId: _selectedRole!.id,
        payload: payload,
        centerId: finalCenterId,
        regionId: finalRegionId,
      );

      if (_isDisposed) return false;

      if (result['success'] && _accessData!.actions.isNotEmpty) {
        final byCode = <String, bool>{};
        for (final a in _accessData!.actions) {
          byCode[a.url] = a.canView;
        }
        final actionPayload = byCode.entries
            .map((e) => {'code': e.key, 'allowed': e.value})
            .toList();
        final actionResult = await _accessService.saveRoleActionsBulk(
          roleId: _selectedRole!.id,
          actions: actionPayload,
          centerId: finalCenterId,
          regionId: finalRegionId,
        );
        if (_isDisposed) return false;
        if (actionResult['success'] != true) {
          _isSaving = false;
          _error = actionResult['error']?.toString() ?? 'خطا در ذخیره اکشن‌ها';
          if (!_isDisposed) notifyListeners();
          return false;
        }
      }

      _isSaving = false;

      if (result['success']) {
        _successMessage = result['message'];
        if (!_isDisposed) notifyListeners();
        return true;
      } else {
        _error = result['error'];
        if (!_isDisposed) notifyListeners();
        return false;
      }
    } catch (e) {
      if (_isDisposed) return false;
      _isSaving = false;
      _error = 'خطا در ذخیره‌سازی: ${e.toString()}';
      if (!_isDisposed) notifyListeners();
      return false;
    }
  }

  // ============================================================
  // 📌 پاک کردن پیغام‌ها
  // ============================================================
  void clearMessages() {
    if (_isDisposed) return;
    _error = null;
    _successMessage = null;
    if (!_isDisposed) notifyListeners();
  }

  // ============================================================
  // 📌 ریست کامل (بدون notifyListeners)
  // ============================================================
  void reset() {
    _roles = [];
    _selectedRole = null;
    _accessData = null;
    _isLoading = false;
    _isSaving = false;
    _error = null;
    _successMessage = null;
    _currentCenterId = null;
    _currentRegionId = null;
    // ✅ notifyListeners صدا نمی‌زنیم چون صفحه دیگه وجود نداره
  }

  // ============================================================
  // 📌 ریست کامل (بدون notifyListeners) - برای مواقعی که صفحه بسته شده
  // ============================================================
  void resetSilent() {
    _roles = [];
    _selectedRole = null;
    _accessData = null;
    _isLoading = false;
    _isSaving = false;
    _error = null;
    _successMessage = null;
    _currentCenterId = null;
    _currentRegionId = null;
    // ✅ notifyListeners صدا نمی‌زنیم
  }

  // ============================================================
  // 📌 ریست کامل (با notifyListeners) - برای زمانی که صفحه هست
  // ============================================================
  void resetWithNotify() {
    if (_isDisposed) return;
    _roles = [];
    _selectedRole = null;
    _accessData = null;
    _isLoading = false;
    _isSaving = false;
    _error = null;
    _successMessage = null;
    _currentCenterId = null;
    _currentRegionId = null;
    if (!_isDisposed) notifyListeners();
  }

  // ============================================================
  // 📌 متدهای کمکی برای UI
  // ============================================================

  bool get isColleague => _selectedRole?.setCenter ?? false;
  bool get isCardMode => _accessData?.listType != 'menus';
  bool get isGlobalMode => _currentCenterId == -1 && _currentRegionId == 0;
  bool get isRegionMode =>
      _currentCenterId == -1 && (_currentRegionId ?? 0) > 0;
  bool get isCenterMode => (_currentCenterId ?? -1) > 0;

  List<AccessItem> get cardItems => _accessData?.items ?? [];
  List<MenuPermissionItem>? getCardMenus(int cardId) {
    return _accessData?.cardMenus?[cardId];
  }

  List<MenuPermissionItem> get flatMenus => _accessData?.flatMenus ?? [];

  bool isCardSelected(int cardId) {
    return _accessData?.items.any((i) => i.id == cardId && i.selected) ?? false;
  }

  int get selectedCardsCount {
    return _accessData?.items.where((i) => i.selected).length ?? 0;
  }

  int get totalCardsCount {
    return _accessData?.items.length ?? 0;
  }

  bool get areAllCardsSelected {
    if (_accessData == null || _accessData!.items.isEmpty) return false;
    return _accessData!.items.every((i) => i.selected);
  }

  String get listTypeLabel {
    switch (_accessData?.listType) {
      case 'regions':
        return 'موسسه';
      case 'centers':
        return 'مرکز';
      default:
        return 'منو';
    }
  }

  String get listTypePluralLabel {
    switch (_accessData?.listType) {
      case 'regions':
        return 'موسسه‌ها';
      case 'centers':
        return 'مراکز';
      default:
        return 'منوها';
    }
  }
}
