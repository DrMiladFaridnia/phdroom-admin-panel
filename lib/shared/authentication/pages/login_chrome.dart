// Shared login chrome matching HTML login designs (tokens + controls).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:persian_number_utility/persian_number_utility.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/persian_digit_input_formatter.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_style.dart';

/// Eyebrow with logo gradient bar (desktop admin pane).
class LoginEyebrow extends StatelessWidget {
  const LoginEyebrow(this.label, {super.key, this.bad = false});

  final String label;
  final bool bad;

  @override
  Widget build(BuildContext context) {
    final theme = LoginTheme.of(context);
    return Row(
      children: [
        Container(
          width: 26,
          height: 3,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3),
            gradient: bad
                ? null
                : const LinearGradient(
                    colors: [
                      LoginBrandGradients.logoA,
                      LoginBrandGradients.logoB,
                    ],
                  ),
            color: bad ? theme.error : null,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: bad ? const Color(0xFFC23B2F) : theme.primaryDark,
          ),
        ),
      ],
    );
  }
}

class LoginPaneTitle extends StatelessWidget {
  const LoginPaneTitle(this.text, {super.key, this.fontSize = 38});

  final String text;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final theme = LoginTheme.of(context);
    return Text(
      text,
      style: TextStyle(
        fontFamily: 'Vazirmatn',
        fontWeight: FontWeight.w900,
        fontSize: fontSize,
        height: 1.3,
        letterSpacing: -0.4,
        color: theme.navy,
      ),
    );
  }
}

class LoginPaneSub extends StatelessWidget {
  const LoginPaneSub(this.text, {super.key, this.fontSize = 15});

  final String text;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final theme = LoginTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: fontSize,
          height: 1.9,
          color: theme.muted,
        ),
      ),
    );
  }
}

/// HTML `.btn.primary`
class LoginHtmlPrimaryButton extends StatelessWidget {
  const LoginHtmlPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.inkStyle = false,
    this.pill = false,
    this.showArrow = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final bool inkStyle;
  final bool pill;
  final bool showArrow;

  @override
  Widget build(BuildContext context) {
    final theme = LoginTheme.of(context);
    final enabled = !busy && onPressed != null;
    final radius = BorderRadius.circular(pill ? 999 : LoginSizes.boxRadius);

    Decoration decoration;
    if (!enabled) {
      decoration = BoxDecoration(
        color: const Color(0xFFC9D3DA),
        borderRadius: radius,
      );
    } else if (inkStyle) {
      decoration = BoxDecoration(
        color: LoginBrandGradients.ink,
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: LoginBrandGradients.ink.withValues(alpha: 0.45),
            blurRadius: 26,
            offset: const Offset(0, 14),
            spreadRadius: -14,
          ),
        ],
      );
    } else {
      decoration = BoxDecoration(
        borderRadius: radius,
        gradient: const LinearGradient(
          begin: Alignment(-1.2, 0),
          end: Alignment(1.4, 0),
          colors: [
            LoginBrandGradients.logoB,
            Color(0xFF1DA5D2),
            LoginBrandGradients.logoA,
          ],
          stops: [0.0, 0.7, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: LoginBrandGradients.logoB.withValues(alpha: 0.45),
            blurRadius: 22,
            offset: const Offset(0, 12),
            spreadRadius: -12,
          ),
        ],
      );
    }

    // HTML .btn.primary { margin-top: 18px }
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: radius,
          child: Ink(
            height: LoginSizes.buttonHeight,
            decoration: decoration,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: showArrow ? 22 : 16),
              child: busy
                  ? Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: theme.onPrimary,
                        ),
                      ),
                    )
                  : Row(
                      mainAxisAlignment: showArrow
                          ? MainAxisAlignment.spaceBetween
                          : MainAxisAlignment.center,
                      children: [
                        Text(
                          label,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: theme.onPrimary,
                          ),
                        ),
                        if (showArrow)
                          Icon(
                            Icons.arrow_back,
                            size: 18,
                            color: theme.onPrimary,
                          ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class LoginPhoneChip extends StatelessWidget {
  const LoginPhoneChip({
    super.key,
    required this.phone,
    required this.onEdit,
  });

  final String phone;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = LoginTheme.of(context);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
        decoration: BoxDecoration(
          color: theme.softFill,
          borderRadius: BorderRadius.circular(LoginSizes.pillRadius),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              phone,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: theme.navy,
              ),
            ),
            const SizedBox(width: 10),
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(LoginSizes.pillRadius),
              child: InkWell(
                onTap: onEdit,
                borderRadius: BorderRadius.circular(LoginSizes.pillRadius),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  child: Text(
                    'ویرایش شماره',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: theme.primaryDark,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LoginLinksRow extends StatelessWidget {
  const LoginLinksRow({
    super.key,
    required this.leading,
    this.trailing,
    this.leadingMute = false,
    this.trailingMute = false,
    this.onLeading,
    this.onTrailing,
    this.centered = false,
  });

  final String leading;
  final String? trailing;
  final bool leadingMute;
  final bool trailingMute;
  final VoidCallback? onLeading;
  final VoidCallback? onTrailing;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final theme = LoginTheme.of(context);
    TextStyle style(bool mute) => TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: mute ? theme.muted : theme.primaryDark,
        );

    Widget link(String label, VoidCallback? onTap, bool mute) {
      final text = Text(label, style: style(mute));
      if (onTap == null) return text;
      return InkWell(onTap: onTap, child: text);
    }

    final kids = <Widget>[
      link(leading, onLeading, leadingMute),
      if (trailing != null && onTrailing != null)
        link(trailing!, onTrailing, trailingMute),
    ];

    if (centered) {
      return Padding(
        padding: const EdgeInsets.only(top: 18),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < kids.length; i++) ...[
              if (i > 0) const SizedBox(width: 22),
              kids[i],
            ],
          ],
        ),
      );
    }

    // HTML .links { margin-top: 20px }
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: kids,
      ),
    );
  }
}

