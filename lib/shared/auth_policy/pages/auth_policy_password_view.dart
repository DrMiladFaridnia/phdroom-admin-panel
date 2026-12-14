import 'package:auth_policy/auth_policy.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/authentication/pages/staff_login_routing.dart';
import 'package:smart_admin_app/shared/auth_policy/pages/auth_policy_shell.dart';
import 'package:smart_admin_app/shared/auth_policy/pages/taban_auth_style.dart';

/// تأیید رمز MFA تابان — بدون `LoginPageShell` / استایل جانا.
class AuthPolicyPasswordView extends StatefulWidget {
  const AuthPolicyPasswordView({super.key, required this.mfaTicket});

  final String mfaTicket;

  @override
  State<AuthPolicyPasswordView> createState() => _AuthPolicyPasswordViewState();
}

class _AuthPolicyPasswordViewState extends State<AuthPolicyPasswordView> {
  final _passwordController = TextEditingController();
  bool _loading = false;
  String? _error;
  late final AuthPolicyRepository _repo;

  @override
  void initState() {
    super.initState();
    _repo = AuthPolicyRepository(ApiClient().dio);
  }

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final password = _passwordController.text;
    if (password.isEmpty) {
      setState(() => _error = 'رمز عبور را وارد کنید');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final tokens = await _repo.verifyPassword(
        mfaTicket: widget.mfaTicket,
        password: password,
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
      setState(() => _error = 'رمز عبور نادرست است');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthPolicyShell(
      title: 'تأیید رمز عبور',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'برای ادامه ورود تابان، رمز عبور را وارد کنید.',
            textAlign: TextAlign.center,
            style: TabanAuthStyle.body(context),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('auth_policy_password_field'),
            controller: _passwordController,
            obscureText: true,
            decoration: TabanAuthStyle.fieldDecoration(label: 'رمز عبور'),
            onSubmitted: (_) => _submit(),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: TabanAuthStyle.error),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            style: TabanAuthStyle.primaryButton(),
            onPressed: _loading ? null : _submit,
            child: _loading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('ادامه'),
          ),
        ],
      ),
    );
  }
}
