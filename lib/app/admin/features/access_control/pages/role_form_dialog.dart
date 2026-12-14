// lib/app/pages/access_control/role_form_dialog.dart
//
// DIALOG (SHARED SHELL: showAdminDialog → KitModal / Mobile Sheet) — Create/Edit Role.
// ساختار یکسان با discounts_admin_dialogs: KitTextField + KitToggle + AdminPrimaryButton.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/role_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';

/// [centerId]/[regionId] دامنهٔ **مقصد** نقش را override می‌کنند (مثلاً دامنهٔ
/// خودِ گردش‌کار یا همان مرکز/موسسهٔ باز شده در دیالوگ)؛ قرارداد سنچر همان
/// بک‌اند است: مدیریت کل (-1,0)، منطقه (-1,N)، مرکز (C,-1).
/// کانال نشست (center_id/region_id) همان CenterProvider می‌ماند و مقصد با
/// for_center_id/for_region_id می‌رود — وگرنه لایه‌های دسترسی Django مقصد را
/// «دامنهٔ کاربر» می‌سنجند و ۴۰۳ می‌گیرد.
/// کد/شناسهٔ نقش ورودی مدیر نیست (فیلدش حذف شده): نقش بی‌کد ثبت می‌شود و
/// کدِ گردش‌کاری را بک‌اند پس از تخصیص نقش به یک مرحله از همان جایگاه می‌نویسد.
/// [presetName] پیشنهاد نام از سمت صدازکننده است (مثلاً نام ویژگی).
Future<bool?> showRoleFormDialog(
  BuildContext context, {
  RoleModel? role,
  VoidCallback? onSuccess,
  int? centerId,
  int? regionId,
  String? presetName,
  String? scopeNote,
  void Function(RoleModel created)? onCreated,
}) {
  final formKey = GlobalKey<_RoleFormState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: role == null ? 'ایجاد نقش جدید' : 'ویرایش نقش',
    subtitle: role == null ? 'اطلاعات نقش جدید را وارد کنید' : role.name,
    icon: role == null ? Icons.shield_outlined : Icons.edit_rounded,
    width: 620,
    height: 600,
    body: _RoleForm(
      key: formKey,
      busy: busy,
      role: role,
      onSuccess: onSuccess,
      centerId: centerId,
      regionId: regionId,
      presetName: presetName,
      scopeNote: scopeNote,
      onCreated: onCreated,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: role == null ? 'ایجاد نقش' : 'ذخیره تغییرات',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _RoleForm extends StatefulWidget {
  const _RoleForm({
    super.key,
    required this.busy,
    this.role,
    this.onSuccess,
    this.centerId,
    this.regionId,
    this.presetName,
    this.scopeNote,
    this.onCreated,
  });

  final ValueNotifier<bool> busy;
  final RoleModel? role;
  final VoidCallback? onSuccess;

  /// دامنهٔ override؛ null یعنی همان CenterProvider (مسیر معمول مدیریت نقش).
  final int? centerId;
  final int? regionId;
  final String? presetName;
  final String? scopeNote;
  final void Function(RoleModel created)? onCreated;

  @override
  State<_RoleForm> createState() => _RoleFormState();
}

class _RoleFormState extends State<_RoleForm> {
  final RoleService _roleService = RoleService();

  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();

  bool _isActive = true;
  bool _setCenter = false;
  bool get _isEdit => widget.role != null;

  String? _nameErr;

  @override
  void initState() {
    super.initState();
    final r = widget.role;
    if (r != null) {
      _nameController.text = r.name;
      _descriptionController.text = r.description ?? '';
      _isActive = r.isActive;
      _setCenter = r.setCenter;
    } else if ((widget.presetName ?? '').isNotEmpty) {
      // حالت سریع: نام از ویژگیِ گردش‌کار پیش‌پر می‌شود.
      _nameController.text = widget.presetName!.trim();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  // ============================================================
  // 📌 متد submit با پردازش کامل خطاها
  // ============================================================

  Future<void> submit() async {
    if (widget.busy.value) return;

    if (_nameController.text.trim().isEmpty) {
      setState(() => _nameErr = 'نام نقش الزامی است');
      return;
    }
    if (_nameErr != null) setState(() => _nameErr = null);

    widget.busy.value = true;

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    // دامنهٔ نشست = خودِ درخواست‌کننده (CenterProvider) تا لایه‌های دسترسی
    // Django همان را بسنجند؛ دامنهٔ مقصد (override) در کانال جداگانهٔ for_*
    // می‌رود و بک‌اند با owns_scope مجاز بودنش را بررسی می‌کند.
    final hasTarget = widget.centerId != null || widget.regionId != null;
    final forCenterId = hasTarget
        ? (widget.centerId ?? centerProvider.centerId)
        : null;
    final forRegionId = hasTarget
        ? (widget.regionId ?? centerProvider.regionId)
        : null;

    final data = {
      'name': _nameController.text.trim(),
      // کد/شناسه دیگر ورودی مدیر نیست: نقش بی‌کد ثبت می‌شود و کدِ
      // گردش‌کاری را بک‌اند پس از تخصیص نقش به یک مرحله می‌نویسد.
      'description': _descriptionController.text.trim(),
      'is_active': _isActive,
      'set_center': _setCenter,
    };

    Map<String, dynamic> result;

    try {
      if (_isEdit && widget.role != null) {
        result = await _roleService.updateRole(
          widget.role!.id,
          data,
          centerId: centerProvider.centerId,
          regionId: centerProvider.regionId,
          forCenterId: forCenterId,
          forRegionId: forRegionId,
        );
      } else {
        result = await _roleService.createRole(
          data,
          centerId: centerProvider.centerId,
          regionId: centerProvider.regionId,
          forCenterId: forCenterId,
          forRegionId: forRegionId,
        );
      }
    } catch (e) {
      widget.busy.value = false;
      ToastService().showErrorGlobal('خطا در ارتباط با سرور');
      return;
    }

    widget.busy.value = false;

    if (result['success']) {
      if (mounted) {
        ToastService().showSuccessGlobal(
          result['message'] ?? 'نقش با موفقیت ذخیره شد',
        );
        // نقش تازه‌ساخته به صدازکنندهٔ حالت سریع پاس داده می‌شود
        // (مثلاً برای نشاندن خودکار روی مرحلهٔ گردش‌کار).
        if (!_isEdit && result['role'] is RoleModel) {
          widget.onCreated?.call(result['role'] as RoleModel);
        }
        widget.onSuccess?.call();
        if (mounted) {
          Navigator.of(context, rootNavigator: true).pop(true);
        }
      }
    } else {
      if (mounted) {
        final rawError = result['error'];
        ToastService().showErrorGlobal(
          CommerceErrorHandler.formErrorText(
            rawError is Map
                ? (rawError['message'] ?? result['message'])
                : (result['message'] ?? rawError),
            result['errors'] ??
                (rawError is Map ? rawError['errors'] : null),
            fallback: 'خطا در ذخیره نقش',
          ),
        );
      }
    }
  }

  // ============================================================
  // 📌 ویجت‌های فرم (Dialog Kit)
  // ============================================================

  /// کد/شناسهٔ نقش ورودی مدیر نیست: با نشاندن نقش روی یک مرحله
  /// گردش‌کار، همان جایگاه کد را می‌سازد.
  Widget _codeHint() {
    final code = (widget.role?.code ?? '').trim();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: DialogKit.noticeBg,
        borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
        border: Border.all(color: DialogKit.noticeBorder),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.auto_awesome_outlined,
            size: 15,
            color: DialogKit.noticeText,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              code.isEmpty
                  ? 'کد/شناسهٔ نقش را خودِ سیستم می‌نویسد: تا این نقش روی '
                        'مرحله‌ای از گردش‌کار (یا لانهٔ «مدیر سامانه»/«بالینی») '
                        'ننشسته باشد بی‌کد می‌ماند.'
                  : 'کد فعلی «$code» از جایگاهِ گردش‌کار آمده و با هر تخصیص '
                        'دوباره بازنویسی می‌شود.',
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 11.5,
                color: DialogKit.noticeText,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sw(String label, bool value, ValueChanged<bool> onChanged) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        KitToggle(value: value, onChanged: onChanged),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 12.5,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // 📌 build اصلی
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    // toggle «همکار» دقیقاً مثل HTML (role_create/role_edit: region_id != -1)
    // برای دامنهٔ مدیریت کل (region=0) و منطقه (region>0) نمایش داده می‌شود
    // و فقط در مرکز عادی (region=-1) پنهان است؛ با دامنهٔ override
    // (مثلاً منطقهٔ خود گردش‌کار) سنجیده می‌شود، نه Provider.
    final effectiveRegionId = widget.regionId ?? centerProvider.regionId;
    final showSetCenter = effectiveRegionId >= 0;
    final permissionProvider = PermissionCacheProvider.of(context);

    if (permissionProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if ((widget.scopeNote ?? '').isNotEmpty) ...[
            KitNotice(title: widget.scopeNote!),
            const SizedBox(height: 12),
          ],
          KitTextField(
            controller: _nameController,
            label: 'نام نقش',
            hint: 'مثال: مدیر سیستم',
            icon: Icons.badge_outlined,
            required: true,
            errorText: _nameErr,
            onChanged: (_) {
              if (_nameErr != null) setState(() => _nameErr = null);
            },
          ),
          const SizedBox(height: 12),
          _codeHint(),
          const SizedBox(height: 12),
          KitTextField(
            controller: _descriptionController,
            label: 'توضیحات',
            hint: 'توضیح کوتاه درباره‌ی نقش...',
            icon: Icons.description_outlined,
            maxLines: 3,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 18,
            runSpacing: 10,
            children: [
              if (showSetCenter)
                _sw('همکار', _setCenter,
                    (v) => setState(() => _setCenter = v)),
              _sw('فعال', _isActive, (v) => setState(() => _isActive = v)),
            ],
          ),
        ],
      ),
    );
  }
}
