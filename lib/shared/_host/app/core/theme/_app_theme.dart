// lib/app/core/theme/_app_theme.dart

// 🐦 Flutter imports:
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/theme/_app_colors.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/_color_palette.dart';

abstract class AcnooAppTheme {
  static String _fontFamily = 'Vazirmatn';

  static void setFontFamily(String languageCode) {
    switch (languageCode) {
      case 'ar':
      case 'ur':
        _fontFamily = 'Vazirmatn';
        break;
      default:
        _fontFamily = 'Vazirmatn';
    }
  }

  // ============================================================
  //  ✅ متد اصلی: ساخت تم از پالت
  // ============================================================

  static ThemeData buildDynamicTheme({
    required Color primaryColor,
    required bool isDark,
    bool mobileWhiteBg = false,
  }) {
    final palette = AppColorPalette.fromPrimary(
      primaryColor,
      isDark: isDark,
      mobileWhiteBgRequested: mobileWhiteBg,
    );
    final baseTheme = isDark ? ThemeData.dark() : ThemeData.light();
    final textTheme = _getTextTheme(baseTheme.textTheme);

    // ============================================================
    //  📌 STRUCTURAL COLORS (از پالت - کاملاً خنثی)
    // ============================================================

    final surface = palette.surface;
    final onSurface = palette.onSurface;
    final surfaceContainer = palette.surfaceContainer;
    final surfaceContainerLow = palette.surfaceContainerLow;
    final surfaceContainerHigh = palette.surfaceContainerHigh;
    final surfaceContainerHighest = palette.surfaceContainerHighest;
    final background = palette.background;
    final scaffoldBackground = palette.scaffoldBackground;
    final cardBackground = palette.cardBackground;
    final dialogBackground = palette.dialogBackground;
    final drawerBackground = palette.drawerBackground;
    final popupBackground = palette.popupBackground;
    final menuBackground = palette.menuBackground;
    final inputBackground = palette.inputBackground;
    final tableHeaderBackground = palette.tableHeaderBackground;
    final tableRowBackground = palette.tableRowBackground;
    final onSurfaceVariant = palette.onSurfaceVariant;
    final divider = palette.divider;
    final outline = palette.outline;
    final outlineVariant = palette.outlineVariant;

    // ============================================================
    //  📌 ACCENT COLORS (از پالت - فقط برای اجزای تعاملی)
    // ============================================================

    final primary = palette.primary500;
    final onPrimary = palette.onPrimary;
    final primaryContainer = palette.primaryContainer;
    final onPrimaryContainer = palette.onPrimaryContainer;
    final error = palette.error;
    final onError = palette.onError;
    final errorContainer = palette.errorContainer;
    final onErrorContainer = palette.onErrorContainer;
    final selectionColor = palette.selectionColor;
    final rippleColor = palette.rippleColor;
    final highlightColor = palette.highlightColor;
    final hoverColor = palette.hoverColor;
    final focusColor = palette.focusColor;
    final surfaceTint = Colors.transparent;

    // ============================================================
    //  📌 SECONDARY & TERTIARY (از Neutral برای Structural)
    //  ⚠️ برای جلوگیری از نشت رنگ Primary به ساختار
    // ============================================================

    final secondary = palette.surfaceContainerHighest;
    final onSecondary = onSurface;
    final secondaryContainer = palette.surfaceContainerHigh;
    final onSecondaryContainer = onSurface;
    final tertiary = palette.outline;
    final onTertiary = onSurface;
    final tertiaryContainer = palette.surfaceContainer;
    final onTertiaryContainer = onSurfaceVariant;

    return baseTheme.copyWith(
      textTheme: textTheme,

      // ============================================================
      //  📌 ColorScheme (با Structural و Accent جدا)
      // ============================================================
      colorScheme: ColorScheme(
        brightness: isDark ? Brightness.dark : Brightness.light,

        // ---------- Accent (از Primary) ----------
        primary: primary,
        onPrimary: onPrimary,
        primaryContainer: primaryContainer,
        onPrimaryContainer: onPrimaryContainer,

        // ---------- Secondary (برای اجزای تعاملی) ----------
        secondary: secondary,
        onSecondary: onSecondary,
        secondaryContainer: secondaryContainer,
        onSecondaryContainer: onSecondaryContainer,

        // ---------- Tertiary (برای اجزای تعاملی) ----------
        tertiary: tertiary,
        onTertiary: onTertiary,
        tertiaryContainer: tertiaryContainer,
        onTertiaryContainer: onTertiaryContainer,

        // ---------- Error ----------
        error: error,
        onError: onError,
        errorContainer: errorContainer,
        onErrorContainer: onErrorContainer,

        // ---------- Structural (کاملاً خنثی) ----------
        surface: surface,
        onSurface: onSurface,
        surfaceContainerHighest: surfaceContainerHighest,
        surfaceContainerHigh: surfaceContainerHigh,
        surfaceContainer: surfaceContainer,
        surfaceContainerLow: surfaceContainerLow,
        surfaceContainerLowest: surface,

        // ---------- Outline & Shadow ----------
        outline: outline,
        outlineVariant: outlineVariant,
        shadow: palette.cardShadow,
        scrim: Colors.black.withValues(alpha: 0.3),

        // ---------- Inverse ----------
        inverseSurface: isDark
            ? AcnooAppColors.kWhiteColor
            : AcnooAppColors.kDark1,
        onInverseSurface: isDark
            ? AcnooAppColors.kDark1
            : AcnooAppColors.kWhiteColor,
        inversePrimary: palette.primary200,

        // ---------- Surface Tint ----------
        surfaceTint: surfaceTint,
      ),

      // ---------- Theme Extension ----------
      extensions: [AppThemeColors(palette: palette)],

      // ---------- Scaffold ----------
      scaffoldBackgroundColor: scaffoldBackground,

      // ---------- Primary ----------
      primaryColor: primary,
      primaryColorDark: palette.primary800,
      primaryColorLight: palette.primary200,

      // ---------- Surface ----------
      canvasColor: surface,
      cardColor: cardBackground,
      dividerColor: divider,

      // ---------- Feedback ----------
      focusColor: focusColor,
      hoverColor: hoverColor,
      highlightColor: highlightColor,
      splashColor: rippleColor,

      // ---------- AppBar ----------
      appBarTheme: _getAppBarTheme(isDark, palette),

      // ---------- Buttons ----------
      elevatedButtonTheme: _getElevatedButtonTheme(textTheme, palette),
      textButtonTheme: _getTextButtonTheme(palette),
      outlinedButtonTheme: _getOutlineButtonTheme(palette),
      iconButtonTheme: _getIconButtonTheme(palette),

      // ---------- Input ----------
      inputDecorationTheme: _getInputDecorationTheme(isDark, palette),

      // ---------- Cards ----------
      cardTheme: _getCardTheme(palette),

      // ---------- Dialog ----------
      dialogTheme: _getDialogTheme(isDark, palette),

      // ---------- Drawer ----------
      drawerTheme: _getDrawerTheme(isDark, palette),

      // ---------- Scrollbar ----------
      scrollbarTheme: _getScrollbarTheme(isDark),

      // ---------- Checkbox ----------
      checkboxTheme: _getCheckboxTheme(palette),

      // ---------- Radio ----------
      radioTheme: _getRadioTheme(palette),

      // ---------- Switch ----------
      switchTheme: _getSwitchTheme(palette),

      // ---------- TabBar ----------
      tabBarTheme: _getTabBarTheme(palette),

      // ---------- BottomNavigationBar ----------
      bottomNavigationBarTheme: _getBottomNavBarTheme(palette),

      // ---------- ProgressIndicator ----------
      progressIndicatorTheme: _getProgressIndicatorTheme(palette),

      // ---------- Tooltip ----------
      tooltipTheme: _getTooltipTheme(isDark),

      // ---------- PopupMenu ----------
      popupMenuTheme: _getPopupMenuTheme(isDark, palette),

      // ---------- SnackBar ----------
      snackBarTheme: _getSnackBarTheme(isDark),

      // ---------- ButtonBar ----------
      buttonBarTheme: _getButtonBarTheme(isDark),

      // ---------- FloatingActionButton ----------
      floatingActionButtonTheme: _getFloatingActionButtonTheme(palette),

      // ---------- NavigationRail ----------
      navigationRailTheme: _getNavigationRailTheme(palette),

      // ---------- Chip ----------
      chipTheme: _getChipTheme(palette),

      // ---------- ListTile ----------
      listTileTheme: _getListTileTheme(palette),

      // ---------- Menu ----------
      menuTheme: _getMenuTheme(isDark, palette),

      // ---------- BottomSheet ----------
      bottomSheetTheme: _getBottomSheetTheme(isDark, palette),

      // ---------- ExpansionTile ----------
      expansionTileTheme: _getExpansionTileTheme(palette),

      // ---------- DataTable ----------
      dataTableTheme: _getDataTableTheme(palette),

      // ---------- Badge ----------
      badgeTheme: _getBadgeTheme(palette),

      // ---------- ویجت‌های اضافی ----------
      searchBarTheme: _getSearchBarTheme(palette),
      searchViewTheme: _getSearchViewTheme(palette),
      datePickerTheme: _getDatePickerTheme(palette),
      timePickerTheme: _getTimePickerTheme(palette),
      navigationDrawerTheme: _getNavigationDrawerTheme(palette),
      navigationBarTheme: _getNavigationBarTheme(palette),
      filledButtonTheme: _getFilledButtonTheme(palette),
      segmentedButtonTheme: _getSegmentedButtonTheme(palette),
      sliderTheme: _getSliderTheme(palette),
      menuBarTheme: _getMenuBarTheme(palette),
      menuButtonTheme: _getMenuButtonTheme(palette),
      dropdownMenuTheme: _getDropdownMenuTheme(palette),
    );
  }

