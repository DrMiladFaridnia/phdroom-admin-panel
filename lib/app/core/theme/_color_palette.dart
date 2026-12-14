// lib/app/core/theme/_color_palette.dart

// 🎯 Dart imports:
import 'dart:ui';
import 'package:flutter/material.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/theme/_app_colors.dart';

/// ============================================================
/// 📌 سیستم طراحی رنگ حرفه‌ای UI/UX
/// پیاده‌سازی شده بر اساس اصول Material 3 و Fluent Design
/// ============================================================

/// نوع رنگ بر اساس چرخه رنگ
enum ColorTemperature {
  cool, // رنگ‌های سرد (آبی، بنفش، فیروزه‌ای)
  warm, // رنگ‌های گرم (قرمز، نارنجی، زرد)
  neutral, // رنگ‌های خنثی
  vibrant, // رنگ‌های زنده و پراشباع
}

/// ============================================================
///  🎨 سیستم طراحی رنگ حرفه‌ای
/// ============================================================

class ProfessionalColorSystem {
  /// تولید پالت حرفه‌ای از رنگ Primary
  /// خروجی: (viewColor, appsColor)
  static (Color viewColor, Color appsColor) generatePalette(
    Color primaryColor,
    bool isDark,
  ) {
    // تحلیل عمیق رنگ Primary
    final analysis = _analyzeColor(primaryColor);

    // تولید View Color (رنگ ثانویه)
    final viewColor = _generateViewColor(analysis, isDark);

    // تولید Apps Color (رنگ Accent)
    final appsColor = _generateAppsColor(analysis, isDark);

    // اعتبارسنجی نهایی
    return _validateAndOptimize(viewColor, appsColor, primaryColor, isDark);
  }

  /// ============================================================
  ///  🔍 تحلیل عمیق رنگ Primary
  /// ============================================================

  static _ColorAnalysis _analyzeColor(Color color) {
    final hsl = HSLColor.fromColor(color);
    final hue = hsl.hue;
    final saturation = hsl.saturation;
    final lightness = hsl.lightness;

    // تشخیص دمای رنگ
    final temperature = _getColorTemperature(hue, saturation, lightness);

    // تشخیص زیرگروه رنگ
    final subgroup = _getColorSubgroup(hue, saturation, lightness);

    return _ColorAnalysis(
      color: color,
      hsl: hsl,
      hue: hue,
      saturation: saturation,
      lightness: lightness,
      temperature: temperature,
      subgroup: subgroup,
      luminance: color.computeLuminance(),
    );
  }

  /// تشخیص دمای رنگ
  static ColorTemperature _getColorTemperature(
    double hue,
    double saturation,
    double lightness,
  ) {
    // رنگ‌های خنثی
    if (saturation < 0.15 && lightness > 0.30 && lightness < 0.80) {
      return ColorTemperature.neutral;
    }

    // رنگ‌های زنده
    if (saturation > 0.75 && lightness > 0.40 && lightness < 0.75) {
      return ColorTemperature.vibrant;
    }

    // رنگ‌های سرد: آبی (180-260)، بنفش (260-320)، فیروزه‌ای (160-180)
    if ((hue >= 160 && hue <= 320) || (hue >= 0 && hue <= 20)) {
      return ColorTemperature.cool;
    }

    // رنگ‌های گرم: قرمز (0-60)، نارنجی (20-50)، زرد (50-80)
    if ((hue > 20 && hue < 160) || (hue > 320 && hue < 360)) {
      return ColorTemperature.warm;
    }

    return ColorTemperature.cool;
  }

  /// تشخیص زیرگروه رنگ برای دقت بیشتر
  static String _getColorSubgroup(
    double hue,
    double saturation,
    double lightness,
  ) {
    if (hue >= 0 && hue < 30) return 'red';
    if (hue >= 30 && hue < 60) return 'orange';
    if (hue >= 60 && hue < 90) return 'yellow';
    if (hue >= 90 && hue < 150) return 'green';
    if (hue >= 150 && hue < 200) return 'cyan';
    if (hue >= 200 && hue < 260) return 'blue';
    if (hue >= 260 && hue < 320) return 'purple';
    if (hue >= 320 && hue < 360) return 'pink';
    return 'other';
  }

  /// ============================================================
  ///  🎨 VIEW COLOR - رنگ ثانویه سیستم
  ///  نقش: هماهنگ با Primary، برای بخش‌های بزرگ UI
  /// ============================================================

  static Color _generateViewColor(_ColorAnalysis analysis, bool isDark) {
    final hue = analysis.hue;
    final saturation = analysis.saturation;
    final lightness = analysis.lightness;
    final temp = analysis.temperature;
    final subgroup = analysis.subgroup;

    double newHue;
    double newSaturation;
    double newLightness;

    switch (temp) {
      case ColorTemperature.cool:
        // برای رنگ‌های سرد: حرکت به سمت رنگ‌های گرم‌تر برای تعادل
        // آبی → آبی-بنفش یا فیروزه‌ای
        if (subgroup == 'blue') {
          newHue = _calculateViewHue(hue, baseOffset: 25, range: 15);
          newSaturation = _clampSaturation(saturation * 0.85, 0.30, 0.70);
          newLightness = _clampLightness(lightness, isDark, offset: 0.05);
        } else if (subgroup == 'purple' || subgroup == 'pink') {
          newHue = _calculateViewHue(hue, baseOffset: -20, range: 10);
          newSaturation = _clampSaturation(saturation * 0.80, 0.25, 0.65);
          newLightness = _clampLightness(lightness, isDark, offset: 0.08);
        } else {
          newHue = _calculateViewHue(hue, baseOffset: 20, range: 15);
          newSaturation = _clampSaturation(saturation * 0.85, 0.30, 0.68);
          newLightness = _clampLightness(lightness, isDark, offset: 0.05);
        }
        break;

      case ColorTemperature.warm:
        // برای رنگ‌های گرم: حرکت به سمت رنگ‌های خنک‌تر
        // قرمز → نارنجی-قرمز یا بنفش
        if (subgroup == 'red' || subgroup == 'orange') {
          newHue = _calculateViewHue(hue, baseOffset: -15, range: 10);
          newSaturation = _clampSaturation(saturation * 0.80, 0.30, 0.65);
          newLightness = _clampLightness(lightness, isDark, offset: 0.08);
        } else if (subgroup == 'yellow') {
          newHue = _calculateViewHue(hue, baseOffset: 30, range: 15);
          newSaturation = _clampSaturation(saturation * 0.75, 0.25, 0.60);
          newLightness = _clampLightness(lightness, isDark, offset: 0.10);
        } else {
          newHue = _calculateViewHue(hue, baseOffset: -20, range: 15);
          newSaturation = _clampSaturation(saturation * 0.80, 0.30, 0.65);
          newLightness = _clampLightness(lightness, isDark, offset: 0.08);
        }
        break;

      case ColorTemperature.neutral:
        // برای رنگ‌های خنثی: ایجاد شخصیت
        newHue = _calculateViewHue(hue, baseOffset: 35, range: 20);
        newSaturation = _clampSaturation(0.35, 0.25, 0.55);
        newLightness = _clampLightness(lightness, isDark, offset: 0.10);
        break;

      case ColorTemperature.vibrant:
        // برای رنگ‌های زنده: کاهش اشباع برای حرفه‌ای‌تر شدن
        newHue = _calculateViewHue(hue, baseOffset: 15, range: 10);
        newSaturation = _clampSaturation(saturation * 0.65, 0.35, 0.60);
        newLightness = _clampLightness(lightness, isDark, offset: 0.05);
        break;
    }

    // محدودیت‌های نهایی کیفیت
    newSaturation = newSaturation.clamp(0.20, 0.75);
    newLightness = newLightness.clamp(
      isDark ? 0.35 : 0.30,
      isDark ? 0.80 : 0.75,
    );

    return HSLColor.fromAHSL(1, newHue, newSaturation, newLightness).toColor();
  }

  /// ============================================================
  ///  🎨 APPS COLOR - رنگ Accent سیستم
  ///  نقش: متمایز و جذاب برای عناصر تعاملی
  /// ============================================================

