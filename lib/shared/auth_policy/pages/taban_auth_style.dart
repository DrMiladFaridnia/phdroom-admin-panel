import 'package:flutter/material.dart';

/// توکن‌های بصری لاگین تابان — فایل جدا از `login_style.dart` جانا.
///
/// الهام از پالت counseling_center (سبز برند)، نه آبی جانا.
class TabanAuthStyle {
  TabanAuthStyle._();

  // Brand (Taban / counseling_center) — not Hatef blue (#0A4AFF)
  static const Color primary = Color(0xFF0E3A2A);
  static const Color primaryDark = Color(0xFF06251A);
  static const Color primarySoft = Color(0xFFE4F4C8);
  static const Color accent = Color(0xFFCBF06E);
  static const Color background = Color(0xFFF7F9F4);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFD5E3DB);
  static const Color textPrimary = Color(0xFF0E3A2A);
  static const Color textSecondary = Color(0xFF5A6F64);
  static const Color error = Color(0xFFB42318);

  static const double cardRadius = 20;
  static const double fieldRadius = 12;
  static const double otpBoxSize = 48;
  static const double maxFormWidthMobile = 360;
  static const double maxFormWidthDesktop = 420;
  static const double desktopBreakpoint = 900;

  static TextStyle brandMark(BuildContext context) => TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: primary,
        letterSpacing: 0.6,
        fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
      );

  static TextStyle title(BuildContext context) => TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: textPrimary,
        fontFamily: Theme.of(context).textTheme.titleLarge?.fontFamily,
      );

  static TextStyle body(BuildContext context) => TextStyle(
        fontSize: 14,
        height: 1.5,
        color: textSecondary,
        fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
      );

  static InputDecoration fieldDecoration({
    required String label,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: surface,
      labelStyle: const TextStyle(color: textSecondary),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(fieldRadius),
        borderSide: const BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(fieldRadius),
        borderSide: const BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(fieldRadius),
        borderSide: const BorderSide(color: primary, width: 1.5),
      ),
    );
  }

  static ButtonStyle primaryButton() {
    return FilledButton.styleFrom(
      backgroundColor: primary,
      foregroundColor: Colors.white,
      disabledBackgroundColor: primarySoft,
      minimumSize: const Size.fromHeight(48),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(fieldRadius),
      ),
    );
  }
}
