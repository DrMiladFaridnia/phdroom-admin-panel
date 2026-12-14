// دیالوگ انتساب نقش+مرکز به کاربر (GW1-01) — dialog_kit موجود، منوی تازه نه.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/role_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';

Future<bool?> showUserRoleAssignDialog(
  BuildContext context, {
  RoleModel? presetRole,
  VoidCallback? onSuccess,
}) {
  final formKey = GlobalKey<_UserRoleAssignFormState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'انتساب نقش به کاربر',
    subtitle: presetRole == null
        ? 'نقش و کاربر را انتخاب کنید'
        : 'نقش: ${presetRole.name}',
    icon: Icons.person_add_alt_1_rounded,
    width: 620,
    height: 520,
    body: _UserRoleAssignForm(
      key: formKey,
      busy: busy,
      presetRole: presetRole,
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
        label: 'انتساب نقش',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _UserRoleAssignForm extends StatefulWidget {
  const _UserRoleAssignForm({
    super.key,
    required this.busy,
    this.presetRole,
    this.onSuccess,
  });

  final ValueNotifier<bool> busy;
  final RoleModel? presetRole;
  final VoidCallback? onSuccess;

  @override
  State<_UserRoleAssignForm> createState() => _UserRoleAssignFormState();
}

class _UserRoleAssignFormState extends State<_UserRoleAssignForm> {
  final RoleService _roleService = RoleService();
  final _userIdCtrl = TextEditingController();
  List<RoleModel> _roles = const [];
  RoleModel? _selectedRole;
  bool _loadingRoles = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.presetRole;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadRoles());
  }

  @override
  void dispose() {
    _userIdCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadRoles() async {
    if (widget.presetRole != null) {
      setState(() {
        _roles = [widget.presetRole!];
        _loadingRoles = false;
      });
      return;
    }
    final center = Provider.of<CenterProvider>(context, listen: false);
    final result = await _roleService.getRoles(
      page: 1,
      centerId: center.centerId,
      regionId: center.regionId,
      receiveTimeout: const Duration(seconds: 20),
    );
    if (!mounted) return;
    if (result['success'] == true) {
      final list = (result['results'] as List<RoleModel>? ?? const []);
      setState(() {
        _roles = list;
        _loadingRoles = false;
        if (_selectedRole == null && list.isNotEmpty) {
          _selectedRole = list.first;
        }
      });
    } else {
      setState(() {
        _loadingRoles = false;
        _error = result['error']?.toString() ?? 'خطا در بارگذاری نقش‌ها';
      });
    }
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    final userId = int.tryParse(_userIdCtrl.text.trim());
    if (userId == null || userId < 1) {
      ToastService().showErrorGlobal('شناسه کاربر معتبر نیست');
      return;
    }
    if (_selectedRole == null) {
      ToastService().showErrorGlobal('نقش را انتخاب کنید');
      return;
    }

    widget.busy.value = true;
    try {
      final center = Provider.of<CenterProvider>(context, listen: false);
      final result = await _roleService.assignUserRoleCenter(
        userId: userId,
        roleId: _selectedRole!.id,
        centerId: center.centerId,
        regionId: center.regionId,
        seatCenterId: center.centerId,
        seatRegionId: center.regionId,
      );
      if (!mounted) return;
      if (result['success'] == true) {
        ToastService().showSuccessGlobal(
          result['message']?.toString() ?? 'نقش انتساب شد',
        );
        widget.onSuccess?.call();
        Navigator.of(context, rootNavigator: true).pop(true);
      } else {
        final rawError = result['error'];
        ToastService().showErrorGlobal(
          CommerceErrorHandler.formErrorText(
            rawError is Map
                ? (rawError['message'] ?? result['message'])
                : (result['message'] ?? rawError),
            result['errors'] ??
                (rawError is Map ? rawError['errors'] : null),
            fallback: 'خطا در انتساب نقش',
          ),
        );
      }
    } finally {
      widget.busy.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingRoles) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(child: Text(_error!));
    }
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(4, 8, 4, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitTextField(
            controller: _userIdCtrl,
            label: 'شناسه کاربر',
            hint: 'مثلاً 42',
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
          const SizedBox(height: 16),
          Text(
            'نقش',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<int>(
            value: _selectedRole?.id,
            items: [
              for (final r in _roles)
                DropdownMenuItem<int>(
                  value: r.id,
                  child: Text(r.name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: widget.presetRole != null
                ? null
                : (id) {
                    setState(() {
                      _selectedRole =
                          _roles.cast<RoleModel?>().firstWhere(
                                (r) => r?.id == id,
                                orElse: () => null,
                              );
                    });
                  },
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'دامنه انتساب از مرکز/موسسه فعال سایدبار گرفته می‌شود.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
