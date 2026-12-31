// lib/app/providers/brand_provider.dart
//
// هویت نمایشی اپ (نام + لوگو) بر اساس مرکز/منطقهٔ فعال.
// روی وب عنوان تب و فاویکون را هم به‌روز می‌کند.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/web_brand_chrome.dart';
import 'package:smart_admin_app/shared/_host/app/models/center_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/region_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/sidebar_menu_model.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/cloud_service.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/sidebar_menu_provider.dart';

class BrandProvider extends ChangeNotifier {
  BrandProvider({CloudService? cloudService})
      : _cloud = cloudService ?? CloudService();

  final CloudService _cloud;

  String _name = AppConfig.appName;
  String? _logoUrl;
  String? _primaryColor;
  int _centerId = -1;
  int _regionId = -1;
  String _source = 'default';
  bool _loadingPublic = false;

  String get name => _name;
  String get browserTitle => resolveBrowserTabTitle(
        host: kIsWeb ? Uri.base.host : '',
        brandName: _name,
      );
  String? get logoUrl => _logoUrl;
  String? get primaryColor => _primaryColor;
  int get centerId => _centerId;
  int get regionId => _regionId;
  String get source => _source;
  bool get isLoadingPublic => _loadingPublic;

  /// آیا لوگو از شبکه است (نه asset پیش‌فرض)؟
  bool get hasNetworkLogo {
    final u = (_logoUrl ?? '').trim();
    return u.startsWith('http://') || u.startsWith('https://');
  }

  /// مسیر نمایش لوگو در ویجت‌ها: URL شبکه یا asset پیش‌فرض.
  String get displayLogoPath {
    if (hasNetworkLogo) return _logoUrl!.trim();
    if (_source == 'global') return AppConfig.globalInstituteMark;
    return AppConfig.appIcon;
  }

  /// بارگذاری برند عمومی از دامنهٔ میزبان / query (صفحهٔ ورود قبل از لاگین).
  Future<void> loadPublicBrand() async {
    if (_loadingPublic) return;
    _loadingPublic = true;
    try {
      int? centerId;
      int? regionId;
      String? host;
      if (kIsWeb) {
        final uri = Uri.base;
        centerId = int.tryParse(uri.queryParameters['center_id'] ?? '');
        regionId = int.tryParse(uri.queryParameters['region_id'] ?? '');
        host = uri.queryParameters['brand_host'] ??
            uri.queryParameters['host'] ??
            uri.host;
      }
      final result = await _cloud.fetchPublicBranding(
        host: host,
        centerId: centerId,
        regionId: regionId,
      );
      if (result['success'] == true) {
        applyBrand(
          name: (result['name'] as String?)?.trim().isNotEmpty == true
              ? result['name'] as String
              : AppConfig.appName,
          logoUrl: result['logo_url'] as String?,
          primaryColor: result['primary_color'] as String?,
          centerId: result['center_id'] as int? ?? -1,
          regionId: result['region_id'] as int? ?? -1,
          source: (result['type'] as String?) ?? 'public',
        );
      } else {
        applyDefault();
      }
    } catch (e) {
      debugPrint('⚠️ BrandProvider.loadPublicBrand: $e');
      applyDefault();
    } finally {
      _loadingPublic = false;
    }
  }

  /// هم‌تراز کردن با دامنهٔ نشست (منو / CenterProvider).
  void syncFromScope({
    required SidebarMenuProvider sidebar,
    required CenterProvider center,
  }) {
    final menus = sidebar.menus;
    if (menus.isNotEmpty) {
      applyFromSidebarGroup(menus.first);
      return;
    }

    final c = center.currentCenter;
    final r = center.currentRegion;
    if (center.centerId > 0 && c != null) {
      applyFromCenter(c);
      return;
    }
    if (center.centerId == -1 && center.regionId > 0 && r != null) {
      applyFromRegion(r);
      return;
    }
    if (center.isGlobalScope) {
      applyGlobal();
      return;
    }
    // دامنهٔ قطعی نیست — برند عمومی/پیش‌فرض را نگه دار.
  }

  void applyFromSidebarGroup(SidebarGroup group) {
    if (group.isGlobal) {
      applyGlobal();
      return;
    }
    if (group.isRegion) {
      applyBrand(
        name: (group.name ?? '').trim().isEmpty ? 'موسسه' : group.name!.trim(),
        logoUrl: MediaUrl.resolve(group.logo),
        centerId: -1,
        regionId: group.regionId ?? -1,
        source: 'region',
      );
      return;
    }
    if (group.isCenter) {
      final map = group.center ?? const <String, dynamic>{};
      final name = (map['name'] as String?)?.trim();
      final logo = map['logo_url']?.toString() ?? map['logo']?.toString();
      applyBrand(
        name: (name == null || name.isEmpty) ? 'مرکز' : name,
        logoUrl: MediaUrl.resolve(logo),
        centerId: group.centerId ??
            int.tryParse('${map['id'] ?? ''}') ??
            -1,
        regionId: group.regionId ?? -1,
        source: 'center',
      );
    }
  }

  void applyFromCenter(CenterModel center) {
    applyBrand(
      name: center.name.trim().isEmpty ? 'مرکز' : center.name.trim(),
      logoUrl: MediaUrl.resolve(center.bestLogoUrl),
      primaryColor: center.primaryColor,
      centerId: center.id,
      regionId: center.regionId ?? -1,
      source: 'center',
    );
  }

  void applyFromRegion(RegionModel region) {
    applyBrand(
      name: region.name.trim().isEmpty ? 'موسسه' : region.name.trim(),
      logoUrl: MediaUrl.resolve(region.bestLogoUrl),
      primaryColor: region.primaryColor,
      centerId: -1,
      regionId: region.id,
      source: 'region',
    );
  }

  void applyGlobal() {
    applyBrand(
      name: AppConfig.globalInstituteName,
      logoUrl: null,
      primaryColor: '#1DA5D2',
      centerId: -1,
      regionId: 0,
      source: 'global',
    );
  }

  void applyDefault() {
    applyBrand(
      name: AppConfig.appName,
      logoUrl: null,
      primaryColor: null,
      centerId: -1,
      regionId: -1,
      source: 'default',
    );
  }

  void applyBrand({
    required String name,
    String? logoUrl,
    String? primaryColor,
    int centerId = -1,
    int regionId = -1,
    required String source,
  }) {
    final nextName = name.trim().isEmpty ? AppConfig.appName : name.trim();
    final nextLogo = (logoUrl ?? '').trim();
    final resolvedLogo = nextLogo.isEmpty ? null : nextLogo;

    final unchanged = _name == nextName &&
        _logoUrl == resolvedLogo &&
        _primaryColor == primaryColor &&
        _centerId == centerId &&
        _regionId == regionId &&
        _source == source;
    if (unchanged) {
      _pushChrome();
      return;
    }

    _name = nextName;
    _logoUrl = resolvedLogo;
    _primaryColor = primaryColor;
    _centerId = centerId;
    _regionId = regionId;
    _source = source;
    _pushChrome();
    notifyListeners();
  }

  void _pushChrome() {
    applyWebBrandChrome(
      title: browserTitle,
      faviconUrl: hasNetworkLogo ? _logoUrl : null,
    );
    // عنوان سوئیچر اپ (اندروید/iOS) — روی وب بی‌اثر است.
    SystemChrome.setApplicationSwitcherDescription(
      ApplicationSwitcherDescription(
        label: _name,
        primaryColor: 0xFF0175C2,
      ),
    );
  }
}
