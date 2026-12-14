// lib/app/pages/users/widgets/check_national_code_dialog.dart
//
// DIALOG (SHARED SHELL: KitModal) — بررسی کد ملی پیش از ایجاد کاربر.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:persian_number_utility/persian_number_utility.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/providers/user_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/app/admin/features/users/pages/user_form_dialog.dart';
import 'package:smart_admin_app/app/admin/features/users/pages/assign_role_dialog.dart';

// ============================================================
// 📌 دیالوگ بررسی کد ملی (SHARED SHELL: showAdminDialog → KitModal / Mobile Sheet)
// ============================================================
Future<bool?> showCheckNationalCodeDialog(
  BuildContext context, {
  required VoidCallback onSuccess,
}) {
  // Page context must survive dialog pop — chaining the next modal with the
  // dialog State's context causes:
  // element._lifecycleState == _ElementLifecycle.inactive
  final pageContext = context;
  final stateKey = GlobalKey<_CheckNationalCodeDialogState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    pageContext,
    title: 'بررسی کد ملی',
    subtitle: 'کد ملی کاربر را برای بررسی وارد کنید',
    icon: Icons.verified_user_rounded,
    width: 480,
    height: 360,
    body: _CheckNationalCodeHost(
      key: stateKey,
      busy: busy,
      pageContext: pageContext,
      onSuccess: onSuccess,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () =>
            Navigator.of(pageContext, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'بررسی',
        onPressed: () => stateKey.currentState?.checkNationalCode(),
      ),
    ],
  );
}

class _CheckNationalCodeHost extends StatefulWidget {
  const _CheckNationalCodeHost({
    super.key,
    required this.busy,
    required this.pageContext,
    required this.onSuccess,
  });

  final ValueNotifier<bool> busy;
  final BuildContext pageContext;
  final VoidCallback onSuccess;

  @override
  State<_CheckNationalCodeHost> createState() =>
      _CheckNationalCodeDialogState();
}

class _CheckNationalCodeDialogState extends State<_CheckNationalCodeHost> {
  final TextEditingController _nationalCodeController = TextEditingController();
  String? _error;

  late PermissionCacheProvider _permissionProvider;

  bool get _canAdd {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canAdd('/accounts/users');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _permissionProvider = PermissionCacheProvider.of(context);
  }

  @override
  void dispose() {
    _nationalCodeController.dispose();
    super.dispose();
  }

  bool _validateNationalCode(String code) {
    if (code.length != 10) return false;
    if (RegExp(r'^(\d)\1{9}$').hasMatch(code)) return false;

    int sum = 0;
    for (int i = 0; i < 9; i++) {
      int digit = int.parse(code[i]);
      sum += digit * (10 - i);
    }

    int remainder = sum % 11;
    int controlDigit = int.parse(code[9]);

    if (remainder < 2) {
      return controlDigit == remainder;
    } else {
      return controlDigit == 11 - remainder;
    }
  }

  /// Close this dialog, then open [open] with the still-mounted page context
  /// after deactivate finishes (next frame).
  void _popThenOpen(void Function(BuildContext pageCtx) open) {
    final pageCtx = widget.pageContext;
    Navigator.of(context, rootNavigator: true).pop(true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!pageCtx.mounted) return;
      open(pageCtx);
    });
  }

  Future<void> checkNationalCode() async {
    if (widget.busy.value) return;
    final nationalCode = _nationalCodeController.text.toEnglishDigit().trim();

    if (nationalCode.length != 10 ||
        !RegExp(r'^\d{10}$').hasMatch(nationalCode)) {
      setState(() => _error = 'کد ملی باید ۱۰ رقم باشد');
      return;
    }

    if (!_validateNationalCode(nationalCode)) {
      setState(() => _error = 'کد ملی معتبر نیست');
      return;
    }

    widget.busy.value = true;
    setState(() => _error = null);

    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);

    final result = await userProvider.checkNationalCode(
      nationalCode,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    if (!mounted) {
      widget.busy.value = false;
      return;
    }
    widget.busy.value = false;

    if (!result['success']) {
      final error = result['error'] ?? '';

      if (error.contains('یافت نشد') ||
          error.contains('not found') ||
          error.contains('وجود ندارد')) {
        _popThenOpen(
          (pageCtx) => showUserFormDialog(
            pageCtx,
            nationalCode: nationalCode,
            onSuccess: widget.onSuccess,
          ),
        );
        return;
      }

      ToastService().showErrorGlobal(error.toString());
      return;
    }

    final data = result['data'];

    if (data['status'] == 'exists') {
      _popThenOpen(
        (pageCtx) => showAssignRoleDialog(
          pageCtx,
          nationalCode: nationalCode,
          userInfo: data['user_info'],
          rolesDisplay: data['roles_display'],
          hasColleague: data['has_colleague'] ?? false,
          onSuccess: widget.onSuccess,
        ),
      );
    } else if (data['status'] == 'not_found') {
      _popThenOpen(
        (pageCtx) => showUserFormDialog(
          pageCtx,
          nationalCode: nationalCode,
          onSuccess: widget.onSuccess,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    final noPermission = !_canAdd;

    if (_permissionProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (noPermission) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.shield_rounded,
              size: 48,
              color: palette.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'شما دسترسی لازم برای افزودن کاربر را ندارید.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 15,
                color: palette.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'لطفاً کد ملی کاربر را وارد کنید تا اطلاعات او بررسی شود.',
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: DialogKit.fieldHelpSize,
            fontWeight: FontWeight.w500,
            height: 1.7,
            color: palette.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        KitTextField(
          controller: _nationalCodeController,
          label: 'کد ملی',
          icon: Icons.badge_outlined,
          hint: '۱۲۳۴۵۶۷۸۹۰',
          ltr: true,
          required: true,
          keyboardType: TextInputType.number,
          errorText: _error,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[۰-۹0-9]')),
            LengthLimitingTextInputFormatter(10),
            _PersianNumberFormatter(),
          ],
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
      ],
      ),
    );
  }
}

class _PersianNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final persianText = newValue.text.toPersianDigit();

    final int offset = newValue.selection.baseOffset;
    final int newOffset = offset.clamp(0, persianText.length);

    return TextEditingValue(
      text: persianText,
      selection: TextSelection.collapsed(offset: newOffset),
    );
  }
}
