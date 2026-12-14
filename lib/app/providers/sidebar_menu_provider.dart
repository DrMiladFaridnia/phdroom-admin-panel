// lib/app/providers/sidebar_menu_provider.dart

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/build_safe_notify.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/taban_nav.dart';
import 'package:smart_admin_app/shared/routing/menu_guard.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/menu_service.dart';
import 'package:smart_admin_app/shared/_host/app/models/sidebar_menu_model.dart';

class SidebarMenuProvider extends ChangeNotifier {
  final MenuService _menuService = MenuService();

  SidebarMenuResponse? _response;
  bool _isLoading = false;
  String? _error;

  int? _lastCenterId;
  int? _lastRegionId;
  bool? _lastIsCustomer;

  /// اگر حین یک درخواست در پرواز، دامنهٔ دیگری خواسته شد، بعد از اتمام
  /// همان دامنهٔ تازه‌تر را یک‌بار دیگر می‌خوانیم (شل + drawer همزمان صدا می‌زنند).
  int? _pendingCenterId;
  int? _pendingRegionId;
  bool? _pendingIsCustomer;
  bool _pendingForce = false;

  SidebarMenuResponse? get response => _response;
  List<SidebarGroup> get menus => _response?.menus ?? [];
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// دامنهٔ درختِ فعلی. وقتی پاسخی نرسیده (بار اول، یا خطای شبکه/توکن)
  /// همین getterها ‎-1‎ برمی‌گردانند؛ مصرف‌کننده نباید آن را «دامنهٔ متفاوت»
  /// با CenterProvider بسنجد — ‎-1‎ یعنی «داده‌ای نیست»، نه «دامنه عوض شده».
  /// (تازه‌سازیِ دامنه در شل با دامنهٔ درخواست‌شدهٔ خودش سنجیده می‌شود.)
  int get currentCenterId => _response?.currentCenterId ?? _lastCenterId ?? -1;
  int get currentRegionId => _response?.currentRegionId ?? _lastRegionId ?? -1;

