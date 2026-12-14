// lib/app/pages/users/widgets/user_form_dialog.dart

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:centers/centers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:persian_number_utility/persian_number_utility.dart';
import 'dart:io';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/fa_number_field.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/user_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/providers/user_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/persian_digit_input_formatter.dart';

// ============================================================
// 📌 دیالوگ اصلی فرم کاربر (SHARED SHELL: showAdminDialog → KitModal / Mobile Sheet)
// ============================================================
Future<bool?> showUserFormDialog(
  BuildContext context, {
  UserModel? user,
  String? nationalCode,
  VoidCallback? onSuccess,
}) {
  final formKey = GlobalKey<_UserFormDialogState>();
  final busy = ValueNotifier<bool>(false);
  final isEdit = user != null;

  void cancel() {
    if (busy.value) return;
    Navigator.of(context, rootNavigator: true).pop(false);
  }

  return showAdminDialog<bool>(
    context,
    title: isEdit ? 'ویرایش کاربر' : 'ایجاد کاربر جدید',
    subtitle: isEdit
        ? (user.fullName ?? user.username)
        : 'اطلاعات کاربر جدید را وارد کنید',
    icon: isEdit ? Icons.edit_rounded : Icons.person_add_alt_1_rounded,
    width: 660,
    height: 660,
    onClose: cancel,
    body: _UserFormHost(
      key: formKey,
      busy: busy,
      user: user,
      nationalCode: nationalCode,
      onSuccess: onSuccess,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: cancel,
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: isEdit ? 'ذخیره تغییرات' : 'ایجاد کاربر',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _UserFormHost extends ConsumerStatefulWidget {
  const _UserFormHost({
    super.key,
    required this.busy,
    this.user,
    this.nationalCode,
    this.onSuccess,
  });

  final ValueNotifier<bool> busy;
  final UserModel? user;
  final String? nationalCode;
  final VoidCallback? onSuccess;

  @override
  ConsumerState<_UserFormHost> createState() => _UserFormDialogState();
}

class _UserFormDialogState extends ConsumerState<_UserFormHost> {
  final _fullNameController = TextEditingController();
  final _nationalIdController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _dateOfBirthController = TextEditingController();
  final _publicDisplayNameController = TextEditingController();
  final _specialtiesController = TextEditingController();
  final _licenseNumberController = TextEditingController();
  final _publicBioController = TextEditingController();
  final _sessionFeeController = TextEditingController();
  final _commissionPercentController = TextEditingController();
  PlatformFile? _resumeFile;
  String? _resumeUrl;

  /// Role ids mapped to the counselor operational slot (from the API).
  Set<int> _counselorRoleIds = {};
  List<BranchData> _branches = const [];
  Set<int> _selectedBranchIds = {};
  bool _branchesLoaded = false;

  bool _isActive = true;
  bool _isEdit = false;
  String? _selectedGender; // male | female
  String? _nationalIdError;
  String? _fullNameError;
  String? _phoneError;
  String? _emailError;

  // ===== تاریخ تولد (شمسی) =====
  int _birthYear = 1370;
  int _birthMonth = 1;
  int _birthDay = 1;
  String _birthDateDisplay = '';

  // ===== آواتار =====
  File? _avatarFile;
  Uint8List? _avatarBytes;
  String? _avatarUrl;
  bool _avatarErrorVisible = false;
  final ImagePicker _imagePicker = ImagePicker();

  // ===== نقش‌ها (فقط برای ویرایش) =====
  List<RoleModel> _availableRoles = [];
  Map<int, bool> _selectedRoles = {};
  Map<int, int?> _selectedCenterForRole = {};

  final UserService _userService = UserService();
  bool _isLoadingRoles = false;

  // ============================================================
  // 📌 Permission Provider
  // ============================================================

  late PermissionCacheProvider _permissionProvider;

  // ============================================================
  // 📌 didChangeDependencies
  // ============================================================

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _permissionProvider = PermissionCacheProvider.of(context);
  }

  @override
  void initState() {
    super.initState();
    _isEdit = widget.user != null;

    // ===== تنظیم تاریخ شمسی =====
    final todayJalali = DateTime.now().toJalali();

    _birthYear = todayJalali.year - 30;
    _birthMonth = todayJalali.month;
    _birthDay = todayJalali.day;
    _birthDateDisplay = _formatJalaliDateForDisplay(
      _birthYear,
      _birthMonth,
      _birthDay,
    );
    _dateOfBirthController.text = _birthDateDisplay;

    if (widget.user != null) {
      _fullNameController.text = widget.user!.fullName ?? '';
      _emailController.text = widget.user!.email;
      _isActive = widget.user!.isActive;
      _phoneController.text = widget.user!.phoneNumber ?? '';
      _nationalIdController.text = widget.user!.nationalId ?? '';
      _addressController.text = widget.user!.address ?? '';

      // تنظیم تاریخ تولد
      if (widget.user!.dateOfBirth != null &&
          widget.user!.dateOfBirth!.isNotEmpty) {
        try {
          final dateParts = widget.user!.dateOfBirth!.split('-');
          if (dateParts.length == 3) {
            final year = int.tryParse(dateParts[0]);
            final month = int.tryParse(dateParts[1]);
            final day = int.tryParse(dateParts[2]);
            if (year != null && month != null && day != null) {
              final jalali = DateTime(year, month, day).toJalali();
              _birthYear = jalali.year;
              _birthMonth = jalali.month;
              _birthDay = jalali.day;
              _birthDateDisplay = _formatJalaliDateForDisplay(
                jalali.year,
                jalali.month,
                jalali.day,
              );
              _dateOfBirthController.text = _birthDateDisplay;
            }
          }
        } catch (_) {}
      }

      // آواتار
      if (widget.user!.avatar != null && widget.user!.avatar!.isNotEmpty) {
        _avatarUrl = widget.user!.avatar;
      }
    }

    if (widget.nationalCode != null) {
      _nationalIdController.text = widget.nationalCode!;
    }

    if (_isEdit) {
      _loadEditDetails();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadBranches();
      if (!_isEdit) _loadCounselorRoleIds();
    });
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _nationalIdController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _dateOfBirthController.dispose();
    _publicDisplayNameController.dispose();
    _specialtiesController.dispose();
    _licenseNumberController.dispose();
    _publicBioController.dispose();
    _sessionFeeController.dispose();
    _commissionPercentController.dispose();
    super.dispose();
  }

  // ============================================================
  // 📌 متدهای کمکی تاریخ
  // ============================================================

  String _toPersianDigits(String text) {
    const english = '0123456789';
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    String result = text;
    for (int i = 0; i < english.length; i++) {
      result = result.replaceAll(english[i], persian[i]);
    }
    return result;
  }

  String _formatJalaliDateForDisplay(int year, int month, int day) {
    final monthStr = month.toString().padLeft(2, '0');
    final dayStr = day.toString().padLeft(2, '0');
    return '${_toPersianDigits(year.toString())}/${_toPersianDigits(monthStr)}/${_toPersianDigits(dayStr)}';
  }

  String _formatJalaliDateToGregorian(int year, int month, int day) {
    final jalali = Jalali(year, month, day);
    final gregorian = jalali.toDateTime();
    return gregorian.toIso8601String().split('T').first;
  }

  // ============================================================
  // 📌 بارگذاری اطلاعات کامل کاربر برای ویرایش
  // ============================================================
  Future<void> _loadEditDetails() async {
    if (widget.user == null) return;
    setState(() {
      _isLoadingRoles = true;
    });

    final centerProvider = p.Provider.of<CenterProvider>(context, listen: false);

    final result = await _userService.getUserDetail(
      widget.user!.id,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    if (!mounted) return;

    if (result['success'] == true && result['data'] is Map) {
      final data = result['data'] as Map;

      _fullNameController.text = (data['full_name'] ?? '').toString();
      _nationalIdController.text = (data['national_id'] ?? '').toString();
      _phoneController.text = (data['phone_number'] ?? '').toString();
      _emailController.text = (data['email'] ?? '').toString();
      _addressController.text = (data['address'] ?? '').toString();
      _publicDisplayNameController.text =
          (data['public_display_name'] ?? '').toString();
      _publicBioController.text = (data['public_bio'] ?? '').toString();
      _counselorRoleIds = _parseIdSet(data['counselor_role_ids']);
      _applyProviderClinical(data['provider_clinical']);
      if (_specialtiesController.text.trim().isEmpty) {
        final legacy = (data['specialty'] ?? '').toString().trim();
        if (legacy.isNotEmpty) _specialtiesController.text = legacy;
      }
      final genderRaw = (data['gender'] ?? '').toString().trim().toLowerCase();
      _selectedGender =
          (genderRaw == 'male' || genderRaw == 'female') ? genderRaw : null;
      _resumeUrl = (data['resume_url'] ?? '').toString();
      if (_resumeUrl != null && _resumeUrl!.isEmpty) _resumeUrl = null;

      // تنظیم تاریخ تولد
      final dob = data['date_of_birth'];
      if (dob != null && dob.toString().isNotEmpty) {
        try {
          final dateParts = dob.toString().split('-');
          if (dateParts.length == 3) {
            final year = int.tryParse(dateParts[0]);
            final month = int.tryParse(dateParts[1]);
            final day = int.tryParse(dateParts[2]);
            if (year != null && month != null && day != null) {
              final jalali = DateTime(year, month, day).toJalali();
              _birthYear = jalali.year;
              _birthMonth = jalali.month;
              _birthDay = jalali.day;
              _birthDateDisplay = _formatJalaliDateForDisplay(
                jalali.year,
                jalali.month,
                jalali.day,
              );
              _dateOfBirthController.text = _birthDateDisplay;
            }
          }
        } catch (_) {}
      }

      _isActive = data['is_active'] ?? _isActive;

      // آواتار
      if (data['avatar_url'] != null &&
          data['avatar_url'].toString().isNotEmpty) {
        _avatarUrl = data['avatar_url'];
      }

      // نقش‌های فعلی کاربر
      final currentRoles = (data['current_roles'] as List? ?? [])
          .map((e) => int.tryParse(e.toString()))
          .whereType<int>()
          .toSet();

      final allRoles = (data['available_roles'] as List? ?? [])
          .map((r) => RoleModel.fromJson(Map<String, dynamic>.from(r)))
          .toList();

      _availableRoles = allRoles;
      _selectedRoles = {
        for (final role in allRoles) role.id: currentRoles.contains(role.id),
      };

      final rawCenters = data['current_role_centers'];
      _selectedCenterForRole = {};
      if (rawCenters is Map) {
        rawCenters.forEach((key, value) {
          final roleId = int.tryParse(key.toString());
          if (roleId != null) {
            _selectedCenterForRole[roleId] = value != null
                ? int.tryParse(value.toString())
                : null;
          }
        });
      }

      setState(() {
        _isLoadingRoles = false;
      });
    } else {
      setState(() {
        _isLoadingRoles = false;
      });
      if (mounted) {
        ToastService().showErrorGlobal(
          result['error'] ?? 'خطا در دریافت اطلاعات کاربر',
        );
      }
    }
  }

  bool get _showsCounselorSection {
    if (_counselorRoleIds.isEmpty) return false;
    for (final id in _counselorRoleIds) {
      if (_selectedRoles[id] == true) return true;
    }
    return false;
  }

  Future<void> _loadCounselorRoleIds() async {
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final mappings = await ref.read(centersRepositoryProvider).listRoleMappings(
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      final ids = <int>{
        for (final row in mappings)
          if (row.operationalCode == 'counselor') ...row.effectiveRoleIds,
      };
      setState(() => _counselorRoleIds = ids);
    } catch (_) {
      // Section stays hidden until a counselor role id is known.
    }
  }

  Future<void> _loadBranches() async {
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final rows = await ref.read(centersRepositoryProvider).listBranches(
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      setState(() {
        _branches = rows;
        _branchesLoaded = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _branches = const [];
        _branchesLoaded = true;
      });
    }
  }

  Set<int> _parseIdSet(dynamic raw) {
    if (raw is! List) return {};
    return raw
        .map((e) => int.tryParse(e.toString()))
        .whereType<int>()
        .where((e) => e > 0)
        .toSet();
  }

  List<String> _parseTags(String raw) {
    return raw
        .split(RegExp(r'[,،]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  String _faAmount(dynamic raw) {
    if (raw == null) return '';
    final text = raw.toString().trim();
    if (text.isEmpty) return '';
    final n = num.tryParse(text);
    if (n == null) return '';
    return faNumberText(n);
  }

  void _applyProviderClinical(dynamic raw) {
    if (raw is! Map) return;
    final map = Map<String, dynamic>.from(raw);
    final specs = map['specialties'];
    if (specs is List) {
      final tags = specs
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (tags.isNotEmpty) _specialtiesController.text = tags.join('، ');
    }
    _licenseNumberController.text = (map['license_number'] ?? '').toString();
    final bio = (map['bio'] ?? '').toString().trim();
    if (_publicBioController.text.trim().isEmpty && bio.isNotEmpty) {
      _publicBioController.text = bio;
    }
    _sessionFeeController.text = _faAmount(map['session_fee']);
    _commissionPercentController.text = _faAmount(map['commission_percent']);
    _selectedBranchIds = _parseIdSet(map['branch_ids']);
  }

  void _putCounselorFields(Map<String, dynamic> data) {
    if (!_showsCounselorSection) return;
    final specialties = _parseTags(_specialtiesController.text);
    final fee = parseFaNumber(_sessionFeeController.text);
    final commission = parseFaNumber(_commissionPercentController.text);
    data['public_display_name'] = _publicDisplayNameController.text.trim();
    data['public_bio'] = _publicBioController.text.trim();
    data['license_number'] = _licenseNumberController.text.trim();
    data['specialties'] = specialties;
    if (specialties.isNotEmpty) {
      data['specialty'] = specialties.join('، ');
    }
    if (fee != null) data['session_fee'] = fee;
    if (commission != null) data['commission_percent'] = commission;
    data['branch_ids'] = _selectedBranchIds.toList();
  }

  // ============================================================
  // 📌 باز کردن دیالوگ انتخاب تاریخ تولد — انتخاب‌گر مشترک کل اپ
  // ============================================================
  Future<void> _openJalaliDatePicker() async {
    final initial = (_birthYear > 0 && _birthMonth > 0 && _birthDay > 0)
        ? Jalali(_birthYear, _birthMonth, _birthDay).toDateTime()
        : null;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => JalaliDateTimePickerDialog(
        initial: initial,
        includeTime: false,
        minDate: DateTime(now.year - 100, now.month, now.day),
        maxDate: today,
      ),
    );

    if (picked == null) return;

    final j = picked.toJalali();
    setState(() {
      _birthYear = j.year;
      _birthMonth = j.month;
      _birthDay = j.day;
      _birthDateDisplay = _formatJalaliDateForDisplay(j.year, j.month, j.day);
      _dateOfBirthController.text = _birthDateDisplay;
    });
  }

  // ============================================================
  // 📌 انتخاب آواتار
  // ============================================================
  Future<void> _pickAvatar() async {
    final pickedFile = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 400,
      maxHeight: 400,
      imageQuality: 70,
    );

    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      final sizeInKB = bytes.length / 1024;

      if (sizeInKB > 200) {
        if (mounted) {
          ToastService().showErrorGlobal(
            'حجم تصویر نباید بیشتر از ۲۰۰ کیلوبایت باشد',
          );
        }
        return;
      }

      setState(() {
        _avatarErrorVisible = false;
      });

      if (kIsWeb) {
        setState(() {
          _avatarBytes = bytes;
          _avatarFile = null;
          _avatarUrl = null;
        });
      } else {
        setState(() {
          _avatarFile = File(pickedFile.path);
          _avatarBytes = null;
          _avatarUrl = null;
        });
      }
    }
  }

  bool _hasAvatar() {
    return _avatarFile != null ||
        _avatarBytes != null ||
        (_avatarUrl != null && _avatarUrl!.isNotEmpty);
  }

  // ============================================================
  // 📌 ثبت‌نام کاربر
  // ============================================================
  bool _validateIdentity() {
    final national = _nationalIdController.text;
    String? nationalError;
    if (national.isEmpty) {
      nationalError = 'لطفاً کد ملی را وارد کنید';
    } else {
      final cleanValue = national.toEnglishDigit();
      if (cleanValue.length != 10 || !RegExp(r'^\d{10}$').hasMatch(cleanValue)) {
        nationalError = 'کد ملی باید ۱۰ رقم باشد';
      }
    }

    final name = _fullNameController.text;
    final nameError =
        name.isEmpty ? 'لطفاً نام کامل را وارد کنید' : null;

    final phone = _phoneController.text;
    String? phoneError;
    if (phone.isEmpty) {
      phoneError = 'لطفاً شماره موبایل را وارد کنید';
    } else {
      final cleanValue = phone.toEnglishDigit();
      if (!RegExp(r'^09\d{9}$').hasMatch(cleanValue)) {
        phoneError = 'شماره موبایل نامعتبر است';
      }
    }

    final email = _emailController.text;
    String? emailError;
    if (email.isEmpty) {
      emailError = 'لطفاً ایمیل را وارد کنید';
    } else if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email)) {
      emailError = 'ایمیل نامعتبر است';
    }

    setState(() {
      _nationalIdError = nationalError;
      _fullNameError = nameError;
      _phoneError = phoneError;
      _emailError = emailError;
    });
    return nationalError == null &&
        nameError == null &&
        phoneError == null &&
        emailError == null;
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    if (!_validateIdentity()) return;
    widget.busy.value = true;
    if (_isEdit) {
      await _submitEdit();
    } else {
      await _submitCreate(mode: 'center');
    }
  }

  Future<void> _submitCreate({required String mode}) async {
    final userProvider = p.Provider.of<UserProvider>(context, listen: false);
    final centerProvider = p.Provider.of<CenterProvider>(context, listen: false);

    final data = <String, dynamic>{
      'username': _nationalIdController.text.trim(),
      'full_name': _fullNameController.text.trim(),
      'national_id': _nationalIdController.text.trim(),
      'phone_number': _phoneController.text.trim(),
      'email': _emailController.text.trim(),
      'address': _addressController.text.trim().isEmpty
          ? null
          : _addressController.text.trim(),
      'date_of_birth': _dateOfBirthController.text.trim().isEmpty
          ? null
          : _formatJalaliDateToGregorian(_birthYear, _birthMonth, _birthDay),
      'gender': _selectedGender ?? '',
      'is_active': _isActive,
      'mode': mode,
    };
    _putCounselorFields(data);

    if (_avatarFile != null) {
      data['avatar'] = _avatarFile;
    } else if (_avatarBytes != null) {
      data['avatar'] = _avatarBytes;
    }
    if (_showsCounselorSection && _resumeFile != null) {
      data['resume_file'] = _resumeFile;
    }

    var closed = false;
    try {
      final success = await userProvider.createUser(
        data,
        centerId: centerProvider.centerId,
        regionId: centerProvider.regionId,
      );

      if (!mounted) return;

      if (success) {
        ToastService().showSuccessGlobal('کاربر با موفقیت ایجاد شد');
        widget.onSuccess?.call();
        Navigator.of(context, rootNavigator: true).pop(true);
        closed = true;
        return;
      }
      ToastService().showErrorGlobal(
        userProvider.submitError ?? 'خطا در ذخیره کاربر',
      );
    } catch (_) {
      if (mounted) {
        ToastService().showErrorGlobal(
          userProvider.submitError ?? 'خطا در ذخیره کاربر',
        );
      }
    } finally {
      if (!closed && mounted) widget.busy.value = false;
    }
  }

  // ============================================================
  // 📌 ویرایش کاربر
  // ============================================================
  Future<void> _submitEdit() async {
    final userProvider = p.Provider.of<UserProvider>(context, listen: false);
    final centerProvider = p.Provider.of<CenterProvider>(context, listen: false);

    final selectedRoleIds = _selectedRoles.entries
        .where((e) => e.value)
        .map((e) => e.key)
        .toList();

    final data = <String, dynamic>{
      'full_name': _fullNameController.text.trim(),
      'national_id': _nationalIdController.text.trim(),
      'phone_number': _phoneController.text.trim(),
      'email': _emailController.text.trim(),
      'address': _addressController.text.trim().isEmpty
          ? null
          : _addressController.text.trim(),
      'date_of_birth': _dateOfBirthController.text.trim().isEmpty
          ? null
          : _formatJalaliDateToGregorian(_birthYear, _birthMonth, _birthDay),
      'is_active': _isActive,
      'roles': selectedRoleIds.isEmpty ? [] : selectedRoleIds,
      'gender': _selectedGender ?? '',
    };
    _putCounselorFields(data);

    if (_avatarFile != null) {
      data['avatar'] = _avatarFile;
    } else if (_avatarBytes != null) {
      data['avatar'] = _avatarBytes;
    }
    if (_showsCounselorSection && _resumeFile != null) {
      data['resume_file'] = _resumeFile;
    }

    var closed = false;
    try {
      final success = await userProvider.updateUser(
        widget.user!.id,
        data,
        centerId: centerProvider.centerId,
        regionId: centerProvider.regionId,
      );

      if (!mounted) return;

      if (success) {
        ToastService().showSuccessGlobal('کاربر با موفقیت ویرایش شد');
        widget.onSuccess?.call();
        Navigator.of(context, rootNavigator: true).pop(true);
        closed = true;
        return;
      }
      ToastService().showErrorGlobal(
        userProvider.submitError ?? 'خطا در ویرایش کاربر',
      );
    } catch (_) {
      if (mounted) {
        ToastService().showErrorGlobal(
          userProvider.submitError ?? 'خطا در ویرایش کاربر',
        );
      }
    } finally {
      if (!closed && mounted) widget.busy.value = false;
    }
  }

  // ============================================================
  // 📌 ویجت‌های فرم
  // ============================================================

  Widget _sectionLabel(String text, IconData icon, {bool required = false}) {
    return KitFieldLabel(text, required: required);
  }

  Widget _buildField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    int? maxLength,
    bool readOnly = false,
    bool required = false,
    String? errorText,
    ValueChanged<String>? onChanged,
  }) {
    final isNumeric =
        keyboardType == TextInputType.number ||
        keyboardType == TextInputType.phone;
    final ltr = isNumeric || keyboardType == TextInputType.emailAddress;
    final formatters = <TextInputFormatter>[
      if (isNumeric) ...[
        FilteringTextInputFormatter.allow(RegExp(r'[۰-۹0-9]')),
        PersianDigitInputFormatter(),
      ],
      if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
    ];
    return KitTextField(
      controller: controller,
      label: label,
      icon: icon,
      hint: hint,
      keyboardType: keyboardType,
      maxLines: maxLines,
      required: required,
      enabled: !readOnly,
      ltr: ltr,
      errorText: errorText,
      onChanged: onChanged,
      inputFormatters: formatters.isEmpty ? null : formatters,
    );
  }

  // ============================================================
  // 📌 فیلد تاریخ تولد
  // ============================================================
  Widget _buildDateOfBirthField() {
    final palette = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('تاریخ تولد', Icons.calendar_month_outlined),
        InkWell(
          onTap: _openJalaliDatePicker,
          borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
          child: Container(
            height: DialogKit.inputHeight,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
              border: Border.all(color: DialogKit.inputBorder),
            ),
            padding: const EdgeInsetsDirectional.only(start: 6),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: palette.primary500.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    Icons.calendar_month_outlined,
                    size: 20,
                    color: palette.primary500,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _birthDateDisplay.isNotEmpty
                        ? _birthDateDisplay
                        : 'انتخاب تاریخ تولد',
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 14,
                      color: _birthDateDisplay.isNotEmpty
                          ? DialogKit.labelDark
                          : palette.onSurfaceVariant,
                    ),
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: palette.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGenderField() {
    final palette = context.palette;
    const options = <MapEntry<String, String>>[
      MapEntry('female', 'خانم'),
      MapEntry('male', 'آقا'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('جنسیت', Icons.wc_rounded),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < options.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() => _selectedGender = options[i].key),
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _selectedGender == options[i].key
                          ? palette.primaryContainer
                          : palette.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _selectedGender == options[i].key
                            ? palette.primary500
                            : palette.outline.withOpacity(0.35),
                        width: _selectedGender == options[i].key ? 1.6 : 1,
                      ),
                    ),
                    child: Text(
                      options[i].value,
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 14,
                        fontWeight: _selectedGender == options[i].key
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: DialogKit.labelDark,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  // ============================================================
  // 📌 فیلد آواتار
  // ============================================================
  Widget _buildAvatarField() {
    final palette = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('آواتار', Icons.person_outline_rounded),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _pickAvatar,
          child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: palette.primaryContainer,
              borderRadius: BorderRadius.circular(50),
              border: Border.all(
                color: _avatarErrorVisible && !_hasAvatar()
                    ? palette.error
                    : palette.outline,
                width: _avatarErrorVisible && !_hasAvatar() ? 2 : 1,
              ),
            ),
            child: ClipOval(
              child: _hasAvatar()
                  ? _buildAvatarPreview()
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.camera_alt_rounded,
                          size: 36,
                          color: palette.onSurfaceVariant.withOpacity(0.5),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'انتخاب',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 12,
                            color: palette.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
        if (_avatarErrorVisible && !_hasAvatar())
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'لطفاً آواتار را انتخاب کنید',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                color: palette.error,
              ),
            ),
          ),
        if (_hasAvatar())
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 14,
                  color: palette.success,
                ),
                const SizedBox(width: 6),
                Text(
                  'آواتار انتخاب شد',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12,
                    color: palette.success,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildAvatarPreview() {
    if (_avatarBytes != null) {
      return Image.memory(_avatarBytes!, fit: BoxFit.cover);
    } else if (_avatarFile != null) {
      return Image.file(_avatarFile!, fit: BoxFit.cover);
    } else if (_avatarUrl != null && _avatarUrl!.isNotEmpty) {
      return CachedNetImage(
        _avatarUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) {
          return Icon(Icons.person_rounded, size: 50, color: Colors.grey);
        },
      );
    }
    return Icon(Icons.person_rounded, size: 50, color: Colors.grey);
  }

  Widget _buildStatusSwitch() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        KitToggle(
          value: _isActive,
          onChanged: (v) => setState(() => _isActive = v),
        ),
        const SizedBox(width: 8),
        Text(
          _isActive ? 'فعال' : 'غیرفعال',
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: _isActive ? DialogKit.toggleOn : DialogKit.required,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // 📌 ویجت نقش (برای ویرایش)
  // ============================================================
  Widget _buildRoleTile(
    BuildContext context, {
    required RoleModel role,
    required bool isSelected,
    required ValueChanged<bool> onChanged,
  }) {
    final theme = Theme.of(context);

    String roleTypeLabel;
    Color roleColor;
    IconData roleIcon;

    if (role.setCenter) {
      roleTypeLabel = 'همکار';
      roleColor = AcnooAppColors.kSuccess;
      roleIcon = Icons.people_rounded;
    } else if (role.isGlobal) {
      roleTypeLabel = 'مدیریت کل';
      roleColor = theme.colorScheme.primary;
      roleIcon = Icons.admin_panel_settings_rounded;
    } else if (role.isRegion) {
      roleTypeLabel = 'موسسه';
      roleColor = AcnooAppColors.kInfo;
      roleIcon = Icons.map_rounded;
    } else {
      roleTypeLabel = 'مرکز';
      roleColor = theme.colorScheme.onTertiaryContainer;
      roleIcon = Icons.storefront_rounded;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 0),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected
              ? theme.colorScheme.primary
              : theme.colorScheme.outline.withOpacity(0.3),
          width: isSelected ? 2 : 1,
        ),
      ),
      color: isSelected
          ? theme.colorScheme.primary.withOpacity(0.05)
          : (theme.brightness == Brightness.dark
                ? AcnooAppColors.kDark2
                : Colors.white),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => onChanged(!isSelected),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Checkbox(
                value: isSelected,
                onChanged: (value) => onChanged(value ?? false),
                activeColor: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: roleColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(roleIcon, size: 18, color: roleColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      role.name,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      roleTypeLabel,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: roleColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'فعال',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // 📌 build اصلی — بدنهٔ فرم (هدر/فوتر از شل مشترک showAdminDialog)
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    // ✅ اگر Permissions در حال بارگذاری است
    if (_permissionProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildAvatarField(),
            const SizedBox(height: 12),
              _buildField(
                label: 'کد ملی',
                hint: '۱۲۳۴۵۶۷۸۹۰',
                controller: _nationalIdController,
                icon: Icons.badge_outlined,
                maxLength: 10,
                keyboardType: TextInputType.number,
                readOnly: widget.nationalCode != null || _isEdit,
                required: true,
                errorText: _nationalIdError,
                onChanged: (_) {
                  if (_nationalIdError != null) {
                    setState(() => _nationalIdError = null);
                  }
                },
              ),
              const SizedBox(height: 12),
              _buildField(
                label: 'نام و نام خانوادگی',
                hint: 'مثال: علی محمدی',
                controller: _fullNameController,
                icon: Icons.person_outline_rounded,
                required: true,
                errorText: _fullNameError,
                onChanged: (_) {
                  if (_fullNameError != null) {
                    setState(() => _fullNameError = null);
                  }
                },
              ),
              const SizedBox(height: 12),
              _buildField(
                label: 'شماره موبایل',
                hint: '۰۹۱۲۳۴۵۶۷۸۹',
                controller: _phoneController,
                icon: Icons.smartphone_rounded,
                maxLength: 11,
                keyboardType: TextInputType.phone,
                required: true,
                errorText: _phoneError,
                onChanged: (_) {
                  if (_phoneError != null) setState(() => _phoneError = null);
                },
              ),
              const SizedBox(height: 12),
              _buildField(
                label: 'ایمیل',
                hint: 'example@domain.com',
                controller: _emailController,
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                required: true,
                errorText: _emailError,
                onChanged: (_) {
                  if (_emailError != null) setState(() => _emailError = null);
                },
              ),
              const SizedBox(height: 12),
              _buildField(
                label: 'آدرس',
                hint: 'آدرس محل سکونت یا کار',
                controller: _addressController,
                icon: Icons.location_on_outlined,
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              _buildDateOfBirthField(),
              const SizedBox(height: 12),
              _buildGenderField(),
              const SizedBox(height: 14),
              _buildStatusSwitch(),

              // ============================================================
              // 📌 بخش نقش‌ها در ویرایش
              // ============================================================
              if (_isEdit) ...[
                const Divider(height: 28),
                Row(
                  children: [
                    Icon(
                      Icons.shield_rounded,
                      size: 18,
                      color: DialogKit.title,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'نقش‌های کاربر',
                      style: const TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: DialogKit.fieldLabelSize,
                        fontWeight: FontWeight.w800,
                        color: DialogKit.labelDark,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'نقش‌ها را انتخاب کنید. با نقش مشاور، اطلاعات تخصصی باز می‌شود.',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 12,
                    color: palette.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                if (_isLoadingRoles)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (_availableRoles.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'نقشی برای انتخاب وجود ندارد.',
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 13,
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  ..._availableRoles.map((role) {
                    final isSelected = _selectedRoles[role.id] ?? false;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _buildRoleTile(
                        context,
                        role: role,
                        isSelected: isSelected,
                        onChanged: (selected) {
                          setState(() {
                            _selectedRoles[role.id] = selected;
                          });
                        },
                      ),
                    );
                  }),
              ],
              if (_showsCounselorSection) ...[
                const Divider(height: 28),
                _buildCounselorSection(),
              ],
            ],
          ),
    );
  }

  Widget _buildCounselorSection() {
    final palette = context.palette;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: true,
        maintainState: true,
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(top: 4, bottom: 4),
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: DialogKit.title,
        collapsedIconColor: DialogKit.muted,
        title: const Text(
          'اطلاعات تخصصی مشاور',
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: DialogKit.fieldLabelSize,
            fontWeight: FontWeight.w800,
            color: DialogKit.labelDark,
            height: 1.4,
          ),
        ),
        children: [
          Text(
            'این اطلاعات در صفحهٔ مشاوران سایت و پروفایل تخصصی ذخیره می‌شود.',
            style: const TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 12,
              color: DialogKit.muted,
            ),
          ),
          const SizedBox(height: 12),
          _buildField(
            label: 'نام نمایشی',
            hint: 'مثال: دکتر سارا محمدی',
            controller: _publicDisplayNameController,
            icon: Icons.drive_file_rename_outline_rounded,
          ),
          const SizedBox(height: 12),
          _buildField(
            label: 'تخصص‌ها (با ویرگول جدا کنید)',
            hint: 'خانواده، کودک، اضطراب',
            controller: _specialtiesController,
            icon: Icons.psychology_outlined,
          ),
          const SizedBox(height: 12),
          _buildField(
            label: 'شماره پروانه',
            hint: 'شماره پروانه نظام',
            controller: _licenseNumberController,
            icon: Icons.workspace_premium_outlined,
          ),
          const SizedBox(height: 12),
          _buildField(
            label: 'بیوگرافی',
            hint: 'معرفی کامل برای نمایش در سایت…',
            controller: _publicBioController,
            icon: Icons.article_outlined,
            maxLines: 6,
          ),
          const SizedBox(height: 12),
          FaNumberField(
            controller: _sessionFeeController,
            label: 'تعرفه جلسه (تومان)',
            icon: Icons.payments_outlined,
          ),
          const SizedBox(height: 12),
          FaNumberField(
            controller: _commissionPercentController,
            label: 'درصد کمیسیون',
            icon: Icons.percent_outlined,
            maxValue: 100,
          ),
          const SizedBox(height: 12),
          _sectionLabel('شعب', Icons.account_tree_outlined),
          const SizedBox(height: 8),
          if (!_branchesLoaded)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: LinearProgressIndicator(minHeight: 2),
            )
          else if (_branches.isEmpty)
            Text(
              'شعبه‌ای برای این مرکز ثبت نشده است.',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12.5,
                color: palette.onSurfaceVariant,
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final b in _branches)
                  FilterChip(
                    label: Text(
                      b.name.isEmpty ? 'شعبه ${b.id}' : b.name,
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _selectedBranchIds.contains(b.id)
                            ? DialogKit.noticeText
                            : DialogKit.labelDark,
                      ),
                    ),
                    selected: _selectedBranchIds.contains(b.id),
                    onSelected: (sel) {
                      setState(() {
                        if (sel) {
                          _selectedBranchIds.add(b.id);
                        } else {
                          _selectedBranchIds.remove(b.id);
                        }
                      });
                    },
                    selectedColor: DialogKit.noticeBg,
                    checkmarkColor: DialogKit.noticeText,
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: _selectedBranchIds.contains(b.id)
                          ? DialogKit.noticeBorder
                          : DialogKit.cardBorder,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: KitSecondaryButton(
              label: _resumeFile != null
                  ? 'رزومه: ${_resumeFile!.name}'
                  : (_resumeUrl != null && _resumeUrl!.isNotEmpty
                      ? 'تغییر فایل رزومه'
                      : 'آپلود رزومه'),
              onPressed: _pickResume,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickResume() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png'],
        withData: kIsWeb,
      );
      final file = result?.files.isNotEmpty == true ? result!.files.first : null;
      if (file != null && mounted) setState(() => _resumeFile = file);
    } catch (_) {
      ToastService().showErrorGlobal('انتخاب فایل در این پلتفرم پشتیبانی نمی‌شود');
    }
  }
}
