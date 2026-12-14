import 'dart:math' as math;
// lib/app/pages/authentication/widgets/login_page_shell.dart
//
// پوستهٔ ورود/عضویت (چیدمان سامان، رنگ و تصویر جانا):
//  • دسکتاپ: صحنهٔ تمام‌صفحه + کارت سفید ثابت در سمت راست فیزیکی
//  • موبایل شماره: پس‌زمینهٔ کرم + برگ کم‌رنگ + برند + فرم تخت
//  • موبایل کد: هیروی موج‌دار + قفل (بدون پوشش تیره)
//  • موبایل تشکیل پرونده: هدر پروفایل + شیت سفید

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_chrome.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_dial_pane.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_equalizer.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_loom.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_style.dart';

final Uri kLoginApkDownloadUri = Uri.parse(
  '${AppConfig.serverAssetBase}/hatef.apk',
);

Future<void> _openExternalUrl(Uri uri) async {
  try {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok) {
      ToastService().showErrorGlobal('امکان باز کردن لینک دانلود وجود ندارد');
    }
  } catch (_) {
    ToastService().showErrorGlobal('امکان باز کردن لینک دانلود وجود ندارد');
  }
}

Future<void> openLoginApkDownload() => _openExternalUrl(kLoginApkDownloadUri);

/// بلوک دانلود اندروید (APK از سایت رسمی) — بدون iOS.
class LoginStoreDownloadButtons extends StatelessWidget {
  const LoginStoreDownloadButtons({
    super.key,
    this.compact = false,
    this.expand = false,
  });

  final bool compact;

  /// سازگاری با فراخوانی‌های قبلی.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    if (isNativeApp) return const SizedBox.shrink();

    final theme = LoginTheme.of(context);
    final iconSize = compact ? 24.0 : 30.0;
    final labelSize = compact ? 12.0 : 13.5;
    final titleSize = compact ? 12.5 : 14.5;
    final colPad = compact ? 18.0 : 22.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (!compact) ...[
          Text(
            'دانلود اپلیکیشن',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontWeight: FontWeight.w800,
              fontSize: titleSize,
              height: 1.3,
              color: theme.navy,
            ),
          ),
          const SizedBox(height: 14),
        ],
        _StoreAction(
          key: const Key('downloadApkLink'),
          label: 'دانلود اندروید',
          icon: Icons.android_rounded,
          onTap: openLoginApkDownload,
          iconSize: iconSize,
          fontSize: labelSize,
          padH: colPad,
        ),
      ],
    );
  }
}

class _StoreAction extends StatelessWidget {
  const _StoreAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    required this.iconSize,
    required this.fontSize,
    required this.padH,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final double iconSize;
  final double fontSize;
  final double padH;

  @override
  Widget build(BuildContext context) {
    final theme = LoginTheme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        splashColor: theme.storeIcon.withValues(alpha: 0.10),
        highlightColor: theme.storeIcon.withValues(alpha: 0.05),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: padH, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: theme.storeIcon, size: iconSize),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontWeight: FontWeight.w700,
                  fontSize: fontSize,
                  height: 1.25,
                  color: theme.navy,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LoginPageShell extends StatelessWidget {
  const LoginPageShell({
    super.key,
    required this.card,
    this.mobileStep = LoginMobileStep.phone,
    this.variant = LoginShellVariant.admin,
    this.visualStep = LoginVisualStep.phone,
    this.phoneDigitCount = 0,
    this.phoneDigits = const <int>[],
    this.otpDigits = const <int>[],
    this.otpClock = '',
    this.otpFocusIndex = 0,
    this.otpError = false,
    this.otpOk = false,
    this.onOtpDigitTap,
  });

  final Widget card;
  final LoginMobileStep mobileStep;
  final LoginShellVariant variant;
  final LoginVisualStep visualStep;
  final int phoneDigitCount;
  final List<int> phoneDigits;
  final List<int> otpDigits;
  final String otpClock;
  final int otpFocusIndex;
  final bool otpError;
  final bool otpOk;
  final ValueChanged<int>? onOtpDigitTap;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 900;
    final theme = LoginTheme.of(context);

    return Scaffold(
      backgroundColor:
          isDesktop ? LoginBrandGradients.stageBg : theme.card,
      body: isDesktop
          ? _DesktopDialShell(
              card: card,
              visualStep: visualStep,
              phoneDigitCount: phoneDigitCount,
              otpDigits: otpDigits,
              otpClock: otpClock,
              otpFocusIndex: otpFocusIndex,
              onOtpDigitTap: onOtpDigitTap,
            )
          : (variant == LoginShellVariant.hatef
              ? _HatefMobileShell(
                  card: card,
                  visualStep: visualStep,
                  otpDigits: otpDigits,
                  otpFocusIndex: otpFocusIndex,
                  otpError: otpError,
                  otpOk: otpOk,
                  onOtpDigitTap: onOtpDigitTap,
                )
              : _AdminMobileShell(
                  card: card,
                  visualStep: visualStep,
                  otpDigits: otpDigits,
                  phoneDigits: phoneDigits,
                )),
    );
  }
}