  /// [force] = تازه‌سازی اجباری همان اسکوپ (ورود به خدمات، ثبت فرم، تکمیل
  /// مرحلهٔ گردش‌کار). بدونِ آن، درختِ کش‌شده تا ری‌استارتِ اپ دقیقاً همان
  /// مرحلهٔ اول را نشان می‌داد — و «خدمات اصلی»/تبِ سومِ فوتر ثابت می‌ماند.
  /// در force درختِ کهنه پاک نمی‌شود؛ پاسخِ تازه بی‌صدا جایش می‌نشیند.
  Future<void> loadMenus({
    required int centerId,
    required int regionId,
    bool customerScope = false,
    bool force = false,
  }) async {
    final _alreadyAttempted =
        _lastCenterId == centerId &&
        _lastRegionId == regionId &&
        _lastIsCustomer == customerScope;
    // فقط پاسخ موفق را کش کن. اگر فقط error مانده (مثلاً API لحظه‌ای
    // قطع بوده)، دوباره تلاش کن — وگرنه بعد از برگشتن سرور سایدبار
    // تا ابد خالی می‌ماند.
    final _hasSuccessForThisAttempt = _response != null;
    if (_alreadyAttempted && _hasSuccessForThisAttempt && !force) {
      return;
    }
    // یک درخواست هم‌زمان کافی است؛ اگر دامنه فرق کرد، بعد از اتمام صف کن.
    if (_isLoading) {
      _pendingCenterId = centerId;
      _pendingRegionId = regionId;
      _pendingIsCustomer = customerScope;
      _pendingForce = force || _pendingForce;
      debugPrint(
        '⏳ SidebarMenuProvider.loadMenus: queued centerId=$centerId, regionId=$regionId',
      );
      return;
    }

    debugPrint(
      '🔵 SidebarMenuProvider.loadMenus: centerId=$centerId, regionId=$regionId, customerScope=$customerScope, force=$force',
    );

    _isLoading = true;
    _error = null;
    // response قبلی رو پاک کن تا UI منوهای قدیمی رو نشون نده — اما در
    // force نگه‌دار تا مرحلهٔ فعلیِ کاربر وسط رفرش غیب نشود.
    if (!force) _response = null;
    notifyListeners();

    final result = customerScope
        ? await _menuService.getCustomerSidebarMenus(
            centerId: centerId,
            regionId: regionId,
          )
        : await _menuService.getSidebarMenus(
            centerId: centerId,
            regionId: regionId,
          );

    var menusChanged = false;
    if (result['success'] == true) {
      debugPrint('✅ SidebarMenuProvider.loadMenus: success');
      var parsed = SidebarMenuResponse.fromJson({
        'menus': result['menus'],
        'current_center_id': result['current_center_id'] ?? centerId,
        'current_region_id': result['current_region_id'] ?? regionId,
      });
      // Prefer API-promoted center (sole-center region e.g. تابان region=34
      // → center=46) over the request ids. Requesting center_id=-1 used to
      // run stripTabanDedicatedMenus and wipe every Taban leaf while the
      // brand still said «مرکز فعال: تابان».
      final apiCenterId = parsed.currentCenterId;
      final apiRegionId = parsed.currentRegionId;
      final responseIsTaban = !customerScope &&
          (isTabanCenter(centerId) ||
              isTabanCenter(apiCenterId) ||
              parsed.menus.any((g) {
                final cid =
                    g.centerId ?? (g.center?['id'] as num?)?.toInt();
                return g.isCenter && isTabanCenter(cid);
              }));
      final effectiveCenterId =
          responseIsTaban ? kTabanCenterId : centerId;
      final effectiveRegionId = responseIsTaban
          ? (apiRegionId > 0
              ? apiRegionId
              : (regionId > 0 ? regionId : kTabanRegionId))
          : regionId;
      if (responseIsTaban) {
        parsed = scopeTabanSidebar(
          SidebarMenuResponse(
            menus: parsed.menus,
            currentCenterId: kTabanCenterId,
            currentRegionId: effectiveRegionId,
          ),
        );
      } else if (!customerScope) {
        parsed = stripTabanDedicatedMenus(
          SidebarMenuResponse(
            menus: parsed.menus,
            currentCenterId: effectiveCenterId,
            currentRegionId: effectiveRegionId,
          ),
        );
      }
      _response = parsed;
      _lastCenterId = effectiveCenterId;
      _lastRegionId = effectiveRegionId;
      _lastIsCustomer = customerScope;
      _error = null;
      menusChanged = true;
    } else {
      final rawError = result['error'];
      String errorMessage = 'خطا در دریافت منوها';

      if (rawError is String) {
        errorMessage = rawError;
      } else if (rawError is Map) {
        errorMessage =
            rawError['message']?.toString() ??
            rawError['detail']?.toString() ??
            'خطا در دریافت منوها';
      }

      debugPrint('❌ SidebarMenuProvider.loadMenus: error - $errorMessage');
      // در force اگر درختی از قبل داریم، شکستِ شبکه نباید مرحلهٔ فعلی
      // را خالی کند — همان درختِ آخر می‌ماند و خطا گزارش نمی‌شود.
      _error = (_response != null) ? null : errorMessage;
      if (_response == null) {
        _lastCenterId = centerId;
        _lastRegionId = regionId;
        _lastIsCustomer = customerScope;
      }
    }

    _isLoading = false;
    notifyListeners();
    if (menusChanged) _pokeRouter();

    final pendingC = _pendingCenterId;
    final pendingR = _pendingRegionId;
    final pendingCust = _pendingIsCustomer;
    final pendingForce = _pendingForce;
    _pendingCenterId = null;
    _pendingRegionId = null;
    _pendingIsCustomer = null;
    _pendingForce = false;
    if (pendingC != null &&
        pendingR != null &&
        pendingCust != null &&
        (pendingC != centerId ||
            pendingR != regionId ||
            pendingCust != customerScope ||
            pendingForce)) {
      // ignore: unawaited_futures
      loadMenus(
        centerId: pendingC,
        regionId: pendingR,
        customerScope: pendingCust,
        force: pendingForce,
      );
    }
  }

  /// دوباره‌خوانی همان اسکوپِ آخر (نه اسکوپ ادمین!) — قبلاً customerScope
  /// گم می‌شد و منوی اشتباه برمی‌گرداند.
  void reload({int? centerId, int? regionId}) {
    final c = centerId ?? _lastCenterId;
    final r = regionId ?? _lastRegionId;
    final cust = _lastIsCustomer ?? false;
    if (c == null || r == null) return;
    debugPrint(
      '🔵 SidebarMenuProvider.reload: centerId=$c, regionId=$r, customerScope=$cust',
    );
    _response = null;
    _error = null;
    _lastCenterId = null;
    _lastRegionId = null;
    _lastIsCustomer = null;
    loadMenus(centerId: c, regionId: r, customerScope: cust);
  }

  void reset() {
    debugPrint('🔵 SidebarMenuProvider.reset: resetting all values');
    _response = null;
    _isLoading = false;
    _error = null;
    _lastCenterId = null;
    _lastRegionId = null;
    _lastIsCustomer = null;
    notifyListeners();
    _pokeRouter();
  }

  /// روتر فقط وقتی فهرست منو واقعاً عوض شده poke می‌شود — نه روی
  /// togglingِ `_isLoading` که دو بار redirect + print می‌ساخت.
  @override
  void notifyListeners() {
    notifySafely(() => super.notifyListeners());
  }

  void _pokeRouter() => MenuGuardPulse.instance.poke();
}
