// کارت ورود جایگزین (کد ملی + موبایل + کپچا) — فقط محتوای داخل باکس؛
// شل صفحه (پس‌زمینه/کارت سفید) بیرون می‌ماند تا با تعویض روت عوض نشود.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:offline_captcha/offline_captcha.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/persian_digit_input_formatter.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/persian_text_editing_controller.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_chrome.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_style.dart';
import 'package:smart_admin_app/shared/authentication/pages/staff_login_routing.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_page_shell.dart';

class FallbackLoginFormCard extends StatefulWidget {
  const FallbackLoginFormCard({
    super.key,
    this.initialPhone = '',
    this.onBackToOtp,
    this.onSignupRequested,
    this.shellVariant = LoginShellVariant.admin,
  });

  final String initialPhone;

  /// اگر ست باشد، به‌جای pop/go فقط محتوای باکس برمی‌گردد به OTP.
  final VoidCallback? onBackToOtp;

  /// تب ثبت‌نام — فقط محتوای باکس عوض شود.
  final VoidCallback? onSignupRequested;

  final LoginShellVariant shellVariant;

  @override
  State<FallbackLoginFormCard> createState() => _FallbackLoginFormCardState();
}

class _FallbackLoginFormCardState extends State<FallbackLoginFormCard> {
  late final PersianTextEditingController _nationalIdController;
  late final PersianTextEditingController _passwordController;
  late final PersianTextEditingController _captchaController;
  late final CaptchaController _captchaControllerWidget;
  final FocusNode _nationalIdNode = FocusNode();
  final FocusNode _passwordNode = FocusNode();
  final FocusNode _captchaNode = FocusNode();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _nationalIdController = PersianTextEditingController();
    _passwordController = PersianTextEditingController(
      text: widget.initialPhone,
    );
    _captchaController = PersianTextEditingController();
    _captchaControllerWidget = CaptchaController(length: 3);
  }

  @override
  void dispose() {
    _nationalIdController.dispose();
    _passwordController.dispose();
    _captchaController.dispose();
    _captchaControllerWidget.dispose();
    _nationalIdNode.dispose();
    _passwordNode.dispose();
    _captchaNode.dispose();
    super.dispose();
  }

  String? _validateNationalId(String value) {
    final digits = DigitNormalizer.onlyLatinDigits(value);
    if (digits.isEmpty) return 'کد ملی را وارد کنید';
    if (digits.length != 10) return 'کد ملی باید ۱۰ رقم باشد';
    if (!RegExp(r'^[0-9]+$').hasMatch(digits)) return 'فقط رقم مجاز است';

    final nationalId = digits.split('').map(int.parse).toList();
    final controlDigit = nationalId.last;
    int sum = 0;
    for (int i = 0; i < 9; i++) {
      sum += nationalId[i] * (10 - i);
    }
    final remainder = sum % 11;
    if (remainder < 2) {
      if (controlDigit != remainder) return 'کد ملی نامعتبر است';
    } else {
      if (controlDigit != 11 - remainder) return 'کد ملی نامعتبر است';
    }

    const invalidCodes = [
      '0000000000',
      '1111111111',
      '2222222222',
      '3333333333',
      '4444444444',
      '5555555555',
      '6666666666',
      '7777777777',
      '8888888888',
      '9999999999',
    ];
    if (invalidCodes.contains(digits)) return 'کد ملی نامعتبر است';

    return null;
  }

  Future<void> _handleFallbackLogin() async {
    if (_isLoading) return;

    final nationalId = _nationalIdController.latinDigits;
    var phone = LoginPhoneFormatter.nationalDigits(
      _passwordController.latinDigits,
    );
    if (phone.length == 10 && phone.startsWith('9')) {
      phone = '0$phone';
    }
    final captchaInput = DigitNormalizer.onlyLatinDigits(
      _captchaController.englishText,
    );

    final nationalIdError = _validateNationalId(nationalId);
    if (nationalIdError != null) {
      ToastService().showErrorGlobal(nationalIdError);
      return;
    }

    if (phone.isEmpty) {
      ToastService().showErrorGlobal('لطفاً شماره تلفن را وارد کنید');
      return;
    }

    if (!LoginPhoneFormatter.isComplete(phone) &&
        !(phone.length == 10 && phone.startsWith('9'))) {
      ToastService().showErrorGlobal(
        'شماره تلفن باید ۱۱ رقم و با ۰۹ شروع شود',
      );
      return;
    }

    if (captchaInput.isEmpty) {
      ToastService().showErrorGlobal('لطفاً کپچا را وارد کنید');
      return;
    }

    final isCaptchaValid = _captchaControllerWidget.validate(captchaInput);
    if (!isCaptchaValid) {
      ToastService().showErrorGlobal('کپچا اشتباه است');
      _captchaControllerWidget.regenerate();
      _captchaController.clear();
      return;
    }

    setState(() => _isLoading = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    bool success = false;
    try {
      success = await authProvider.fallbackLogin(nationalId, phone);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ToastService().showErrorGlobal(
        'ورود ناموفق بود. اتصال اینترنت یا آدرس API را بررسی کنید',
      );
      return;
    }
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (success) {
      final action = await completePostLoginNavigation(
        context,
        variant: widget.shellVariant,
      );
      if (action == PostLoginAction.needsAccountPicker && mounted) {
        ToastService().showErrorGlobal(
          'این شماره هر دو حساب را دارد؛ از ورود با کد تأیید استفاده کنید.',
        );
        await authProvider.logout(wipeBiometric: false);
      }
    } else if (authProvider.authPolicyPending) {
      // MFA/auth_policy host navigates — keep captcha for return path.
      return;
    } else {
      final error = authProvider.errorMessage;
      ToastService().showErrorGlobal(
        (error != null && error.trim().isNotEmpty)
            ? error
            : 'خطا در ورود، لطفاً دوباره تلاش کنید',
      );
      _captchaControllerWidget.regenerate();
      _captchaController.clear();
    }
  }

  KeyEventResult _handleFormKeys(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        (event.logicalKey == LogicalKeyboardKey.enter ||
            event.logicalKey == LogicalKeyboardKey.numpadEnter)) {
      _handleFallbackLogin();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _backToOtp() {
    if (widget.onBackToOtp != null) {
      widget.onBackToOtp!();
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/authentication/signin');
    }
  }

  Widget _fieldLabel(String text) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontWeight: FontWeight.w800,
          fontSize: 17,
          height: 1.4,
          letterSpacing: 0,
          color: context.onSurface,
        ),
      ),
    );
  }

  Widget _nationalIdField() {
    return SizedBox(
      key: const Key('nationalIdField'),
      height: LoginSizes.fieldHeight,
      child: TextField(
        controller: _nationalIdController,
        focusNode: _nationalIdNode,
        keyboardType: TextInputType.number,
        inputFormatters: [
          PersianDigitInputFormatter(),
          LengthLimitingTextInputFormatter(10),
        ],
        textAlign: TextAlign.left,
        textDirection: TextDirection.ltr,
        style: TextStyle(fontSize: 15, color: context.onSurface),
        cursorColor: context.primary,
        decoration: LoginFieldStyle.input(
          context,
          hint: '۱۲۳۴۵۶۷۸۹۰',
          suffix: Icon(Icons.badge_outlined, size: 20, color: context.outline),
        ),
      ),
    );
  }

  Widget _phonePasswordField() {
    return SizedBox(
      key: const Key('passwordField'),
      height: LoginSizes.fieldHeight,
      child: TextField(
        controller: _passwordController,
        focusNode: _passwordNode,
        obscureText: _obscurePassword,
        keyboardType: TextInputType.phone,
        inputFormatters: [
          PersianDigitInputFormatter(),
          LengthLimitingTextInputFormatter(11),
        ],
        textAlign: TextAlign.left,
        textDirection: TextDirection.ltr,
        style: TextStyle(fontSize: 15, color: context.onSurface),
        cursorColor: context.primary,
        decoration: LoginFieldStyle.input(
          context,
          hint: '۰۹۱۲۳۴۵۶۷۸۹',
          prefix: IconButton(
            onPressed: () {
              setState(() => _obscurePassword = !_obscurePassword);
            },
            icon: Icon(
              _obscurePassword
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 20,
              color: context.outline,
            ),
            tooltip: 'نمایش شماره',
          ),
          suffix: Icon(
            Icons.phone_iphone_outlined,
            size: 20,
            color: context.outline,
          ),
        ),
      ),
    );
  }

  Widget _captchaField() {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: SizedBox(
            key: const Key('captchaField'),
            height: LoginSizes.fieldHeight,
            child: TextField(
              controller: _captchaController,
              focusNode: _captchaNode,
              keyboardType: TextInputType.text,
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: context.onSurface,
              ),
              cursorColor: context.primary,
              decoration: LoginFieldStyle.input(
                context,
                hint: 'کد امنیتی',
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 4,
          child: Container(
            height: LoginSizes.fieldHeight,
            clipBehavior: Clip.hardEdge,
            decoration: BoxDecoration(
              color: context.surfaceContainerLow,
              borderRadius: BorderRadius.circular(LoginSizes.boxRadius),
              border: Border.all(color: context.outlineVariant),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: CaptchaWidget(
                      controller: _captchaControllerWidget,
                      theme: CaptchaTheme(
                        scribbleIntensity: .05,
                        numberColor: context.onSurface,
                        fontSize: 22,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                  onPressed: () {
                    setState(() {
                      _captchaControllerWidget.regenerate();
                      _captchaController.clear();
                    });
                  },
                  color: context.primary,
                  tooltip: 'کد جدید',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return LoginCardShell(
      child: Focus(
        onKeyEvent: _handleFormKeys,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          key: const Key('fallbackLoginForm'),
          children: [
            const LoginEyebrow('ورود جایگزین'),
            const LoginPaneTitle('ورود با کد ملی', fontSize: 32),
            const LoginPaneSub(
              'اگر کد پیامکی دریافت نکردید، با کد ملی و شماره موبایل وارد شوید.',
            ),
            const SizedBox(height: 18),
            _fieldLabel('نام کاربری (کد ملی)'),
            const SizedBox(height: 8),
            _nationalIdField(),
            const SizedBox(height: 18),
            _fieldLabel('رمز عبور (شماره موبایل)'),
            const SizedBox(height: 8),
            _phonePasswordField(),
            const SizedBox(height: 18),
            _fieldLabel('کد امنیتی زیر را وارد نمایید'),
            const SizedBox(height: 8),
            _captchaField(),
            const SizedBox(height: 18),
            LoginHtmlPrimaryButton(
              key: const Key('fallbackSubmitButton'),
              label: 'ورود به سامانه',
              busy: _isLoading,
              inkStyle: MediaQuery.sizeOf(context).width < 900 &&
                  widget.shellVariant == LoginShellVariant.admin,
              onPressed: _handleFallbackLogin,
            ),
            LoginLinksRow(
              leading: 'بازگشت به ورود با کد پیامکی',
              onLeading: _backToOtp,
            ),
          ],
        ),
      ),
    );
  }
}