  static Color _generateAppsColor(_ColorAnalysis analysis, bool isDark) {
    final hue = analysis.hue;
    final saturation = analysis.saturation;
    final lightness = analysis.lightness;
    final temp = analysis.temperature;
    final subgroup = analysis.subgroup;

    double newHue;
    double newSaturation;
    double newLightness;

    switch (temp) {
      case ColorTemperature.cool:
        // برای رنگ‌های سرد: استفاده از مکمل شکسته برای تضاد زیبا
        // آبی → نارنجی-طلایی یا ارغوانی
        if (subgroup == 'blue') {
          newHue = _calculateAccentHue(hue, baseOffset: 160, range: 20);
          newSaturation = _clampSaturation(saturation * 0.90, 0.35, 0.72);
          newLightness = _clampLightness(lightness, isDark, offset: 0.12);
        } else if (subgroup == 'cyan') {
          newHue = _calculateAccentHue(hue, baseOffset: 140, range: 15);
          newSaturation = _clampSaturation(saturation * 0.85, 0.30, 0.70);
          newLightness = _clampLightness(lightness, isDark, offset: 0.10);
        } else {
          newHue = _calculateAccentHue(hue, baseOffset: 150, range: 20);
          newSaturation = _clampSaturation(saturation * 0.85, 0.35, 0.70);
          newLightness = _clampLightness(lightness, isDark, offset: 0.12);
        }
        break;

      case ColorTemperature.warm:
        // برای رنگ‌های گرم: استفاده از Triadic برای تنوع
        // قرمز → سبز-آبی یا بنفش
        if (subgroup == 'red' || subgroup == 'orange') {
          newHue = _calculateAccentHue(hue, baseOffset: 120, range: 15);
          newSaturation = _clampSaturation(saturation * 0.85, 0.30, 0.68);
          newLightness = _clampLightness(lightness, isDark, offset: 0.10);
        } else if (subgroup == 'yellow') {
          newHue = _calculateAccentHue(hue, baseOffset: 200, range: 20);
          newSaturation = _clampSaturation(saturation * 0.80, 0.30, 0.65);
          newLightness = _clampLightness(lightness, isDark, offset: 0.12);
        } else {
          newHue = _calculateAccentHue(hue, baseOffset: 140, range: 20);
          newSaturation = _clampSaturation(saturation * 0.85, 0.30, 0.68);
          newLightness = _clampLightness(lightness, isDark, offset: 0.10);
        }
        break;

      case ColorTemperature.neutral:
        // برای رنگ‌های خنثی: ایجاد رنگ جذاب
        newHue = _calculateAccentHue(hue, baseOffset: 180, range: 25);
        newSaturation = _clampSaturation(0.45, 0.30, 0.65);
        newLightness = _clampLightness(lightness, isDark, offset: 0.15);
        break;

      case ColorTemperature.vibrant:
        // برای رنگ‌های زنده: استفاده از Tetradic برای تعادل
        newHue = _calculateAccentHue(hue, baseOffset: 100, range: 20);
        newSaturation = _clampSaturation(saturation * 0.75, 0.35, 0.65);
        newLightness = _clampLightness(lightness, isDark, offset: 0.08);
        break;
    }

    // محدودیت‌های نهایی برای کیفیت Premium
    newSaturation = newSaturation.clamp(0.25, 0.78);
    newLightness = newLightness.clamp(
      isDark ? 0.40 : 0.35,
      isDark ? 0.82 : 0.78,
    );

    return HSLColor.fromAHSL(1, newHue, newSaturation, newLightness).toColor();
  }

  /// ============================================================
  ///  📐 توابع کمکی با کنترل‌های هوشمند
  /// ============================================================

  /// محاسبه Hue برای View Color با رنج کنترل‌شده
  static double _calculateViewHue(
    double hue, {
    required double baseOffset,
    required double range,
  }) {
    // حرکت با افست پایه و کمی نویز برای طبیعی‌تر شدن
    final noise = (DateTime.now().millisecondsSinceEpoch % 10) / 100.0;
    final offset = baseOffset + (noise * range * 2 - range);
    return (hue + offset) % 360;
  }

  /// محاسبه Hue برای Apps Color با تضاد مناسب
  static double _calculateAccentHue(
    double hue, {
    required double baseOffset,
    required double range,
  }) {
    // اطمینان از فاصله کافی برای تضاد
    final offset = baseOffset + (hue % 10) / 10.0 * range;
    var newHue = (hue + offset) % 360;

    // اطمینان از اینکه فاصله از Primary حداقل 60 درجه باشد
    var diff = (newHue - hue).abs();
    if (diff < 60 || diff > 180) {
      newHue = (hue + (offset > 0 ? 150 : -150)) % 360;
    }

    return newHue;
  }

  /// کنترل Saturation با محدودیت‌های حرفه‌ای
  static double _clampSaturation(double value, double min, double max) {
    return value.clamp(min, max);
  }

  /// کنترل Lightness با توجه به حالت تم
  static double _clampLightness(
    double lightness,
    bool isDark, {
    double offset = 0.0,
  }) {
    double result;

    if (isDark) {
      // در حالت تاریک، رنگ‌ها باید روشن‌تر باشند
      result = (lightness + 0.35 + offset).clamp(0.35, 0.85);
    } else {
      // در حالت روشن، رنگ‌ها متعادل‌تر هستند
      result = (lightness - 0.05 + offset).clamp(0.30, 0.75);
    }

    return result;
  }

  /// ============================================================
  ///  ✅ اعتبارسنجی و بهینه‌سازی نهایی
  /// ============================================================

  static (Color viewColor, Color appsColor) _validateAndOptimize(
    Color viewColor,
    Color appsColor,
    Color primaryColor,
    bool isDark,
  ) {
    // بررسی کنتراست با Primary
    final primaryLuminance = primaryColor.computeLuminance();
    final viewLuminance = viewColor.computeLuminance();
    final appsLuminance = appsColor.computeLuminance();

    // حداقل کنتراست برای خوانایی
    const minContrast = 2.0;

    // بهینه‌سازی View Color
    var optimizedView = viewColor;
    if ((primaryLuminance - viewLuminance).abs() < minContrast) {
      // اگر کنتراست کافی نیست، کمی تنظیم کن
      final hsl = HSLColor.fromColor(viewColor);
      final newLightness = isDark
          ? (hsl.lightness + 0.10).clamp(0.40, 0.85)
          : (hsl.lightness - 0.10).clamp(0.30, 0.75);
      optimizedView = hsl.withLightness(newLightness).toColor();
    }

    // بهینه‌سازی Apps Color
    var optimizedApps = appsColor;
    if ((primaryLuminance - appsLuminance).abs() < minContrast) {
      final hsl = HSLColor.fromColor(appsColor);
      final newLightness = isDark
          ? (hsl.lightness + 0.15).clamp(0.40, 0.85)
          : (hsl.lightness - 0.10).clamp(0.35, 0.78);
      optimizedApps = hsl.withLightness(newLightness).toColor();
    }

    return (optimizedView, optimizedApps);
  }
}

/// ============================================================
///  📌 مدل تحلیل رنگ
/// ============================================================

class _ColorAnalysis {
  final Color color;
  final HSLColor hsl;
  final double hue;
  final double saturation;
  final double lightness;
  final ColorTemperature temperature;
  final String subgroup;
  final double luminance;

  const _ColorAnalysis({
    required this.color,
    required this.hsl,
    required this.hue,
    required this.saturation,
    required this.lightness,
    required this.temperature,
    required this.subgroup,
    required this.luminance,
  });
}

/// ============================================================
///  📌 کلاس اصلی AppColorPalette
/// ============================================================

// lib/app/core/theme/_color_palette.dart

// ============================================================
// 📌 کلاس اصلی AppColorPalette
// ============================================================

class AppColorPalette {
  // ============================================================
  // 📌 SECTION 1: STRUCTURAL COLORS (کاملاً خنثی)
  // ============================================================

  final bool isDark;

  /// پرچم «چیدمان اپ» (عرض باریک) — فقط برای بازسازی پالت در `lerp` نگه
  /// داشته می‌شود تا وسط انیمیشنِ تم، بک‌گراند سفید به tint نیپرد.
  final bool mobileWhiteBg;

