// lib/app/pages/auth/complete_profile_view.dart
//
// فرم تکمیل پروفایل (ثبت‌نام ناقص) — همان استایل صفحات ورود:
// تصویر پس‌زمینه 23.png + کارت فرم + پنل معرفی + ۴ باکس زیر کارت.
// در مسیر ثبت‌نام تازه، شماره تماس آخرین فیلد است و همین‌جا تأیید می‌شود.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:persian_number_utility/persian_number_utility.dart';

import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/persian_text_editing_controller.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/persian_digit_input_formatter.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_chrome.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_style.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_mode_tabs.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_page_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';

class CompleteProfileView extends StatefulWidget {
  const CompleteProfileView({
    super.key,
    this.embedded = false,
    this.onLoginSelected,
    this.shellVariant = LoginShellVariant.admin,
  });

  /// true = فقط کارت فرم (شل بیرون در SigninView می‌ماند).
  final bool embedded;

  /// تب ورود / بازگشت — بدون تعویض روت.
  final VoidCallback? onLoginSelected;

  /// Hatef → شل اپ؛ Admin → equalizer/dial.
  final LoginShellVariant shellVariant;

  @override
  State<CompleteProfileView> createState() => _CompleteProfileViewState();
}

class _CompleteProfileViewState extends State<CompleteProfileView> {
  late final PersianTextEditingController _firstNameController;
  late final PersianTextEditingController _lastNameController;
  late final PersianTextEditingController _nationalIdController;
  late final TextEditingController _birthDateController;
  late final PersianTextEditingController _phoneController;
  late final List<PersianTextEditingController> _otpControllers;
  final List<FocusNode> _otpFocusNodes = List.generate(6, (_) => FocusNode());

  String? _selectedGender;
  bool _isLoading = false;
  bool _isSendingOTP = false;
  bool _isVerifyingPhone = false;
  bool _otpSent = false;
  String _sentPhone = '';

  // ===== تاریخ تولد (شمسی) =====
  int _birthYear = 1370;
  int _birthMonth = 1;
  int _birthDay = 1;
  String _birthDateDisplay = '';
  bool _hasSelectedDate = false;
  late int _todayYear;
  late int _todayMonth;
  late int _todayDay;

  // ===== ارورهای فیلدها =====
  final Map<String, String?> _fieldErrors = {};

  final List<String> _genderOptions = ['female', 'male'];
  final Map<String, String> _genderLabels = {'female': 'خانم', 'male': 'آقا'};

