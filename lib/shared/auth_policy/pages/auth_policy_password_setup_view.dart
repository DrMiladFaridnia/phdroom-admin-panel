import 'package:auth_policy/auth_policy.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/authentication/pages/staff_login_routing.dart';
import 'package:smart_admin_app/shared/auth_policy/pages/auth_policy_shell.dart';
import 'package:smart_admin_app/shared/auth_policy/pages/taban_auth_style.dart';

/// تعیین رمز اولیه تابان (موبایل+دسکتاپ با همان شل تابان).
class AuthPolicyPasswordSetupView extends StatefulWidget {
  const AuthPolicyPasswordSetupView({super.key, required this.mfaTicket});

  final String mfaTicket;

  @override
  State<AuthPolicyPasswordSetupView> createState() =>
      _AuthPolicyPasswordSetupViewState();
}

class _AuthPolicyPasswordSetupViewState
    extends State<AuthPolicyPasswordSetupView> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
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
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_password.text.isEmpty || _confirm.text.isEmpty) {
      setState(() => _error = 'رمز و تکرار آن را وارد کنید');
      return;
    }
    if (_password.text != _confirm.text) {
      setState(() => _error = 'تکرار رمز مطابقت ندارد');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final tokens = await _repo.setPassword(
        mfaTicket: widget.mfaTicket,
        password: _password.text,
        passwordConfirm: _confirm.text,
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
      setState(() => _error = 'تعیین رمز ناموفق بود');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthPolicyShell(
      title: 'تعیین رمز عبور',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'برای حساب تابان یک رمز عبور تعیین کنید.',
            textAlign: TextAlign.center,
            style: TabanAuthStyle.body(context),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('auth_policy_setup_password'),
            controller: _password,
            obscureText: true,
            decoration: TabanAuthStyle.fieldDecoration(label: 'رمز عبور'),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('auth_policy_setup_confirm'),
            controller: _confirm,
            obscureText: true,
            decoration: TabanAuthStyle.fieldDecoration(label: 'تکرار رمز'),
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
                : const Text('ثبت و ورود'),
          ),
        ],
      ),
    );
  }
}