  final Color surface;
  final Color surfaceContainerLowest;
  final Color surfaceContainerLow;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;
  final Color surfaceContainerHighest;
  final Color background;
  final Color scaffoldBackground;
  final Color cardBackground;
  final Color dialogBackground;
  final Color drawerBackground;
  final Color popupBackground;
  final Color menuBackground;
  final Color inputBackground;
  final Color tableHeaderBackground;
  final Color tableRowBackground;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color divider;
  final Color outline;
  final Color outlineVariant;
  final Color cardShadowColor;

  // ============================================================
  // 📌 SECTION 2: ACCENT COLORS (از Primary)
  // ============================================================

  final Color primary50;
  final Color primary100;
  final Color primary200;
  final Color primary300;
  final Color primary400;
  final Color primary500;
  final Color primary600;
  final Color primary700;
  final Color primary800;
  final Color primary900;
  final Color primaryHover;
  final Color primaryPressed;
  final Color primaryFocused;
  final Color primaryDisabled;
  final Color primaryContainer;
  final Color primaryContainerHover;
  final Color accentContainer;
  final Color accentContainerHover;
  final Color onAccentContainer;
  final Color primaryBorder;
  final Color primaryOutline;
  final Color selectionColor;
  final Color rippleColor;
  final Color highlightColor;
  final Color hoverColor;
  final Color focusColor;
  final Color onPrimary;
  final Color onPrimaryContainer;
  final Color onError;
  final Color onErrorContainer;
  final Color onSuccess;
  final Color onSuccessContainer;
  final Color onWarning;
  final Color onWarningContainer;
  final Color onInfo;
  final Color onInfoContainer;
  final Color success;
  final Color successContainer;
  final Color error;
  final Color errorContainer;
  final Color warning;
  final Color warningContainer;
  final Color info;
  final Color infoContainer;
  final Color waiting;
  final Color waitingContainer;
  final Color feat;
  final Color featContainer;
  final Color cyan; // ✅ اضافه شد
  final Color cyanContainer; // ✅ اضافه شد
  final Color purple; // ✅ اضافه شد
  final Color purpleContainer; // ✅ اضافه شد
  final Color orange; // ✅ اضافه شد
  final Color orangeContainer; // ✅ اضافه شد
  final Color red; // ✅ اضافه شد
  final Color redContainer; // ✅ اضافه شد
  final Color blue; // ✅ اضافه شد
  final Color blueContainer; // ✅ اضافه شد
  final Color green; // ✅ اضافه شد
  final Color greenContainer; // ✅ اضافه شد
  final Color silver; // ✅ اضافه شد
  final Color bronze; // ✅ اضافه شد
  final Color star; // ✅ اضافه شد
  final Color cardShadow; // ✅ اضافه شد
  final Color onCyan; // ✅ اضافه شد
  final Color onPurple; // ✅ اضافه شد
  final Color onOrange; // ✅ اضافه شد
  final Color onRed; // ✅ اضافه شد
  final Color onBlue; // ✅ اضافه شد
  final Color onGreen; // ✅ اضافه شد
  final Color onSilver; // ✅ اضافه شد
  final Color onBronze; // ✅ اضافه شد
  final Color onAppsColor; // ✅ اضافه شد
  final Color onViewColor; // ✅ اضافه شد

  // ============================================================
  // 📌 SECTION 2.5: HATEF BRAND TOKENS (داینامیک، مشتق از Primary)
  // ============================================================
  // قالب Hatef رنگ دوم (peach) و کاشی‌های mint را از فام برند می‌گیرد؛
  // اینجا همان نقش‌ها با چرخش فام از رنگ انتخابی کاربر ساخته می‌شوند تا
  // حلقهٔ استوری، پنل اسلایدر و ردیف ابزار همیشه با تم هم‌خانواده بمانند.

  /// رنگ دوم برند (خویشاوندِ peach قالب) — حلقهٔ استوری و لهجه‌های گرم.
  final Color brandSecondary;

  /// پنل نور پُری (peachGlow) اسلایدر هیرو — رنگ بالایی.
  final Color peachGlowTop;

  /// پنل نور پُری (peachGlow) اسلایدر هیرو — رنگ پایینی.
  final Color peachGlowBottom;

  /// کاشی فیروزه‌ایِ کم‌رنگ ردیف ابزار (mintTile قالب).
  final Color mintTile;

  /// نسخهٔ پررنگ‌تر mintTile (هاور/انتخاب).
  final Color mintTileStrong;

  /// پس‌زمینهٔ نشانِ نرم کاتالوگ (الزامی/تکمیلی روی جلد) — تینت گرمِ
  /// brandSecondary تا در هر تم هم‌خانواده بماند.
  final Color catalogBadge;

  /// متن/آیکون روی [catalogBadge].
  final Color onCatalogBadge;

  /// پرکنندهٔ نرم دکمهٔ ثانویهٔ کاتالوگ (مثلاً «مشاهده») — هم‌نقش mintTile
  /// ولی با کمی کنتراست بیشتر برای CTA داخل کارت.
  final Color catalogSoftAction;

  /// متن/آیکون روی [catalogSoftAction].
  final Color onCatalogSoftAction;

  /// پس‌زمینهٔ کارتِ «واسط همراه شما» — تینت سردِ primary (هم‌خانوادهٔ
  /// آبیِ داشبورد، اما داینامیک با رنگ انتخابی کاربر).
  final Color staffMediatorBg;

  /// پس‌زمینهٔ کارتِ «مشاور همراه شما» (و بالینی) — تینت گرمِ
  /// brandSecondary (هم‌خانوادهٔ فیروزه‌ایِ داشبورد، داینامیک).
  final Color staffCounselorBg;

  /// پس‌زمینهٔ سکشن هاب «همه خدمات» — بژ گرم ماکت، مشتق از brandSecondary.
  final Color hubSectionBg;

  /// پنل کرم کارت شاخص اخبار (نیمهٔ متن) — تینت گرم brandSecondary.
  final Color newsFeaturePanel;

  /// لکهٔ دکور نرم داخل پنل شاخص اخبار.
  final Color newsFeatureDecor;

  /// چیپ غیرفعال دستهٔ اخبار — mint ملایم.
  final Color newsChipIdle;

  // ============================================================
  // 📌 SECTION 2.55: GAME STAGE TOKENS (میدان بازی)
  // ============================================================
  // صحنهٔ سرگرمی — مشتق از primary / brandSecondary / warning تا با تم بماند.

  /// عمق پس‌زمینهٔ صحنه بازی (نزدیک primary900).
  final Color gameStageDeep;

  /// لایهٔ میانی گرادیان صحنه.
  final Color gameStageMid;

  /// لهجهٔ طلایی جوایز (مشتق warning + brandSecondary).
  final Color gameGold;

  /// لهجهٔ نئون زنده (مشتق brandSecondary / cyan).
  final Color gameNeon;

  /// پشت کارت / سطح تیرهٔ ویترین.
  final Color gameCardBack;

  /// متن و آیکون روی صحنهٔ تیره.
  final Color onGameStage;

  // ============================================================
  // 📌 SECTION 2.6: STUDIO / LEDGER TOKENS
  // ============================================================
  // استودیوی ایجاد خبر/فرم‌های ادمین و کیت «دفتر شفاف».
  // Ink و Soft از Primary مشتق می‌شوند؛ Ledgerها لهجه‌های مکمل ثابت‌اند
  // که با روشنایی تم تنظیم می‌شوند.

  /// جوهر هدر استودیو — نزدیک به برند (مشتق از primary700، نه نزدیک‌به‌سیاه).
  final Color studioInk;

  /// میانهٔ گرادیان هدر استودیو (مشتق از primary600).
  final Color studioInkMid;

  /// بوم مه‌آلود پشت فرم استودیو.
  final Color studioMist;

  /// سطح نرم ورودی/کارت‌های داخلی استودیو.
  final Color studioSoft;

  /// تینت ملایم ناحیه آپلود.
  final Color studioUploadTint;

  /// لهجهٔ نرم مکمل گرادیان (روشن‌تر از primary).
  final Color studioAccentSoft;

