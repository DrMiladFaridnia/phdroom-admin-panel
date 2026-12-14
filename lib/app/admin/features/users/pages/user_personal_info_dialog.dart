// lib/app/pages/users/widgets/user_personal_info_dialog.dart
//
// دیالوگ پر کردن پروفایل نمایش عمومی / اطلاعات شخصی مشاور
// (نام نمایشی، تخصص، رزومهٔ متنی غنی، آواتار).

import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/blog/models/blog_html_document.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_model.dart';
import 'package:smart_admin_app/app/admin/features/blog/pages/blog_quill_editor.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/user_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/user_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';

Future<bool?> showUserPersonalInfoDialog(
  BuildContext context, {
  required UserModel user,
  VoidCallback? onSuccess,
}) {
  final formKey = GlobalKey<_UserPersonalInfoBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'اطلاعات شخصی',
    subtitle: user.fullName ?? user.username,
    icon: Icons.badge_outlined,
    width: 780,
    height: 680,
    body: _UserPersonalInfoBody(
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
        label: 'ذخیره',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _UserPersonalInfoBody extends StatefulWidget {
  const _UserPersonalInfoBody({
    super.key,
    required this.busy,
    required this.user,
    this.onSuccess,
  });

  final ValueNotifier<bool> busy;
  final UserModel user;
  final VoidCallback? onSuccess;

  @override
  State<_UserPersonalInfoBody> createState() => _UserPersonalInfoBodyState();
}

class _UserPersonalInfoBodyState extends State<_UserPersonalInfoBody> {
  final _userService = UserService();
  final _imagePicker = ImagePicker();

  final _publicDisplayNameController = TextEditingController();
  final _specialtyController = TextEditingController();
  QuillController? _bioCtrl;

  bool _loading = true;
  String? _loadError;
  String? _initialBioHtml;

  // فیلدهای پایهٔ کاربر — برای PUT بدون پاک‌شدن نقش/هویت
  String _fullName = '';
  String _nationalId = '';
  String _phoneNumber = '';
  String _email = '';
  String? _address;
  String? _dateOfBirth;
  String _gender = '';
  bool _isActive = true;
  List<int> _roleIds = [];
  Map<String, String> _centerForRole = {};

  File? _avatarFile;
  Uint8List? _avatarBytes;
  String? _avatarUrl;
  PlatformFile? _resumeFile;
  String? _resumeUrl;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _publicDisplayNameController.dispose();
    _specialtyController.dispose();
    _bioCtrl?.dispose();
    super.dispose();
  }

  QuillController _makeBioController(String html) {
    return QuillController(
      document: Document.fromDelta(blogHtmlToDelta(html)),
      selection: const TextSelection.collapsed(offset: 0),
    );
  }

  Future<void> _load() async {
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final result = await _userService.getUserDetail(
      widget.user.id,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );
    if (!mounted) return;

    if (result['success'] != true || result['data'] is! Map) {
      setState(() {
        _loading = false;
        _loadError =
            (result['error'] ?? 'خطا در دریافت اطلاعات کاربر').toString();
      });
      return;
    }

    final data = result['data'] as Map;
    _fullName = (data['full_name'] ?? widget.user.fullName ?? '').toString();
    _nationalId =
        (data['national_id'] ?? widget.user.nationalId ?? '').toString();
    _phoneNumber =
        (data['phone_number'] ?? widget.user.phoneNumber ?? '').toString();
    _email = (data['email'] ?? '').toString();
    final addr = (data['address'] ?? '').toString().trim();
    _address = addr.isEmpty ? null : addr;
    final dob = (data['date_of_birth'] ?? '').toString().trim();
    _dateOfBirth = dob.isEmpty ? null : dob;
    _gender = (data['gender'] ?? '').toString();
    _isActive = data['is_active'] == true || data['is_active'] == 1;

    _roleIds = (data['current_roles'] as List? ?? [])
        .map((e) => int.tryParse(e.toString()))
        .whereType<int>()
        .toList();

    _centerForRole = {};
    final rawCenters = data['current_role_centers'];
    if (rawCenters is Map) {
      rawCenters.forEach((key, value) {
        if (value != null) {
          _centerForRole['center_for_role_$key'] = value.toString();
        }
      });
    }

    _publicDisplayNameController.text =
        (data['public_display_name'] ?? '').toString();
    _specialtyController.text = (data['specialty'] ?? '').toString();

    final bio = (data['public_bio'] ?? '').toString();
    _initialBioHtml = bio;
    _bioCtrl?.dispose();
    _bioCtrl = _makeBioController(bio);

    // مسیر نسبی مدیا را به URL قابل‌نمایش تبدیل کن
    final avRaw = (data['avatar_url'] ?? '').toString().trim();
    _avatarUrl = avRaw.isEmpty ? null : (MediaUrl.resolve(avRaw) ?? avRaw);
    final rv = (data['resume_url'] ?? '').toString().trim();
    _resumeUrl = rv.isEmpty ? null : rv;

    setState(() {
      _loading = false;
      _loadError = null;
    });
  }

  Future<void> _pickAvatar() async {
    final picked = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 400,
      maxHeight: 400,
      imageQuality: 70,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (bytes.length / 1024 > 200) {
      ToastService().showErrorGlobal(
        'حجم تصویر نباید بیشتر از ۲۰۰ کیلوبایت باشد',
      );
      return;
    }
    setState(() {
      if (kIsWeb) {
        _avatarBytes = bytes;
        _avatarFile = null;
      } else {
        _avatarFile = File(picked.path);
        _avatarBytes = null;
      }
      _avatarUrl = null;
    });
  }

  bool get _hasAvatar =>
      _avatarFile != null ||
      _avatarBytes != null ||
      (_avatarUrl != null && _avatarUrl!.isNotEmpty);

  Future<void> _pickResume() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png'],
        withData: kIsWeb,
      );
      final file = result?.files.isNotEmpty == true ? result!.files.first : null;
      if (file != null) setState(() => _resumeFile = file);
    } catch (_) {
      ToastService().showErrorGlobal(
        'انتخاب فایل در این پلتفرم پشتیبانی نمی‌شود',
      );
    }
  }

  Future<void> submit() async {
    if (_loading || _loadError != null || _bioCtrl == null) return;
    if (_email.trim().isEmpty || _fullName.trim().isEmpty) {
      ToastService().showErrorGlobal(
        'اطلاعات پایهٔ کاربر ناقص است؛ ابتدا از ویرایش کاربر تکمیل کنید',
      );
      return;
    }

    widget.busy.value = true;
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);

    final rawBio = blogDeltaToHtml(_bioCtrl!.document.toDelta());
    final bioHtml = BlogHtmlDocument.normalizeForStorage(rawBio);

    final data = <String, dynamic>{
      'full_name': _fullName,
      'national_id': _nationalId,
      'phone_number': _phoneNumber,
      'email': _email,
      'address': _address,
      'date_of_birth': _dateOfBirth,
      'gender': _gender,
      'is_active': _isActive,
      'roles': _roleIds,
      'public_display_name': _publicDisplayNameController.text.trim(),
      'specialty': _specialtyController.text.trim(),
      'public_bio': bioHtml,
      ..._centerForRole,
    };

    if (_avatarFile != null) {
      data['avatar'] = _avatarFile;
    } else if (_avatarBytes != null) {
      data['avatar'] = _avatarBytes;
    }
    if (_resumeFile != null) {
      data['resume_file'] = _resumeFile;
    }

    final success = await userProvider.updateUser(
      widget.user.id,
      data,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    widget.busy.value = false;
    if (!mounted) return;

    if (success) {
      ToastService().showSuccessGlobal('اطلاعات شخصی ذخیره شد');
      widget.onSuccess?.call();
      Navigator.of(context, rootNavigator: true).pop(true);
    } else {
      ToastService().showErrorGlobal(
        userProvider.submitError ?? 'خطا در ذخیره اطلاعات شخصی',
      );
    }
  }

  Widget _field({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
  }) {
    return KitTextField(
      controller: controller,
      label: label,
      hint: hint,
      icon: icon,
    );
  }

  Widget _avatarPreview() {
    if (_avatarBytes != null) {
      return Image.memory(_avatarBytes!, fit: BoxFit.cover);
    }
    if (_avatarFile != null) {
      return Image.file(_avatarFile!, fit: BoxFit.cover);
    }
    if (_avatarUrl != null && _avatarUrl!.isNotEmpty) {
      return CachedNetImage(
        _avatarUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Icon(
          Icons.person_rounded,
          size: 42,
          color: context.onSurfaceVariant.withOpacity(0.45),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _loadError!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  color: palette.error,
                ),
              ),
              const SizedBox(height: 12),
              KitSecondaryButton(
                label: 'تلاش مجدد',
                onPressed: () {
                  setState(() {
                    _loading = true;
                    _loadError = null;
                  });
                  _load();
                },
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'این اطلاعات در صفحهٔ مشاوران سایت نمایش داده می‌شود.',
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 12.5,
              color: DialogKit.muted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          KitFieldLabel('آواتار'),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: GestureDetector(
              onTap: _pickAvatar,
              child: Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  color: palette.primaryContainer,
                  shape: BoxShape.circle,
                  border: Border.all(color: palette.outline),
                ),
                clipBehavior: Clip.antiAlias,
                child: _hasAvatar
                    ? _avatarPreview()
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.camera_alt_rounded,
                            size: 32,
                            color: palette.onSurfaceVariant.withOpacity(0.55),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'انتخاب',
                            style: TextStyle(
                              fontFamily: DialogKit.font,
                              fontSize: 12,
                              color: palette.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          _field(
            label: 'نام نمایشی',
            hint: 'مثال: دکتر سارا محمدی',
            controller: _publicDisplayNameController,
            icon: Icons.drive_file_rename_outline_rounded,
          ),
          const SizedBox(height: 14),
          _field(
            label: 'تخصص',
            hint: 'مثال: روانشناس خانواده و ازدواج',
            controller: _specialtyController,
            icon: Icons.work_outline_rounded,
          ),
          const SizedBox(height: 16),
          KitFieldLabel('رزومه / معرفی'),
          const SizedBox(height: 6),
          Text(
            'متن غنی مثل اخبار؛ بدون امکان درج تصویر.',
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 11.5,
              color: DialogKit.muted,
            ),
          ),
          const SizedBox(height: 8),
          if (_bioCtrl != null)
            BlogQuillEditor(
              key: ValueKey('personal-bio-$_initialBioHtml'),
              controller: _bioCtrl,
              initialHtml: _initialBioHtml,
              height: 280,
              allowEmbeds: false,
            ),
          const SizedBox(height: 16),
          KitFieldLabel('فایل رزومه'),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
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
}
