// lib/app/pages/users/widgets/assign_role_dialog.dart
//
// DIALOG (SHARED SHELL: showAdminDialog → KitModal / Mobile Sheet) —
// افزودن نقش به کاربر.
// ساختار یکسان با discounts_admin_dialogs: KitFieldLabel + AdminPrimaryButton.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dropdown_button2/dropdown_button2.dart';

import 'package:smart_admin_app/shared/_host/app/core/helpers/field_styles/field_styles.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/role_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/providers/user_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/app/admin/features/users/pages/save_role_with_center_dialog.dart';

Future<bool?> showAssignRoleDialog(
  BuildContext context, {
  required String nationalCode,
  required Map<String, dynamic> userInfo,
  required List<dynamic> rolesDisplay,
  required bool hasColleague,
  VoidCallback? onSuccess,
}) {
  final formKey = GlobalKey<_AssignRoleBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'افزودن نقش جدید',
    subtitle: 'یک نقش به کاربر اختصاص دهید',
    icon: Icons.shield_rounded,
    width: 620,
    height: 620,
    body: _AssignRoleBody(
      key: formKey,
      busy: busy,
      nationalCode: nationalCode,
      userInfo: userInfo,
      rolesDisplay: rolesDisplay,
      hasColleague: hasColleague,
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
        label: 'افزودن نقش',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _AssignRoleBody extends StatefulWidget {
  const _AssignRoleBody({
    super.key,
    required this.busy,
    required this.nationalCode,
    required this.userInfo,
    required this.rolesDisplay,
    required this.hasColleague,
    this.onSuccess,
  });

  final ValueNotifier<bool> busy;
  final String nationalCode;
  final Map<String, dynamic> userInfo;
  final List<dynamic> rolesDisplay;
  final bool hasColleague;
  final VoidCallback? onSuccess;

  @override
  State<_AssignRoleBody> createState() => _AssignRoleBodyState();
}

class _AssignRoleBodyState extends State<_AssignRoleBody> {
  final RoleService _roleService = RoleService();
  final TextEditingController _searchController = TextEditingController();

  int? _selectedRoleId;
  bool _isLoading = false;
  List<RoleModel> _availableRoles = [];
  List<RoleModel> _filteredRoles = [];
  bool _showAllRoles = false;

  @override
  void initState() {
    super.initState();
    _loadAvailableRoles();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAvailableRoles() async {
    setState(() => _isLoading = true);

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final result = await _roleService.getRoles(
      page: 1,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    if (!mounted) return;
    setState(() {
      if (result['success']) {
        _availableRoles = result['results'] ?? [];
        _filteredRoles = _availableRoles;
      }
      _isLoading = false;
    });
  }

  void _filterRoles(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredRoles = _availableRoles;
      } else {
        final q = query.toLowerCase();
        _filteredRoles = _availableRoles.where((role) {
          return role.name.toLowerCase().contains(q) ||
              role.code.toLowerCase().contains(q);
        }).toList();
      }
    });
  }

  // ============================================================
  // ✅ متد اصلی - افزودن نقش
  // ============================================================
  Future<void> submit() async {
    if (widget.busy.value) return;

    if (_selectedRoleId == null) {
      ToastService().showErrorGlobal('لطفاً یک نقش انتخاب کنید');
      return;
    }

    widget.busy.value = true;

    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);

    final result = await userProvider.addUserRole(
      widget.nationalCode,
      _selectedRoleId!,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    widget.busy.value = false;

    if (!result['success']) {
      // ❌ خطا
      final error = result['error'];
      if (error is Map) {
        final messages = error['errors'] ?? error;
        if (messages is Map) {
          final firstError = messages.values.first;
          if (firstError is List && firstError.isNotEmpty) {
            ToastService().showErrorGlobal(firstError.first.toString());
          } else {
            ToastService().showErrorGlobal(firstError.toString());
          }
        } else {
          ToastService().showErrorGlobal(messages.toString());
        }
      } else {
        ToastService().showErrorGlobal(error ?? 'خطا در افزودن نقش');
      }
      return;
    }

    // ✅ اگر نیاز به انتخاب مرکز/منطقه باشد — دیالوگ دوم روی همین شل
    if (result['need_selection'] == true) {
      final selected = await showSaveRoleWithCenterDialog(
        context,
        mode: result['mode'] ?? 'center',
        nationalCode: result['national_code'] ?? widget.nationalCode,
        roleId: result['role_id'] ?? _selectedRoleId!,
        userId: result['user_id'] ?? widget.userInfo['id'],
      );
      if (selected != true) return;
      if (!mounted) return;
      widget.onSuccess?.call();
      Navigator.of(context, rootNavigator: true).pop(true);
      return;
    }

    // ✅ موفقیت بدون نیاز به انتخاب
    if (!mounted) return;
    ToastService().showSuccessGlobal(
      result['message'] ?? 'نقش با موفقیت اضافه شد',
    );

    widget.onSuccess?.call();
    Navigator.of(context, rootNavigator: true).pop(true);
  }

  Widget _buildRoleChip(dynamic role) {
    final palette = context.palette;
    final color = role['type'] == 'primary'
        ? palette.primary500
        : role['type'] == 'info'
        ? palette.info
        : palette.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        role['text'] ?? '',
        style: TextStyle(
          fontFamily: DialogKit.font,
          fontSize: 12,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // ============================================================
  // 📌 Dropdown با جستجو — استایل مشترک (AcnooDropdownStyle)
  // ============================================================
  Widget _buildSearchableDropdown() {
    final dropdownStyle = AcnooDropdownStyle(context);

    return DropdownButtonFormField2<int?>(
      isExpanded: true,
      value: _selectedRoleId,
      hint: const Text('انتخاب کنید...'),
      items: _filteredRoles.map((role) {
        return DropdownMenuItem<int?>(
          value: role.id,
          child: Text(
            role.name,
            style: const TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 13,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      onChanged: (value) => setState(() => _selectedRoleId = value),
      onMenuStateChange: (isOpen) {
        if (!isOpen) {
          _searchController.clear();
          _filterRoles('');
        }
      },
      dropdownSearchData: DropdownSearchData(
        searchController: _searchController,
        searchInnerWidgetHeight: 100,
        searchInnerWidget: _buildDropdownSearchField(hint: 'جستجوی نقش...'),
        searchMatchFn: (item, searchValue) {
          final role = _availableRoles.firstWhere(
            (r) => r.id == item.value,
            orElse: () => _availableRoles.first,
          );
          return role.name.toLowerCase().contains(
            searchValue.toLowerCase(),
          );
        },
      ),
      buttonStyleData: dropdownStyle.buttonStyle,
      menuItemStyleData: dropdownStyle.menuItemStyle,
      iconStyleData: dropdownStyle.iconStyle,
      dropdownStyleData: dropdownStyle.dropdownStyle,
      decoration: kitInputDecoration(context, hintText: 'انتخاب کنید...'),
    );
  }

  /// فیلد جستجوی داخل دراپ‌داون — هم‌سان با menu_form_dialog.
  Widget _buildDropdownSearchField({required String hint}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
      child: KitTextField(
        controller: _searchController,
        label: 'جستجو',
        icon: Icons.search,
        hint: hint,
        onChanged: _filterRoles,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roles = widget.rolesDisplay;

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
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: DialogKit.title.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: DialogKit.title,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.userInfo['full_name'] ?? 'بدون نام',
                        style: const TextStyle(
                          fontFamily: DialogKit.font,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: DialogKit.labelDark,
                        ),
                      ),
                      Text(
                        'کد ملی: ${widget.userInfo['national_id']}',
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
          const SizedBox(height: 14),

          // ===== نقش‌های فعلی =====
          const KitFieldLabel('نقش‌های فعلی'),
          if (roles.isEmpty)
            const Text(
              'هیچ نقشی یافت نشد',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                color: DialogKit.muted,
              ),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (roles.length == 1)
                  _buildRoleChip(roles[0])
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildRoleChip(roles[0]),
                      const SizedBox(height: 4),
                      if (_showAllRoles)
                        ...roles.skip(1).map((r) => _buildRoleChip(r))
                      else
                        TextButton(
                          onPressed: () =>
                              setState(() => _showAllRoles = true),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'مشاهده همه موارد دیگر',
                            style: TextStyle(
                              fontFamily: DialogKit.font,
                              fontSize: 11,
                              color: DialogKit.noticeText,
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          const SizedBox(height: 12),
          const KitDivider(),
          const SizedBox(height: 12),

          // ===== انتخاب نقش جدید =====
          const KitFieldLabel('انتخاب نقش جدید', required: true),
          _isLoading
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ),
                )
              : _buildSearchableDropdown(),
        ],
      ),
    );
  }
}
