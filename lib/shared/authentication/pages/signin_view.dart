// lib/app/pages/auth/signin_view.dart

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/authentication/pages/complete_profile_view.dart';
import 'package:smart_admin_app/shared/authentication/pages/fallback_login_form_card.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_page_shell.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_style.dart';
import 'package:smart_admin_app/shared/authentication/pages/otp_login_form_card.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

enum _AuthPanel { otp, fallback, signup }

/// صفحه ورود سامانه — پوسته HTML (dial / equalizer) + منطق بکند فعلی.
class SigninView extends StatefulWidget {
  const SigninView({
    super.key,
    this.variant = LoginShellVariant.admin,
  });

  final LoginShellVariant variant;

  @override
  State<SigninView> createState() => _SigninViewState();
}

class _SigninViewState extends State<SigninView> {
  LoginMobileStep _mobileStep = LoginMobileStep.phone;
  final GlobalKey<OtpLoginFormCardState> _otpFormKey =
      GlobalKey<OtpLoginFormCardState>();

  _AuthPanel _panel = _AuthPanel.otp;
  String _fallbackPhone = '';

  int _phoneDigitCount = 0;
  List<int> _phoneDigits = const [];
  List<int> _otpDigits = const [];
  String _otpClock = '';
  int _otpFocusIndex = 0;
  bool _otpError = false;
  bool _otpOk = false;
  bool _blocked = false;

  LoginVisualStep get _visualStep {
    if (_blocked) return LoginVisualStep.blocked;
    switch (_panel) {
      case _AuthPanel.fallback:
        return LoginVisualStep.fallback;
      case _AuthPanel.signup:
        return LoginVisualStep.signup;
      case _AuthPanel.otp:
        if (_mobileStep == LoginMobileStep.otp) return LoginVisualStep.otp;
        return LoginVisualStep.phone;
    }
  }

  void _showOtp() => setState(() {
        _panel = _AuthPanel.otp;
        _mobileStep = LoginMobileStep.phone;
        _blocked = false;
      });

  void _showFallback(String phone) => setState(() {
        _fallbackPhone = phone;
        _panel = _AuthPanel.fallback;
        _blocked = false;
      });

  void _showSignup() => setState(() {
        _panel = _AuthPanel.signup;
        _mobileStep = LoginMobileStep.signup;
        _blocked = false;
      });

  Widget _panelCard() {
    switch (_panel) {
      case _AuthPanel.fallback:
        return FallbackLoginFormCard(
          key: const ValueKey('fallbackCard'),
          initialPhone: _fallbackPhone,
          onBackToOtp: _showOtp,
          // بهارنکو پلاس: بدون ثبت‌نام؛ فقط ورود کارمندان
          onSignupRequested:
              widget.variant == LoginShellVariant.hatef ? _showSignup : null,
          shellVariant: widget.variant,
        );
      case _AuthPanel.signup:
        // ادمین هرگز نباید به ثبت‌نام برسد
        if (widget.variant != LoginShellVariant.hatef) {
          return OtpLoginFormCard(
            key: _otpFormKey,
            shellVariant: widget.variant,
            onFallbackRequested: _showFallback,
          );
        }
        return CompleteProfileView(
          key: const ValueKey('signupCard'),
          embedded: true,
          onLoginSelected: _showOtp,
          shellVariant: widget.variant,
        );
      case _AuthPanel.otp:
        return OtpLoginFormCard(
          key: _otpFormKey,
          shellVariant: widget.variant,
          onMobileStepChanged: (step) {
            if (_mobileStep != step) {
              setState(() => _mobileStep = step);
            }
          },
          onShellMetrics: (m) {
            setState(() {
              _phoneDigitCount = m.phoneDigitCount;
              _phoneDigits = m.phoneDigits;
              _otpDigits = m.otpDigits;
              _otpClock = m.otpClock;
              _otpFocusIndex = m.otpFocusIndex;
              _otpError = m.otpError;
              _otpOk = m.otpOk;
              if (m.blocked) _blocked = true;
            });
          },
          onFallbackRequested: _showFallback,
          onSignupRequested:
              widget.variant == LoginShellVariant.hatef ? _showSignup : null,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return LoginPageShell(
      variant: widget.variant,
      visualStep: _visualStep,
      mobileStep: _panel == _AuthPanel.signup
          ? LoginMobileStep.signup
          : _mobileStep,
      phoneDigitCount: _phoneDigitCount,
      phoneDigits: _phoneDigits,
      otpDigits: _otpDigits,
      otpClock: _otpClock,
      otpFocusIndex: _otpFocusIndex,
      otpError: _otpError,
      otpOk: _otpOk,
      onOtpDigitTap: (i) => _otpFormKey.currentState?.focusOtpSlot(i),
      card: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: _panelCard(),
      ),
    );
  }
}

/// اسلایدشو سمت راست صفحهٔ OTP دسکتاپ (ظاهر قبلی حفظ شود).
class SignInSlideshow extends StatefulWidget {
  const SignInSlideshow({super.key});

  @override
  State<SignInSlideshow> createState() => _SignInSlideshowState();
}

class _SignInSlideshowState extends State<SignInSlideshow> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  final List<String> _imagePaths = [
    'assets/images/widget_images/authentication_images/23.png',
    'assets/images/widget_images/authentication_images/2.png',
    'assets/images/widget_images/authentication_images/3.png',
  ];

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 5), _autoSlide);
  }

  void _autoSlide() {
    if (mounted) {
      _goToPage((_currentPage + 1) % _imagePaths.length);
      Future.delayed(const Duration(seconds: 5), _autoSlide);
    }
  }

  void _goToPage(int index) {
    if (!mounted) return;
    setState(() => _currentPage = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOut,
    );
  }

  void _goToPrevious() {
    final prev = (_currentPage - 1 + _imagePaths.length) % _imagePaths.length;
    _goToPage(prev);
  }

  void _goToNext() {
    final next = (_currentPage + 1) % _imagePaths.length;
    _goToPage(next);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Widget _navButton({required IconData icon, required VoidCallback onTap}) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: Material(
        color: Colors.white.withValues(alpha: 0.85),
        shape: const CircleBorder(),
        elevation: 2,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, size: 18, color: Colors.black87),
          ),
        ),
      ),
    );
  }

  Widget _buildSlideImage(String path) {
    return SmartImage.asset(
      path,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                theme.colorScheme.tertiaryContainer,
                theme.colorScheme.tertiaryContainer.withValues(alpha: 0.7),
              ],
            ),
          ),
        ),
        PageView(
          controller: _pageController,
          onPageChanged: (index) => setState(() => _currentPage = index),
          children: _imagePaths.map<Widget>(_buildSlideImage).toList(),
        ),
        Positioned(
          right: 16,
          top: 0,
          bottom: 0,
          child: Center(
            child: _navButton(icon: Icons.chevron_left, onTap: _goToNext),
          ),
        ),
        Positioned(
          left: 16,
          top: 0,
          bottom: 0,
          child: Center(
            child: _navButton(icon: Icons.chevron_right, onTap: _goToPrevious),
          ),
        ),
        Positioned(
          bottom: 24,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_imagePaths.length, (index) {
              final bool isActive = _currentPage == index;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: isActive ? 22 : 8,
                height: 8,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: isActive
                      ? theme.colorScheme.primary
                      : Colors.white.withValues(alpha: 0.7),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}
