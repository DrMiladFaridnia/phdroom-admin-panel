// lib/app/pages/matchmaking/widgets/assign_clinical_dialog.dart
//
// DIALOG (SHARED SHELL: showAdminDialog → KitModal / Mobile Sheet) —
// انتخاب مشاور بالینی برای پرونده.
//
// پس از ثبت فرم مشاور با تصمیم «نیازمند ارجاع به مشاور بالینی است»، این
// دیالوگ باز می‌شود و بر اساس **مرکز، منطقه و نقش (clinical)** کاربران
// مجاز را از `/accounts/users/by-role/` می‌خواند (همان گرانت مرکز/منطقه‌ای
// که سرور اعمال می‌کند). انتخاب → تخصیص بالینی (change-clinical) و سپس
// ارسال خودکار به بالینی (send-to-clinical). دروازهٔ «اجازهٔ بالینی در
// گردش‌کار» سمت سرور روی پرچم needs_clinical_assignment اعمال شده است.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dropdown_button2/dropdown_button2.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/user_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_model.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_provider.dart';

Future<bool?> showAssignClinicalDialog(
  BuildContext context, {
  required int caseId,
  required String caseNumber,
  String? customerName,
  VoidCallback? onSuccess,
}) {
  final formKey = GlobalKey<_AssignClinicalBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'انتخاب مشاور بالینی',
    subtitle: (customerName != null && customerName.isNotEmpty)
        ? '$customerName · پرونده $caseNumber'
        : 'پرونده $caseNumber',
    icon: Icons.medical_information_rounded,
    width: 520,
    height: 560,
    body: _AssignClinicalBody(
      key: formKey,
      busy: busy,
      caseId: caseId,
      caseNumber: caseNumber,
      onSuccess: onSuccess,
    ),
    actions: [
      KitSecondaryButton(
        label: 'بعداً',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'تخصیص و ارسال به بالینی',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _AssignClinicalBody extends StatefulWidget {
  const _AssignClinicalBody({
    super.key,
    required this.busy,
    required this.caseId,
    required this.caseNumber,
    this.onSuccess,
  });

  final ValueNotifier<bool> busy;
  final int caseId;
  final String caseNumber;
  final VoidCallback? onSuccess;

  @override
  State<_AssignClinicalBody> createState() => _AssignClinicalBodyState();
}

class _AssignClinicalBodyState extends State<_AssignClinicalBody> {
  final UserService _userService = UserService();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  UserModel? _selectedUser;
  List<UserModel> _availableUsers = [];
  List<UserModel> _filteredUsers = [];

  bool _isLoadingUsers = false;
  bool _isDropdownOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadClinicals();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadClinicals() async {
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
        role: 'clinical',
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
            result['error'] ?? 'خطا در دریافت لیست کارشناسان بالینی',
          );
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingUsers = false);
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

  Future<void> submit() async {
    if (widget.busy.value) return;

    if (_selectedUser == null) {
      ToastService().showErrorGlobal('لطفاً کارشناس بالینی را انتخاب کنید');
      return;
    }

    widget.busy.value = true;

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);

    // ۱. تخصیص بالینی (نقش clinical؛ مرکز/منطقه از CenterProvider)
    final assigned = await caseProvider.changeAssignee(
      caseId: widget.caseId,
      role: 'clinical',
      userId: _selectedUser!.id,
      note: _noteController.text.trim().isNotEmpty
          ? _noteController.text.trim()
          : null,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    if (!assigned) {
      widget.busy.value = false;
      if (!mounted) return;
      ToastService().showErrorGlobal(
        caseProvider.submitError ?? 'خطا در تخصیص کارشناس بالینی',
      );
      return;
    }

    // ۲. ارسال به بالینی (تصمیم مشاور referToClinical است و حالا تخصیص دارد)
    final sent = await caseProvider.sendToClinical(
      caseId: widget.caseId,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    widget.busy.value = false;
    if (!mounted) return;

    if (sent) {
      ToastService().showSuccessGlobal('پرونده به مشاور بالینی ارسال شد');
    } else {
      // تخصیص انجام شده؛ حتی اگر ارسال کامل نشد لیست/جزئیات را تازه کنید
      ToastService().showSuccessGlobal(
        'کارشناس بالینی تخصیص یافت؛ ارسال را از هاب مشاور پیگیری کنید',
      );
    }
    widget.onSuccess?.call();
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop(true);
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
            _isLoadingUsers
                ? 'در حال بارگذاری...'
                : (_availableUsers.isEmpty
                      ? 'کارشناس بالینی فعالی در این مرکز/موسسه نیست'
                      : '-- انتخاب مشاور بالینی --'),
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
                  hintText: 'جستجوی کارشناس بالینی...',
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

    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: context.appsColor.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: context.appsColor.withOpacity(0.25)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 17,
                  color: context.appsColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'تصمیم مشاور: «نیازمند ارجاع به مشاور بالینی است». '
                    'کارشناس بالینی را بر اساس مرکز و موسسه انتخاب کنید.',
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 12.5,
                      color: context.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Text(
            'مشاور بالینی:',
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
}
