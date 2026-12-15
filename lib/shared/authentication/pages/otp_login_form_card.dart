// lib/app/pages/authentication/widgets/otp_login_form_card.dart
//
// کارت ورود OTP — همان ساختار و منطق قبلی:
//  شماره تماس → درخواست کد → کد ۶ رقمی با پرش خودکار → تأیید.
//
// رفتار کلیدی:
//  • تا «درخواست کد» انجام نشده، بخش کد احراز هویت نمایش داده نمی‌شود.
//  • با تکمیل ۱۱ رقم (یا ۹xxxxxxxxx ده‌رقمی) کد به‌صورت خودکار ارسال می‌شود.
//  • Tab جابه‌جایی بین فیلدها | Enter درخواست کد یا بررسی و ورود.
//  • با کامل شدن ۶ رقم، تأیید خودکار انجام می‌شود.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:persian_number_utility/persian_number_utility.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/persian_digit_input_formatter.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/persian_text_editing_controller.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/brand_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/biometric_auth_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_chrome.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_mode_tabs.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_odo.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_style.dart';
import 'package:smart_admin_app/shared/authentication/pages/staff_login_routing.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_page_shell.dart';

class OtpLoginFormCard extends StatefulWidget {
  const OtpLoginFormCard({
    super.key,
    this.initialFlow = AuthFlow.login,
    this.onMobileStepChanged,
    this.onFallbackRequested,
    this.onSignupRequested,
    this.onShellMetrics,
    this.shellVariant = LoginShellVariant.admin,
  });

  final AuthFlow initialFlow;

  /// برای نوار پیشرفت موبایل (سبک دیجی‌پی).
  final ValueChanged<LoginMobileStep>? onMobileStepChanged;

  /// «کد را دریافت نکردم» — فقط محتوای باکس عوض شود، نه کل صفحه.
  final ValueChanged<String>? onFallbackRequested;

  /// تب ثبت‌نام — فقط محتوای باکس عوض شود.
  final VoidCallback? onSignupRequested;

  /// متریک ویژوال شل (dial / equalizer / loom).
  final ValueChanged<LoginShellMetrics>? onShellMetrics;

  final LoginShellVariant shellVariant;

  @override
  State<OtpLoginFormCard> createState() => OtpLoginFormCardState();
}

class OtpLoginFormCardState extends State<OtpLoginFormCard> {
  late AuthFlow _flow;
  late final PersianTextEditingController _phoneController;
  // OTP: کنترلر ساده — PersianTextEditingController روی وب گاهی کیبورد/پیست
  // تک‌رقمی را می‌بلعد (باگ تأییدشده در QA دستی).
  late final List<TextEditingController> _otpControllers;
  final FocusNode _phoneNode = FocusNode();
  final List<FocusNode> _otpFocusNodes = List.generate(6, (_) => FocusNode());
  final GlobalKey<LoginOdoFieldState> _odoKey = GlobalKey<LoginOdoFieldState>();

  bool _isSendingOTP = false;
  bool _isVerifying = false;
  bool _otpSent = false;
  String _sentPhone = '';
  String? _actionError;
  Timer? _sendDebounce;
  Timer? _resendTimer;
  int _resendSeconds = 0;
  bool _biometricReady = false;
  bool _biometricBusy = false;
  bool _biometricAutoTried = false;
  int? _otpEditIndex;
  static const int _resendCooldown = 120;

  bool get _isSignup => _flow == AuthFlow.signup;
  bool get _isMobileLayout => mounted && MediaQuery.sizeOf(context).width < 900;