class _DesktopDialShell extends StatelessWidget {
  const _DesktopDialShell({
    required this.card,
    required this.visualStep,
    required this.phoneDigitCount,
    required this.otpDigits,
    required this.otpClock,
    this.otpFocusIndex = 0,
    this.onOtpDigitTap,
  });

  final Widget card;
  final LoginVisualStep visualStep;
  final int phoneDigitCount;
  final List<int> otpDigits;
  final String otpClock;
  final int otpFocusIndex;
  final ValueChanged<int>? onOtpDigitTap;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final scale = math.min(size.width / 1440, size.height / 900);

    return ColoredBox(
      color: LoginBrandGradients.stageBg,
      child: Center(
        child: SizedBox(
          width: 1440 * scale,
          height: 900 * scale,
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: 1440,
              height: 900,
              child: DecoratedBox(
                decoration: const BoxDecoration(color: Colors.white),
                // HTML: .dialpane { left:0 } · .pane { right:0 }
                // Force LTR row so RTL app locale does not mirror the stage.
                child: Row(
                  textDirection: TextDirection.ltr,
                  children: [
                    SizedBox(
                      width: 840,
                      height: 900,
                      child: LoginDialPane(
                        step: visualStep,
                        phoneDigitCount: phoneDigitCount,
                        otpDigits: otpDigits,
                        otpClock: otpClock,
                        otpFocusIndex: otpFocusIndex,
                        onOtpDigitTap: onOtpDigitTap,
                      ),
                    ),
                    SizedBox(
                      width: 600,
                      height: 900,
                      child: _DesktopPane(card: card),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopPane extends StatelessWidget {
  const _DesktopPane({required this.card});
  final Widget card;

  @override
  Widget build(BuildContext context) {
    final theme = LoginTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(90, 56, 90, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SmartImage.asset(
                LoginAssets.brandLogo,
                height: 40,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.low,
                errorBuilder: (_, __, ___) =>
                    Icon(Icons.apps_rounded, color: theme.primary),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF5F3),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'پنل مدیریت',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF12505F),
                  ),
                ),
              ),
            ],
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Align(
                alignment: Alignment.center,
                child: SingleChildScrollView(
                  child: LoginCardFrame(
                    opacity: 1,
                    flat: true,
                    child: card,
                  ),
                ),
              ),
            ),
          ),
          // HTML .foot — پشتیبانی + نسخهٔ ۲.۴
          Container(
            height: 72,
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0xFFEEF1F4))),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'مشکل در ورود؟ با پشتیبانی مرکز تماس بگیرید.',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    color: theme.muted,
                  ),
                ),
                Text(
                  'نسخهٔ ۲.۴',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    color: theme.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminMobileShell extends StatelessWidget {
  const _AdminMobileShell({
    required this.card,
    required this.visualStep,
    required this.otpDigits,
    this.phoneDigits = const [],
  });

  final Widget card;
  final LoginVisualStep visualStep;
  final List<int> otpDigits;
  final List<int> phoneDigits;

  @override
  Widget build(BuildContext context) {
    final theme = LoginTheme.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    final hideEq = visualStep == LoginVisualStep.role ||
        visualStep == LoginVisualStep.fallback ||
        visualStep == LoginVisualStep.blocked;
    final onOtp = visualStep == LoginVisualStep.otp;
    final eqDigits = onOtp ? otpDigits : phoneDigits;
    final eqCols = onOtp ? 6 : 10;

    return ColoredBox(
      color: Colors.white,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(28, 12, 28, bottom + 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          SmartImage.asset(
                            LoginAssets.brandLogo,
                            height: 28,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Icon(
                              Icons.apps_rounded,
                              color: theme.primary,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: LoginBrandGradients.ink,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF7FC7D7),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                const Text(
                                  'پنل مدیریت',
                                  style: TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      LoginAdminHero(step: visualStep),
                      LoginEqualizer(
                        digits: eqDigits,
                        hidden: hideEq,
                        columns: eqCols,
                      ),
                      LoginCardFrame(
                        opacity: 1,
                        flat: true,
                        child: card,
                      ),
                      const Spacer(),
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Text(
                          'مشکل در ورود؟ با پشتیبانی مرکز تماس بگیرید.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 12.5,
                            color: theme.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HatefMobileShell extends StatelessWidget {
  const _HatefMobileShell({
    required this.card,
    required this.visualStep,
    required this.otpDigits,
    required this.otpFocusIndex,
    required this.otpError,
    required this.otpOk,
    this.onOtpDigitTap,
  });

  final Widget card;
  final LoginVisualStep visualStep;
  final List<int> otpDigits;
  final int otpFocusIndex;
  final bool otpError;
  final bool otpOk;
  final ValueChanged<int>? onOtpDigitTap;

  @override
  Widget build(BuildContext context) {
    final theme = LoginTheme.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    final compact = visualStep == LoginVisualStep.signup ||
        visualStep == LoginVisualStep.blocked ||
        visualStep == LoginVisualStep.role;

    return ColoredBox(
      color: const Color(0xFFFEFDFB),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.7, -0.4),
                    radius: 1.1,
                    colors: [
                      LoginBrandGradients.peach.withValues(alpha: 0.16),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(28, 14, 28, 0),
                  child: Row(
                    children: [
                      SmartImage.asset(
                        LoginAssets.brandLogo,
                        height: 30,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) =>
                            Icon(Icons.apps_rounded, color: theme.primary),
                      ),
                      const Spacer(),
                      Text(
                        'راهنما',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 13,
                          color: theme.muted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: LoginLoom(
                    step: visualStep,
                    otpDigits: otpDigits,
                    otpFocusIndex: otpFocusIndex,
                    otpError: otpError,
                    otpOk: otpOk,
                    compact: compact,
                    onDigitTap: onOtpDigitTap,
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(30, 22, 30, bottom + 26),
                    child: LoginCardFrame(
                      opacity: 1,
                      flat: true,
                      child: card,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// لوگوی کامل جانا — بدون باکس/پس‌زمینهٔ اضافه.
Widget _loginMark(LoginTheme theme, double size) {
  return SmartImage.asset(
    LoginAssets.brandLogo,
    height: size,
    fit: BoxFit.contain,
    filterQuality: FilterQuality.low,
    errorBuilder: (_, _, _) =>
        Icon(Icons.apps_rounded, size: size * 0.55, color: theme.primary),
  );
}

// ============================================================
// 🧱 ظرف مشترک کارت فرم
// ============================================================

class LoginCardFrame extends InheritedWidget {
  const LoginCardFrame({
    super.key,
    required this.opacity,
    this.flat = false,
    required super.child,
  });

  final double opacity;
  final bool flat;

  static LoginCardFrame? _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LoginCardFrame>();

  static double opacityOf(BuildContext context) => _of(context)?.opacity ?? 1.0;

  static bool flatOf(BuildContext context) => _of(context)?.flat ?? false;

  @override
  bool updateShouldNotify(LoginCardFrame oldWidget) =>
      opacity != oldWidget.opacity || flat != oldWidget.flat;
}

class LoginCardShell extends StatelessWidget {
  const LoginCardShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = LoginTheme.of(context);
    final alpha = LoginCardFrame.opacityOf(context);
    final flat = LoginCardFrame.flatOf(context);

    return Container(
      key: const Key('loginCard'),
      constraints: const BoxConstraints(maxWidth: LoginSizes.cardWidth),
      padding: EdgeInsets.symmetric(
        horizontal: flat ? 0 : LoginSizes.cardPadding,
        vertical: flat ? 0 : 28,
      ),
      decoration: flat
          ? null
          : BoxDecoration(
              color: theme.card.withValues(alpha: alpha),
              borderRadius: BorderRadius.circular(LoginSizes.cardRadius),
              boxShadow: [
                BoxShadow(
                  color: theme.shadow.withValues(alpha: alpha),
                  blurRadius: 36,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
      child: child,
    );
  }
}

class LoginBrandMark extends StatelessWidget {
  const LoginBrandMark({super.key, this.size = 64});

  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = LoginTheme.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: theme.card,
        boxShadow: [
          BoxShadow(
            color: theme.shadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(size * 0.16),
        child: _loginMark(theme, size),
      ),
    );
  }
}

class LoginNoticeBox extends StatelessWidget {
  const LoginNoticeBox({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.background,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color iconColor;
  final Color background;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = LoginTheme.of(context);
    return Container(
      key: const Key('loginNoticeBox'),
      height: LoginSizes.boxHeight,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(LoginSizes.boxRadius),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.navy,
                    fontSize: 13,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Vazirmatn',
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.muted,
                    fontSize: 12,
                    height: 1.35,
                    fontFamily: 'Vazirmatn',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// استایل واحد همهٔ اینپوت‌های احراز هویت (متن / OTP / سلکت‌مانند).
class LoginFieldStyle {
  static OutlineInputBorder border(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(LoginSizes.boxRadius),
        borderSide: BorderSide(color: color, width: width),
      );

  static InputDecoration input(
    BuildContext context, {
    String? hint,
    String? errorText,
    Widget? suffix,
    Widget? prefix,
    bool filled = true,
    Color? fillColor,
    Color? borderColor,
    BoxConstraints? prefixIconConstraints,
    BoxConstraints? suffixIconConstraints,
  }) {
    final theme = LoginTheme.of(context);
    final hasError = errorText != null;
    final idle = borderColor ?? theme.fieldBorder;
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        fontFamily: 'Vazirmatn',
        color: theme.muted,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      filled: filled,
      fillColor: fillColor ?? theme.fieldFill,
      isDense: true,
      errorStyle: const TextStyle(height: 0, fontSize: 0),
      errorText: errorText,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: border(hasError ? theme.error : idle),
      focusedBorder: border(
        hasError ? theme.error : theme.fieldBorderFocus,
        width: 1.6,
      ),
      errorBorder: border(theme.error),
      focusedErrorBorder: border(theme.error, width: 1.6),
      disabledBorder: border(theme.line),
      suffixIcon: suffix,
      suffixIconConstraints: suffixIconConstraints,
      prefixIcon: prefix,
      prefixIconConstraints: prefixIconConstraints,
    );
  }

  /// قاب مشترک برای کنترل‌های غیر TextField (تاریخ، جنسیت، …).
  static BoxDecoration box(
    BuildContext context, {
    bool focused = false,
    bool error = false,
    Color? color,
  }) {
    final theme = LoginTheme.of(context);
    final borderColor = error
        ? theme.error
        : focused
        ? theme.fieldBorderFocus
        : theme.fieldBorder;
    return BoxDecoration(
      color: color ?? theme.fieldFill,
      borderRadius: BorderRadius.circular(LoginSizes.boxRadius),
      border: Border.all(color: borderColor, width: focused || error ? 1.6 : 1),
    );
  }
}

class LoginPrimaryButton extends StatelessWidget {
  const LoginPrimaryButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.busy = false,
    this.trailingArrow = false,
    this.showIcon = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool busy;
  final bool trailingArrow;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    final theme = LoginTheme.of(context);
    final enabled = !busy && onPressed != null;
    final radius = BorderRadius.circular(28);
    return SizedBox(
      height: LoginSizes.buttonHeight,
      width: double.infinity,
      child: Material(
        color: enabled ? theme.primary : theme.buttonDisabled,
        borderRadius: radius,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: radius,
          child: Center(
            child: busy
                ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: theme.onPrimary,
                    ),
                  )
                : showIcon
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                            color: theme.onPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        trailingArrow ? Icons.chevron_left : icon,
                        size: 22,
                        color: theme.onPrimary,
                      ),
                    ],
                  )
                : Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontWeight: FontWeight.w800,
                      fontSize: 15.5,
                      color: theme.onPrimary,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