  /// کیت لجر — mint / sky / coral / indigo
  final Color ledgerMint;
  final Color ledgerSky;
  final Color ledgerCoral;
  final Color ledgerIndigo;

  // ============================================================
  // 📌 SECTION 2.7: ATELIER CATALOG (کاتالوگ پلن اشتراک)
  // ============================================================
  // صفحهٔ «آتلیه پلن»: بوم روشن هم‌ساختار ادمین، ریل ایندکس، استیج انتخاب.

  /// بوم کلی آتلیه (تینت ملایم Primary روی canvas استودیو).
  final Color atelierCanvas;

  /// سطح ریل ایندکس پلن‌ها.
  final Color atelierRail;

  /// هایلایت آیتم انتخاب‌شده در ریل.
  final Color atelierRailActive;

  /// سطح پوستر / پنل استیج.
  final Color atelierSurface;

  /// جوهر تیتر و اعداد آتلیه (مرجع Hatef Ink در تم روشن).
  final Color atelierInk;

  /// شبکهٔ ظریف پس‌زمینهٔ استیج.
  final Color atelierGrid;

  // ============================================================
  // 📌 SECTION 2.8: MEMBERSHIP PASS (گذرنامه اشتراک مشتری)
  // ============================================================
  // همسو با جوهر Hatef / سطح کارت‌های home — نه رنگ پرتِ جدا.

  /// سطح گذرنامهٔ «اشتراک من» (= primary500).
  final Color membershipPass;

  /// متن و آیکون روی گذرنامه (= onPrimary).
  final Color onMembershipPass;

  /// متن فرعی روی گذرنامه.
  final Color membershipPassMuted;

  // ============================================================
  // 📌 SECTION 2.9: MEDIA OVERLAY (جلد دوره / صحنه / تخته)
  // ============================================================
  // اسکریم روی تصویر رسانه — مشتق از atelierInk + primary تا با تم
  // هم‌خانواده بماند و رنگ زغال ثابتِ پرت وارد UI نشود.

  /// اسکریم تیرهٔ روی جلد دوره و صحنهٔ کاتالوگ.
  final Color mediaScrim;

  /// متن، آیکون و کنترل روی رسانهٔ تیره.
  final Color onMedia;

  // ============================================================
  // 📌 SECTION 3: SPECIAL COLORS (رنگ‌های حرفه‌ای)
  // ============================================================

  final Color viewColor;
  final Color appsColor;
  final Color managerColor; // ✅ رنگ جدید برای تغییر مدیر
  final Color pairActionColor; // ✅ تحلیل دو نفره
  final Color onPairActionColor;
  final Color redlineColor; // ✅ تشخیص سخت‌گیری
  final Color onRedlineColor;

  const AppColorPalette._({
    required this.isDark,
    this.mobileWhiteBg = false,
    // Structural
    required this.surface,
    required this.surfaceContainerLowest,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.surfaceContainerHighest,
    required this.background,
    required this.scaffoldBackground,
    required this.cardBackground,
    required this.dialogBackground,
    required this.drawerBackground,
    required this.popupBackground,
    required this.menuBackground,
    required this.inputBackground,
    required this.tableHeaderBackground,
    required this.tableRowBackground,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.divider,
    required this.outline,
    required this.outlineVariant,
    required this.cardShadowColor,
    // Accent
    required this.primary50,
    required this.primary100,
    required this.primary200,
    required this.primary300,
    required this.primary400,
    required this.primary500,
    required this.primary600,
    required this.primary700,
    required this.primary800,
    required this.primary900,
    required this.primaryHover,
    required this.primaryPressed,
    required this.primaryFocused,
    required this.primaryDisabled,
    required this.primaryContainer,
    required this.primaryContainerHover,
    required this.accentContainer,
    required this.accentContainerHover,
    required this.onAccentContainer,
    required this.primaryBorder,
    required this.primaryOutline,
    required this.selectionColor,
    required this.rippleColor,
    required this.highlightColor,
    required this.hoverColor,
    required this.focusColor,
    required this.onPrimary,
    required this.onPrimaryContainer,
    required this.onError,
    required this.onErrorContainer,
    required this.onSuccess,
    required this.onSuccessContainer,
    required this.onWarning,
    required this.onWarningContainer,
    required this.onInfo,
    required this.onInfoContainer,
    required this.success,
    required this.successContainer,
    required this.error,
    required this.errorContainer,
    required this.warning,
    required this.warningContainer,
    required this.info,
    required this.infoContainer,
    required this.waiting,
    required this.waitingContainer,
    required this.feat,
    required this.featContainer,
    required this.cyan, // ✅ اضافه شد
    required this.cyanContainer, // ✅ اضافه شد
    required this.purple, // ✅ اضافه شد
    required this.purpleContainer, // ✅ اضافه شد
    required this.orange, // ✅ اضافه شد
    required this.orangeContainer, // ✅ اضافه شد
    required this.red, // ✅ اضافه شد
    required this.redContainer, // ✅ اضافه شد
    required this.blue, // ✅ اضافه شد
    required this.blueContainer, // ✅ اضافه شد
    required this.green, // ✅ اضافه شد
    required this.greenContainer, // ✅ اضافه شد
    required this.silver, // ✅ اضافه شد
    required this.bronze, // ✅ اضافه شد
    required this.star, // ✅ اضافه شد
    required this.cardShadow, // ✅ اضافه شد
    required this.onCyan, // ✅ اضافه شد
    required this.onPurple, // ✅ اضافه شد
    required this.onOrange, // ✅ اضافه شد
    required this.onRed, // ✅ اضافه شد
    required this.onBlue, // ✅ اضافه شد
    required this.onGreen, // ✅ اضافه شد
    required this.onSilver, // ✅ اضافه شد
    required this.onBronze, // ✅ اضافه شد
    required this.onAppsColor, // ✅ اضافه شد
    required this.onViewColor, // ✅ اضافه شد
    // Hatef brand
    required this.brandSecondary,
    required this.peachGlowTop,
    required this.peachGlowBottom,
    required this.mintTile,
    required this.mintTileStrong,
    required this.catalogBadge,
    required this.onCatalogBadge,
    required this.catalogSoftAction,
    required this.onCatalogSoftAction,
    required this.staffMediatorBg,
    required this.staffCounselorBg,
    required this.hubSectionBg,
    required this.newsFeaturePanel,
    required this.newsFeatureDecor,
    required this.newsChipIdle,
    required this.gameStageDeep,
    required this.gameStageMid,
    required this.gameGold,
    required this.gameNeon,
    required this.gameCardBack,
    required this.onGameStage,
    // Studio / Ledger
    required this.studioInk,
    required this.studioInkMid,
    required this.studioMist,
    required this.studioSoft,
    required this.studioUploadTint,
    required this.studioAccentSoft,
    required this.ledgerMint,
    required this.ledgerSky,
    required this.ledgerCoral,
    required this.ledgerIndigo,
    // Atelier catalog
    required this.atelierCanvas,
    required this.atelierRail,
    required this.atelierRailActive,
    required this.atelierSurface,
    required this.atelierInk,
    required this.atelierGrid,
    // Membership pass
    required this.membershipPass,
    required this.onMembershipPass,
    required this.membershipPassMuted,
    // Media overlay
    required this.mediaScrim,
    required this.onMedia,
    // Special
    required this.viewColor,
    required this.appsColor,
    required this.managerColor, // ✅ اضافه شد
    required this.pairActionColor,
    required this.onPairActionColor,
    required this.redlineColor,
    required this.onRedlineColor,
  });

