// lib/app/pages/matchmaking/widgets/change_assignee_dialog.dart
//
// DIALOG (SHARED SHELL: showAdminDialog → KitModal / Mobile Sheet) —
// تغییر مسئول پرونده.
// ساختار یکسان با discounts_admin_dialogs: kitInputDecoration + AdminPrimaryButton.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dropdown_button2/dropdown_button2.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/user_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_model.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_provider.dart';

Future<bool?> showChangeAssigneeDialog(
  BuildContext context, {
  required int caseId,
  required String caseNumber,
  String? currentMediator,
  String? currentCounselor,
  String? currentClinical,
  String? initialRole,
  VoidCallback? onSuccess,
}) {
  final formKey = GlobalKey<_ChangeAssigneeBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'تغییر مسئول پرونده',
    subtitle: caseNumber,
    icon: Icons.person_outline_rounded,
    width: 520,
    height: 600,
    body: _ChangeAssigneeBody(
      key: formKey,
      busy: busy,
      caseId: caseId,
      caseNumber: caseNumber,
      currentMediator: currentMediator,
      currentCounselor: currentCounselor,
      currentClinical: currentClinical,
      initialRole: initialRole,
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
        label: 'تغییر مسئول',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _ChangeAssigneeBody extends StatefulWidget {
  const _ChangeAssigneeBody({
    super.key,
    required this.busy,
    required this.caseId,
    required this.caseNumber,
    this.currentMediator,
    this.currentCounselor,
    this.currentClinical,
    this.initialRole,
    this.onSuccess,
  });

  final ValueNotifier<bool> busy;
  final int caseId;
  final String caseNumber;
  final String? currentMediator;
  final String? currentCounselor;
  final String? currentClinical;
  final String? initialRole;
  final VoidCallback? onSuccess;

  @override
  State<_ChangeAssigneeBody> createState() => _ChangeAssigneeBodyState();
}

class _ChangeAssigneeBodyState extends State<_ChangeAssigneeBody> {
  final UserService _userService = UserService();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  String? _selectedRole;
  UserModel? _selectedUser;
  List<UserModel> _availableUsers = [];
  List<UserModel> _filteredUsers = [];

  bool _isLoadingUsers = false;
  bool _isDropdownOpen = false;

  // ============================================================
  // 📌 Permission Provider
  // ============================================================

  late PermissionCacheProvider _permissionProvider;

  bool get _canEdit {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canEdit('/matchmaking/cases');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _permissionProvider = PermissionCacheProvider.of(context);

    final initialRole = widget.initialRole;
    if (initialRole != null &&
        _selectedRole == null &&
        (initialRole == 'mediator' ||
            initialRole == 'counselor' ||
            initialRole == 'clinical')) {
      _selectedRole = initialRole;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadUsers(initialRole);
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers(String role) async {
    if (!mounted) return;

    setState(() {
      _isLoadingUsers = true;
      _availableUsers = [];
      _filteredUsers = [];
      _selectedUser = null;
    });

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);

    try {
      final result = await _userService.getUsersByRole(
        role: role,
        centerId: centerProvider.centerId,
        regionId: centerProvider.regionId,
      );

      if (!mounted) return;

      setState(() {
        _isLoadingUsers = false;
        if (result['success']) {
          _availableUsers = result['users'] ?? [];
          _filteredUsers = _availableUsers;
        } else {
          ToastService().showErrorGlobal(
            result['error'] ?? 'خطا در دریافت لیست کاربران',
          );
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingUsers = false;
      });
      ToastService().showErrorGlobal('خطا در ارتباط با سرور');
    }
  }

  void _filterUsers(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredUsers = _availableUsers;
      } else {
        final q = query.toLowerCase();
        _filteredUsers = _availableUsers.where((user) {
          final name = (user.fullName ?? user.username).toLowerCase();
          final username = user.username.toLowerCase();
          return name.contains(q) || username.contains(q);
        }).toList();
      }
    });
  }

  String _getCurrentAssignee() {
    switch (_selectedRole) {
      case 'mediator':
        return widget.currentMediator ?? 'تعیین نشده';
      case 'counselor':
        return widget.currentCounselor ?? 'تعیین نشده';
      case 'clinical':
        return widget.currentClinical ?? 'تعیین نشده';
      default:
        return '—';
    }
  }

  String _getRoleLabel(String role) {
    switch (role) {
      case 'mediator':
        return 'واسط';
      case 'counselor':
        return 'مشاور';
      case 'clinical':
        return 'بالینی';
      default:
        return role;
    }
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'mediator':
        return context.primary500;
      case 'counselor':
        return context.viewColor;
      case 'clinical':
        return context.appsColor;
      default:
        return context.onSurfaceVariant;
    }
  }

  Future<void> submit() async {
    if (widget.busy.value) return;

    if (_selectedRole == null) {
      ToastService().showErrorGlobal('لطفاً نقش مورد نظر را انتخاب کنید');
      return;
    }

    if (_selectedUser == null) {
      ToastService().showErrorGlobal('لطفاً کاربر جدید را انتخاب کنید');
      return;
    }

    // بررسی اینکه کاربر جدید با کاربر فعلی یکی نباشد
    final currentAssignee = _getCurrentAssignee();
    final selectedName = _selectedUser!.fullName ?? _selectedUser!.username;
    if (currentAssignee == selectedName) {
      ToastService().showErrorGlobal(
        'کاربر انتخاب شده با مسئول فعلی یکسان است',
      );
      return;
    }

    widget.busy.value = true;

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);

    final success = await caseProvider.changeAssignee(
      caseId: widget.caseId,
      role: _selectedRole!,
      userId: _selectedUser!.id,
      note: _noteController.text.trim().isNotEmpty
          ? _noteController.text.trim()
          : null,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    widget.busy.value = false;

    if (success) {
      if (!mounted) return;
      ToastService().showSuccessGlobal(
        '${_getRoleLabel(_selectedRole!)} پرونده با موفقیت تغییر کرد',
      );
      widget.onSuccess?.call();
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(true);
    } else {
      if (!mounted) return;
      ToastService().showErrorGlobal(
        caseProvider.submitError ?? 'خطا در تغییر مسئول',
      );
    }
  }

  Widget _buildSearchableDropdown() {
    final _theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _theme.colorScheme.outline),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton2<UserModel?>(
          isExpanded: true,
          value: _selectedUser,
          hint: Text(
            _isLoadingUsers ? 'در حال بارگذاری...' : '-- انتخاب کنید --',
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 14,
              color: _theme.colorScheme.onSurfaceVariant,
            ),
          ),
          items: _filteredUsers.map((user) {
            final name = user.fullName ?? user.username;
            final isSelected = _selectedUser?.id == user.id;

            return DropdownMenuItem<UserModel?>(
              value: user,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: _theme.colorScheme.primary.withOpacity(
                      0.1,
                    ),
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : '?',
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 14,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: isSelected
                                ? _theme.colorScheme.primary
                                : _theme.colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          user.username,
                          style: TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 11,
                            color: _theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isSelected)
                    Icon(
                      Icons.check_circle_rounded,
                      color: _theme.colorScheme.primary,
                      size: 18,
                    ),
                ],
              ),
            );
          }).toList(),
          onChanged: (value) => setState(() => _selectedUser = value),
          onMenuStateChange: (isOpen) {
            setState(() => _isDropdownOpen = isOpen);
            if (!isOpen) {
              _searchController.clear();
              _filterUsers('');
            }
          },
          dropdownSearchData: DropdownSearchData(
            searchController: _searchController,
            searchInnerWidgetHeight: 50,
            searchInnerWidget: Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(
                    color: _theme.colorScheme.outline,
                    width: 1,
                  ),
                ),
              ),
              child: TextFormField(
                controller: _searchController,
                onChanged: _filterUsers,
                decoration: InputDecoration(
                  hintText: 'جستجوی کاربر...',
                  hintStyle: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 13,
                    color: _theme.colorScheme.onSurfaceVariant,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: _theme.colorScheme.onSurfaceVariant,
                    size: 18,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  isDense: true,
                ),
              ),
            ),
            searchMatchFn: (item, searchValue) {
              final user = item.value;
              if (user == null) return false;
              final name = (user.fullName ?? user.username).toLowerCase();
              final username = user.username.toLowerCase();
              final q = searchValue.toLowerCase();
              return name.contains(q) || username.contains(q);
            },
          ),
          dropdownStyleData: DropdownStyleData(
            maxHeight: 250,
            padding: EdgeInsets.zero,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
          ),
          menuItemStyleData: const MenuItemStyleData(
            height: 50,
            padding: EdgeInsets.symmetric(horizontal: 14),
          ),
          buttonStyleData: const ButtonStyleData(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            height: 44,
          ),
          iconStyleData: IconStyleData(
            icon: Icon(
              _isDropdownOpen
                  ? Icons.arrow_drop_up_rounded
                  : Icons.arrow_drop_down_rounded,
              color: _theme.colorScheme.onSurfaceVariant,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (_permissionProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // بررسی دسترسی مدیر
    if (!_canEdit) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.shield_rounded,
                size: 48,
                color: context.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(
                'شما دسترسی لازم برای این عملیات را ندارید',
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 16,
                  color: context.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ===== انتخاب نقش =====
          Text(
            'انتخاب نقش:',
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: DialogKit.fieldLabelSize,
              fontWeight: FontWeight.w800,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildRoleChip('mediator', 'واسط', context.primary500),
              _buildRoleChip('counselor', 'مشاور', context.viewColor),
              _buildRoleChip('clinical', 'بالینی', context.appsColor),
            ],
          ),
          const SizedBox(height: 12),

          // ===== مسئول فعلی =====
          if (_selectedRole != null)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: context.surfaceContainer,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: context.outlineVariant),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.person_rounded,
                    size: 16,
                    color: _getRoleColor(_selectedRole!),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'مسئول فعلی: ${_getCurrentAssignee()}',
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 13,
                        color: context.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),

          // ===== انتخاب کاربر جدید =====
          if (_selectedRole != null) ...[
            Text(
              'مسئول جدید:',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: DialogKit.fieldLabelSize,
                fontWeight: FontWeight.w800,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            _isLoadingUsers
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: CircularProgressIndicator(),
                    ),
                  )
                : _buildSearchableDropdown(),
            const SizedBox(height: 12),
          ],

          // ===== توضیحات =====
          Text(
            'توضیحات:',
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: DialogKit.fieldLabelSize,
              fontWeight: FontWeight.w800,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _noteController,
            maxLines: 2,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 14,
              color: colorScheme.onSurface,
            ),
            decoration: kitInputDecoration(
              context,
              hintText: 'توضیحات (اختیاری)',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleChip(String value, String label, Color color) {
    final isSelected = _selectedRole == value;

    return FilterChip(
      label: Text(
        label,
        style: TextStyle(
          fontFamily: DialogKit.font,
          fontSize: 13,
          color: isSelected ? Colors.white : color,
        ),
      ),
      selected: isSelected,
      onSelected: (_) {
        setState(() {
          _selectedRole = value;
          _selectedUser = null;
        });
        _loadUsers(value);
      },
      backgroundColor: Colors.white,
      selectedColor: color,
      checkmarkColor: Colors.white,
      side: BorderSide(
        color: isSelected ? color : color.withOpacity(0.3),
        width: 1.5,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      shape: const StadiumBorder(),
    );
  }
}
