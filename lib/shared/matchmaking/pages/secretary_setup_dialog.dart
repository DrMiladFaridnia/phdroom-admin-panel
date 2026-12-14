// lib/app/pages/matchmaking/widgets/secretary_setup_dialog.dart
//
// DIALOG (SHARED SHELL: showAdminDialog → KitModal / Mobile Sheet) —
// دیالوگ منشی: ست کردن اولین جلسه واسط و مشاور
// ۱) پیدا کردن واسط و مشاور پرونده
// ۲) تنظیم زمان جلسه هر دو
// سپس ادامه روند ورک‌فلو به صورت خودکار ادامه پیدا می‌کند.
// ساختار یکسان با discounts_admin_dialogs: showAdminDialog + AdminPrimaryButton.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:dropdown_button2/dropdown_button2.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/user_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_model.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_provider.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/matchmaking_form_widgets.dart';

Future<bool?> showSecretarySetupDialog(
  BuildContext context, {
  required int caseId,
  required String caseNumber,
  int? caseCenterId,
  int? caseRegionId,
  int? mediatorRoleId,
  int? counselorRoleId,
  VoidCallback? onSuccess,
}) {
  final formKey = GlobalKey<_SecretarySetupBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'تنظیم جلسه اول (منشی)',
    subtitle: 'پرونده $caseNumber',
    icon: Icons.schedule_outlined,
    width: 560,
    height: 640,
    body: _SecretarySetupBody(
      key: formKey,
      busy: busy,
      caseId: caseId,
      caseNumber: caseNumber,
      caseCenterId: caseCenterId,
      caseRegionId: caseRegionId,
      mediatorRoleId: mediatorRoleId,
      counselorRoleId: counselorRoleId,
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
        label: 'ثبت جلسه اول و ادامه روند',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _SecretarySetupBody extends StatefulWidget {
  const _SecretarySetupBody({
    super.key,
    required this.busy,
    required this.caseId,
    required this.caseNumber,
    this.caseCenterId,
    this.caseRegionId,
    this.mediatorRoleId,
    this.counselorRoleId,
    this.onSuccess,
  });

  final ValueNotifier<bool> busy;
  final int caseId;
  final String caseNumber;

  /// دامنهٔ خودِ پرونده (مرکز/منطقه) — اگر null باشد به دامنهٔ نشستِ کاربر
  /// جاری برمی‌گردد. کاندیداهای واسط/مشاور باید «مالِ همین پرونده» باشند،
  /// نه هر کاربری در هر دامنه‌ای (مثلاً وقتی نشست «مدیریت کل» است).
  final int? caseCenterId;
  final int? caseRegionId;

  /// شناسهٔ نقشِ متصل به Feature مربوطه در گردش‌کار همین پرونده
  /// (`WorkflowStep.role`)؛ اگر null باشد از کد پیش‌فرض سامانه استفاده می‌شود.
  final int? mediatorRoleId;
  final int? counselorRoleId;

  final VoidCallback? onSuccess;

  @override
  State<_SecretarySetupBody> createState() => _SecretarySetupBodyState();
}

class _SecretarySetupBodyState extends State<_SecretarySetupBody> {
  final UserService _userService = UserService();
  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _mediatorSearchController = TextEditingController();
  final TextEditingController _counselorSearchController = TextEditingController();
  final TextEditingController _mediatorLocationCtl = TextEditingController();
  final TextEditingController _counselorLocationCtl = TextEditingController();

  List<UserModel> _mediators = [];
  List<UserModel> _counselors = [];
  List<UserModel> _filteredMediators = [];
  List<UserModel> _filteredCounselors = [];

  UserModel? _selectedMediator;
  UserModel? _selectedCounselor;
  DateTime? _mediatorScheduledAt;
  DateTime? _counselorScheduledAt;

  bool _isLoadingUsers = false;

  late PermissionCacheProvider _permissionProvider;

  bool get _canEdit {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canEdit('/matchmaking/cases');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _permissionProvider = PermissionCacheProvider.of(context);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadUsers();
    });
  }

  @override
  void dispose() {
    _noteController.dispose();
    _mediatorSearchController.dispose();
    _counselorSearchController.dispose();
    _mediatorLocationCtl.dispose();
    _counselorLocationCtl.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    if (!mounted) return;
    setState(() => _isLoadingUsers = true);

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    // دامنهٔ فیلتر = دامنهٔ خودِ پرونده، وگرنه دامنهٔ نشستِ کاربر جاری.
    final centerId = widget.caseCenterId ?? centerProvider.centerId;
    final regionId = widget.caseRegionId ?? centerProvider.regionId;

    try {
      final mediatorResult = await _userService.getUsersByRole(
        role: 'mediator',
        roleId: widget.mediatorRoleId,
        centerId: centerId,
        regionId: regionId,
      );
      final counselorResult = await _userService.getUsersByRole(
        role: 'counselor',
        roleId: widget.counselorRoleId,
        centerId: centerId,
        regionId: regionId,
      );

      if (!mounted) return;
      setState(() {
        _isLoadingUsers = false;
        if (mediatorResult['success']) {
          _mediators = mediatorResult['users'] ?? [];
          _filteredMediators = _mediators;
        }
        if (counselorResult['success']) {
          _counselors = counselorResult['users'] ?? [];
          _filteredCounselors = _counselors;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingUsers = false);
      ToastService().showErrorGlobal('خطا در ارتباط با سرور');
    }
  }

  void _filterMediators(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredMediators = _mediators;
      } else {
        final q = query.toLowerCase();
        _filteredMediators = _mediators
            .where(
              (u) =>
                  (u.fullName ?? '').toLowerCase().contains(q) ||
                  u.username.toLowerCase().contains(q),
            )
            .toList();
      }
    });
  }

  void _filterCounselors(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredCounselors = _counselors;
      } else {
        final q = query.toLowerCase();
        _filteredCounselors = _counselors
            .where(
              (u) =>
                  (u.fullName ?? '').toLowerCase().contains(q) ||
                  u.username.toLowerCase().contains(q),
            )
            .toList();
      }
    });
  }

  Future<void> _pickDate(DateTime? picked, bool isMediator) async {
    if (picked == null) return;
    if (!mounted) return;
    setState(() {
      if (isMediator) {
        _mediatorScheduledAt = picked;
      } else {
        _counselorScheduledAt = picked;
      }
    });
  }

  bool get _canSubmit =>
      _selectedMediator != null &&
      _selectedCounselor != null &&
      _mediatorScheduledAt != null &&
      _counselorScheduledAt != null &&
      _mediatorLocationCtl.text.trim().isNotEmpty &&
      _counselorLocationCtl.text.trim().isNotEmpty;

  Future<void> submit() async {
    if (widget.busy.value) return;

    if (!_canSubmit) {
      ToastService().showErrorGlobal(
        'لطفاً واسط، مشاور، زمان و آدرس جلسه هر دو را تکمیل کنید',
      );
      return;
    }
    if (_selectedMediator!.id == _selectedCounselor!.id) {
      ToastService().showErrorGlobal('واسط و مشاور نمی‌توانند یک نفر باشند');
      return;
    }

    widget.busy.value = true;

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);

    final success = await caseProvider.secretarySetup(
      caseId: widget.caseId,
      mediatorId: _selectedMediator!.id,
      counselorId: _selectedCounselor!.id,
      mediatorScheduledAt: _mediatorScheduledAt!,
      counselorScheduledAt: _counselorScheduledAt!,
      mediatorLocation: _mediatorLocationCtl.text.trim(),
      counselorLocation: _counselorLocationCtl.text.trim(),
      note: _noteController.text,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    widget.busy.value = false;

    if (success) {
      if (!mounted) return;
      ToastService().showSuccessGlobal('جلسه اول واسط و مشاور با موفقیت تنظیم شد');
      final router = GoRouter.of(context);
      final caseId = widget.caseId;
      widget.onSuccess?.call();
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(true);
      if (caseId > 0) {
        router.go('/matchmaking/cases/$caseId');
      }
    } else {
      if (!mounted) return;
      ToastService().showErrorGlobal(
        caseProvider.submitError ?? 'خطا در تنظیم جلسه اول',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_permissionProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!_canEdit) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.shield_rounded, size: 48, color: Colors.grey),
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

    if (_isLoadingUsers) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ===== واسط =====
          _sectionLabel('واسط پرونده', Icons.person_rounded),
          const SizedBox(height: 8),
          _roleDropdown(
            items: _filteredMediators,
            selected: _selectedMediator,
            hintText: 'انتخاب واسط',
            searchController: _mediatorSearchController,
            onChanged: (u) => setState(() => _selectedMediator = u),
            onQuery: _filterMediators,
          ),
          const SizedBox(height: 10),
          MatchmakingDateField(
            label: 'زمان جلسه واسط',
            icon: Icons.schedule_rounded,
            value: _mediatorScheduledAt,
            onChanged: (dt) => _pickDate(dt, true),
          ),
          const SizedBox(height: 10),
          MatchmakingFormField(
            label: 'آدرس جلسه واسط',
            icon: Icons.location_on_rounded,
            controller: _mediatorLocationCtl,
            hint: 'مثال: دفتر مرکزی...',
            maxLines: 2,
          ),

          const Divider(height: 28),

          // ===== مشاور =====
          _sectionLabel('مشاور پرونده', Icons.support_agent_rounded),
          const SizedBox(height: 8),
          _roleDropdown(
            items: _filteredCounselors,
            selected: _selectedCounselor,
            hintText: 'انتخاب مشاور',
            searchController: _counselorSearchController,
            onChanged: (u) => setState(() => _selectedCounselor = u),
            onQuery: _filterCounselors,
          ),
          const SizedBox(height: 10),
          MatchmakingDateField(
            label: 'زمان جلسه مشاور',
            icon: Icons.schedule_rounded,
            value: _counselorScheduledAt,
            onChanged: (dt) => _pickDate(dt, false),
          ),
          const SizedBox(height: 10),
          MatchmakingFormField(
            label: 'آدرس جلسه مشاور',
            icon: Icons.location_on_rounded,
            controller: _counselorLocationCtl,
            hint: 'مثال: اتاق مشاوره...',
            maxLines: 2,
          ),

          const Divider(height: 28),

          MatchmakingFormField(
            label: 'توضیحات (اختیاری)',
            icon: Icons.notes_rounded,
            controller: _noteController,
            hint: 'مثال: هماهنگی انجام شد...',
            maxLines: 3,
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 19, color: context.primary),
        const SizedBox(width: 8),
        Text(
          text,
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: DialogKit.fieldLabelSize,
            fontWeight: FontWeight.w800,
            height: 1.4,
            letterSpacing: 0,
            color: context.onSurface,
          ),
        ),
      ],
    );
  }

  Widget _roleDropdown({
    required List<UserModel> items,
    required UserModel? selected,
    required String hintText,
    required TextEditingController searchController,
    required void Function(UserModel?) onChanged,
    required void Function(String) onQuery,
  }) {
    final palette = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: palette.inputBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.outline),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton2<UserModel>(
          isExpanded: true,
          value: selected,
          hint: Text(
            hintText,
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 14,
              color: palette.onSurfaceVariant,
            ),
          ),
          items: items.map((u) {
            final name = u.fullName ?? u.username;
            final isSelected = selected?.id == u.id;
            return DropdownMenuItem<UserModel>(
              value: u,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: palette.primary500.withValues(alpha: 0.1),
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : '?',
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: palette.primary500,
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
                                ? palette.primary500
                                : palette.onSurface,
                          ),
                        ),
                        Text(
                          u.username,
                          style: TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 11,
                            color: palette.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isSelected)
                    Icon(
                      Icons.check_circle_rounded,
                      color: palette.primary500,
                      size: 18,
                    ),
                ],
              ),
            );
          }).toList(),
          onChanged: onChanged,
          dropdownSearchData: DropdownSearchData(
            searchController: searchController,
            searchInnerWidgetHeight: 50,
            searchInnerWidget: Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: palette.surface,
                border: Border(
                  bottom: BorderSide(color: palette.outline, width: 1),
                ),
              ),
              child: TextFormField(
                controller: searchController,
                onChanged: onQuery,
                decoration: InputDecoration(
                  hintText: 'جستجوی نام...',
                  hintStyle: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 13,
                    color: palette.onSurfaceVariant,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: palette.onSurfaceVariant,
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
          ),
        ),
      ),
    );
  }
}