  factory AppColorPalette.fromPrimary(
    Color primaryColor, {
    bool isDark = false,
    bool mobileWhiteBgRequested = false,
  }) {
    final hsl = HSLColor.fromColor(primaryColor);
    final double hue = hsl.hue;
    final double saturation = hsl.saturation;

    Color _shade(double lightness) {
      return HSLColor.fromAHSL(1, hue, saturation, lightness).toColor();
    }

    // ---------- Accent Shades ----------
    final primary50 = _shade(0.95);
    final primary100 = _shade(0.85);
    final primary200 = _shade(0.70);
    final primary300 = _shade(0.55);
    final primary400 = _shade(0.40);
    final primary500 = primaryColor;
    final primary600 = _shade(0.35);
    final primary700 = _shade(0.25);
    final primary800 = _shade(0.15);
    final primary900 = _shade(0.08);

    final bool isPrimaryDark = primaryColor.computeLuminance() < 0.5;
    final onPrimary = isPrimaryDark
        ? AcnooAppColors.kWhiteColor
        : AcnooAppColors.kNeutral900;

    // ---------- Accent Container ----------
    final accentContainer = isDark ? _shade(0.28) : primary50;
    final accentContainerHover = isDark ? _shade(0.34) : primary100;
    final onAccentContainer = accentContainer.computeLuminance() < 0.5
        ? AcnooAppColors.kWhiteColor
        : AcnooAppColors.kNeutral900;

    // ============================================================
    //  📌 STRUCTURAL COLORS
    // ============================================================

    final white = AcnooAppColors.kWhiteColor;
    final n50 = AcnooAppColors.kNeutral50;
    final n100 = AcnooAppColors.kNeutral100;
    final n200 = AcnooAppColors.kNeutral200;
    final n300 = AcnooAppColors.kNeutral300;
    final n400 = AcnooAppColors.kNeutral400;
    final n600 = AcnooAppColors.kNeutral600;
    final n700 = AcnooAppColors.kNeutral700;
    final n900 = AcnooAppColors.kNeutral900;
    final d1 = AcnooAppColors.kDark1;
    final d2 = AcnooAppColors.kDark2;
    final d3 = AcnooAppColors.kDark3;

    // ---------- Hatef Brand (خویشاوند peach + کاشی mint) ----------
    // peach قالب (~20°) نسبت به teal قالب (~188°) حدود ۱۹۶ درجه چرخش
    // فام است؛ همان چرخش روی رنگ انتخابی کاربر اعمال می‌شود.
    final brandSecondary = HSLColor.fromAHSL(
      1,
      (hue + 196) % 360,
      0.85,
      isDark ? 0.66 : 0.73,
    ).toColor();
    Color _glow(Color base, double alpha, Color ground) =>
        Color.alphaBlend(base.withValues(alpha: alpha), ground);
    final _glowGround = isDark ? d1 : white;
    final peachGlowTop = isDark
        ? _glow(primaryColor, 0.14, _glowGround)
        : _glow(brandSecondary, 0.07, _glowGround);
    final peachGlowBottom = _glow(
      brandSecondary,
      isDark ? 0.16 : 0.17,
      _glowGround,
    );
    final mintTile = Color.alphaBlend(
      primaryColor.withValues(alpha: isDark ? 0.18 : 0.09),
      isDark ? d2 : white,
    );
    final mintTileStrong = Color.alphaBlend(
      primaryColor.withValues(alpha: isDark ? 0.28 : 0.15),
      isDark ? d2 : white,
    );
    // نشان کاتالوگ (الزامی/تکمیلی) و CTA نرم «مشاهده» — مشتق از
    // brandSecondary / primary تا با تعویض تم نشکنند.
    final catalogBadge = Color.alphaBlend(
      brandSecondary.withValues(alpha: isDark ? 0.30 : 0.28),
      isDark ? d2 : white,
    );
    final onCatalogBadge = isDark
        ? HSLColor.fromColor(brandSecondary)
            .withLightness(0.82)
            .withSaturation(0.55)
            .toColor()
        : HSLColor.fromColor(brandSecondary)
            .withLightness(0.32)
            .withSaturation(0.55)
            .toColor();
    final catalogSoftAction = mintTileStrong;
    final onCatalogSoftAction = isDark ? primary200 : primary700;
    // دو باکس تیمِ پرونده (واسط/مشاور): همان تفکیکِ رنگِ نقش در
    // داشبورد (آبی/فیروزه‌ای) این‌بار داینامیک — یکی تینت سردِ primary
    // و دیگری تینت گرمِ brandSecondary، هر دو روی بسترِ تم.
    final staffMediatorBg = Color.alphaBlend(
      primaryColor.withValues(alpha: isDark ? 0.22 : 0.08),
      isDark ? d2 : white,
    );
    final staffCounselorBg = Color.alphaBlend(
      brandSecondary.withValues(alpha: isDark ? 0.22 : 0.10),
      isDark ? d2 : white,
    );
    // سکشن هاب خدمات: بژ گرم ماکت روی بستر سطح — نه سفید تخت.
    final hubSectionBg = Color.alphaBlend(
      brandSecondary.withValues(alpha: isDark ? 0.12 : 0.07),
      isDark ? d2 : n50,
    );
    // کارت شاخص اخبار: پنل کرم + دکور + چیپ idle — مشتق از peachGlow/brand/primary.
    final newsFeaturePanel = Color.alphaBlend(
      brandSecondary.withValues(alpha: isDark ? 0.10 : 0.05),
      peachGlowTop,
    );
    final newsFeatureDecor = Color.alphaBlend(
      brandSecondary.withValues(alpha: isDark ? 0.22 : 0.16),
      newsFeaturePanel,
    );
    final newsChipIdle = mintTile;

    // ---------- Game stage ----------
    final gameStageDeep = Color.alphaBlend(
      primary900.withValues(alpha: isDark ? 0.92 : 0.88),
      isDark ? d1 : primary900,
    );
    final gameStageMid = Color.alphaBlend(
      primary700.withValues(alpha: 0.85),
      brandSecondary.withValues(alpha: isDark ? 0.35 : 0.22),
    );
    // gameGold / gameNeon بعد از تعریف warning و cyan ساخته می‌شوند.
    final gameCardBack = Color.alphaBlend(
      primary800.withValues(alpha: 0.9),
      brandSecondary.withValues(alpha: 0.18),
    );
    final onGameStage = onPrimary;

    // ---------- Studio / Ledger ----------
    // Ink نزدیک برند (primary700/600) تا هدر استودیو با تم روشن هم‌خوان باشد؛
    // primary900 نزدیک‌به‌سیاه بود و از ساختار بصری خارج می‌شد.
    final studioInk = primary700;
    final studioInkMid = primary600;
    final studioAccentSoft = primary300;
    final studioMist = Color.alphaBlend(
      primaryColor.withValues(alpha: isDark ? 0.10 : 0.035),
      isDark ? d1 : AcnooAppColors.kStudioMist,
    );
    final studioSoft = Color.alphaBlend(
      primaryColor.withValues(alpha: isDark ? 0.12 : 0.03),
      isDark ? d2 : AcnooAppColors.kStudioSoft,
    );
    final studioUploadTint = Color.alphaBlend(
      primaryColor.withValues(alpha: isDark ? 0.14 : 0.04),
      isDark ? d2 : AcnooAppColors.kStudioUploadTint,
    );
    final ledgerMint = _adjustColorForBrightness(
      AcnooAppColors.kLedgerMint,
      isDark,
    );
    final ledgerSky = _adjustColorForBrightness(
      AcnooAppColors.kLedgerSky,
      isDark,
    );
    final ledgerCoral = _adjustColorForBrightness(
      AcnooAppColors.kLedgerCoral,
      isDark,
    );
    final ledgerIndigo = _adjustColorForBrightness(
      AcnooAppColors.kLedgerIndigo,
      isDark,
    );

    // ---------- Atelier Catalog ----------
    final atelierCanvas = Color.alphaBlend(
      primaryColor.withValues(alpha: isDark ? 0.10 : 0.035),
      isDark ? d1 : AcnooAppColors.kAtelierCanvas,
    );
    final atelierRail = Color.alphaBlend(
      primaryColor.withValues(alpha: isDark ? 0.08 : 0.02),
      isDark ? d2 : white,
    );
    final atelierRailActive = Color.alphaBlend(
      primaryColor.withValues(alpha: isDark ? 0.24 : 0.10),
      isDark ? d2 : white,
    );
    final atelierSurface = isDark ? d2 : white;
    final atelierInk = isDark ? n50 : AcnooAppColors.kHatefInk;
    final atelierGrid = primaryColor.withValues(alpha: isDark ? 0.10 : 0.055);

    // Membership pass — سطح primary500؛ متن onPrimary
    final membershipPass = primary500;
    final onMembershipPass = onPrimary;
    final membershipPassMuted = onPrimary.withValues(alpha: 0.72);

    // Media overlay — صحنه/تخته دوره؛ تینت primary روی جوهر (نه هگز ثابت)
    final mediaScrim = Color.alphaBlend(
      primaryColor.withValues(alpha: isDark ? 0.38 : 0.30),
      atelierInk,
    );
    final onMedia = onMembershipPass;

    // ---------- Surface ----------
    // پس‌زمینهٔ صفحات: خاکستری روشن (نه تینت Primary آبی/رنگی).
    // mobileWhiteBg فقط برای برخی سطوح جزئی است؛ بوم اصلی خاکستری می‌ماند.
    final mobileWhiteBg = !isDark && mobileWhiteBgRequested;
    const canvasGray = Color(0xFFF2F3F5);
    final surface = isDark ? d1 : canvasGray;
    final surfaceContainerLowest = isDark ? d1 : white;
    final surfaceContainerLow = isDark ? d2 : n50;
    final scaffoldBackground = isDark ? d1 : canvasGray;
    final surfaceContainer = isDark ? d1 : white;
    final surfaceContainerHigh = isDark ? d3 : n200;
    final surfaceContainerHighest = isDark ? d3 : n300;
    final background = isDark ? d1 : canvasGray;

    // ---------- primaryContainer (خنثی) ----------
    final primaryContainer = surfaceContainer;
    final primaryContainerHover = surfaceContainerHigh;

    // ---------- Components ----------
    final cardBackground = isDark ? d2 : white;
    final dialogBackground = isDark ? d2 : white;
    final drawerBackground = isDark ? d2 : white;
    final popupBackground = isDark ? d2 : white;
    final menuBackground = isDark ? d2 : white;
    final inputBackground = isDark ? d2 : white;
    final tableHeaderBackground = isDark ? d3 : n100;
    final tableRowBackground = isDark ? d2 : white;

    // ---------- Text ----------
    final onSurface = isDark ? white : n900;
    final onSurfaceVariant = isDark ? n400 : n700;
    final onPrimaryContainer = onSurface;

    // ---------- Divider & Border ----------
    final divider = isDark ? n700 : n200;
    final outline = isDark ? n600 : n300;
    final outlineVariant = isDark ? n700 : n200;
    final cardShadowColor = isDark
        ? Colors.black.withValues(alpha: 0.35)
        : Colors.black.withValues(alpha: 0.06);

    // ---------- Accent States ----------
    final primaryHover = primaryColor.withValues(alpha: 0.88);
    final primaryPressed = primaryColor.withValues(alpha: 0.76);
    final primaryFocused = primaryColor.withValues(alpha: 0.90);
    final primaryDisabled = primaryColor.withValues(alpha: 0.38);
    final primaryBorder = primary400;
    final primaryOutline = primary300;
    final selectionColor = primaryColor.withValues(alpha: 0.12);
    final rippleColor = primaryColor.withValues(alpha: 0.12);
    final highlightColor = primaryColor.withValues(alpha: 0.06);
    final hoverColor = primaryColor.withValues(alpha: 0.04);
    final focusColor = primaryColor.withValues(alpha: 0.12);

    // ---------- Status Container Opaque ----------
    final containerBase = isDark ? d1 : white;
    Color _opaqueTint(Color base, double alpha) {
      return Color.alphaBlend(base.withValues(alpha: alpha), containerBase);
    }

    final success = _adjustColorForBrightness(AcnooAppColors.kSuccess, isDark);
    final error = AcnooAppColors.kError;
    final warning = _adjustColorForBrightness(AcnooAppColors.kWarning, isDark);
    final info = _adjustColorForBrightness(AcnooAppColors.kInfo, isDark);
    final waiting = _adjustColorForBrightness(
      const Color(0xFF7C3AED),
      isDark,
    ); // Purple
    final feat = _adjustColorForBrightness(
      const Color(0xFFD97706),
      isDark,
    ); // Gold/Orange

    // Status Colors (Pastel Friendly)
    final cyan = _adjustColorForBrightness(const Color(0xFF06B6D4), isDark);
    final purple = _adjustColorForBrightness(const Color(0xFF8B5CF6), isDark);
    final orange = _adjustColorForBrightness(const Color(0xFFF59E0B), isDark);
    final red = _adjustColorForBrightness(const Color(0xFFEF4444), isDark);
    final blue = _adjustColorForBrightness(const Color(0xFF3B82F6), isDark);
    final green = _adjustColorForBrightness(const Color(0xFF10B981), isDark);
    final silver = _adjustColorForBrightness(const Color(0xFFB8BFCC), isDark);
    final bronze = _adjustColorForBrightness(const Color(0xFFD9A066), isDark);

    final gameGold = Color.alphaBlend(
      warning.withValues(alpha: 0.72),
      brandSecondary.withValues(alpha: 0.45),
    );
    final gameNeon = Color.alphaBlend(
      brandSecondary.withValues(alpha: 0.55),
      cyan.withValues(alpha: 0.65),
    );

    final successContainer = _opaqueTint(success, 0.12);
    final errorContainer = _opaqueTint(error, 0.12);
    final warningContainer = _opaqueTint(warning, 0.12);
    final infoContainer = _opaqueTint(info, 0.12);
    final waitingContainer = _opaqueTint(waiting, 0.12);
    final featContainer = _opaqueTint(feat, 0.12);

    final cyanContainer = _opaqueTint(cyan, 0.12);
    final purpleContainer = _opaqueTint(purple, 0.12);
    final orangeContainer = _opaqueTint(orange, 0.12);
    final redStatusContainer = _opaqueTint(
      red,
      0.12,
    ); // avoid conflict with redContainer
    final blueStatusContainer = _opaqueTint(blue, 0.12);
    final greenStatusContainer = _opaqueTint(green, 0.12);

    final star = const Color(0xFFFFC107); // Amber
    final cardShadow = isDark
        ? Colors.black.withValues(alpha: 0.3)
        : Colors.black.withValues(alpha: 0.05);

    Color _onColor(Color c) => c.computeLuminance() < 0.5
        ? AcnooAppColors.kWhiteColor
        : AcnooAppColors.kNeutral900;

    final onCyan = _onColor(cyan);
    final onPurple = _onColor(purple);
    final onOrange = _onColor(orange);
    final onRed = _onColor(red);
    final onBlue = _onColor(blue);
    final onGreen = _onColor(green);
    final onSilver = _onColor(silver);
    final onBronze = _onColor(bronze);

    final onError = AcnooAppColors.kWhiteColor;
    final onSuccess = AcnooAppColors.kWhiteColor;
    final onWarning = AcnooAppColors.kWhiteColor;
    final onInfo = AcnooAppColors.kWhiteColor;

    final onSuccessContainer = success;
    final onWarningContainer = warning;
    final onInfoContainer = info;
    final onErrorContainer = error;

    // ============================================================
    //  🎨 GENERATE PROFESSIONAL SPECIAL COLORS
    // ============================================================

    final (viewColor, appsColor) = ProfessionalColorSystem.generatePalette(
      primaryColor,
      isDark,
    );

    final onAppsColor = _onColor(appsColor);
    final onViewColor = _onColor(viewColor);

    // ✅ تولید managerColor - ترکیبی از viewColor و appsColor
    final managerHsl = HSLColor.fromColor(viewColor);
    final managerColor = managerHsl
        .withHue((managerHsl.hue + 25) % 360)
        .withSaturation(managerHsl.saturation * 1.05)
        .withLightness(
          isDark
              ? (managerHsl.lightness * 1.1).clamp(0.35, 0.85)
              : (managerHsl.lightness * 0.9).clamp(0.30, 0.75),
        )
        .toColor();

    // ✅ رنگ «تحلیل دو نفره» - مشتق از پرایمری (با کمی چرخش فام به‌سمت فیروزه‌ای)
    final pairHsl = HSLColor.fromColor(primaryColor);
    final pairActionColor = pairHsl
        .withHue((pairHsl.hue - 20 + 360) % 360)
        .withSaturation((pairHsl.saturation * 0.9).clamp(0.35, 1.0))
        .withLightness(
          isDark
              ? (pairHsl.lightness * 1.15).clamp(0.40, 0.80)
              : (pairHsl.lightness * 0.92).clamp(0.32, 0.70),
        )
        .toColor();
    final onPairActionColor = _onColor(pairActionColor);

    // ✅ رنگ «تشخیص سخت‌گیری» - مشتق از پرایمری (با چرخش فام به‌سمت بنفش/سرخابی)
    final redlineHsl = HSLColor.fromColor(primaryColor);
    final redlineColor = redlineHsl
        .withHue((redlineHsl.hue + 45) % 360)
        .withSaturation((redlineHsl.saturation * 1.05).clamp(0.40, 1.0))
        .withLightness(
          isDark
              ? (redlineHsl.lightness * 1.12).clamp(0.38, 0.80)
              : (redlineHsl.lightness * 0.9).clamp(0.32, 0.70),
        )
        .toColor();
    final onRedlineColor = _onColor(redlineColor);

    return AppColorPalette._(
      isDark: isDark,
      mobileWhiteBg: mobileWhiteBg,
      // Structural
      surface: surface,
      surfaceContainerLowest: surfaceContainerLowest,
      surfaceContainerLow: surfaceContainerLow,
      surfaceContainer: surfaceContainer,
      surfaceContainerHigh: surfaceContainerHigh,
      surfaceContainerHighest: surfaceContainerHighest,
      background: background,
      scaffoldBackground: scaffoldBackground,
      cardBackground: cardBackground,
      dialogBackground: dialogBackground,
      drawerBackground: drawerBackground,
      popupBackground: popupBackground,
      menuBackground: menuBackground,
      inputBackground: inputBackground,
      tableHeaderBackground: tableHeaderBackground,
      tableRowBackground: tableRowBackground,
      onSurface: onSurface,
      onSurfaceVariant: onSurfaceVariant,
      divider: divider,
      outline: outline,
      outlineVariant: outlineVariant,
      cardShadowColor: cardShadowColor,
      // Accent
      primary50: primary50,
      primary100: primary100,
      primary200: primary200,
      primary300: primary300,
      primary400: primary400,
      primary500: primary500,
      primary600: primary600,
      primary700: primary700,
      primary800: primary800,
      primary900: primary900,
      primaryHover: primaryHover,
      primaryPressed: primaryPressed,
      primaryFocused: primaryFocused,
      primaryDisabled: primaryDisabled,
      primaryContainer: primaryContainer,
      primaryContainerHover: primaryContainerHover,
      accentContainer: accentContainer,
      accentContainerHover: accentContainerHover,
      onAccentContainer: onAccentContainer,
      primaryBorder: primaryBorder,
      primaryOutline: primaryOutline,
      selectionColor: selectionColor,
      rippleColor: rippleColor,
      highlightColor: highlightColor,
      hoverColor: hoverColor,
      focusColor: focusColor,
      onPrimary: onPrimary,
      onPrimaryContainer: onPrimaryContainer,
      onError: onError,
      onErrorContainer: onErrorContainer,
      onSuccess: onSuccess,
      onSuccessContainer: onSuccessContainer,
      onWarning: onWarning,
      onWarningContainer: onWarningContainer,
      onInfo: onInfo,
      onInfoContainer: onInfoContainer,
      success: success,
      successContainer: successContainer,
      error: error,
      errorContainer: errorContainer,
      warning: warning,
      warningContainer: warningContainer,
      info: info,
      infoContainer: infoContainer,
      waiting: waiting,
      waitingContainer: waitingContainer,
      feat: feat,
      featContainer: featContainer,
      cyan: cyan,
      cyanContainer: cyanContainer,
      purple: purple,
      purpleContainer: purpleContainer,
      orange: orange,
      orangeContainer: orangeContainer,
      red: red,
      redContainer: redStatusContainer,
      blue: blue,
      blueContainer: blueStatusContainer,
      green: green,
      greenContainer: greenStatusContainer,
      silver: silver,
      bronze: bronze,
      star: star,
      cardShadow: cardShadow,
      onCyan: onCyan,
      onPurple: onPurple,
      onOrange: onOrange,
      onRed: onRed,
      onBlue: onBlue,
      onGreen: onGreen,
      onSilver: onSilver,
      onBronze: onBronze,
      onAppsColor: onAppsColor,
      onViewColor: onViewColor,
      // Hatef brand
      brandSecondary: brandSecondary,
      peachGlowTop: peachGlowTop,
      peachGlowBottom: peachGlowBottom,
      mintTile: mintTile,
      mintTileStrong: mintTileStrong,
      catalogBadge: catalogBadge,
      onCatalogBadge: onCatalogBadge,
      catalogSoftAction: catalogSoftAction,
      onCatalogSoftAction: onCatalogSoftAction,
      staffMediatorBg: staffMediatorBg,
      staffCounselorBg: staffCounselorBg,
      hubSectionBg: hubSectionBg,
      newsFeaturePanel: newsFeaturePanel,
      newsFeatureDecor: newsFeatureDecor,
      newsChipIdle: newsChipIdle,
      gameStageDeep: gameStageDeep,
      gameStageMid: gameStageMid,
      gameGold: gameGold,
      gameNeon: gameNeon,
      gameCardBack: gameCardBack,
      onGameStage: onGameStage,
      // Studio / Ledger
      studioInk: studioInk,
      studioInkMid: studioInkMid,
      studioMist: studioMist,
      studioSoft: studioSoft,
      studioUploadTint: studioUploadTint,
      studioAccentSoft: studioAccentSoft,
      ledgerMint: ledgerMint,
      ledgerSky: ledgerSky,
      ledgerCoral: ledgerCoral,
      ledgerIndigo: ledgerIndigo,
      // Atelier catalog
      atelierCanvas: atelierCanvas,
      atelierRail: atelierRail,
      atelierRailActive: atelierRailActive,
      atelierSurface: atelierSurface,
      atelierInk: atelierInk,
      atelierGrid: atelierGrid,
      // Membership pass
      membershipPass: membershipPass,
      onMembershipPass: onMembershipPass,
      membershipPassMuted: membershipPassMuted,
      // Media overlay
      mediaScrim: mediaScrim,
      onMedia: onMedia,
      // Special
      viewColor: viewColor,
      appsColor: appsColor,
      managerColor: managerColor, // ✅ اضافه شد
      pairActionColor: pairActionColor,
      onPairActionColor: onPairActionColor,
      redlineColor: redlineColor,
      onRedlineColor: onRedlineColor,
    );
  }