class LoginBlockBox extends StatelessWidget {
  const LoginBlockBox(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 22),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0EE),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFD1CB)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 14,
          fontWeight: FontWeight.w700,
          height: 1.9,
          color: Color(0xFF8C2A22),
        ),
      ),
    );
  }
}

/// شماره موبایل ایران: ۱۱ رقم با ۰۹ — نمایش گروه‌بندی ۴-۳-۴ (۰۹۱۲ ۳۴۵ ۶۷۸۹).
class LoginPhoneFormatter {
  static const maxDigits = 11;
  static const hint = '۰۹۱۲ ۳۴۵ ۶۷۸۹';

  /// فقط ارقام لاتین، حداکثر ۱۱ — فارسی/عربی قبل از validation نرمال می‌شوند.
  static String nationalDigits(String raw) {
    var d = DigitNormalizer.onlyLatinDigits(raw);
    if (d.length > maxDigits) d = d.substring(0, maxDigits);
    return d;
  }

  static String formatDisplay(String raw) {
    final d = nationalDigits(raw);
    final a = d.length >= 1 ? d.substring(0, d.length.clamp(0, 4)) : '';
    final b = d.length > 4 ? d.substring(4, d.length.clamp(4, 7)) : '';
    final c = d.length > 7 ? d.substring(7, d.length.clamp(7, 11)) : '';
    return [a, b, c].where((e) => e.isNotEmpty).join(' ').toPersianDigit();
  }

  /// سازگاری با کدهای قبلی (۱۰ رقم بدون صفر اول).
  static String coreDigits(String raw) {
    var d = nationalDigits(raw);
    if (d.startsWith('0')) d = d.substring(1);
    return d.length > 10 ? d.substring(0, 10) : d;
  }

  static bool isComplete(String raw) {
    final d = nationalDigits(raw);
    return d.length == maxDigits && d.startsWith('09');
  }

  static List<int> digitList(String raw) {
    final d = nationalDigits(raw);
    if (d.isEmpty) return const [];
    return d.split('').map(int.parse).toList();
  }
}

/// HTML `.big` — underline only, LTR, progress bar `--p`.
class LoginBigPhoneField extends StatelessWidget {
  const LoginBigPhoneField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.progress,
    required this.ok,
    this.onChanged,
    this.showOkBadge = false,
    this.fontSize = 32,
    this.marginTop = 22,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final double progress;
  final bool ok;
  final ValueChanged<String>? onChanged;
  final bool showOkBadge;
  final double fontSize;
  final double marginTop;

