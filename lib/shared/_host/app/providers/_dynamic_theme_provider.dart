// lib/app/providers/_dynamic_theme_provider.dart

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/_app_colors.dart';
import 'package:smart_admin_app/shared/_host/app/models/center_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/region_model.dart';

class DynamicThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.light;
  // پیش‌فرض = فام برند جانا (تیل) — همان kPrimaryDefault؛ مرکز/منطقه
  // می‌توانند روی آن بازنویسی کنند.
  Color _currentPrimaryColor = AcnooAppColors.kPrimaryDefault;

  // ============================================================
  //  📌 Getters
  // ============================================================

  ThemeMode get themeMode => _themeMode;
  bool get isDarkTheme => _themeMode == ThemeMode.dark;
  Color get primaryColor => _currentPrimaryColor;

  // ============================================================
  //  📌 تنظیم تم از روی مرکز
  // ============================================================

  void setCenterTheme(CenterModel? center) {
    if (center == null) return;
    try {
      final color = _hexToColor(center.primaryColor);
      _updatePrimaryColor(color);
    } catch (_) {
      // در صورت خطا، تغییر نده
    }
  }

  // ============================================================
  //  📌 تنظیم تم از روی منطقه
  // ============================================================

  void setRegionTheme(RegionModel? region) {
    if (region == null) return;
    try {
      final color = _hexToColor(region.primaryColor);
      _updatePrimaryColor(color);
    } catch (_) {
      // در صورت خطا، تغییر نده
    }
  }

  // ============================================================
  //  📌 بازنشانی به رنگ پیش‌فرض
  // ============================================================

  void resetToDefault() {
    _updatePrimaryColor(AcnooAppColors.kPrimaryDefault);
  }

  // ============================================================
  //  📌 به‌روزرسانی تم بر اساس context
  // ============================================================

  void updateThemeFromContext({
    int? centerId,
    int? regionId,
    CenterModel? center,
    RegionModel? region,
  }) {
    // اولویت با Center است
    if (centerId != null && centerId > 0 && center != null) {
      setCenterTheme(center);
      return;
    }
    // سپس Region
    if (regionId != null && regionId > 0 && region != null) {
      setRegionTheme(region);
      return;
    }
    // در غیر این صورت پیش‌فرض
    resetToDefault();
  }

  // ============================================================
  //  📌 تغییر تم (Light/Dark)
  // ============================================================

  void toggleTheme(bool value) {
    _themeMode = value ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  // ============================================================
  //  📌 به‌روزرسانی مستقیم رنگ (برای استفاده در SelectionProvider)
  // ============================================================

  void updatePrimaryColor(Color primaryColor) {
    _currentPrimaryColor = primaryColor;
    notifyListeners();
  }

  // ============================================================
  //  📌 متدهای کمکی
  // ============================================================

  void _updatePrimaryColor(Color primaryColor) {
    _currentPrimaryColor = primaryColor;
    notifyListeners();
  }

  Color _hexToColor(String hex) {
    hex = hex.replaceAll('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    return Color(int.parse('0x$hex'));
  }
}