  static Color _adjustColorForBrightness(Color color, bool isDark) {
    if (isDark) {
      final hsl = HSLColor.fromColor(color);
      return hsl.withLightness((hsl.lightness * 1.2).clamp(0.0, 1.0)).toColor();
    }
    return color;
  }

  static AppColorPalette get defaultPalette {
    return AppColorPalette.fromPrimary(
      AcnooAppColors.kPrimaryDefault,
      isDark: false,
    );
  }
}
// ============================================================
//  📌 Theme Extension
// ============================================================

class AppThemeColors extends ThemeExtension<AppThemeColors> {
  final AppColorPalette palette;

  const AppThemeColors({required this.palette});

  @override
  AppThemeColors copyWith({AppColorPalette? palette}) {
    return AppThemeColors(palette: palette ?? this.palette);
  }

  @override
  AppThemeColors lerp(ThemeExtension<AppThemeColors>? other, double t) {
    if (other is! AppThemeColors) return this;
    return AppThemeColors(
      palette: AppColorPalette.fromPrimary(
        Color.lerp(palette.primary500, other.palette.primary500, t)!,
        isDark: t < 0.5 ? palette.isDark : other.palette.isDark,
        mobileWhiteBgRequested: t < 0.5
            ? palette.mobileWhiteBg
            : other.palette.mobileWhiteBg,
      ),
    );
  }
}

