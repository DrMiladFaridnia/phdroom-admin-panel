// سیستم بصری «دفتر زمان» — تم روشن برندمحور، بدون هیرو شب‌رنگ قبلی.
// رنگ‌ها با primary داینامیک اپ هم‌خانواده می‌مانند؛ ثابت‌ها فالبک کیت ادمین‌اند.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

abstract final class StudioVisuals {
  // ── بوم و جوهر ──────────────────────────────────────────────
  static const canvas = Color(0xFFF3F7FB);
  static const porcelain = canvas;
  static const mist = Color(0xFFF8FBFE);
  static const mistDeep = Color(0xFFE8EEF6);
  static const panel = Color(0xFFFFFFFF);
  static const ink = Color(0xFF0F2744);
  static const muted = Color(0xFF6B7C93);
  static const line = Color(0xFFD9E2EC);
  static const lineSoft = Color(0xFFE8EEF5);
  static const border = line;
  static const borderSoft = lineSoft;

  // ── لهجه‌های معنایی (هم‌راستا با AdminTokens / برند) ─────────
  static const accent = Color(0xFF1DA5D2); // primary پیش‌فرض برند
  static const accentDeep = Color(0xFF1682A5);
  static const accentSoft = Color(0xFFE8F6FA);
  static const focus = accent;
  static const focusSoft = accentSoft;
  static const signal = accent;
  static const signalSoft = accentSoft;
  static const teal = Color(0xFF0E9F94);
  static const tealSoft = Color(0xFFE4F6F4);
  static const sky = Color(0xFF0EA5E9);
  static const skySoft = Color(0xFFE0F2FE);
  static const mint = Color(0xFF18A879);
  static const mintSoft = Color(0xFFE6F7F0);
  static const ember = Color(0xFFE11D48);
  static const emberSoft = Color(0xFFFFE4E6);
  static const coral = ember;
  static const coralSoft = emberSoft;
  static const amber = Color(0xFFF5A623);
  static const amberSoft = Color(0xFFFEF3E2);
  static const violet = Color(0xFF4338CA);
  static const violetSoft = Color(0xFFE0E7FF);
  static const indigo = violet;
  static const indigoPale = violetSoft;

  // سازگاری با نام‌های قبلی استودیو
  static const stage = Color(0xFF0F2744);
  static const stageLift = Color(0xFF1A3A5C);

  static const radius = 18.0;
  static const radiusSm = 12.0;
  static const radiusLg = 24.0;
  static const radiusXl = 28.0;
  static const radiusPill = 999.0;

  static const shadowSoft = [
    BoxShadow(
      color: Color(0x120F2744),
      blurRadius: 20,
      offset: Offset(0, 8),
    ),
  ];

  static const shadowLift = [
    BoxShadow(
      color: Color(0x180F2744),
      blurRadius: 28,
      offset: Offset(0, 12),
    ),
  ];

  static const stageGlow = [
    BoxShadow(
      color: Color(0x331DA5D2),
      blurRadius: 24,
      offset: Offset(0, 10),
    ),
  ];

  /// شستشوی ملایم برند — جایگزین nightMesh
  static LinearGradient brandWash(Color primary) => LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color.alphaBlend(primary.withValues(alpha: 0.18), panel),
          Color.alphaBlend(primary.withValues(alpha: 0.06), mist),
          canvas,
        ],
      );

  static LinearGradient get nightMesh => const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0F2744), Color(0xFF1A3A5C), Color(0xFF0E4A5C)],
      );

  static LinearGradient get aurora => const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [accent, teal, amber],
      );

  static LinearGradient get heroWash => const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xFFE8F6FA), Color(0xFFF3F7FB), Color(0xFFFFFFFF)],
      );

  static LinearGradient get panelWash => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFFFFF), Color(0xFFF3F7FB)],
      );

  static BoxDecoration panelBox({
    Color? color,
    double radius = radius,
    bool elevate = true,
    Color? borderColor,
  }) =>
      BoxDecoration(
        color: color ?? panel,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? lineSoft),
        boxShadow: elevate ? shadowSoft : null,
      );

  static BoxDecoration glassChip({required bool active}) => BoxDecoration(
        color: active ? accent : Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(radiusPill),
        border: Border.all(
          color: active ? accent : Colors.white.withValues(alpha: 0.22),
        ),
      );

  static BoxDecoration toneChip({
    required bool active,
    required Color tone,
  }) =>
      BoxDecoration(
        color: active ? tone : panel,
        borderRadius: BorderRadius.circular(radiusSm),
        border: Border.all(
          color: active ? tone : line,
        ),
      );

  static TextStyle title(
    double size, {
    FontWeight weight = FontWeight.w800,
    Color? color,
  }) =>
      AdminText.ts(size, weight, color ?? ink);

  static TextStyle body(
    double size, {
    Color? color,
    FontWeight weight = FontWeight.w600,
  }) =>
      AdminText.ts(size, weight, color ?? muted);

  static TextStyle stageTitle(double size) => TextStyle(
        fontFamily: AdminTokens.font,
        fontSize: size,
        fontWeight: FontWeight.w900,
        color: Colors.white,
        height: 1.15,
        letterSpacing: -0.3,
      );

  static TextStyle displayTitle(double size, {Color? color}) => TextStyle(
        fontFamily: AdminTokens.font,
        fontSize: size,
        fontWeight: FontWeight.w900,
        color: color ?? ink,
        height: 1.12,
        letterSpacing: -0.5,
      );

  /// رنگ رویداد بر اساس نوع
  static Color kindColor(String kind) {
    switch (kind) {
      case 'workshop':
        return violet;
      case 'block':
        return ember;
      default:
        return accent;
    }
  }
}