  String _maskPhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 8) return _toPersianDigits(phone);
    final head = digits.substring(0, 4);
    final tail = digits.substring(digits.length - 2);
    return _toPersianDigits('$head***$tail');
  }

  /// وقتی از ورود OTP آمده‌ایم شماره از قبل تأیید شده؛ در ثبت‌نام تازه باید گرفته شود.
  /// نکته: `sendOTP` برای شمارهٔ جدید `user_type=pre_auth` و phone را ست می‌کند
  /// ولی توکن/احراز فقط بعد از `verifyOTP` است — تا آن لحظه باید UI شماره+OTP بماند.
  bool _computeNeedsPhoneField(AuthProvider auth) {
    final phone = auth.phoneNumber;
    final verifiedPreAuth =
        auth.isPreAuth &&
        auth.isAuthenticated &&
        phone != null &&
        phone.isNotEmpty;
    if (verifiedPreAuth) return false;
    // هنوز OTP تأیید نشده (حتی اگر sendOTP نوع pre_auth برگردانده باشد)
    if (auth.isPreAuth && !auth.isAuthenticated) return true;
    return !auth.isPreAuth || phone == null || phone.isEmpty;
  }

  String get _otp {
    return _otpControllers.map((c) {
      final d = c.englishText.replaceAll(RegExp(r'[^0-9]'), '');
      return d.isEmpty ? '' : d[0];
    }).join();
  }

  String get _fullPhoneNumber =>
      LoginPhoneFormatter.nationalDigits(_phoneController.text);

  bool get _phoneIsComplete =>
      LoginPhoneFormatter.isComplete(_phoneController.text);

  @override
  void initState() {
    super.initState();

    // ===== تنظیم تاریخ شمسی =====
    final now = DateTime.now();
    final todayJalali = now.toJalali();
    _todayYear = todayJalali.year;
    _todayMonth = todayJalali.month;
    _todayDay = todayJalali.day;

    // ✅ تاریخ پیش‌فرض خالی
    _birthDateDisplay = '';
    _hasSelectedDate = false;

    _firstNameController = PersianTextEditingController();
    _lastNameController = PersianTextEditingController();
    _nationalIdController = PersianTextEditingController();
    _birthDateController = TextEditingController(text: '');
    _phoneController = PersianTextEditingController();
    _otpControllers = List.generate(6, (_) => PersianTextEditingController());
    _phoneController.addListener(_onPhoneChanged);
    for (final f in _otpFocusNodes) {
      f.addListener(_refreshOtpVisual);
    }
    for (final c in _otpControllers) {
      c.addListener(_refreshOtpVisual);
    }

    // ===== پاک کردن ارورها هنگام تغییر =====
    _firstNameController.addListener(() => _clearFieldError('first_name'));
    _lastNameController.addListener(() => _clearFieldError('last_name'));
    _nationalIdController.addListener(() => _clearFieldError('national_id'));
  }

  void _refreshOtpVisual() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _phoneController.removeListener(_onPhoneChanged);
    _firstNameController.dispose();
    _lastNameController.dispose();
    _nationalIdController.dispose();
    _birthDateController.dispose();
    _phoneController.dispose();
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

  void _onPhoneChanged() {
    _clearFieldError('phone');
    final phone = _fullPhoneNumber;
    if (_otpSent && phone != _sentPhone) {
      setState(() {
        _otpSent = false;
        _sentPhone = '';
        for (final c in _otpControllers) {
          c.clear();
        }
      });
    }
  }

  // ============================================================
  // 📌 متدهای کمکی تاریخ
  // ============================================================

  String _toPersianDigits(String text) {
    const english = '0123456789';
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    String result = text;
    for (int i = 0; i < english.length; i++) {
      result = result.replaceAll(english[i], persian[i]);
    }
    return result;
  }

  String _formatJalaliDateForDisplay(int year, int month, int day) {
    final monthStr = month.toString().padLeft(2, '0');
    final dayStr = day.toString().padLeft(2, '0');
    return '${_toPersianDigits(year.toString())}/${_toPersianDigits(monthStr)}/${_toPersianDigits(dayStr)}';
  }

  String _formatJalaliDateToGregorian(int year, int month, int day) {
    final jalali = Jalali(year, month, day);
    final gregorian = jalali.toDateTime();
    return gregorian.toIso8601String().split('T').first;
  }

  // ============================================================
  // 📌 مدیریت ارورها
  // ============================================================

  void _setFieldError(String field, String error) {
    setState(() {
      _fieldErrors[field] = error;
    });
  }

  void _clearFieldError(String field) {
    if (_fieldErrors.containsKey(field)) {
      setState(() {
        _fieldErrors.remove(field);
      });
    }
  }

  void _clearAllErrors() {
    setState(() {
      _fieldErrors.clear();
    });
  }

  bool _hasFieldError(String field) {
    return _fieldErrors.containsKey(field) && _fieldErrors[field] != null;
  }

  String? _getFieldError(String field) {
    return _fieldErrors[field];
  }

  // ============================================================
  // 📌 اعتبارسنجی کد ملی
  // ============================================================
  bool _validateNationalId(String value) {
    final digits = DigitNormalizer.onlyLatinDigits(value);
    if (digits.length != 10) return false;
    if (!RegExp(r'^[0-9]+$').hasMatch(digits)) return false;

    final nationalId = digits.split('').map(int.parse).toList();
    final controlDigit = nationalId.last;
    int sum = 0;
    for (int i = 0; i < 9; i++) {
      sum += nationalId[i] * (10 - i);
    }
    final remainder = sum % 11;
    if (remainder < 2) {
      if (controlDigit != remainder) return false;
    } else {
      if (controlDigit != 11 - remainder) return false;
    }

    final invalidCodes = [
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
    if (invalidCodes.contains(digits)) return false;

    return true;
  }

  // ============================================================
  // 📌 باز کردن دیالوگ انتخاب تاریخ تولد (همان دیالوگ مشترک اپ)
  // ============================================================
  Future<void> _openJalaliDatePicker() async {
    final now = DateTime.now();
    // سن مجاز طبق مدارک: ۱۸ تا ۷۰ سال
    final maxBirth = DateTime(now.year - 18, now.month, now.day);
    final minBirth = DateTime(now.year - 70, now.month, now.day);
    final DateTime initial = _hasSelectedDate
        ? Jalali(_birthYear, _birthMonth, _birthDay).toDateTime()
        : Jalali(_todayYear - 30, _todayMonth, _todayDay).toDateTime();

    final DateTime? picked = await showDialog<DateTime>(
      context: context,
      barrierDismissible: true,
      builder: (_) => JalaliDateTimePickerDialog(
        initial: initial,
        includeTime: false,
        minDate: minBirth,
        maxDate: maxBirth,
        title: 'انتخاب تاریخ تولد',
        subtitle:
            'لازم است طبق مدارک شناسایی بین ۱۸ تا ۷۰ سال داشته باشید.',
        confirmLabel: 'تأیید',
      ),
    );
    if (picked == null || !mounted) return;

    final Jalali j = picked.toJalali();
    setState(() {
      _birthYear = j.year;
      _birthMonth = j.month;
      _birthDay = j.day;
      _birthDateDisplay =
          _formatJalaliDateForDisplay(j.year, j.month, j.day);
      _birthDateController.text = _birthDateDisplay;
      _hasSelectedDate = true;
      _clearFieldError('birth_date');
    });
  }

  // ============================================================
  // 📌 اعتبارسنجی فیلدهای هویتی (بدون ارسال)
  // ============================================================
  bool _validateIdentityFields() {
    _clearAllErrors();

    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final nationalId = _nationalIdController.latinDigits;
    final birthDate = _birthDateController.text.trim();

    bool hasError = false;

    if (firstName.isEmpty) {
      _setFieldError('first_name', 'لطفاً نام خود را وارد کنید');
      hasError = true;
    } else if (firstName.length < 2) {
      _setFieldError('first_name', 'نام باید حداقل ۲ حرف باشد');
      hasError = true;
    }

    if (lastName.isEmpty) {
      _setFieldError('last_name', 'لطفاً نام خانوادگی خود را وارد کنید');
      hasError = true;
    } else if (lastName.length < 2) {
      _setFieldError('last_name', 'نام خانوادگی باید حداقل ۲ حرف باشد');
      hasError = true;
    }

    if (nationalId.isEmpty) {
      _setFieldError('national_id', 'لطفاً کد ملی را وارد کنید');
      hasError = true;
    } else if (!_validateNationalId(nationalId)) {
      _setFieldError('national_id', 'کد ملی نامعتبر است');
      hasError = true;
    }

    if (_selectedGender == null) {
      _setFieldError('gender', 'لطفاً جنسیت خود را انتخاب کنید');
      hasError = true;
    }

    if (birthDate.isEmpty) {
      _setFieldError('birth_date', 'لطفاً تاریخ تولد را انتخاب کنید');
      hasError = true;
    } else {
      final parts = birthDate.split('/');
      if (parts.length != 3) {
        _setFieldError('birth_date', 'فرمت تاریخ نامعتبر است');
        hasError = true;
      } else {
        try {
          final year = int.parse(parts[0].toEnglishDigit());
          final month = int.parse(parts[1].toEnglishDigit());
          final day = int.parse(parts[2].toEnglishDigit());

          if (year < 1300 || year > 1405) {
            _setFieldError('birth_date', 'سال تولد نامعتبر است');
            hasError = true;
          } else if (month < 1 || month > 12) {
            _setFieldError('birth_date', 'ماه تولد نامعتبر است');
            hasError = true;
          } else if (day < 1 || day > 31) {
            _setFieldError('birth_date', 'روز تولد نامعتبر است');
            hasError = true;
          } else {
            final now = DateTime.now();
            final birthDateTime = Jalali(year, month, day).toDateTime();
            final age = now.year - birthDateTime.year;
            if (age < 15) {
              _setFieldError('birth_date', 'سن باید حداقل ۱۵ سال باشد');
              hasError = true;
            }
          }
        } catch (e) {
          _setFieldError('birth_date', 'تاریخ نامعتبر است');
          hasError = true;
        }
      }
    }

    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (_computeNeedsPhoneField(auth) && !_phoneIsComplete) {
      _setFieldError('phone', 'لطفاً شماره تماس را کامل وارد کنید');
      hasError = true;
    }

    if (hasError) setState(() {});
    return !hasError;
  }

  // ============================================================
  // 📌 تأیید شماره (ارسال / بررسی OTP)
  // ============================================================
  Future<void> _handleSendPhoneOtp() async {
    if (!_validateIdentityFields()) return;
    if (_isSendingOTP) return;

    final phone = _fullPhoneNumber;
    setState(() => _isSendingOTP = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final result = await authProvider.sendOTP(phone);
    if (!mounted) return;
    setState(() {
      _isSendingOTP = false;
      if (result) {
        _otpSent = true;
        _sentPhone = phone;
      }
    });

    if (result) {
      ToastService().showSuccessGlobal('کد تأیید ارسال شد');
      _otpFocusNodes.first.requestFocus();
    } else {
      final error = authProvider.errorMessage;
      ToastService().showErrorGlobal(
        (error != null && error.trim().isNotEmpty)
            ? error
            : 'ارسال کد تأیید ناموفق بود',
      );
    }
  }

  Future<void> _handleVerifyPhoneAndSubmit() async {
    if (!_validateIdentityFields()) return;
    if (_isVerifyingPhone || _isLoading) return;

    if (!_otpSent || _fullPhoneNumber != _sentPhone) {
      await _handleSendPhoneOtp();
      return;
    }
    if (_otp.length < 6) {
      ToastService().showErrorGlobal('لطفاً کد ۶ رقمی را کامل وارد کنید');
      return;
    }

    setState(() => _isVerifyingPhone = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.verifyOTP(_fullPhoneNumber, _otp);
    if (!mounted) return;
    setState(() => _isVerifyingPhone = false);

    if (!success) {
      final error = authProvider.errorMessage;
      ToastService().showErrorGlobal(
        (error != null && error.trim().isNotEmpty) ? error : 'کد نامعتبر است',
      );
      return;
    }

    if (authProvider.isPreAuth) {
      await _submitCompleteProfile();
      return;
    }

    // اگر حساب کامل از قبل وجود داشت، به مسیر مناسب هدایت می‌شود
    if ((authProvider.userType == 'customer')) {
      if (mounted) context.go(customerLanding);
      return;
    }
    if (authProvider.isStaff) {
      if (mounted) {
        context.go(
          authProvider.needsRoleSelection ? '/role-selection' : '/dashboard',
        );
      }
      return;
    }
    ToastService().showErrorGlobal(
      'امکان ادامه ثبت‌نام با این شماره وجود ندارد',
    );
  }

  Future<void> _handleContinueWithoutCode() async {
    if (!_validateIdentityFields()) return;
    if (_isLoading) return;

    setState(() => _isLoading = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.preSignup(_fullPhoneNumber);
    if (!mounted) return;

    if (!success) {
      setState(() => _isLoading = false);
      final error = authProvider.errorMessage;
      ToastService().showErrorGlobal(
        (error != null && error.trim().isNotEmpty)
            ? error
            : 'خطا در ثبت‌نام بدون کد تأیید',
      );
      return;
    }

    await _submitCompleteProfile(alreadyLoading: true);
  }

  // ============================================================
  // 📌 ارسال فرم
  // ============================================================
  Future<void> _handleSubmit() async {
    if (!_validateIdentityFields()) return;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (_computeNeedsPhoneField(auth)) {
      // شماره هنوز تأیید نشده؛ اول مسیر تأیید/بدون‌کد
      ToastService().showErrorGlobal(
        'ابتدا شماره تماس را تأیید کنید یا بدون کد ادامه دهید',
      );
      return;
    }

    await _submitCompleteProfile();
  }

  Future<void> _submitCompleteProfile({bool alreadyLoading = false}) async {
    if (!alreadyLoading) setState(() => _isLoading = true);

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.completeProfile(
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      nationalId: _nationalIdController.latinDigits,
      gender: _selectedGender!,
      birthDate: _formatJalaliDateToGregorian(
        _birthYear,
        _birthMonth,
        _birthDay,
      ),
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (success) {
      _showToast('ثبت‌نام با موفقیت انجام شد', isError: false);
      context.go(customerLanding);
    } else {
      final error = authProvider.errorMessage ?? 'خطا در ثبت‌نام';
      if (error.contains('کد ملی') || error.contains('national')) {
        _setFieldError('national_id', error);
      } else {
        _showToast(error, isError: true);
      }
      setState(() {});
    }
  }

  void _showToast(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        backgroundColor: isError
            ? LoginTheme.of(context).error
            : LoginTheme.of(context).success,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: isError ? 6 : 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }

  void _goBack() {
    if (widget.onLoginSelected != null) {
      widget.onLoginSelected!();
      return;
    }
    context.go('/authentication/signin');
  }

  void _onAuthFlowSelected(AuthFlow flow) {
    if (flow == AuthFlow.login) {
      _goBack();
    }
  }

  // ============================================================
  // 📌 ویجت‌های UI — رنگ‌ها از LoginTheme
  // ============================================================

  Widget _buildFieldLabel(String text, {bool required = false}) {
    final theme = LoginTheme.of(context);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: text,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontWeight: FontWeight.w800,
                fontSize: 14,
                height: 1.4,
                color: theme.navy,
              ),
            ),
            if (required)
              TextSpan(
                text: ' *',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  color: theme.error,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorText(String fieldKey) {
    if (!_hasFieldError(fieldKey)) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          _getFieldError(fieldKey) ?? '',
          style: TextStyle(
            color: LoginTheme.of(context).error,
            fontSize: 12,
            fontFamily: 'Vazirmatn',
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required String fieldKey,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    bool required = false,
    bool ltr = false,
  }) {
    final hasError = _hasFieldError(fieldKey);
    final theme = LoginTheme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel(label, required: required),
        const SizedBox(height: 8),
        SizedBox(
          key: Key('${fieldKey}Field'),
          height: LoginSizes.fieldHeight,
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            inputFormatters: inputFormatters,
            textAlign: ltr ? TextAlign.left : TextAlign.right,
            textDirection: ltr ? TextDirection.ltr : TextDirection.rtl,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: theme.navy,
            ),
            cursorColor: theme.primary,
            decoration: LoginFieldStyle.input(
              context,
              hint: hint,
              errorText: hasError ? (_getFieldError(fieldKey) ?? ' ') : null,
            ),
            onSubmitted: (_) => _handleSubmit(),
          ),
        ),
        _buildErrorText(fieldKey),
      ],
    );
  }

  Widget _buildDateOfBirthField() {
    final hasError = _hasFieldError('birth_date');
    final theme = LoginTheme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel('تاریخ تولد', required: true),
        const SizedBox(height: 8),
        InkWell(
          key: const Key('birthDateField'),
          onTap: _openJalaliDatePicker,
          borderRadius: BorderRadius.circular(LoginSizes.boxRadius),
          child: Container(
            height: LoginSizes.fieldHeight,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: LoginFieldStyle.box(context, error: hasError),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_month_outlined,
                  color: hasError ? theme.error : theme.primary,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _birthDateDisplay.isNotEmpty
                        ? _birthDateDisplay
                        : 'انتخاب تاریخ تولد',
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _birthDateDisplay.isNotEmpty
                          ? theme.navy
                          : theme.muted,
                    ),
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: hasError ? theme.error : theme.muted,
                ),
              ],
            ),
          ),
        ),
        _buildErrorText('birth_date'),
      ],
    );
  }

  Widget _buildGenderField() {
    final hasError = _hasFieldError('gender');
    final theme = LoginTheme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel('جنسیت', required: true),
        const SizedBox(height: 8),
        Row(
          key: const Key('genderField'),
          children: _genderOptions.map((gender) {
            final isSelected = _selectedGender == gender;
            final icon = gender == 'female' ? Icons.woman : Icons.man;
            return Expanded(
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  end: gender == _genderOptions.first ? 6 : 0,
                  start: gender == _genderOptions.last ? 6 : 0,
                ),
                child: Material(
                  color: Colors.transparent,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      setState(() {
                        _selectedGender = gender;
                        _clearFieldError('gender');
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      height: LoginSizes.fieldHeight,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: isSelected ? theme.primarySoft : theme.fieldFill,
                        borderRadius: BorderRadius.circular(
                          LoginSizes.boxRadius,
                        ),
                        border: Border.all(
                          color: isSelected
                              ? theme.primary
                              : hasError && _selectedGender == null
                              ? theme.error
                              : theme.fieldBorder,
                          width: isSelected ? 1.6 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected
                                    ? theme.primary
                                    : theme.fieldBorder,
                                width: 2,
                              ),
                            ),
                            child: isSelected
                                ? Center(
                                    child: Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: theme.primary,
                                      ),
                                    ),
                                  )
                                : null,
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            icon,
                            size: 20,
                            color: isSelected ? theme.primary : theme.muted,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              _genderLabels[gender] ?? gender,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: theme.navy,
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                fontSize: 14,
                                fontFamily: 'Vazirmatn',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        _buildErrorText('gender'),
      ],
    );
  }

  Widget _verifiedPhoneBanner(String phone) {
    final theme = LoginTheme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: theme.softFill,
        borderRadius: BorderRadius.circular(LoginSizes.boxRadius),
        border: Border.all(color: theme.line),
      ),
      child: Row(
        children: [
          Icon(Icons.lock_outline, color: theme.primary, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _maskPhone(phone),
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: theme.navy,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: theme.successSoft,
              borderRadius: BorderRadius.circular(LoginSizes.pillRadius),
            ),
            child: Text(
              'تأیید شده',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontWeight: FontWeight.w800,
                fontSize: 12,
                color: theme.success,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoBanner() {
    final theme = LoginTheme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: theme.infoSoft,
        borderRadius: BorderRadius.circular(LoginSizes.boxRadius),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: theme.primary, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'اطلاعات هویتی برای بررسی مرکز استفاده می‌شود.',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
                height: 1.5,
                color: theme.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileOtpBox(int index) {
    final theme = LoginTheme.of(context);
    final focused = _otpFocusNodes[index].hasFocus;
    final filled = _otpControllers[index].text.isNotEmpty;
    const borderWidth = 1.5;
    final borderColor = focused || filled ? theme.primary : theme.fieldBorder;
    return AnimatedContainer(
      key: Key('profileOtpField$index'),
      duration: const Duration(milliseconds: 140),
      height: LoginSizes.otpBoxHeight,
      clipBehavior: Clip.antiAlias,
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
      child: Center(
        child: TextField(
          controller: _otpControllers[index],
          focusNode: _otpFocusNodes[index],
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          maxLength: 6,
          showCursor: true,
          enableInteractiveSelection: true,
          autocorrect: false,
          enableSuggestions: false,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: filled ? theme.primary : theme.navy,
          ),
          cursorColor: theme.primary,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹]')),
            PersianDigitInputFormatter(),
            LengthLimitingTextInputFormatter(6),
          ],
          decoration: InputDecoration(
            isDense: true,
            counterText: '',
            hintText: '—',
            hintStyle: TextStyle(
              color: theme.muted.withValues(alpha: 0.7),
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            disabledBorder: InputBorder.none,
            errorBorder: InputBorder.none,
            focusedErrorBorder: InputBorder.none,
            filled: false,
          ),
          onTap: () => _otpFocusNodes[index].requestFocus(),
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
                _handleVerifyPhoneAndSubmit();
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
              _handleVerifyPhoneAndSubmit();
            }
          },
        ),
      ),
    );
  }

  Widget _buildPhoneSection(BuildContext context) {
    final hasError = _hasFieldError('phone');
    final theme = LoginTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildFieldLabel('شماره تلفن همراه', required: true),
        const SizedBox(height: 8),
        SizedBox(
          key: const Key('profilePhoneField'),
          height: LoginSizes.fieldHeight,
          child: TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              PersianDigitInputFormatter(),
              LengthLimitingTextInputFormatter(13),
              // گروه‌بندی ۰۹۱۲ ۳۴۵ ۶۷۸۹ — از LoginPhoneFormatter
              TextInputFormatter.withFunction((oldValue, newValue) {
                final formatted =
                    LoginPhoneFormatter.formatDisplay(newValue.text);
                return TextEditingValue(
                  text: formatted,
                  selection:
                      TextSelection.collapsed(offset: formatted.length),
                );
              }),
            ],
            textAlign: TextAlign.left,
            textDirection: TextDirection.ltr,
            enableInteractiveSelection: true,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: theme.navy,
            ),
            cursorColor: theme.primary,
            decoration: LoginFieldStyle.input(
              context,
              hint: LoginPhoneFormatter.hint,
              fillColor: theme.softFill,
              borderColor: theme.primary.withValues(alpha: 0.35),
              errorText: hasError ? (_getFieldError('phone') ?? ' ') : null,
              suffix: Icon(
                Icons.smartphone_rounded,
                size: 22,
                color: theme.primary,
              ),
            ),
          ),
        ),
        _buildErrorText('phone'),
        if (_otpSent) ...[
          const SizedBox(height: 18),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              'کد ۶ رقمی پیامک شد',
              style: TextStyle(
                fontSize: 12.5,
                color: theme.muted,
                fontFamily: 'Vazirmatn',
              ),
            ),
          ),
          const SizedBox(height: 12),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              children: List.generate(
                6,
                (index) => Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3.5),
                    child: _profileOtpBox(index),
                  ),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 18),
        LoginPrimaryButton(
          key: const Key('confirmPhoneButton'),
          label: _otpSent ? 'ذخیره و ادامه' : 'تأیید شماره تلفن',
          icon: Icons.chevron_left,
          busy: _isSendingOTP || _isVerifyingPhone || _isLoading,
          onPressed: _handleVerifyPhoneAndSubmit,
        ),
        const SizedBox(height: 14),
        InkWell(
          key: const Key('signupWithoutCodeLink'),
          onTap: _isLoading ? null : _handleContinueWithoutCode,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              'کد را دریافت نکردم؛ ادامه بدون تأیید شماره',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: theme.link,
                decoration: TextDecoration.underline,
                decorationColor: theme.link,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final needsPhone = _computeNeedsPhoneField(auth);
    final verifiedPhone = auth.phoneNumber;

    final theme = LoginTheme.of(context);
    final verified =
        (!needsPhone && verifiedPhone != null && verifiedPhone.isNotEmpty)
        ? verifiedPhone
        : null;

    final formCard = LoginCardShell(
      child: Column(
        key: const Key('completeProfileForm'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'اطلاعات فردی',
            textAlign: TextAlign.start,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontWeight: FontWeight.w900,
              fontSize: 24,
              height: 1.25,
              color: theme.navy,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'برای تکمیل پرونده، اطلاعات خود را وارد کنید.',
            textAlign: TextAlign.start,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13.5,
              height: 1.55,
              color: theme.muted,
            ),
          ),
          const SizedBox(height: 14),
          LoginModeTabs(
            selected: AuthFlow.signup,
            onSelected: _onAuthFlowSelected,
          ),
          const SizedBox(height: 18),
          Text(
            'اطلاعات شما',
            textAlign: TextAlign.start,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: theme.navy,
            ),
          ),
          const SizedBox(height: 12),
          _buildGenderField(),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildTextField(
                  controller: _firstNameController,
                  label: 'نام',
                  hint: 'نام',
                  fieldKey: 'first_name',
                  required: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTextField(
                  controller: _lastNameController,
                  label: 'نام خانوادگی',
                  hint: 'نام خانوادگی',
                  fieldKey: 'last_name',
                  required: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildTextField(
            controller: _nationalIdController,
            label: 'کد ملی',
            hint: 'کد ملی',
            fieldKey: 'national_id',
            keyboardType: TextInputType.number,
            inputFormatters: [
              PersianDigitInputFormatter(),
              LengthLimitingTextInputFormatter(10),
            ],
            required: true,
            ltr: true,
          ),
          const SizedBox(height: 16),
          _buildDateOfBirthField(),
          if (verified != null) ...[
            const SizedBox(height: 16),
            _buildFieldLabel('شماره تلفن همراه'),
            const SizedBox(height: 8),
            _verifiedPhoneBanner(verified),
          ],
          if (needsPhone) ...[
            const SizedBox(height: 16),
            _buildPhoneSection(context),
          ],
          const SizedBox(height: 16),
          _infoBanner(),
          if (!needsPhone) ...[
            const SizedBox(height: 18),
            LoginPrimaryButton(
              key: const Key('completeProfileSubmit'),
              label: 'ذخیره و ادامه',
              icon: Icons.chevron_left,
              busy: _isLoading,
              onPressed: _handleSubmit,
            ),
          ],
          const SizedBox(height: 14),
          InkWell(
            key: const Key('backToLoginLink'),
            onTap: _goBack,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.arrow_back_rounded, size: 18, color: theme.link),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'بازگشت به صفحه ورود',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: theme.link,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    if (widget.embedded) return formCard;

    return LoginPageShell(
      variant: widget.shellVariant,
      visualStep: LoginVisualStep.signup,
      mobileStep: LoginMobileStep.signup,
      card: formCard,
    );
  }
}