// ============================================================
//  📌 Extension برای BuildContext
// ============================================================

// lib/app/core/theme/_color_palette.dart

extension AppThemeColorsExtension on BuildContext {
  AppColorPalette get palette {
    final theme = Theme.of(this);
    final extension = theme.extension<AppThemeColors>();
    return extension?.palette ?? AppColorPalette.defaultPalette;
  }

  // ---------- Structural ----------
  Color get surface => palette.surface;
  Color get surfaceContainerLowest => palette.surfaceContainerLowest;
  Color get surfaceContainerLow => palette.surfaceContainerLow;
  Color get surfaceContainer => palette.surfaceContainer;
  Color get surfaceContainerHigh => palette.surfaceContainerHigh;
  Color get surfaceContainerHighest => palette.surfaceContainerHighest;
  Color get background => palette.background;
  Color get scaffoldBackground => palette.scaffoldBackground;
  Color get cardBackground => palette.cardBackground;
  Color get dialogBackground => palette.dialogBackground;
  Color get drawerBackground => palette.drawerBackground;
  Color get popupBackground => palette.popupBackground;
  Color get menuBackground => palette.menuBackground;
  Color get inputBackground => palette.inputBackground;
  Color get tableHeaderBackground => palette.tableHeaderBackground;
  Color get tableRowBackground => palette.tableRowBackground;
  Color get onSurface => palette.onSurface;
  Color get onSurfaceVariant => palette.onSurfaceVariant;
  Color get divider => palette.divider;
  Color get outline => palette.outline;
  Color get outlineVariant => palette.outlineVariant;
  Color get cardShadowColor => palette.cardShadowColor;

