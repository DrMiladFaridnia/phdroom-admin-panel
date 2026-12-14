// lib/app/pages/users/widgets/user_password_dialog.dart
//
// DIALOG (SHARED SHELL: showAdminDialog → KitModal / Mobile Sheet) — تغییر رمز کاربر.
// ساختار یکسان با discounts_admin_dialogs: KitTextField + AdminPrimaryButton.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/providers/user_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_model.dart';

Future<bool?> showUserPasswordDialog(
  BuildContext context, {
  required UserModel user,
  VoidCallback? onSuccess,
}) {
  final formKey = GlobalKey<_UserPasswordBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'تغییر رمز کاربر',
    subtitle: user.fullName ?? user.username,
    icon: Icons.key_rounded,
    width: 600,
    height: 520,
    body: _UserPasswordBody(
      key: formKey,
      busy: busy,
      user: user,
      onSuccess: onSuccess,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'تغییر رمز',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _UserPasswordBody extends StatefulWidget {
  const _UserPasswordBody({
    super.key,
    required this.busy,
    required this.user,
    this.onSuccess,
  });

  final ValueNotifier<bool> busy;
  final UserModel user;
  final VoidCallback? onSuccess;

  @override
  State<_UserPasswordBody> createState() => _UserPasswordBodyState();
}

class _UserPasswordBodyState extends State<_UserPasswordBody> {
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _showPassword = false;
  String? _passwordError;
  String? _confirmError;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  bool _validate() {
    final password = _passwordController.text;
    final confirm = _confirmPasswordController.text;
    String? passwordError;
    String? confirmError;
    if (password.isEmpty) {
      passwordError = 'لطفاً رمز عبور را وارد کنید';
    } else if (password.length < 8) {
      passwordError = 'رمز عبور باید حداقل ۸ کاراکتر باشد';
    }
    if (confirm.isEmpty) {
      confirmError = 'لطفاً رمز عبور را تکرار کنید';
    } else if (confirm != password) {
      confirmError = 'رمزهای عبور با هم مطابقت ندارند';
    }
    setState(() {
      _passwordError = passwordError;
      _confirmError = confirmError;
    });
    return passwordError == null && confirmError == null;
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    if (!_validate()) return;

    widget.busy.value = true;

    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);

    final result = await userProvider.changePassword(
      widget.user.id,
      _passwordController.text,
      _confirmPasswordController.text,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    widget.busy.value = false;

    if (result) {
      if (!mounted) return;
      ToastService().showSuccessGlobal('رمز کاربر با موفقیت تغییر کرد');
      widget.onSuccess?.call();
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(true);
    } else {
      if (!mounted) return;
      final error = userProvider.submitError ?? 'خطا در تغییر رمز';
      ToastService().showErrorGlobal(error);
    }
  }

  // ============================================================
  // 📌 ویجت‌های فرم (Dialog Kit)
  // ============================================================

  Widget _buildField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    String? errorText,
    ValueChanged<String>? onChanged,
    bool required = false,
  }) {
    return KitTextField(
      controller: controller,
      label: label,
      icon: icon,
      hint: hint,
      required: required,
      obscureText: !_showPassword,
      onToggleObscure: () => setState(() => _showPassword = !_showPassword),
      errorText: errorText,
      onChanged: onChanged,
    );
  }

  // ============================================================
  // 📌 build
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ===== اطلاعات کاربر =====
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: DialogKit.noticeBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: DialogKit.noticeBorder),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: DialogKit.title.withValues(alpha: 0.1),
                    child: Text(
                      (widget.user.fullName ?? widget.user.username)[0]
                          .toUpperCase(),
                      style: const TextStyle(
                        color: DialogKit.title,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.user.fullName ?? widget.user.username,
                          style: const TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: DialogKit.labelDark,
                          ),
                        ),
                        Text(
                          widget.user.email,
                          style: const TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 12,
                            color: DialogKit.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ===== فرم =====
            _buildField(
              label: 'رمز جدید',
              hint: 'حداقل ۸ کاراکتر',
              controller: _passwordController,
              icon: Icons.key_rounded,
              required: true,
              errorText: _passwordError,
              onChanged: (_) {
                if (_passwordError != null) {
                  setState(() => _passwordError = null);
                }
              },
            ),
            const SizedBox(height: 12),
            _buildField(
              label: 'تکرار رمز جدید',
              hint: 'رمز عبور را دوباره وارد کنید',
              controller: _confirmPasswordController,
              icon: Icons.key_outlined,
              required: true,
              errorText: _confirmError,
              onChanged: (_) {
                if (_confirmError != null) {
                  setState(() => _confirmError = null);
                }
              },
            ),
          ],
        ),
    );
  }
}
