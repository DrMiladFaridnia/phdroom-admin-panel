// lib/app/pages/authentication/otp_verification_view.dart

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_page_shell.dart';

/// صفحه ورود با کد یک‌بارمصرف (OTP)
/// مطابق Reference موبایل:
/// Hero + لوگو + موج + کارت فرم سفید + OTP + دکمه آبی + Trust Panel
class OTPVerificationView extends StatefulWidget {
  final String phoneNumber;
  const OTPVerificationView({super.key, required this.phoneNumber});

  @override
  State<OTPVerificationView> createState() => _OTPVerificationViewState();
}

class _OTPVerificationViewState extends State<OTPVerificationView> {
  static const _heroImagePath =
      'assets/images/widget_images/authentication_images/back.png';

  late final TextEditingController _phoneController;
  final List<TextEditingController> _otpControllers = List.generate(
    6,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  bool _isLoading = false;
  int _remainingSeconds = 120;
  Timer? _timer;
  bool _canResend = false;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController(text: widget.phoneNumber);
    _startTimer();
    _fillDefaultTestOTP();
  }

  /// فقط در حالت دیباگ، کد ۱۲۳۴۵۶ به صورت پیش‌فرض پر می‌شود
  /// تا نیازی به وارد کردن دستی کد در حین تست نباشد.
  /// ⚠️ این مقدار هیچ‌گاه در نسخه‌ی release ظاهر نمی‌شود.
  void _fillDefaultTestOTP() {
    if (!kDebugMode) return;
    const defaultCode = '123456';
    for (var i = 0; i < _otpControllers.length; i++) {
      _otpControllers[i].text = defaultCode[i];
    }
  }