  @override
  void initState() {
    super.initState();
    _flow = widget.initialFlow;
    _phoneController = PersianTextEditingController();
    _otpControllers = List.generate(6, (_) => TextEditingController());
    _phoneController.addListener(_onPhoneChanged);
    for (final f in _otpFocusNodes) {
      f.addListener(_refreshOtpVisual);
    }
    for (final c in _otpControllers) {
      c.addListener(_refreshOtpVisual);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _notifyMobileStep();
      _probeBiometric();
    });
  }

  Future<void> _probeBiometric() async {
    final bio = BiometricAuthService.instance;
    if (!bio.isSupportedPlatform) return;
    final st = await bio.status();
    // اگر قبلاً فعال شده، حتی با گزارش ناقص سنسور هم دکمه/ورود سریع را نشان بده
    final ready = st.enabled && !st.lockedOut;
    if (!mounted) return;
    setState(() => _biometricReady = ready);

    // همان لحظهٔ ورود به صفحه: خودکار اثرانگشت بخواه و لاگین کن
    if (ready &&
        !_isSignup &&
        !_otpSent &&
        !_biometricAutoTried &&
        !_biometricBusy) {
      _biometricAutoTried = true;
      await Future<void>.delayed(const Duration(milliseconds: 280));
      if (!mounted || _isSignup || _otpSent) return;
      await _handleBiometricLogin(auto: true);
    }
  }

  Future<void> _handleBiometricLogin({bool auto = false}) async {
    if (_biometricBusy) return;
    if (!_biometricReady && !auto) return;
    setState(() {
      _biometricBusy = true;
      _biometricReady = true;
    });

    final bio = BiometricAuthService.instance;
    final (result, creds) = await bio.unlockForLogin(
      reason: 'برای ورود، اثرانگشت یا چهره خود را تأیید کنید',
    );
    if (!mounted) return;

    if (result != BiometricUnlockResult.success || creds == null) {
      setState(() => _biometricBusy = false);
      switch (result) {
        case BiometricUnlockResult.lockedOut:
          setState(() => _biometricReady = false);
          ToastService().showErrorGlobal(
            'ورود سریع موقتاً قفل شد. با کد تأیید پیامکی وارد شوید',
          );
        case BiometricUnlockResult.enrollmentChanged:
          setState(() => _biometricReady = false);
          ToastService().showErrorGlobal(
            'اثرانگشت دستگاه تغییر کرده؛ ورود سریع لغو شد',
          );
        case BiometricUnlockResult.cancelled:
          // لغو پرامپت خودکار: بی‌صدا؛ کاربر می‌تواند دکمه را بزند
          break;
        case BiometricUnlockResult.failed:
          if (!auto) {
            ToastService().showErrorGlobal('تأیید هویت بیومتریک ناموفق بود');
          }
        case BiometricUnlockResult.notEnabled:
        case BiometricUnlockResult.unavailable:
          setState(() => _biometricReady = false);
          if (!auto) {
            ToastService().showErrorGlobal(
              'ورود سریع در دسترس نیست؛ با کد تأیید ادامه دهید',
            );
          }
        case BiometricUnlockResult.success:
          break;
      }
      return;
    }

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final success = await auth.fallbackLogin(
      creds.nationalId,
      creds.phone,
      accountType: creds.accountType,
    );
    if (!mounted) return;
    setState(() => _biometricBusy = false);

    if (!success) {
      if (auth.authPolicyPending) return;
      ToastService().showErrorGlobal(
        (auth.errorMessage?.trim().isNotEmpty ?? false)
            ? auth.errorMessage!
            : 'ورود با اثرانگشت ناموفق بود؛ لطفاً با کد تأیید وارد شوید',
      );
      return;
    }

    await _finishLogin(auth);
  }

  Future<void> _finishLogin(AuthProvider auth) async {
    if (!mounted) return;
    final action = await completePostLoginNavigation(
      context,
      variant: widget.shellVariant,
    );
    if (!mounted) return;
    if (action == PostLoginAction.needsAccountPicker) {
      _showAccountSelectionDialog(context, auth);
    }
  }

  void _refreshOtpVisual() {
    if (mounted) {
      setState(() {});
      _emitShellMetrics();
    }
  }

  /// تپ روی رقم OTP (اسلات / حلقهٔ گاوصندوق) — همان رقم برای ویرایش.
  void focusOtpSlot(int index) {
    if (!_otpSent || !mounted) return;
    final i = index.clamp(0, 5);
    _otpEditIndex = i;
    final odo = _odoKey.currentState;
    if (odo != null) {
      odo.focusSlot(i);
    } else {
      _otpFocusNodes[i].requestFocus();
      final t = _otpControllers[i].text;
      _otpControllers[i].selection = TextSelection(
        baseOffset: 0,
        extentOffset: t.length,
      );
    }
    _emitShellMetrics();
    setState(() {});
  }

  void _emitShellMetrics({bool blocked = false, bool otpError = false}) {
    final digits = <int>[];
    for (final c in _otpControllers) {
      final t = DigitNormalizer.onlyLatinDigits(c.text);
      if (t.isEmpty) break;
      digits.add(int.parse(t[0]));
    }
    var focus = (_otpEditIndex ?? digits.length).clamp(0, 5);
    for (var i = 0; i < 6; i++) {
      if (_otpFocusNodes[i].hasFocus) {
        focus = i;
        _otpEditIndex = i;
        break;
      }
    }
    final phoneDigits = LoginPhoneFormatter.digitList(_phoneController.text);
    widget.onShellMetrics?.call(
      LoginShellMetrics(
        phoneDigitCount: phoneDigits.length.clamp(0, 11),
        phoneDigits: phoneDigits,
        otpDigits: digits,
        otpClock: _resendSeconds > 0 ? _cooldownClock : '۰۰:۰۰',
        otpFocusIndex: focus,
        otpError: otpError,
        otpOk: digits.length == 6 && !otpError,
        blocked: blocked,
      ),
    );
  }

  @override
  void dispose() {
    _sendDebounce?.cancel();
    _resendTimer?.cancel();
    _phoneController.removeListener(_onPhoneChanged);
    _phoneController.dispose();
    _phoneNode.dispose();
    for (final c in _otpControllers) {
      c.removeListener(_refreshOtpVisual);
      c.dispose();
    }
    for (final f in _otpFocusNodes) {
      f.removeListener(_refreshOtpVisual);
      f.dispose();
    }
    super.dispose();
  }

  void _notifyMobileStep() {
    final step = _isSignup
        ? LoginMobileStep.signup
        : _otpSent
        ? LoginMobileStep.otp
        : LoginMobileStep.phone;
    widget.onMobileStepChanged?.call(step);
  }

  void _startResendCooldown() {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = _resendCooldown);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        t.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds -= 1);
      }
    });
  }

  String get _cooldownClock {
    final m = (_resendSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (_resendSeconds % 60).toString().padLeft(2, '0');
    return NumberHelper.toPersian('$m:$s');
  }

  String _maskPhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 8) return NumberHelper.toPersian(phone);
    final head = digits.substring(0, 4);
    final tail = digits.substring(digits.length - 2);
    return NumberHelper.toPersian('$head***$tail');
  }

  String get _otp {
    return _otpControllers.map((c) {
      final d = DigitNormalizer.onlyLatinDigits(c.text);
      return d.isEmpty ? '' : d[0];
    }).join();
  }

  String get _fullPhoneNumber =>
      LoginPhoneFormatter.nationalDigits(_phoneController.text);

  bool get _phoneIsComplete =>
      LoginPhoneFormatter.isComplete(_phoneController.text);

  void _showActionError(String message) {
    final msg = message.trim().isEmpty
        ? 'خطایی رخ داد. لطفاً دوباره تلاش کنید'
        : message.trim();
    if (mounted) {
      setState(() => _actionError = msg);
    }
    ToastService().showErrorGlobal(msg);
  }

  Future<void> _handleSendOTP() async {
    final phone = _fullPhoneNumber;
    if (!_phoneIsComplete) {
      _showActionError('لطفاً شماره را ۱۱ رقمی و با ۰۹ وارد کنید');
      return;
    }
    if (_isSendingOTP) return;

    setState(() {
      _isSendingOTP = true;
      _actionError = null;
    });
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    bool result = false;
    try {
      result = await authProvider.sendOTP(phone);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSendingOTP = false);
      _showActionError('ارسال کد ناموفق بود. اتصال اینترنت یا آدرس API را بررسی کنید');
      return;
    }
    if (!mounted) return;
    setState(() {
      _isSendingOTP = false;
      if (result) {
        _otpSent = true;
        _sentPhone = phone;
        _actionError = null;
      }
    });
    if (result) {
      _startResendCooldown();
      _notifyMobileStep();
      ToastService().showSuccessGlobal('کد تأیید ارسال شد');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _otpFocusNodes.first.requestFocus();
      });
    } else {
      final error = authProvider.errorMessage;
      _showActionError(
        (error != null && error.trim().isNotEmpty)
            ? error
            : 'ارسال کد ناموفق بود. لطفاً دوباره تلاش کنید',
      );
    }
  }

  void _onPhoneChanged() {
    if (!mounted) return;
    _sendDebounce?.cancel();
    final phone = _fullPhoneNumber;
    if (_otpSent && phone != _sentPhone) {
      setState(() {
        _otpSent = false;
        _sentPhone = '';
        _resendSeconds = 0;
        _resendTimer?.cancel();
        for (final c in _otpControllers) {
          c.clear();
        }
      });
      _notifyMobileStep();
    }
    // دسکتاپ: با تکمیل شماره ارسال خودکار؛ موبایل با دکمه.
    if (!_isMobileLayout &&
        _phoneIsComplete &&
        !_otpSent &&
        !_isSendingOTP) {
      _sendDebounce = Timer(const Duration(milliseconds: 350), _handleSendOTP);
    } else if (mounted) {
      setState(() {});
    }
  }

  void _editPhoneFromOtp() {
    setState(() {
      _otpSent = false;
      _sentPhone = '';
      _resendSeconds = 0;
      _resendTimer?.cancel();
      for (final c in _otpControllers) {
        c.clear();
      }
    });
    _notifyMobileStep();
    _phoneNode.requestFocus();
  }

  void _onFlowSelected(AuthFlow flow) {
    // ثبت‌نام: مستقیم فرم تکمیل پروفایل — بدون دکمهٔ واسط.
    if (flow == AuthFlow.signup) {
      _goToCompleteProfile();
      return;
    }
    setState(() {
      _flow = flow;
      _otpSent = false;
      _sentPhone = '';
      _resendTimer?.cancel();
      _resendSeconds = 0;
    });
    _notifyMobileStep();
  }

  Future<void> _handleVerifyAndLogin() async {
    if (_isVerifying) return;

    final phone = _fullPhoneNumber;
    if (phone.length < 10 || phone.length > 11) {
      _showActionError('لطفاً شماره تماس را کامل وارد کنید');
      return;
    }
    if (!_otpSent || phone != _sentPhone) {
      _showActionError('ابتدا کد تأیید را ارسال کنید');
      return;
    }
    if (_otp.length < 6) {
      _showActionError('لطفاً کد ۶ رقمی را کامل وارد کنید');
      return;
    }

    setState(() {
      _isVerifying = true;
      _actionError = null;
    });
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    bool success = false;
    try {
      success = await authProvider.verifyOTP(phone, _otp);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isVerifying = false);
      _showActionError('تأیید کد ناموفق بود. لطفاً دوباره تلاش کنید');
      return;
    }
    if (!mounted) return;
    setState(() => _isVerifying = false);

    if (!success) {
      // MFA/auth_policy: AuthPolicyHost already navigates — no error toast.
      if (authProvider.authPolicyPending) return;
      final error = authProvider.errorMessage;
      _showActionError(
        (error != null && error.trim().isNotEmpty) ? error : 'کد نامعتبر است',
      );
      return;
    }

    if (authProvider.isPreAuth) {
      if (!mounted) return;
      final onSignup = widget.onSignupRequested;
      if (onSignup != null) {
        onSignup();
      } else {
        context.go('/complete-profile');
      }
      return;
    }

    await _finishLogin(authProvider);
  }

  void _goToCompleteProfile() {
    final onSignup = widget.onSignupRequested;
    if (onSignup != null) {
      onSignup();
      return;
    }
    context.go('/complete-profile');
  }

  KeyEventResult _handleFormKeys(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.tab) {
      if (_phoneNode.hasFocus && _otpSent) {
        _otpFocusNodes.first.requestFocus();
        return KeyEventResult.handled;
      }
      if (_otpFocusNodes.any((f) => f.hasFocus)) {
        final idx = _otpFocusNodes.indexWhere((f) => f.hasFocus);
        if (idx < _otpFocusNodes.length - 1) {
          _otpFocusNodes[idx + 1].requestFocus();
        } else {
          _phoneNode.requestFocus();
        }
        return KeyEventResult.handled;
      }
    }
    if (event is KeyDownEvent &&
        (event.logicalKey == LogicalKeyboardKey.enter ||
            event.logicalKey == LogicalKeyboardKey.numpadEnter)) {
      if (!_otpSent) {
        if (_phoneNode.hasFocus) {
          _handleSendOTP();
          return KeyEventResult.handled;
        }
      } else if (_phoneNode.hasFocus || _otpFocusNodes.any((f) => f.hasFocus)) {
        _handleVerifyAndLogin();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  void _showAccountSelectionDialog(
    BuildContext context,
    AuthProvider provider,
  ) {
    final accounts = provider.availableAccounts;
    if (accounts == null) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final theme = LoginTheme.of(dialogContext);
        return AlertDialog(
          title: const Text('انتخاب حساب کاربری', textAlign: TextAlign.center),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'شما با این شماره تلفن در هر دو بخش ثبت نام کرده‌اید. لطفاً یکی را انتخاب کنید:',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: theme.muted,
                  fontFamily: 'Vazirmatn',
                ),
              ),
              const SizedBox(height: 16),
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: theme.primarySoft,
                    child: const Icon(Icons.admin_panel_settings),
                  ),
                  title: const Text('مدیریت سیستم'),
                  subtitle: Text(accounts['staff']?['full_name'] ?? ''),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () async {
                    Navigator.pop(dialogContext);
                    final success = await provider.selectAccount('staff');
                    if (success && context.mounted) {
                      await completeStaffLoginNavigation(context);
                    } else if (provider.authPolicyPending) {
                      return;
                    } else {
                      final error = provider.errorMessage;
                      ToastService().showErrorGlobal(
                        (error != null && error.trim().isNotEmpty)
                            ? error
                            : 'خطا',
                      );
                    }
                  },
                ),
              ),
              const SizedBox(height: 8),
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: theme.primarySoft,
                    child: const Icon(Icons.person),
                  ),
                  title: const Text('پنل متقاضی'),
                  subtitle: Text(accounts['customer']?['full_name'] ?? ''),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () async {
                    Navigator.pop(dialogContext);
                    final success = await provider.selectAccount('customer');
                    if (success && context.mounted) {
                      context.go(customerLanding);
                    } else {
                      final error = provider.errorMessage;
                      ToastService().showErrorGlobal(
                        (error != null && error.trim().isNotEmpty)
                            ? error
                            : 'خطا',
                      );
                    }
                  },
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('انصراف'),
            ),
          ],
        );
      },
    );
  }

  void _goToFallbackLogin() {
    final phone = _fullPhoneNumber;
    final onFallback = widget.onFallbackRequested;
    if (onFallback != null) {
      onFallback(phone);
      return;
    }
    context.push('/fallback-login', extra: phone);
  }

  Widget _phoneField() {
    final theme = LoginTheme.of(context);
    return SizedBox(
      key: const Key('phoneField'),
      height: LoginSizes.fieldHeight,
      child: TextField(
        controller: _phoneController,
        focusNode: _phoneNode,
        keyboardType: TextInputType.phone,
        inputFormatters: [
          PersianDigitInputFormatter(),
          LengthLimitingTextInputFormatter(13),
          _DesktopPhoneGroupFormatter(),
        ],
        textAlign: TextAlign.left,
        textDirection: TextDirection.ltr,
        enableInteractiveSelection: true,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: theme.navy,
          letterSpacing: 0.4,
        ),
        cursorColor: theme.primary,
        decoration: LoginFieldStyle.input(
          context,
          hint: LoginPhoneFormatter.hint,
          fillColor: theme.softFill,
          borderColor: theme.primary.withValues(alpha: 0.35),
          suffix: Padding(
            padding: const EdgeInsets.only(left: 8, right: 12),
            child: Icon(
              Icons.smartphone_rounded,
              size: 22,
              color: theme.primary,
            ),
          ),
          suffixIconConstraints: const BoxConstraints(
            minWidth: 0,
            minHeight: 0,
            maxHeight: 40,
          ),
        ),
      ),
    );
  }

  Widget _otpBox(int index) {
    final theme = LoginTheme.of(context);
    final focused = _otpFocusNodes[index].hasFocus;
    final filled = _otpControllers[index].text.isNotEmpty;
    const borderWidth = 1.5;
    final borderColor = focused || filled ? theme.primary : theme.fieldBorder;

    return AnimatedContainer(
      key: Key('otpField$index'),
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOut,
      height: LoginSizes.otpBoxHeight,
      decoration: BoxDecoration(
        color: theme.softFill,
        borderRadius: BorderRadius.circular(LoginSizes.otpBoxRadius),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: focused
            ? [
                BoxShadow(
                  color: theme.primary.withValues(alpha: 0.12),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ]
            : const [],
      ),
      clipBehavior: Clip.antiAlias,
      child: Center(
        child: TextField(
          controller: _otpControllers[index],
          focusNode: _otpFocusNodes[index],
          keyboardType: TextInputType.number,
          textInputAction: index < 5
              ? TextInputAction.next
              : TextInputAction.done,
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          maxLength: 1,
          showCursor: true,
          enableInteractiveSelection: true,
          autocorrect: false,
          enableSuggestions: false,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 22,
            height: 1.2,
            fontWeight: FontWeight.w800,
            color: filled ? theme.primary : theme.navy,
          ),
          cursorColor: theme.primary,
          cursorWidth: 1.5,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹]')),
            PersianDigitInputFormatter(),
            LengthLimitingTextInputFormatter(1),
          ],
          decoration: const InputDecoration(
            isDense: true,
            counterText: '',
            hintText: '',
            contentPadding: EdgeInsets.symmetric(vertical: 12),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            disabledBorder: InputBorder.none,
            errorBorder: InputBorder.none,
            focusedErrorBorder: InputBorder.none,
            filled: false,
          ),
          onTap: () => focusOtpSlot(index),
          onChanged: (value) {
            final digits = value.toEnglishDigit().replaceAll(
              RegExp(r'[^0-9]'),
              '',
            );

            if (digits.length > 1) {
              for (var i = 0; i < 6; i++) {
                _otpControllers[i].text = i < digits.length ? digits[i] : '';
              }
              final end = (digits.length - 1).clamp(0, 5);
              _otpFocusNodes[end].requestFocus();
              setState(() {});
              if (_otp.length == 6) {
                FocusManager.instance.primaryFocus?.unfocus();
                _handleVerifyAndLogin();
              }
              return;
            }

            if (digits.length == 1) {
              _otpControllers[index].value = TextEditingValue(
                text: digits,
                selection: const TextSelection.collapsed(offset: 1),
              );
            } else if (digits.isEmpty &&
                _otpControllers[index].text.isNotEmpty) {
              _otpControllers[index].clear();
            }
            if (digits.isNotEmpty && index < 5) {
              _otpFocusNodes[index + 1].requestFocus();
            } else if (digits.isEmpty && index > 0) {
              _otpFocusNodes[index - 1].requestFocus();
            }
            setState(() {});
            if (_otp.length == 6) {
              FocusManager.instance.primaryFocus?.unfocus();
              _handleVerifyAndLogin();
            }
          },
        ),
      ),
    );
  }

  Widget _titleBlock(String title, String subtitle) {
    final theme = LoginTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          textAlign: TextAlign.start,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontWeight: FontWeight.w900,
            fontSize: 22,
            height: 1.35,
            color: theme.navy,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          textAlign: TextAlign.start,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 13.5,
            height: 1.55,
            color: theme.muted,
          ),
        ),
      ],
    );
  }

  Widget _brandTitle() {
    return Consumer<BrandProvider>(
      builder: (context, brand, _) => _titleBlock(
        'ورود به ${brand.name}',
        'شماره همراه خودتان را وارد کنید',
      ),
    );
  }

  Widget _biometricBlock({required Key buttonKey}) {
    if (!_biometricReady || _isSignup) return const SizedBox.shrink();
    final theme = LoginTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LoginPrimaryButton(
          key: buttonKey,
          label: _biometricBusy ? 'در حال تأیید…' : 'ورود با اثرانگشت',
          icon: Icons.fingerprint_rounded,
          trailingArrow: false,
          busy: _biometricBusy,
          showIcon: true,
          onPressed: _biometricBusy ? null : () => _handleBiometricLogin(),
        ),
        const SizedBox(height: 10),
        Text(
          'یا با شماره موبایل و کد تأیید ادامه دهید',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 12.5,
            color: theme.muted,
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _fallbackLink() {
    final theme = LoginTheme.of(context);
    return Center(
      child: InkWell(
        key: const Key('fallbackLoginLink'),
        onTap: _goToFallbackLogin,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          child: Text(
            'کد را دریافت نکردم',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: theme.link,
              decoration: TextDecoration.underline,
              decorationColor: theme.link,
            ),
          ),
        ),
      ),
    );
  }

  bool get _isHatef => widget.shellVariant == LoginShellVariant.hatef;
  bool get _inkBtn => _isMobileLayout && !_isHatef;

  Widget _actionErrorBanner() {
    final msg = _actionError;
    if (msg == null || msg.isEmpty) return const SizedBox.shrink();
    final theme = LoginTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(
        msg,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 13,
          fontWeight: FontWeight.w700,
          height: 1.5,
          color: theme.error,
        ),
      ),
    );
  }

  Widget _sendCodeButton() {
    // همیشه قابل کلیک — اگر شماره ناقص باشد پیام فارسی نشان می‌دهیم
    // (قبلاً onPressed=null باعث می‌شد کلیک بی‌صدا هیچ بازخوردی ندهد).
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LoginHtmlPrimaryButton(
          key: const Key('primaryAuthButton'),
          label: 'دریافت کد ورود',
          busy: _isSendingOTP,
          inkStyle: _inkBtn,
          pill: _isHatef && _isMobileLayout,
          showArrow: true,
          onPressed: _isSendingOTP ? null : _handleSendOTP,
        ),
        _actionErrorBanner(),
      ],
    );
  }

  Widget _confirmButton() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LoginHtmlPrimaryButton(
          key: const Key('primaryAuthButton'),
          label: 'تأیید و ادامه',
          busy: _isVerifying,
          inkStyle: _inkBtn,
          pill: _isHatef && _isMobileLayout,
          showArrow: true,
          onPressed: _isVerifying ? null : _handleVerifyAndLogin,
        ),
        _actionErrorBanner(),
      ],
    );
  }

  Widget _otpBoxes() {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        children: List.generate(
          6,
          (index) => Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: _otpBox(index),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sentPhoneBox() {
    final theme = LoginTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: theme.softFill,
        borderRadius: BorderRadius.circular(LoginSizes.boxRadius),
        border: Border.all(color: theme.primary.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _maskPhone(_sentPhone),
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontWeight: FontWeight.w800,
                fontSize: 16,
                letterSpacing: 0.4,
                color: theme.navy,
              ),
            ),
          ),
          InkWell(
            key: const Key('editPhoneButton'),
            onTap: _editPhoneFromOtp,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Text(
                'ویرایش شماره',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                  color: theme.link,
                  decoration: TextDecoration.underline,
                  decorationColor: theme.link,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resendChip() {
    final theme = LoginTheme.of(context);
    final cooling = _resendSeconds > 0;
    final label = cooling
        ? 'ارسال مجدد کد تا $_cooldownClock دیگر'
        : 'ارسال مجدد کد';
    return Align(
      alignment: Alignment.center,
      child: Material(
        color: theme.softFill,
        borderRadius: BorderRadius.circular(LoginSizes.pillRadius),
        child: InkWell(
          key: const Key('resendCodeButton'),
          onTap: (cooling || _isSendingOTP) ? null : _handleSendOTP,
          borderRadius: BorderRadius.circular(LoginSizes.pillRadius),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_isSendingOTP)
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: theme.primary,
                    ),
                  )
                else
                  Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    color: cooling ? theme.muted : theme.primary,
                  ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                      color: cooling ? theme.muted : theme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _desktopPhoneField() {
    final theme = LoginTheme.of(context);
    final focused = _phoneNode.hasFocus;
    final borderColor = focused
        ? theme.primary
        : (_phoneIsComplete ? theme.success : const Color(0xFFE5E5E5));
    return AnimatedContainer(
      key: const Key('phoneField'),
      duration: const Duration(milliseconds: 200),
      height: LoginSizes.fieldHeight,
      margin: const EdgeInsets.only(top: 30),
      // HTML .field { padding: 0 6px 0 14px } → left 14, right 6
      padding: const EdgeInsets.fromLTRB(14, 0, 6, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(LoginSizes.boxRadius),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: focused
            ? [
                BoxShadow(
                  color: const Color(0xFF1DA5D2).withValues(alpha: 0.14),
                  spreadRadius: 5,
                ),
              ]
            : null,
      ),
      // فیلد شماره ۱۱ رقمی با ۰۹ — بدون کد کشور
      // کل ردیف LTR تا ارقام فارسی در صفحهٔ RTL وارونه نشوند
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            Expanded(
              child: Theme(
                data: Theme.of(context).copyWith(
                  inputDecorationTheme: const InputDecorationTheme(
                    border: InputBorder.none,
                    filled: false,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                child: TextField(
                  controller: _phoneController,
                  focusNode: _phoneNode,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    PersianDigitInputFormatter(),
                    LengthLimitingTextInputFormatter(13),
                    _DesktopPhoneGroupFormatter(),
                  ],
                  textAlign: TextAlign.left,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                    color: theme.navy,
                  ),
                  cursorColor: theme.primary,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: LoginPhoneFormatter.hint,
                    hintStyle: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFFB9C0C6),
                      letterSpacing: 0,
                    ),
                  ),
                  onChanged: (_) {
                    setState(() {});
                    _emitShellMetrics();
                  },
                ),
              ),
            ),
            const SizedBox(width: 10),
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _phoneIsComplete ? theme.success : theme.softFill,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.smartphone_rounded,
                size: 20,
                color:
                    _phoneIsComplete ? Colors.white : const Color(0xFF2C7480),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _desktopCodebar() {
    // HTML `.codebar` — dots only; digits live on the dial.
    final focus = (_otpEditIndex ?? _otp.length).clamp(0, 5);
    return Stack(
      children: [
        _OtpCodebar(
          length: _otp.length,
          focusIndex: focus,
          onTap: () => focusOtpSlot(focus),
        ),
        Positioned.fill(
          child: Opacity(
            opacity: 0.02,
            child: LoginOdoField(
              key: _odoKey,
              controllers: _otpControllers,
              focusNodes: _otpFocusNodes,
              autofocus: true,
              onCompleted: () {
                FocusManager.instance.primaryFocus?.unfocus();
                _handleVerifyAndLogin();
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _timerLine() {
    final theme = LoginTheme.of(context);
    final done = _resendSeconds <= 0;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text.rich(
            TextSpan(
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                color: theme.muted,
              ),
              children: [
                const TextSpan(text: 'ارسال مجدد کد تا '),
                TextSpan(
                  text: _cooldownClock,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: theme.navy,
                  ),
                ),
                const TextSpan(text: ' دیگر'),
              ],
            ),
          ),
          Opacity(
            opacity: done ? 1 : 0.4,
            child: InkWell(
              key: const Key('resendCodeButton'),
              onTap: (done && !_isSendingOTP) ? _handleSendOTP : null,
              child: Text(
                'ارسال مجدد کد',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: theme.primaryDark,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mobilePhoneStep() {
    final hatef = _isHatef;
    final digits = LoginPhoneFormatter.nationalDigits(_phoneController.text);
    final progress = digits.length / LoginPhoneFormatter.maxDigits;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hatef) ...[
          // HTML: دو مسیر،<br><em>یک شروع تازه</em>
          const LoginHatefTitle(before: 'دو مسیر،\n', em: 'یک شروع تازه'),
          const LoginPaneSub('با شمارهٔ همراه وارد جانا شوید.', fontSize: 14),
        ],
        LoginBigPhoneField(
          controller: _phoneController,
          focusNode: _phoneNode,
          progress: progress,
          ok: _phoneIsComplete,
          showOkBadge: hatef,
          fontSize: hatef ? 31 : 32,
          marginTop: hatef ? 4 : 22,
          onChanged: (_) {
            setState(() {});
            _emitShellMetrics();
          },
        ),
        // HTML admin-app: .sub زیر .big با margin-top:12px
        if (!hatef)
          const LoginPaneSub(
            'با شمارهٔ همراه ثبت‌شده در سامانه وارد شوید.',
            fontSize: 14,
          ),
        _sendCodeButton(),
        if (hatef)
          LoginLinksRow(
            leading: 'ثبت‌نام',
            trailing: (_biometricReady && !_biometricBusy)
                ? 'ورود با اثرانگشت'
                : null,
            trailingMute: true,
            centered: true,
            onLeading: widget.onSignupRequested,
            onTrailing: (_biometricReady && !_biometricBusy)
                ? () => _handleBiometricLogin()
                : null,
          )
        else
          LoginLinksRow(
            leading: 'ورود با کد ملی',
            onLeading: _goToFallbackLogin,
          ),
        if (hatef)
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: Text.rich(
              textAlign: TextAlign.center,
              TextSpan(
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 11.5,
                  height: 1.9,
                  color: LoginTheme.of(context).muted,
                ),
                children: const [
                  TextSpan(text: 'ورود شما به معنای پذیرش '),
                  TextSpan(
                    text: 'قوانین و حریم خصوصی',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1682A5),
                    ),
                  ),
                  TextSpan(text: ' جانا است.'),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _mobileOtpStep() {
    final hatef = _isHatef;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hatef)
          // HTML: کد را روی <em>گره‌ها</em> بنشانید
          const LoginHatefTitle(
            before: 'کد را روی ',
            em: 'گره‌ها',
            after: ' بنشانید',
          ),
        const LoginPaneSub(
          'کد شش رقمی ارسال‌شده به شماره زیر را وارد کنید.',
          fontSize: 14,
        ),
        LoginPhoneChip(
          phone: _maskPhone(_sentPhone),
          onEdit: _editPhoneFromOtp,
        ),
        if (!hatef) ...[
          const SizedBox(height: 18),
          LoginOdoField(
            key: _odoKey,
            controllers: _otpControllers,
            focusNodes: _otpFocusNodes,
            autofocus: true,
            onCompleted: () {
              FocusManager.instance.primaryFocus?.unfocus();
              _handleVerifyAndLogin();
            },
          ),
        ] else ...[
          // رقم‌ها روی loom؛ ورودی مخفی برای کیبورد
          const SizedBox(height: 8),
          SizedBox(
            height: 40,
            child: Opacity(
              opacity: 0,
              child: LoginOdoField(
                controllers: _otpControllers,
                focusNodes: _otpFocusNodes,
                onCompleted: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  _handleVerifyAndLogin();
                },
              ),
            ),
          ),
        ],
        _timerLine(),
        _confirmButton(),
        LoginLinksRow(
          leading: 'کد را دریافت نکردم',
          leadingMute: true,
          onLeading: _goToFallbackLogin,
        ),
      ],
    );
  }

  Widget _mobileAuthBody() {
    if (_otpSent) return _mobileOtpStep();
    return _mobilePhoneStep();
  }

  Widget _desktopBody() {
    if (_otpSent) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const LoginEyebrow('گام دوم'),
          const LoginPaneTitle('تأیید شماره همراه'),
          const LoginPaneSub(
            'کد شش رقمی ارسال شده به شماره زیر را وارد کنید.',
          ),
          LoginPhoneChip(
            phone: _maskPhone(_sentPhone),
            onEdit: _editPhoneFromOtp,
          ),
          _desktopCodebar(),
          _timerLine(),
          _confirmButton(),
          LoginLinksRow(
            leading: 'کد را دریافت نکردم',
            leadingMute: true,
            onLeading: _goToFallbackLogin,
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const LoginEyebrow('ورود کارکنان'),
        const LoginPaneTitle('ورود به پنل مدیریت'),
        const LoginPaneSub(
          'با شمارهٔ همراه ثبت‌شده در سامانه وارد شوید.',
        ),
        _desktopPhoneField(),
        if (_biometricReady && !_isSignup) ...[
          const SizedBox(height: 14),
          _biometricBlock(buttonKey: const Key('biometricLoginButtonDesktop')),
        ],
        _sendCodeButton(),
        LoginLinksRow(
          leading: 'ورود با کد ملی',
          onLeading: _goToFallbackLogin,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final mobile = MediaQuery.sizeOf(context).width < 900;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _emitShellMetrics();
    });

    return LoginCardShell(
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _handleFormKeys,
        child: mobile ? _mobileAuthBody() : _desktopBody(),
      ),
    );
  }
}

class _OtpCodebar extends StatelessWidget {
  const _OtpCodebar({
    required this.length,
    required this.focusIndex,
    required this.onTap,
  });

  final int length;
  final int focusIndex;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = LoginTheme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(top: 26),
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(LoginSizes.boxRadius),
          border: Border.all(color: theme.line, width: 1.5),
        ),
        child: Row(
          children: [
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                children: List.generate(6, (i) {
                  final filled = i < length;
                  final cur = i == focusIndex && length < 6;
                  return Container(
                    width: 12,
                    height: 12,
                    margin: const EdgeInsetsDirectional.only(end: 10),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled
                          ? null
                          : (cur ? Colors.white : const Color(0xFFE3EAEE)),
                      gradient: filled
                          ? const LinearGradient(
                              colors: [
                                LoginBrandGradients.logoA,
                                LoginBrandGradients.logoB,
                              ],
                            )
                          : null,
                      boxShadow: cur
                          ? [
                              BoxShadow(
                                color: theme.primary,
                                spreadRadius: 2,
                              ),
                            ]
                          : null,
                    ),
                  );
                }),
              ),
            ),
            const Spacer(),
            Text(
              'کد روی صفحه‌سنج می‌نشیند',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13.5,
                color: theme.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Desktop phone grouping — ۱۱ رقم با ۰۹، نمایش ۴-۳-۴.
class _DesktopPhoneGroupFormatter extends TextInputFormatter {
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