  // ============================================================
  //  📌 COMPONENT THEMES
  // ============================================================

  static AppBarTheme _getAppBarTheme(bool isDark, AppColorPalette p) {
    return AppBarTheme(
      backgroundColor: p.cardBackground,
      foregroundColor: p.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: p.onSurface,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        fontFamily: _fontFamily,
      ),
      iconTheme: IconThemeData(color: p.onSurface),
      actionsIconTheme: IconThemeData(color: p.onSurface),
      // AppBar بدون systemOverlayStyle صامت، استایل پیش‌فرض
      // SystemUiOverlayStyle.dark را تحمیل می‌کند که
      // systemNavigationBarColor سفید دارد — همان نوار سفیدِ مزاحمِ زیر
      // فوترِ شناور (خواست کاربر: آن فضا در اپ نباید باشد). پایه‌ی
      // applyAppChrome را اینجا هم اعلام می‌کنیم تا هر AppBar (تاپ‌بار
      // شل/ادمین) بازنویسی‌اش نکند.
      systemOverlayStyle: isDark
          ? const SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarBrightness: Brightness.dark,
              statusBarIconBrightness: Brightness.light,
              systemStatusBarContrastEnforced: false,
              systemNavigationBarColor: Colors.transparent,
              systemNavigationBarContrastEnforced: false,
              systemNavigationBarIconBrightness: Brightness.light,
            )
          : const SystemUiOverlayStyle(
              statusBarColor: Colors.white,
              statusBarBrightness: Brightness.light,
              statusBarIconBrightness: Brightness.dark,
              systemStatusBarContrastEnforced: false,
              systemNavigationBarColor: Colors.transparent,
              systemNavigationBarContrastEnforced: false,
              systemNavigationBarIconBrightness: Brightness.dark,
            ),
    );
  }

  static CardThemeData _getCardTheme(AppColorPalette p) {
    return CardThemeData(
      color: p.cardBackground,
      surfaceTintColor: Colors.transparent,
      elevation: 2,
      shadowColor: p.cardShadow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: p.outlineVariant, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
    );
  }

  static DialogThemeData _getDialogTheme(bool isDark, AppColorPalette p) {
    return DialogThemeData(
      backgroundColor: p.dialogBackground,
      surfaceTintColor: Colors.transparent,
      elevation: isDark ? 4 : 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titleTextStyle: TextStyle(
        color: p.onSurface,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        fontFamily: _fontFamily,
      ),
      contentTextStyle: TextStyle(
        color: p.onSurfaceVariant,
        fontSize: 14,
        fontFamily: _fontFamily,
      ),
    );
  }

  static DrawerThemeData _getDrawerTheme(bool isDark, AppColorPalette p) {
    return DrawerThemeData(
      backgroundColor: p.drawerBackground,
      surfaceTintColor: Colors.transparent,
      elevation: isDark ? 1 : 2,
      shadowColor: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
      ),
    );
  }

  static TextButtonThemeData _getTextButtonTheme(AppColorPalette p) {
    return TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.primary500,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        textStyle: TextStyle(
          fontWeight: FontWeight.w600,
          fontFamily: _fontFamily,
        ),
      ),
    );
  }

  static IconButtonThemeData _getIconButtonTheme(AppColorPalette p) {
    return IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: p.primary500,
        hoverColor: p.hoverColor,
        splashFactory: InkRipple.splashFactory,
      ),
    );
  }

  static ElevatedButtonThemeData _getElevatedButtonTheme(
    TextTheme baseTextTheme,
    AppColorPalette p,
  ) {
    return ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        visualDensity: VisualDensity.standard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        backgroundColor: p.primary500,
        foregroundColor: p.onPrimary,
        textStyle: baseTextTheme.bodyLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
        elevation: 0,
        shadowColor: Colors.transparent,
      ),
    );
  }

  static OutlinedButtonThemeData _getOutlineButtonTheme(AppColorPalette p) {
    return OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        visualDensity: VisualDensity.standard,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        side: BorderSide(color: p.primaryOutline, width: 1.5),
        foregroundColor: p.primary500,
      ),
    );
  }

  static InputDecorationTheme _getInputDecorationTheme(
    bool isDark,
    AppColorPalette p,
  ) {
    OutlineInputBorder _border({Color? color}) {
      return OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(8)),
        borderSide: BorderSide(width: 1.5, color: color ?? p.outline),
      );
    }

    return InputDecorationTheme(
      contentPadding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
      isDense: true,
      isCollapsed: false,
      enabledBorder: _border(),
      focusedBorder: _border(color: p.primary500),
      errorBorder: _border(color: p.error),
      focusedErrorBorder: _border(color: p.error),
      disabledBorder: _border(color: p.outlineVariant),
      floatingLabelStyle: TextStyle(
        fontWeight: FontWeight.w600,
        color: p.primary500,
        fontFamily: _fontFamily,
      ),
      hintStyle: TextStyle(
        fontWeight: FontWeight.normal,
        color: p.onSurfaceVariant,
        fontFamily: _fontFamily,
      ),
      labelStyle: TextStyle(
        fontWeight: FontWeight.w500,
        color: p.onSurfaceVariant,
        fontFamily: _fontFamily,
      ),
      errorStyle: TextStyle(
        color: p.error,
        fontSize: 12,
        fontFamily: _fontFamily,
      ),
      fillColor: p.inputBackground,
      filled: true,
    );
  }

  static ScrollbarThemeData _getScrollbarTheme(bool isDark) {
    return ScrollbarThemeData(
      thumbVisibility: WidgetStateProperty.all<bool?>(true),
      trackVisibility: WidgetStateProperty.all<bool?>(true),
      trackColor: WidgetStateProperty.all<Color?>(
        isDark ? AcnooAppColors.kDark3 : AcnooAppColors.kNeutral200,
      ),
      thumbColor: WidgetStateProperty.all<Color?>(
        isDark ? AcnooAppColors.kDark2 : AcnooAppColors.kWhiteColor,
      ),
      thickness: WidgetStateProperty.all<double?>(6),
      trackBorderColor: WidgetStateProperty.all<Color?>(Colors.transparent),
      crossAxisMargin: 2,
      mainAxisMargin: 2,
      radius: const Radius.circular(24),
      interactive: true,
    );
  }

  static CheckboxThemeData _getCheckboxTheme(AppColorPalette p) {
    return CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith<Color>((states) {
        if (states.contains(WidgetState.selected)) return p.primary500;
        return p.outline;
      }),
      checkColor: WidgetStateProperty.resolveWith<Color>((states) {
        if (states.contains(WidgetState.selected)) return p.onPrimary;
        return p.onSurfaceVariant;
      }),
      side: WidgetStateBorderSide.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return BorderSide(color: p.primary500, width: 2);
        }
        return BorderSide(color: p.outline, width: 1.5);
      }),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    );
  }

  static RadioThemeData _getRadioTheme(AppColorPalette p) {
    return RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith<Color>((states) {
        if (states.contains(WidgetState.selected)) return p.primary500;
        return p.outline;
      }),
      overlayColor: WidgetStateProperty.resolveWith<Color>(
        (states) => p.rippleColor,
      ),
    );
  }

  static SwitchThemeData _getSwitchTheme(AppColorPalette p) {
    return SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith<Color>((states) {
        if (states.contains(WidgetState.selected)) return p.primary500;
        return AcnooAppColors.kWhiteColor;
      }),
      trackColor: WidgetStateProperty.resolveWith<Color>((states) {
        if (states.contains(WidgetState.selected))
          return p.primary500.withValues(alpha: 0.5);
        return AcnooAppColors.kNeutral300;
      }),
      overlayColor: WidgetStateProperty.resolveWith<Color>(
        (states) => p.rippleColor,
      ),
    );
  }

  static TabBarThemeData _getTabBarTheme(AppColorPalette p) {
    return TabBarThemeData(
      labelColor: p.primary500,
      unselectedLabelColor: p.onSurfaceVariant,
      indicatorColor: p.primary500,
      dividerColor: p.divider,
      labelStyle: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        fontFamily: _fontFamily,
      ),
      unselectedLabelStyle: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        fontFamily: _fontFamily,
      ),
      indicatorSize: TabBarIndicatorSize.tab,
    );
  }

  static BottomNavigationBarThemeData _getBottomNavBarTheme(AppColorPalette p) {
    // بک‌گراند شفاف: فوترهای curved شناور (ادمین/مشتری/آزمون/مالی/دوره)
    // نباید یک نوار توپُر پشت کارت بکشند؛ خودِ کارت رنگ سطح دارد.
    return BottomNavigationBarThemeData(
      backgroundColor: Colors.transparent,
      selectedItemColor: p.primary500,
      unselectedItemColor: p.onSurfaceVariant,
      selectedLabelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        fontFamily: _fontFamily,
      ),
      unselectedLabelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        fontFamily: _fontFamily,
      ),
      elevation: 0,
      type: BottomNavigationBarType.fixed,
    );
  }

  static ProgressIndicatorThemeData _getProgressIndicatorTheme(
    AppColorPalette p,
  ) {
    return ProgressIndicatorThemeData(
      color: p.primary500,
      linearTrackColor: p.outlineVariant,
      circularTrackColor: p.outlineVariant,
      refreshBackgroundColor: p.surface,
    );
  }

  static TooltipThemeData _getTooltipTheme(bool isDark) {
    return TooltipThemeData(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        color: isDark ? AcnooAppColors.kDark2 : AcnooAppColors.kNeutral800,
      ),
      textStyle: TextStyle(
        color: AcnooAppColors.kWhiteColor,
        fontSize: 12,
        fontFamily: _fontFamily,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    );
  }

  static PopupMenuThemeData _getPopupMenuTheme(bool isDark, AppColorPalette p) {
    return PopupMenuThemeData(
      color: p.popupBackground,
      surfaceTintColor: Colors.transparent,
      elevation: isDark ? 4 : 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: p.outlineVariant, width: isDark ? 0.5 : 1),
      ),
      textStyle: TextStyle(
        color: p.onSurface,
        fontSize: 14,
        fontFamily: _fontFamily,
      ),
    );
  }

  static SnackBarThemeData _getSnackBarTheme(bool isDark) {
    return SnackBarThemeData(
      backgroundColor: isDark
          ? AcnooAppColors.kDark2
          : AcnooAppColors.kNeutral800,
      contentTextStyle: TextStyle(
        color: AcnooAppColors.kWhiteColor,
        fontSize: 14,
        fontFamily: _fontFamily,
      ),
      actionTextColor: isDark
          ? AcnooAppColors.kPrimary300
          : AcnooAppColors.kPrimary400,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      behavior: SnackBarBehavior.floating,
    );
  }

  static ButtonBarThemeData _getButtonBarTheme(bool isDark) {
    return ButtonBarThemeData(
      alignment: MainAxisAlignment.end,
      buttonPadding: const EdgeInsets.symmetric(horizontal: 8),
      buttonMinWidth: 64,
      buttonHeight: 36,
    );
  }

  static FloatingActionButtonThemeData _getFloatingActionButtonTheme(
    AppColorPalette p,
  ) {
    return FloatingActionButtonThemeData(
      backgroundColor: p.primary500,
      foregroundColor: p.onPrimary,
      elevation: 6,
      hoverElevation: 8,
      disabledElevation: 0,
      focusElevation: 8,
      highlightElevation: 8,
      shape: const CircleBorder(),
      extendedSizeConstraints: const BoxConstraints.tightFor(height: 48),
    );
  }

  static NavigationRailThemeData _getNavigationRailTheme(AppColorPalette p) {
    return NavigationRailThemeData(
      backgroundColor: p.surface,
      selectedIconTheme: IconThemeData(color: p.primary500),
      unselectedIconTheme: IconThemeData(color: p.onSurfaceVariant),
      selectedLabelTextStyle: TextStyle(
        color: p.primary500,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        fontFamily: _fontFamily,
      ),
      unselectedLabelTextStyle: TextStyle(
        color: p.onSurfaceVariant,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        fontFamily: _fontFamily,
      ),
      elevation: 0,
      groupAlignment: -1,
    );
  }

  static ChipThemeData _getChipTheme(AppColorPalette p) {
    return ChipThemeData(
      backgroundColor: p.surfaceContainer,
      deleteIconColor: p.onSurfaceVariant,
      disabledColor: p.outlineVariant,
      labelStyle: TextStyle(
        color: p.onSurface,
        fontSize: 13,
        fontFamily: _fontFamily,
      ),
      secondaryLabelStyle: TextStyle(
        color: p.onSurface,
        fontSize: 13,
        fontFamily: _fontFamily,
      ),
      elevation: 0,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: p.outline, width: 1),
      ),
      selectedColor: p.accentContainer,
      secondarySelectedColor: p.accentContainerHover,
      pressElevation: 2,
    );
  }

  // ============================================================
  //  ✅ LISTTILE THEME - اصلاح شده برای رفع خطا
  // ============================================================

  static ListTileThemeData _getListTileTheme(AppColorPalette p) {
    return ListTileThemeData(
      textColor: p.onSurface,
      iconColor: p.onSurfaceVariant,
      // ✅ اصلاح: استفاده از null به جای Colors.transparent
      tileColor: null,
      selectedTileColor: p.accentContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      dense: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      horizontalTitleGap: 16,
      minVerticalPadding: 8,
      style: ListTileStyle.list,
      selectedColor: p.primary500,
      subtitleTextStyle: TextStyle(
        color: p.onSurfaceVariant,
        fontSize: 14,
        fontFamily: _fontFamily,
      ),
      titleTextStyle: TextStyle(
        color: p.onSurface,
        fontSize: 16,
        fontWeight: FontWeight.w500,
        fontFamily: _fontFamily,
      ),
      leadingAndTrailingTextStyle: TextStyle(
        color: p.onSurfaceVariant,
        fontSize: 14,
        fontFamily: _fontFamily,
      ),
    );
  }

  // ============================================================
  //  📌 ادامه COMPONENT THEMES
  // ============================================================

  static MenuThemeData _getMenuTheme(bool isDark, AppColorPalette p) {
    return MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStateProperty.all(p.menuBackground),
        surfaceTintColor: WidgetStateProperty.all(Colors.transparent),
        elevation: WidgetStateProperty.all(isDark ? 4 : 2),
        shape: WidgetStateProperty.all(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: p.outlineVariant, width: isDark ? 0.5 : 1),
          ),
        ),
      ),
    );
  }

  static BottomSheetThemeData _getBottomSheetTheme(
    bool isDark,
    AppColorPalette p,
  ) {
    return BottomSheetThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      elevation: isDark ? 2 : 1,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
      ),
      modalBackgroundColor: p.surface,
      modalElevation: isDark ? 4 : 2,
      showDragHandle: true,
      dragHandleColor: p.onSurfaceVariant,
    );
  }

  static ExpansionTileThemeData _getExpansionTileTheme(AppColorPalette p) {
    return ExpansionTileThemeData(
      backgroundColor: Colors.transparent,
      collapsedBackgroundColor: Colors.transparent,
      textColor: p.onSurface,
      collapsedTextColor: p.onSurface,
      iconColor: p.primary500,
      collapsedIconColor: p.primary500,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: p.outlineVariant, width: 1),
      ),
      collapsedShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: p.outlineVariant, width: 1),
      ),
      tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    );
  }

  static DataTableThemeData _getDataTableTheme(AppColorPalette p) {
    return DataTableThemeData(
      headingTextStyle: TextStyle(
        color: p.onSurface,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        fontFamily: _fontFamily,
      ),
      dataTextStyle: TextStyle(
        color: p.onSurface,
        fontSize: 13,
        fontFamily: _fontFamily,
      ),
      headingRowColor: WidgetStateProperty.resolveWith<Color>(
        (states) => p.tableHeaderBackground,
      ),
      dataRowColor: WidgetStateProperty.resolveWith<Color>((states) {
        if (states.contains(WidgetState.selected)) return p.selectionColor;
        return p.tableRowBackground;
      }),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.outlineVariant, width: 1),
      ),
      dividerThickness: 1,
      columnSpacing: 24,
      horizontalMargin: 16,
      headingRowHeight: 48,
      dataRowMinHeight: 40,
      dataRowMaxHeight: 56,
    );
  }

  static BadgeThemeData _getBadgeTheme(AppColorPalette p) {
    return BadgeThemeData(
      backgroundColor: p.primary500,
      textColor: p.onPrimary,
      textStyle: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        fontFamily: _fontFamily,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      smallSize: 8,
      largeSize: 16,
      alignment: Alignment.topRight,
    );
  }

  // ============================================================
  //  🛠️ تم‌های ویجت‌های اضافی
  // ============================================================

  static SearchBarThemeData _getSearchBarTheme(AppColorPalette p) {
    return SearchBarThemeData(
      backgroundColor: WidgetStateProperty.all(p.inputBackground),
      surfaceTintColor: WidgetStateProperty.all(Colors.transparent),
      overlayColor: WidgetStateProperty.all(p.hoverColor),
      elevation: WidgetStateProperty.all(0),
      side: WidgetStateProperty.all(BorderSide(color: p.outline, width: 1)),
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      padding: WidgetStateProperty.all(
        const EdgeInsets.symmetric(horizontal: 16),
      ),
      textStyle: WidgetStateProperty.all(
        TextStyle(color: p.onSurface, fontFamily: _fontFamily, fontSize: 14),
      ),
      hintStyle: WidgetStateProperty.all(
        TextStyle(
          color: p.onSurfaceVariant,
          fontFamily: _fontFamily,
          fontSize: 14,
        ),
      ),
    );
  }

  static DatePickerThemeData _getDatePickerTheme(AppColorPalette p) {
    return DatePickerThemeData(
      backgroundColor: p.dialogBackground,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: p.primary500,
      headerForegroundColor: p.onPrimary,
      dayForegroundColor: WidgetStateProperty.resolveWith<Color>((states) {
        if (states.contains(WidgetState.selected)) return p.onPrimary;
        return p.onSurface;
      }),
      dayBackgroundColor: WidgetStateProperty.resolveWith<Color>((states) {
        if (states.contains(WidgetState.selected)) return p.primary500;
        return Colors.transparent;
      }),
      dayOverlayColor: WidgetStateProperty.all(p.rippleColor),
      todayForegroundColor: WidgetStateProperty.all(p.primary500),
      todayBorder: BorderSide(color: p.primary500, width: 1),
      yearForegroundColor: WidgetStateProperty.resolveWith<Color>((states) {
        if (states.contains(WidgetState.selected)) return p.onPrimary;
        return p.onSurface;
      }),
      yearBackgroundColor: WidgetStateProperty.resolveWith<Color>((states) {
        if (states.contains(WidgetState.selected)) return p.primary500;
        return Colors.transparent;
      }),
      dividerColor: p.divider,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
    );
  }

  static TimePickerThemeData _getTimePickerTheme(AppColorPalette p) {
    return TimePickerThemeData(
      backgroundColor: p.dialogBackground,
      dialBackgroundColor: p.surfaceContainer,
      dialHandColor: p.primary500,
      entryModeIconColor: p.onSurfaceVariant,
      hourMinuteColor: WidgetStateColor.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return p.accentContainer;
        return p.surfaceContainer;
      }),
      hourMinuteTextColor: WidgetStateColor.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return p.onAccentContainer;
        }
        return p.onSurface;
      }),
      dayPeriodColor: WidgetStateColor.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return p.accentContainer;
        return p.surfaceContainer;
      }),
      dayPeriodTextColor: WidgetStateColor.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return p.onAccentContainer;
        }
        return p.onSurfaceVariant;
      }),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
  }

  static NavigationDrawerThemeData _getNavigationDrawerTheme(
    AppColorPalette p,
  ) {
    return NavigationDrawerThemeData(
      backgroundColor: p.drawerBackground,
      surfaceTintColor: Colors.transparent,
      indicatorColor: p.accentContainer,
      iconTheme: WidgetStateProperty.resolveWith<IconThemeData>((states) {
        return IconThemeData(
          color: states.contains(WidgetState.selected)
              ? p.onAccentContainer
              : p.onSurfaceVariant,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          color: selected ? p.onAccentContainer : p.onSurfaceVariant,
          fontFamily: _fontFamily,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          fontSize: 14,
        );
      }),
    );
  }

  static FilledButtonThemeData _getFilledButtonTheme(AppColorPalette p) {
    return FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      ),
    );
  }

  static SearchViewThemeData _getSearchViewTheme(AppColorPalette p) {
    return SearchViewThemeData(
      backgroundColor: p.popupBackground,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      side: BorderSide(color: p.outlineVariant, width: 1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      headerTextStyle: TextStyle(
        color: p.onSurface,
        fontFamily: _fontFamily,
        fontSize: 16,
      ),
      headerHintStyle: TextStyle(
        color: p.onSurfaceVariant,
        fontFamily: _fontFamily,
        fontSize: 16,
      ),
    );
  }

  static NavigationBarThemeData _getNavigationBarTheme(AppColorPalette p) {
    return NavigationBarThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      indicatorColor: p.accentContainer,
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      iconTheme: WidgetStateProperty.resolveWith<IconThemeData>((states) {
        return IconThemeData(
          color: states.contains(WidgetState.selected)
              ? p.onAccentContainer
              : p.onSurfaceVariant,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          color: selected ? p.onSurface : p.onSurfaceVariant,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          fontSize: 12,
          fontFamily: _fontFamily,
        );
      }),
      height: 64,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    );
  }

  static SliderThemeData _getSliderTheme(AppColorPalette p) {
    return SliderThemeData(
      activeTrackColor: p.primary500,
      inactiveTrackColor: p.outlineVariant,
      secondaryActiveTrackColor: p.primaryDisabled,
      thumbColor: p.primary500,
      overlayColor: p.rippleColor,
      valueIndicatorColor: p.primary500,
      valueIndicatorTextStyle: TextStyle(
        color: p.onPrimary,
        fontFamily: _fontFamily,
        fontSize: 12,
      ),
      trackHeight: 4,
      disabledActiveTrackColor: p.primaryDisabled,
      disabledInactiveTrackColor: p.outlineVariant,
      disabledThumbColor: p.primaryDisabled,
    );
  }

  static MenuBarThemeData _getMenuBarTheme(AppColorPalette p) {
    return MenuBarThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStateProperty.all(p.menuBackground),
        surfaceTintColor: WidgetStateProperty.all(Colors.transparent),
        elevation: WidgetStateProperty.all(1),
        side: WidgetStateProperty.all(
          BorderSide(color: p.outlineVariant, width: 1),
        ),
      ),
    );
  }

  static MenuButtonThemeData _getMenuButtonTheme(AppColorPalette p) {
    return MenuButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.disabled)) return p.outline;
          return p.onSurface;
        }),
        overlayColor: WidgetStateProperty.all(p.rippleColor),
        textStyle: WidgetStateProperty.all(
          TextStyle(fontFamily: _fontFamily, fontSize: 14),
        ),
      ),
    );
  }

  static DropdownMenuThemeData _getDropdownMenuTheme(AppColorPalette p) {
    return DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: WidgetStateProperty.all(p.menuBackground),
        surfaceTintColor: WidgetStateProperty.all(Colors.transparent),
        elevation: WidgetStateProperty.all(2),
        shape: WidgetStateProperty.all(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: p.outlineVariant, width: 1),
          ),
        ),
      ),
      textStyle: TextStyle(color: p.onSurface, fontFamily: _fontFamily),
    );
  }

  static SegmentedButtonThemeData _getSegmentedButtonTheme(AppColorPalette p) {
    return SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: p.surface,
        foregroundColor: p.onSurfaceVariant,
        selectedBackgroundColor: p.accentContainer,
        selectedForegroundColor: p.onAccentContainer,
        side: BorderSide(color: p.outline, width: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  // ============================================================
  //  📌 متدهای قبلی (برای سازگاری Backward)
  // ============================================================

  static ThemeData kLightTheme() {
    return buildDynamicTheme(
      primaryColor: AcnooAppColors.kPrimaryDefault,
      isDark: false,
    );
  }

  static ThemeData kDarkTheme() {
    return buildDynamicTheme(
      primaryColor: AcnooAppColors.kPrimaryDefault,
      isDark: true,
    );
  }

  static TextTheme _getTextTheme(TextTheme baseTextTheme) {
    // ⚠️ این متد عمداً هیچ سایز/وزن/ارتفاع‌خطی را عوض نمی‌کند تا پیش‌فرضِ
    //    Materialِ صفحاتِ دیگر (سایدبار، دسکتاپ، جداول…) دست‌نخورده بماند.
    //    تنها اصلاحِ سراسری: فونت + letterSpacing صفر (رفعِ باگِ حروفِ لاتین رویِ
    //    Vazirmatn). «قانونِ سایز» فقط از مسیرِ `context.ts.*` رویِ صفحاتِ موبایل
    //    اعمال می‌شود (نگاه: core/theme/_typography.dart).
    TextStyle fix(TextStyle? base) =>
        (base ?? const TextStyle()).copyWith(
          fontFamily: _fontFamily,
          letterSpacing: 0,
        );

    return baseTextTheme.copyWith(
      displayLarge: fix(baseTextTheme.displayLarge),
      displayMedium: fix(baseTextTheme.displayMedium),
      displaySmall: fix(baseTextTheme.displaySmall),
      headlineLarge: fix(baseTextTheme.headlineLarge),
      headlineMedium: fix(baseTextTheme.headlineMedium),
      headlineSmall: fix(baseTextTheme.headlineSmall),
      titleLarge: fix(baseTextTheme.titleLarge),
      titleMedium: fix(baseTextTheme.titleMedium),
      titleSmall: fix(baseTextTheme.titleSmall),
      bodyLarge: fix(baseTextTheme.bodyLarge),
      bodyMedium: fix(baseTextTheme.bodyMedium),
      bodySmall: fix(baseTextTheme.bodySmall),
      labelLarge: fix(baseTextTheme.labelLarge),
      labelMedium: fix(baseTextTheme.labelMedium),
      labelSmall: fix(baseTextTheme.labelSmall),
    );
  }
}