  // ---------- Accent ----------
  Color get primary50 => palette.primary50;
  Color get primary100 => palette.primary100;
  Color get primary200 => palette.primary200;
  Color get primary300 => palette.primary300;
  Color get primary400 => palette.primary400;
  Color get primary500 => palette.primary500;
  Color get primary600 => palette.primary600;
  Color get primary700 => palette.primary700;
  Color get primary800 => palette.primary800;
  Color get primary900 => palette.primary900;
  Color get primaryHover => palette.primaryHover;
  Color get primaryPressed => palette.primaryPressed;
  Color get primaryFocused => palette.primaryFocused;
  Color get primaryDisabled => palette.primaryDisabled;
  Color get primaryContainer => palette.primaryContainer;
  Color get primaryContainerHover => palette.primaryContainerHover;
  Color get accentContainer => palette.accentContainer;
  Color get accentContainerHover => palette.accentContainerHover;
  Color get onAccentContainer => palette.onAccentContainer;
  Color get primaryBorder => palette.primaryBorder;
  Color get primaryOutline => palette.primaryOutline;
  Color get primary => palette.primary500;
  Color get selectionColor => palette.selectionColor;
  Color get rippleColor => palette.rippleColor;
  Color get highlightColor => palette.highlightColor;
  Color get hoverColor => palette.hoverColor;
  Color get focusColor => palette.focusColor;
  Color get onPrimary => palette.onPrimary;
  Color get onPrimaryContainer => palette.onPrimaryContainer;
  Color get onError => palette.onError;
  Color get onErrorContainer => palette.onErrorContainer;
  Color get onSuccess => palette.onSuccess;
  Color get onSuccessContainer => palette.onSuccessContainer;
  Color get onWarning => palette.onWarning;
  Color get onWarningContainer => palette.onWarningContainer;
  Color get onInfo => palette.onInfo;
  Color get onInfoContainer => palette.onInfoContainer;
  Color get success => palette.success;
  Color get successContainer => palette.successContainer;
  Color get error => palette.error;
  Color get errorContainer => palette.errorContainer;
  Color get warning => palette.warning;
  Color get warningContainer => palette.warningContainer;
  Color get info => palette.info;
  Color get infoContainer => palette.infoContainer;
  Color get waiting => palette.waiting;
  Color get waitingContainer => palette.waitingContainer;
  Color get feat => palette.feat;
  Color get featContainer => palette.featContainer;
  Color get cyan => palette.cyan;
  Color get cyanContainer => palette.cyanContainer;
  Color get purpleColor => palette.purple; // renamed to avoid conflict
  Color get purpleContainer => palette.purpleContainer;
  Color get orangeColor => palette.orange;
  Color get orangeContainer => palette.orangeContainer;
  Color get redColor => palette.red;
  Color get redStatusContainer => palette.redContainer;
  Color get blueColor => palette.blue;
  Color get blueStatusContainer => palette.blueContainer;
  Color get greenColor => palette.green;
  Color get greenStatusContainer => palette.greenContainer;
  Color get silver => palette.silver;
  Color get bronze => palette.bronze;
  Color get star => palette.star;
  Color get cardShadow => palette.cardShadow;
  Color get onCyan => palette.onCyan;
  Color get onPurple => palette.onPurple;
  Color get onOrange => palette.onOrange;
  Color get onRed => palette.onRed;
  Color get onBlue => palette.onBlue;
  Color get onGreen => palette.onGreen;
  Color get onSilver => palette.onSilver;
  Color get onBronze => palette.onBronze;
  Color get onAppsColor => palette.onAppsColor;
  Color get onViewColor => palette.onViewColor;

  // ---------- Hatef Brand Tokens ----------
  Color get brandSecondary => palette.brandSecondary;
  Color get peachGlowTop => palette.peachGlowTop;
  Color get peachGlowBottom => palette.peachGlowBottom;
  Color get mintTile => palette.mintTile;
  Color get mintTileStrong => palette.mintTileStrong;
  Color get catalogBadge => palette.catalogBadge;
  Color get onCatalogBadge => palette.onCatalogBadge;
  Color get catalogSoftAction => palette.catalogSoftAction;
  Color get onCatalogSoftAction => palette.onCatalogSoftAction;
  Color get staffMediatorBg => palette.staffMediatorBg;
  Color get staffCounselorBg => palette.staffCounselorBg;
  Color get hubSectionBg => palette.hubSectionBg;
  Color get newsFeaturePanel => palette.newsFeaturePanel;
  Color get newsFeatureDecor => palette.newsFeatureDecor;
  Color get newsChipIdle => palette.newsChipIdle;
  Color get gameStageDeep => palette.gameStageDeep;
  Color get gameStageMid => palette.gameStageMid;
  Color get gameGold => palette.gameGold;
  Color get gameNeon => palette.gameNeon;
  Color get gameCardBack => palette.gameCardBack;
  Color get onGameStage => palette.onGameStage;

  // ---------- Studio / Ledger ----------
  Color get studioInk => palette.studioInk;
  Color get studioInkMid => palette.studioInkMid;
  Color get studioMist => palette.studioMist;
  Color get studioSoft => palette.studioSoft;
  Color get studioUploadTint => palette.studioUploadTint;
  Color get studioAccentSoft => palette.studioAccentSoft;
  Color get ledgerMint => palette.ledgerMint;
  Color get ledgerSky => palette.ledgerSky;
  Color get ledgerCoral => palette.ledgerCoral;
  Color get ledgerIndigo => palette.ledgerIndigo;

  // ---------- Atelier Catalog ----------
  Color get atelierCanvas => palette.atelierCanvas;
  Color get atelierRail => palette.atelierRail;
  Color get atelierRailActive => palette.atelierRailActive;
  Color get atelierSurface => palette.atelierSurface;
  Color get atelierInk => palette.atelierInk;
  Color get atelierGrid => palette.atelierGrid;

  // ---------- Membership Pass ----------
  Color get membershipPass => palette.membershipPass;
  Color get onMembershipPass => palette.onMembershipPass;
  Color get membershipPassMuted => palette.membershipPassMuted;

  // ---------- Media Overlay ----------
  Color get mediaScrim => palette.mediaScrim;
  Color get onMedia => palette.onMedia;

  // ---------- Special Colors ----------
  Color get viewColor => palette.viewColor;
  Color get appsColor => palette.appsColor;
  Color get managerColor => palette.managerColor; // ✅ اضافه شد
  Color get pairActionColor => palette.pairActionColor;
  Color get onPairActionColor => palette.onPairActionColor;
  Color get redlineColor => palette.redlineColor;
  Color get onRedlineColor => palette.onRedlineColor;

  // ---------- پشتیبانی رنگ‌های قدیمی (Profile Settings) ----------
  Color get teal => palette.cyan;
  Color get tealContainer => palette.cyanContainer;
  Color get pink => palette.red;
  Color get pinkContainer => palette.redContainer;
}