  void _startTimer() {
    _remainingSeconds = 120;
    _canResend = false;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_remainingSeconds > 0) {
          _remainingSeconds--;
        } else {
          _canResend = true;
          timer.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _phoneController.dispose();
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _otp => _otpControllers.map((c) => c.text).join();

  // ============================================================
  // 📌 تأیید کد
  // ============================================================
  Future<void> _handleVerifyOTP(BuildContext context) async {
    if (_otp.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لطفاً کد ۶ رقمی را کامل وارد کنید'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.verifyOTP(widget.phoneNumber, _otp);
    if (!context.mounted) return;
    setState(() => _isLoading = false);

    if (success) {
      context.go('/dashboard');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authProvider.errorMessage ?? 'کد نامعتبر است'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ============================================================
  // 📌 ارسال مجدد کد
  // ============================================================
  Future<void> _handleResendOTP(BuildContext context) async {
    if (!_canResend) return;
    setState(() => _isLoading = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.sendOTP(widget.phoneNumber);
    if (!context.mounted) return;
    setState(() => _isLoading = false);

    if (success) {
      _startTimer();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('کد جدید ارسال شد'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authProvider.errorMessage ?? 'خطا در ارسال مجدد کد'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _goToFallbackLogin(BuildContext context) {
    context.push('/fallback-login', extra: widget.phoneNumber);
  }

  // ============================================================
  // 📌 ویجت‌های UI
  // ============================================================

  Widget _fieldLabel(BuildContext context, String text) {
    return Align(
      alignment: Alignment.centerRight,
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

  Widget _buildOtpBox(BuildContext context, int index) {
    return SizedBox(
      height: 54,
      child: TextFormField(
        controller: _otpControllers[index],
        focusNode: _focusNodes[index],
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: context.onSurface,
        ),
        maxLength: 1,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(1),
        ],
        decoration: InputDecoration(
          counterText: '',
          hintText: '—',
          hintStyle: TextStyle(color: context.outline, fontSize: 22),
          contentPadding: EdgeInsets.zero,
          filled: true,
          fillColor: context.cardBackground,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: context.outlineVariant),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: context.outlineVariant),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: context.primary, width: 1.6),
          ),
        ),
        onChanged: (value) {
          if (value.isNotEmpty && index < 5) {
            _focusNodes[index + 1].requestFocus();
          } else if (value.isEmpty && index > 0) {
            _focusNodes[index - 1].requestFocus();
          }
          if (_otp.length == 6) {
            FocusManager.instance.primaryFocus?.unfocus();
            _handleVerifyOTP(context);
          }
        },
      ),
    );
  }

  Widget _buildHero(BuildContext context, Size screen) {
    final double heroH =
        (screen.height * 0.34).clamp(260.0, 400.0).toDouble();
    return SizedBox(
      height: heroH,
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(
            child: SmartImage.asset(_heroImagePath, fit: BoxFit.cover),
          ),
          // لوگو در بالای سمت راست هیرو
          Positioned(
            top: 14,
            right: 14,
            child: _buildBrandLogo(context),
          ),
          // موج سفید در پایین هیرو
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SizedBox(
              height: 72,
              width: double.infinity,
              child: CustomPaint(
                painter: _LoginWavePainter(context.cardBackground),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBrandLogo(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.cardBackground.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // نشان برند: همان لوگوی رسمی سامانه
          const LoginBrandMark(size: 52),
          const SizedBox(height: 6),
          Text(
            'سامانه هوشمند',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: context.onSurface,
            ),
          ),
          Text(
            'همسرگزینی',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: context.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneField(BuildContext context) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _phoneController,
                readOnly: true,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: context.onSurface,
                ),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
          ),
          // کد کشور
          Container(
            width: 86,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: context.divider),
              ),
            ),
            child: Text(
              '+98',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: context.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimerRow(BuildContext context) {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'زمان باقی‌مانده: ',
          style: TextStyle(fontSize: 13, color: context.onSurfaceVariant),
        ),
        Text(
          '$minutes:$seconds',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: context.primary,
          ),
        ),
        const SizedBox(width: 14),
        TextButton(
          onPressed: _canResend ? () => _handleResendOTP(context) : null,
          child: Text(
            _canResend ? 'ارسال مجدد کد' : 'منتظر بمانید...',
            style: TextStyle(
              color: _canResend ? context.primary : context.outline,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubmitButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isLoading ? null : () => _handleVerifyOTP(context),
        style: ElevatedButton.styleFrom(
          backgroundColor: context.primary,
          foregroundColor: context.onPrimary,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: _isLoading
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: context.onPrimary,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.shield_outlined,
                    size: 22,
                    color: context.onPrimary,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'بررسی اطلاعات و ورود',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildAlternativeLink(BuildContext context) {
    return InkWell(
      onTap: () => _goToFallbackLogin(context),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.headset_mic_outlined,
              size: 20,
              color: context.primary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                'اگر کد دریافت نکردید، روش دیگری را امتحان کنید',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrustPanel(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 16),
      decoration: BoxDecoration(
        color: context.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTrustFeature(
              context,
              Icons.lock_outline,
              'امنیت',
              'بالا',
            ),
          ),
          _trustDivider(context),
          Expanded(
            child: _buildTrustFeature(
              context,
              Icons.support_agent,
              'پشتیبانی',
              '۲۴ ساعته',
            ),
          ),
          _trustDivider(context),
          Expanded(
            child: _buildTrustFeature(
              context,
              Icons.verified_user_outlined,
              'حریم خصوصی',
              'محفوظ',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrustFeature(
    BuildContext context,
    IconData icon,
    String title,
    String sub,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: context.accentContainer,
          ),
          child: Icon(icon, size: 22, color: context.primary),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: context.onSurface,
          ),
        ),
        Text(
          sub,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: context.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _trustDivider(BuildContext context) {
    return Container(
      width: 1,
      height: 52,
      color: context.divider,
    );
  }

  Widget _buildForm(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(20, -30, 20, 0),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: context.cardShadowColor,
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: context.cardShadowColor,
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // تزئینات گل در گوشه‌ها (خیلی محو)
          Positioned(
            top: -10,
            right: -10,
            child: CustomPaint(
              size: const Size(110, 110),
              painter: _CornerFlowersPainter(context.outlineVariant),
            ),
          ),
          Positioned(
            bottom: -10,
            left: -10,
            child: CustomPaint(
              size: const Size(110, 110),
              painter: _CornerFlowersPainter(context.outlineVariant),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ===== خوش آمدید =====
                Text(
                  'خوش آمدید',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: context.onSurface,
                    fontSize: 28,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'لطفا برای ورود شماره تماس و کد احراز هویت را وارد نمایید',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: context.onSurfaceVariant,
                    fontSize: 14,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 26),

                // ===== شماره تماس =====
                _fieldLabel(context, 'شماره تماس'),
                const SizedBox(height: 8),
                _buildPhoneField(context),
                const SizedBox(height: 26),

                // ===== کد احراز هویت =====
                _fieldLabel(context, 'کد احراز هویت'),
                const SizedBox(height: 10),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
                    children: List.generate(
                      6,
                      (index) => Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: _buildOtpBox(context, index),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _buildTimerRow(context),
                const SizedBox(height: 16),

                // ===== دکمه اصلی =====
                _buildSubmitButton(context),
                const SizedBox(height: 14),

                // ===== روش جایگزین =====
                _buildAlternativeLink(context),
                const SizedBox(height: 24),

                // ===== Trust Panel =====
                _buildTrustPanel(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Scaffold(
        backgroundColor: AcnooAppColors.kWhiteColor,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // در دسکتاپ هم به شکل موبایل سانتر شده نمایش داده می‌شود
              final maxW = constraints.maxWidth >= 1200 ? 560.0 : double.infinity;
              return Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxW),
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        _buildHero(context, screen),
                        _buildForm(context),
                        const SizedBox(height: 26),
                        // ===== Home Indicator =====
                        Container(
                          width: 120,
                          height: 5,
                          decoration: BoxDecoration(
                            color: context.onSurface.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 🎨 موج سفید پایین هیرو
// ============================================================

class _LoginWavePainter extends CustomPainter {
  final Color color;
  const _LoginWavePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path()..moveTo(0, size.height);
    path.lineTo(0, size.height * 0.62);
    path.cubicTo(
      size.width * 0.12,
      size.height * 0.42,
      size.width * 0.24,
      size.height * 0.80,
      size.width * 0.40,
      size.height * 0.62,
    );
    path.cubicTo(
      size.width * 0.56,
      size.height * 0.44,
      size.width * 0.62,
      size.height * 0.85,
      size.width * 0.78,
      size.height * 0.64,
    );
    path.cubicTo(
      size.width * 0.88,
      size.height * 0.50,
      size.width * 0.94,
      size.height * 0.72,
      size.width,
      size.height * 0.58,
    );
    path.lineTo(size.width, size.height);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _LoginWavePainter oldDelegate) =>
      oldDelegate.color != color;
}

// ============================================================
// 🌸 تزئینات گل محو در گوشه‌های فرم
// ============================================================

class _CornerFlowersPainter extends CustomPainter {
  final Color color;
  const _CornerFlowersPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.18)
      ..style = PaintingStyle.fill;

    final center = Offset(size.width - 14, size.height - 14);
    for (var i = 0; i < 6; i++) {
      final angle = -math.pi / 2 + i * (math.pi / 3);
      final petal = center +
          Offset(math.cos(angle) * 16, math.sin(angle) * 16);
      canvas.drawCircle(petal, 8, paint);
    }
    canvas.drawCircle(center, 7, paint);
  }

  @override
  bool shouldRepaint(covariant _CornerFlowersPainter oldDelegate) =>
      oldDelegate.color != color;
}
