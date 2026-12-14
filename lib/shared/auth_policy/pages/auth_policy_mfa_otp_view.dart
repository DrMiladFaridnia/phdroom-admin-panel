import 'dart:async';

import 'package:auth_policy/auth_policy.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/authentication/pages/staff_login_routing.dart';
import 'package:smart_admin_app/shared/auth_policy/pages/auth_policy_shell.dart';
import 'package:smart_admin_app/shared/auth_policy/pages/taban_auth_style.dart';

/// مرحله OTP دوم MFA تابان — جدا از `OTPVerificationView` / استایل جانا.
class AuthPolicyMfaOtpView extends StatefulWidget {
  const AuthPolicyMfaOtpView({
    super.key,
    required this.mfaTicket,
    this.phoneTail = '',
  });

  final String mfaTicket;
  final String phoneTail;

  @override
  State<AuthPolicyMfaOtpView> createState() => _AuthPolicyMfaOtpViewState();
}

class _AuthPolicyMfaOtpViewState extends State<AuthPolicyMfaOtpView> {
  late final AuthPolicyRepository _repo;
  final _controllers = List.generate(6, (_) => TextEditingController());
  final _nodes = List.generate(6, (_) => FocusNode());
  bool _loading = false;
  String? _error;
  int _seconds = 120;
  Timer? _timer;
  bool _canResend = false;

  @override
  void initState() {
    super.initState();
    _repo = AuthPolicyRepository(ApiClient().dio);
    WidgetsBinding.instance.addPostFrameCallback((_) => _send());
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final n in _nodes) {
      n.dispose();
    }
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() {
      _seconds = 120;
      _canResend = false;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_seconds <= 1) {
        t.cancel();
        setState(() {
          _seconds = 0;
          _canResend = true;
        });
      } else {
        setState(() => _seconds -= 1);
      }
    });
  }

  String get _otp => _controllers.map((c) => c.text).join();

  Future<void> _send() async {
    try {
      await _repo.sendMfa(mfaTicket: widget.mfaTicket);
      if (mounted) setState(() => _error = null);
    } catch (_) {
      if (mounted) setState(() => _error = 'خطا در ارسال کد تأیید');
    }
  }

  Future<void> _verify() async {
    if (_otp.length < 6) {
      setState(() => _error = 'کد ۶ رقمی را کامل وارد کنید');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final tokens = await _repo.verifyMfa(
        mfaTicket: widget.mfaTicket,
        code: _otp,
      );
      if (!mounted) return;
      await Provider.of<AuthProvider>(context, listen: false)
          .applyExternalStaffTokens(
        access: tokens.access,
        refresh: tokens.refresh,
      );
      AuthPolicyHost.clearPending();
      if (!mounted) return;
      await completeStaffLoginNavigation(context);
    } catch (_) {
      setState(() => _error = 'کد نامعتبر است');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    if (!_canResend) return;
    setState(() => _loading = true);
    await _send();
    if (!mounted) return;
    setState(() => _loading = false);
    if (_error == null) _startTimer();
  }

  @override
  Widget build(BuildContext context) {
    final tail = widget.phoneTail.isEmpty ? '****' : widget.phoneTail;
    return AuthPolicyShell(
      title: 'تأیید پیامکی',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'کد ارسال‌شده به *******$tail را وارد کنید',
            textAlign: TextAlign.center,
            style: TabanAuthStyle.body(context),
          ),
          const SizedBox(height: 20),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(6, (i) {
                return SizedBox(
                  width: TabanAuthStyle.otpBoxSize,
                  height: TabanAuthStyle.otpBoxSize,
                  child: TextField(
                    key: Key('auth_policy_otp_$i'),
                    controller: _controllers[i],
                    focusNode: _nodes[i],
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: TabanAuthStyle.textPrimary,
                    ),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: TabanAuthStyle.primarySoft,
                      contentPadding: EdgeInsets.zero,
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(TabanAuthStyle.fieldRadius),
                        borderSide: const BorderSide(color: TabanAuthStyle.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(TabanAuthStyle.fieldRadius),
                        borderSide: const BorderSide(
                          color: TabanAuthStyle.primary,
                          width: 1.5,
                        ),
                      ),
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(1),
                    ],
                    onChanged: (v) {
                      if (v.isNotEmpty && i < 5) {
                        _nodes[i + 1].requestFocus();
                      }
                      if (v.isEmpty && i > 0) {
                        _nodes[i - 1].requestFocus();
                      }
                    },
                  ),
                );
              }),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: TabanAuthStyle.error),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            style: TabanAuthStyle.primaryButton(),
            onPressed: _loading ? null : _verify,
            child: _loading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('تأیید'),
          ),
          const SizedBox(height: 12),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: TabanAuthStyle.primary),
            onPressed: (_canResend && !_loading) ? _resend : null,
            child: Text(
              _canResend ? 'ارسال مجدد' : 'ارسال مجدد تا $_seconds ثانیه',
            ),
          ),
        ],
      ),
    );
  }
}

class AuthPolicyRouteArgs {
  const AuthPolicyRouteArgs({
    required this.mfaTicket,
    this.phoneTail = '',
    this.code,
  });

  final String mfaTicket;
  final String phoneTail;
  final String? code;

  factory AuthPolicyRouteArgs.fromExtra(Object? extra) {
    if (extra is AuthPolicyRouteArgs) return extra;
    if (extra is Map) {
      return AuthPolicyRouteArgs(
        mfaTicket: extra['mfa_ticket']?.toString() ?? '',
        phoneTail: extra['phone_tail']?.toString() ?? '',
        code: extra['code']?.toString(),
      );
    }
    final pending = AuthPolicyHost.pending;
    return AuthPolicyRouteArgs(
      mfaTicket: pending?.mfaTicket ?? '',
      phoneTail: pending?.phoneTail ?? '',
      code: pending?.code.wire,
    );
  }
}
