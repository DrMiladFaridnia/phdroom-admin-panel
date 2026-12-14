// lib/app/pages/authentication/session_unlock_view.dart
//
// قفل اثرانگشت مشتری قبل از ورود به اپ — توکن حفظ می‌شود؛ فقط هویت محلی.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/biometric_auth_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';

class SessionUnlockView extends StatefulWidget {
  const SessionUnlockView({super.key});

  @override
  State<SessionUnlockView> createState() => _SessionUnlockViewState();
}

class _SessionUnlockViewState extends State<SessionUnlockView> {
  bool _busy = false;
  bool _autoTried = false;
  String _label = 'اثرانگشت';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated || auth.sessionUnlocked) {
      if (!mounted) return;
      context.go(auth.isAuthenticated ? customerLanding : '/authentication/signin');
      return;
    }
    final st = await BiometricAuthService.instance.status();
    if (!mounted) return;
    setState(() => _label = st.label);
    if (!_autoTried) {
      _autoTried = true;
      await Future<void>.delayed(const Duration(milliseconds: 320));
      if (mounted) await _unlock();
    }
  }

  Future<void> _unlock() async {
    if (_busy) return;
    setState(() => _busy = true);

    final bio = BiometricAuthService.instance;
    final result = await bio.authenticateDetailed(
      reason: 'برای ورود به حساب، $_label خود را تأیید کنید',
    );
    if (!mounted) return;

    if (result == BiometricUnlockResult.success) {
      context.read<AuthProvider>().unlockSession();
      setState(() => _busy = false);
      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      context.go((auth.userType == 'customer') ? customerLanding : '/dashboard');
      return;
    }

    setState(() => _busy = false);
    if (result == BiometricUnlockResult.cancelled) return;
    if (result == BiometricUnlockResult.lockedOut) {
      ToastService().showErrorGlobal(
        'تأیید هویت موقتاً قفل شد؛ با کد پیامکی وارد شوید',
      );
      return;
    }
    ToastService().showErrorGlobal('تأیید هویت ناموفق بود؛ دوباره تلاش کنید');
  }

  Future<void> _useOtpInstead() async {
    // خروج دستی نیست — اثرانگشت را نگه دار تا بعداً دوباره فعال نخواهند
    await context.read<AuthProvider>().logout(wipeBiometric: false);
    if (mounted) context.go('/authentication/signin');
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      backgroundColor: context.scaffoldBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(flex: 2),
              Center(
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.fingerprint_rounded,
                    size: 52,
                    color: primary,
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Text(
                'ورود سریع',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontWeight: FontWeight.w800,
                  fontSize: 24,
                  color: context.onSurface,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'برای ادامه، $_label خود را تأیید کنید.\nنشست شما حفظ شده و نیازی به کد پیامکی نیست.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  height: 1.55,
                  color: context.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 36),
              FilledButton.icon(
                onPressed: _busy ? null : _unlock,
                icon: _busy
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: context.onPrimary,
                        ),
                      )
                    : const Icon(Icons.fingerprint_rounded),
                label: Text(
                  _busy ? 'در حال تأیید…' : 'تأیید با $_label',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontWeight: FontWeight.w700,
                    color: context.onPrimary,
                  ),
                ),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  backgroundColor: primary,
                  foregroundColor: context.onPrimary,
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _busy ? null : _useOtpInstead,
                child: Text(
                  'ورود با کد تأیید پیامکی',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontWeight: FontWeight.w600,
                    color: context.onSurfaceVariant,
                  ),
                ),
              ),
              const Spacer(flex: 3),
            ],
          ),
        ),
      ),
    );
  }
}