  @override
  Widget build(BuildContext context) {
    final theme = LoginTheme.of(context);
    return Padding(
      padding: EdgeInsets.only(top: marginTop),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Theme(
                    data: Theme.of(context).copyWith(
                      inputDecorationTheme: const InputDecorationTheme(
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        filled: false,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    child: TextField(
                      controller: controller,
                      focusNode: focusNode,
                      keyboardType: TextInputType.phone,
                      textDirection: TextDirection.ltr,
                      textAlign: TextAlign.left,
                      inputFormatters: [
                        PersianDigitInputFormatter(),
                        LengthLimitingTextInputFormatter(13),
                        _PhoneGroupFormatter(),
                      ],
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: fontSize,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        color: theme.navy,
                        height: 1.2,
                      ),
                      cursorColor: theme.primary,
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        hintText: LoginPhoneFormatter.hint,
                        hintStyle: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: fontSize,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFFD3DADE),
                          letterSpacing: 1.5,
                        ),
                        contentPadding: EdgeInsets.zero,
                      ),
                      onChanged: onChanged,
                    ),
                  ),
                ),
                if (showOkBadge)
                  AnimatedScale(
                    scale: ok ? 1 : 0,
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutBack,
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: theme.success,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // ::before track + ::after progress
          SizedBox(
            height: 3,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Container(color: const Color(0xFFE6ECEF)),
                ),
                FractionallySizedBox(
                  widthFactor: progress.clamp(0.0, 1.0),
                  alignment: Alignment.centerLeft,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOut,
                    height: 3,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      gradient: ok
                          ? const LinearGradient(
                              colors: [
                                LoginBrandGradients.logoB,
                                Color(0xFF1DA5D2),
                                LoginBrandGradients.peach,
                              ],
                            )
                          : null,
                      color: ok ? null : LoginBrandGradients.ink,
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

class _PhoneGroupFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final formatted = LoginPhoneFormatter.formatDisplay(newValue.text);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class LoginAdminHero extends StatelessWidget {
  const LoginAdminHero({
    super.key,
    required this.step,
  });

  final LoginVisualStep step;

  static const _heads = <LoginVisualStep, (String, String, String)>{
    LoginVisualStep.phone: ('۰۱', 'ورود به\nپنل مدیریت', 'گام ۱ از ۳'),
    LoginVisualStep.otp: ('۰۲', 'تأیید\nشماره همراه', 'گام ۲ از ۳'),
    LoginVisualStep.role: ('۰۳', 'انتخاب\nنقش', 'گام ۳ از ۳'),
    LoginVisualStep.fallback: ('۰۱', 'ورود جایگزین\nبا کد ملی', 'گام ۱ از ۳'),
    LoginVisualStep.blocked: ('۴۰۳', 'دسترسی\nندارید', 'حساب متقاضی'),
    LoginVisualStep.signup: ('۰۱', 'ورود به\nپنل مدیریت', 'گام ۱ از ۳'),
  };

  @override
  Widget build(BuildContext context) {
    final theme = LoginTheme.of(context);
    final head = _heads[step]!;
    final bad = step == LoginVisualStep.blocked;
    final w = MediaQuery.sizeOf(context).width;
    final numSize = bad
        ? 118.0
        : (w < 360 ? 110.0 : (w < 400 ? 130.0 : 150.0));

    return SizedBox(
      height: 132,
      child: Directionality(
        // HTML hero is visual LTR-ish: big number then title; in RTL page
        // number sits on the right (matching screenshot).
        textDirection: TextDirection.rtl,
        // HTML DOM: .num then .ttl — in RTL flex, num sits on the right.
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Transform.translate(
              offset: const Offset(0, 4),
              child: _OutlinedHeroNum(
                text: head.$1,
                size: numSize,
                color: bad ? const Color(0xFFC23B2F) : theme.navy,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      head.$3,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: theme.muted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      head.$2,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                        height: 1.3,
                        color: theme.navy,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OutlinedHeroNum extends StatelessWidget {
  const _OutlinedHeroNum({
    required this.text,
    required this.size,
    required this.color,
  });

  final String text;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(
      fontFamily: 'Vazirmatn',
      fontSize: size,
      height: 0.8,
      fontWeight: FontWeight.w900,
      letterSpacing: -4,
    );
    // stroke via paint + transparent fill (avoids broken ۰ on Flutter web)
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Text(
          text,
          style: base.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.2
              ..color = color,
          ),
        ),
        Text(
          text,
          style: base.copyWith(color: Colors.transparent),
        ),
      ],
    );
  }
}

/// Hatef mobile title with gradient &lt;em&gt; (HTML h2 + em clip).
class LoginHatefTitle extends StatelessWidget {
  const LoginHatefTitle({
    super.key,
    required this.before,
    required this.em,
    this.after = '',
  });

  final String before;
  final String em;
  final String after;

  static const _base = TextStyle(
    fontFamily: 'Vazirmatn',
    fontSize: 33,
    height: 1.35,
    letterSpacing: -0.3,
    fontWeight: FontWeight.w900,
  );

  Widget _emText() {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (b) => const LinearGradient(
        colors: [
          LoginBrandGradients.logoB,
          Color(0xFF1DA5D2),
          LoginBrandGradients.peach,
        ],
        stops: [0.0, 0.55, 1.0],
      ).createShader(b),
      child: Text(
        em,
        style: _base.copyWith(color: Colors.white),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final navy = LoginTheme.of(context).navy;
    final solid = _base.copyWith(color: navy);

    // HTML phone: دو مسیر،<br><em>یک شروع تازه</em>
    if (before.endsWith('\n') && after.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(before.trimRight(), style: solid),
          _emText(),
        ],
      );
    }

    return Text.rich(
      TextSpan(
        style: solid,
        children: [
          TextSpan(text: before),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: _emText(),
          ),
          if (after.isNotEmpty) TextSpan(text: after),
        ],
      ),
    );
  }
}
