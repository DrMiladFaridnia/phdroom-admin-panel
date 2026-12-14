// lib/app/pages/regions/components/_region_form_dialog.dart
//
// DIALOG (SHARED SHELL: showAdminDialog → KitModal / Mobile Sheet) — Create/Edit Region.
// ساختار یکسان با discounts_admin_dialogs: KitTextField + KitToggle + AdminPrimaryButton.

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:typed_data';

import 'package:smart_admin_app/shared/_host/app/services/services/cloud_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/helpers/fuctions/_get_image.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/app/admin/features/regions/pages/components/_org_workflow_field.dart';
import 'package:smart_admin_app/app/admin/features/regions/pages/components/_org_workflow_setup_dialog.dart';
import 'package:smart_admin_app/app/admin/features/regions/pages/components/_org_roles_field.dart';
import 'package:smart_admin_app/app/admin/features/regions/pages/components/_subscription_assign_field.dart';

// ============================================================
// 📌 لیست رنگ‌های قابل انتخاب
// ============================================================
class _ColorPickerItem {
  final String hexCode;
  final Color color;

  const _ColorPickerItem({required this.hexCode, required this.color});
}

const List<_ColorPickerItem> _availableColors = [
  _ColorPickerItem(hexCode: '#1DA5D2', color: Color(0xFF1DA5D2)),
  _ColorPickerItem(hexCode: '#27AE60', color: Color(0xFF27AE60)),
  _ColorPickerItem(hexCode: '#E74C3C', color: Color(0xFFE74C3C)),
  _ColorPickerItem(hexCode: '#F39C12', color: Color(0xFFF39C12)),
  _ColorPickerItem(hexCode: '#8E44AD', color: Color(0xFF8E44AD)),
  _ColorPickerItem(hexCode: '#E91E63', color: Color(0xFFE91E63)),
  _ColorPickerItem(hexCode: '#2C3E50', color: Color(0xFF2C3E50)),
  _ColorPickerItem(hexCode: '#1ABC9C', color: Color(0xFF1ABC9C)),
  _ColorPickerItem(hexCode: '#F1C40F', color: Color(0xFFF1C40F)),
  _ColorPickerItem(hexCode: '#6B8E23', color: Color(0xFF6B8E23)),
  _ColorPickerItem(hexCode: '#8D6E63', color: Color(0xFF8D6E63)),
  _ColorPickerItem(hexCode: '#87CEEB', color: Color(0xFF87CEEB)),
  _ColorPickerItem(hexCode: '#95A5A6', color: Color(0xFF95A5A6)),
  _ColorPickerItem(hexCode: '#1B5E20', color: Color(0xFF1B5E20)),
  _ColorPickerItem(hexCode: '#B71C1C', color: Color(0xFFB71C1C)),
  _ColorPickerItem(hexCode: '#FFD700', color: Color(0xFFFFD700)),
  _ColorPickerItem(hexCode: '#B0BEC5', color: Color(0xFFB0BEC5)),
  _ColorPickerItem(hexCode: '#6A1B9A', color: Color(0xFF6A1B9A)),
  _ColorPickerItem(hexCode: '#4CAF50', color: Color(0xFF4CAF50)),
  _ColorPickerItem(hexCode: '#3F51B5', color: Color(0xFF3F51B5)),
];

// ============================================================
// 📌 ویجت پیش‌نمایش لوگو
// ============================================================
class _LogoPreviewWidget extends StatelessWidget {
  final Uint8List? memoryBytes;
  final File? file;
  final String? url;
  final double height;
  final double width;

  const _LogoPreviewWidget({
    this.memoryBytes,
    this.file,
    this.url,
    required this.height,
    required this.width,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: width,
        height: height,
        color: palette.surfaceContainerLow,
        child: Center(
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (memoryBytes != null) {
                return _buildImageWithConstraints(
                  Image.memory(memoryBytes!, fit: BoxFit.contain),
                  constraints,
                );
              } else if (file != null) {
                return _buildImageWithConstraints(
                  Image.file(file!, fit: BoxFit.contain),
                  constraints,
                );
              } else if (url != null && url!.isNotEmpty) {
                return _buildImageWithConstraints(
                  AnimageWidget(imagePath: url!, fit: BoxFit.contain),
                  constraints,
                );
              } else {
                return _buildPlaceholder(palette);
              }
            },
          ),
        ),
      ),
    );
  }

  Widget _buildImageWithConstraints(Widget image, BoxConstraints constraints) {
    return SizedBox(
      width: constraints.maxWidth,
      height: constraints.maxHeight,
      child: FittedBox(
        fit: BoxFit.contain,
        alignment: Alignment.center,
        child: image,
      ),
    );
  }

  Widget _buildPlaceholder(AppColorPalette palette) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.cloud_upload_outlined,
          size: 36,
          color: palette.onSurfaceVariant.withOpacity(0.5),
        ),
        const SizedBox(height: 6),
        Text(
          'برای انتخاب لوگو کلیک کنید',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 13,
            color: palette.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// 📌 دیالوگ اصلی فرم موسسه
// ============================================================
Future<bool?> showRegionFormDialog(
  BuildContext context, {
  dynamic region,
  VoidCallback? onSuccess,
}) {
  final formKey = GlobalKey<_RegionFormState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: region == null ? 'ایجاد موسسه جدید' : 'ویرایش موسسه',
    subtitle: region == null ? 'اطلاعات موسسه جدید را وارد کنید' : region.name,
    icon: region == null
        ? Icons.add_location_alt_rounded
        : Icons.edit_location_alt_rounded,
    width: 600,
    height: 780,
    body: _RegionForm(
      key: formKey,
      busy: busy,
      region: region,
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
        label: region == null ? 'ایجاد موسسه' : 'ذخیره تغییرات',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _RegionForm extends StatefulWidget {
  const _RegionForm({
    super.key,
    required this.busy,
    this.region,
    this.onSuccess,
  });

  final ValueNotifier<bool> busy;
  final dynamic region;
  final VoidCallback? onSuccess;

  @override
  State<_RegionForm> createState() => _RegionFormState();
}

class _RegionFormState extends State<_RegionForm> {
  final _cloudService = CloudService();
  final _grantController = OrgGrantController();

  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _addressController = TextEditingController();
  final _socialMediaController = TextEditingController();
  final _domainController = TextEditingController();

  bool _isActive = true;
  bool get _isEdit => widget.region != null;

  /// در حالت ایجاد: مرحله‌های گردش‌کار اختصاصی که کاربر در دیالوگ انتخاب کرده.
  /// null یعنی هنوز نخواسته شده (ارث‌بری از مدیریت کل). بلافاصله پس از
  /// ذخیرهٔ موسسه، همان دیالوگ با دامنهٔ واقعی باز می‌شود تا نقش هر مرحله
  /// انتخاب و گردش‌کار ساخته شود.
  List<OrgWorkflowStepPlan>? _workflowPlan;
  File? _logoFile;
  Uint8List? _logoBytes;
  String? _logoUrl;
  DateTime? _expiredAt;
  String _selectedColor = '#1DA5D2';
  bool _logoErrorVisible = false;

  String? _nameErr;
  String? _descriptionErr;
  String? _addressErr;
  String? _domainErr;

  final ImagePicker _imagePicker = ImagePicker();

  // ============================================================
  // 📌 Permission Provider
  // ============================================================

  /// مسیر منوی که grantهای آن گیت ذخیرهٔ موسسه است.
  static const _permRoute = '/cloud/regions';

  late final PermissionCacheProvider _permissionProvider;

  /// وضعیت خواندن دسترسی‌ها در همین دیالوگ؛ بازخوانی از
  /// `didChangeDependencies` حلقهٔ خودتغذیه بود — `notifyListeners` همان
  /// متد دوباره همان قلاب را فعال می‌کرد و کل بدنه روی اسپینر می‌ماند.
  bool _permLoading = false;
  bool _permError = false;
  bool _permTried = false;

  bool get _canEdit => _permissionProvider.canEdit(_permRoute);

  bool get _canAdd => _permissionProvider.canAdd(_permRoute);

  /// یک‌بار برای هر باز شدن دیالوگ؛ اگر دامنهٔ نشست همان کشِ provider است،
  /// `loadPermissions` بی‌درخواست شبکه true برمی‌گرداند.
  void _loadPermissions() {
    if (_permTried || !mounted) return;
    _permTried = true;
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    setState(() {
      _permLoading = true;
      _permError = false;
    });
    _permissionProvider
        .loadPermissions(
          centerId: centerProvider.centerId,
          regionId: centerProvider.regionId,
        )
        .then((ok) {
          if (!mounted) return;
          setState(() {
            _permLoading = false;
            _permError = !ok;
          });
        });
  }

  /// تلاش دوبارهٔ دستی (بعد از خطای شبکه) — قفل «یک‌بار» را باز می‌کند.
  void _retryPermissions() {
    if (_permLoading) return;
    _permTried = false;
    _loadPermissions();
  }

  @override
  void initState() {
    super.initState();
    _permissionProvider = context.read<PermissionCacheProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPermissions());

    final r = widget.region;
    if (r != null) {
      _nameController.text = r.name ?? '';
      _descriptionController.text = r.description ?? '';
      _addressController.text = r.address ?? '';
      _isActive = r.isActive ?? true;
      _logoUrl = r.logoUrl;

      String? rawColor = r.primaryColor;
      if (rawColor != null && rawColor.isNotEmpty) {
        rawColor = rawColor.trim();
        rawColor = rawColor.toUpperCase();
        if (!rawColor.startsWith('#')) {
          rawColor = '#$rawColor';
        }
        final exists = _availableColors.any((item) => item.hexCode == rawColor);
        _selectedColor = exists ? rawColor : _availableColors.first.hexCode;
      } else {
        _selectedColor = _availableColors.first.hexCode;
      }

      if (r.socialMedia != null && r.socialMedia.isNotEmpty) {
        _socialMediaController.text = r.socialMedia.join('\n');
      }

      if (r.expiredAt != null) {
        _expiredAt = DateTime.tryParse(r.expiredAt);
      }

      final domainValue = r.domain;
      if (domainValue is String && domainValue.trim().isNotEmpty) {
        _domainController.text = domainValue.trim();
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _addressController.dispose();
    _socialMediaController.dispose();
    _domainController.dispose();
    _grantController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final pickedFile = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 80,
    );

    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      final sizeInMB = bytes.length / (1024 * 1024);

      if (sizeInMB > 2) {
        if (mounted) {
          ToastService().showErrorGlobal(
            'حجم تصویر نباید بیشتر از ۲ مگابایت باشد',
          );
        }
        return;
      }

      setState(() {
        _logoErrorVisible = false;
      });

      if (kIsWeb) {
        setState(() {
          _logoBytes = bytes;
          _logoFile = null;
        });
      } else {
        setState(() {
          _logoFile = File(pickedFile.path);
          _logoBytes = null;
        });
      }
    }
  }

  Future<void> _pickExpiryDate() async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) =>
          JalaliDateTimePickerDialog(initial: _expiredAt, includeTime: false),
    );
    if (picked == null) return;
    final today = DateTime.now();
    final todayMidnight = DateTime(today.year, today.month, today.day);
    final pickedMidnight = DateTime(picked.year, picked.month, picked.day);
    if (pickedMidnight.isBefore(todayMidnight)) {
      ToastService().showErrorGlobal('تاریخ انقضا باید از امروز به بعد باشد');
      return;
    }
    setState(() => _expiredAt = picked);
  }

  Future<void> _pickColor() async {
    final picked = await showAdminDialog<String>(
      context,
      title: 'رنگ اصلی',
      subtitle: 'رنگ اصلی موسسه را انتخاب کنید',
      icon: Icons.color_lens_outlined,
      width: 520,
      height: 460,
      body: _ColorPickerGrid(selected: _selectedColor),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
    if (picked != null && mounted) {
      setState(() => _selectedColor = picked);
    }
  }

  bool _hasLogo() {
    return _logoFile != null ||
        _logoBytes != null ||
        (_logoUrl != null && _logoUrl!.isNotEmpty);
  }

  Future<void> submit() async {
    if (widget.busy.value) return;

    // گارد دسترسی: خطا باید خوانده شود، نه اینکه دکمه بی‌صدا برگردد.
    if (_permLoading) {
      ToastService().showErrorGlobal(
        'دسترسی‌ها هنوز خوانده نشده‌اند؛ چند لحظه دیگر دوباره تلاش کنید',
      );
      return;
    }
    if (_permError) {
      ToastService().showErrorGlobal(
        'دسترسی‌ها خوانده نشد؛ با دکمهٔ «تلاش دوباره» بالای فرم دوباره بخوانید',
      );
      return;
    }
    if (!(_isEdit ? _canEdit : _canAdd)) {
      ToastService().showErrorGlobal(
        _isEdit
            ? 'شما دسترسی ویرایش موسسه را ندارید'
            : 'شما دسترسی ایجاد موسسه را ندارید',
      );
      return;
    }

    String? nameErr;
    String? descriptionErr;
    String? addressErr;
    String? domainErr;

    if (_nameController.text.trim().isEmpty) {
      nameErr = 'لطفاً نام موسسه را وارد کنید';
    }
    if (_descriptionController.text.trim().isEmpty) {
      descriptionErr = 'لطفاً توضیحات را وارد کنید';
    }
    if (_addressController.text.trim().isEmpty) {
      addressErr = 'لطفاً آدرس را وارد کنید';
    }
    final domain = _domainController.text.trim().toLowerCase();
    if (domain.isEmpty) {
      domainErr = 'لطفاً دامنه را وارد کنید';
    } else if (!RegExp(r'^[a-z-]+$').hasMatch(domain)) {
      domainErr = 'دامنه فقط می‌تواند شامل حروف انگلیسی و خط تیره باشد';
    } else if (domain.length < 2) {
      domainErr = 'دامنه حداقل ۲ کاراکتر باشد';
    } else if (domain.startsWith('-') || domain.endsWith('-')) {
      domainErr = 'دامنه نمی‌تواند با خط تیره شروع یا پایان یابد';
    }

    if (nameErr != null ||
        descriptionErr != null ||
        addressErr != null ||
        domainErr != null) {
      setState(() {
        _nameErr = nameErr;
        _descriptionErr = descriptionErr;
        _addressErr = addressErr;
        _domainErr = domainErr;
      });
      ToastService().showErrorGlobal(
        [
          nameErr,
          descriptionErr,
          addressErr,
          domainErr,
        ].whereType<String>().first,
      );
      return;
    }

    if (!_hasLogo() && !_isEdit) {
      setState(() => _logoErrorVisible = true);
      ToastService().showErrorGlobal('لطفاً لوگو را انتخاب کنید');
      return;
    }

    widget.busy.value = true;

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);

    final socialMediaList = _socialMediaController.text
        .split('\n')
        .where((s) => s.trim().isNotEmpty)
        .map((s) => s.trim())
        .toList();

    final data = {
      'name': _nameController.text.trim(),
      'description': _descriptionController.text.trim(),
      'address': _addressController.text.trim(),
      'is_active': _isActive,
      'social_media': socialMediaList,
      'primary_color': _selectedColor,
      'domain': domain,
      if (_expiredAt != null) 'expired_at': _expiredAt!.toIso8601String(),
    };

    Map<String, dynamic> result;

    try {
      if (_isEdit && widget.region != null) {
        result = await _cloudService
            .updateRegion(
              id: widget.region.id,
              data: data,
              logoFile: _logoFile,
              logoBytes: _logoBytes,
              centerId: centerProvider.centerId,
              regionId: centerProvider.regionId,
            )
            .timeout(const Duration(seconds: 30));
      } else {
        result = await _cloudService
            .createRegion(
              data: data,
              logoFile: _logoFile,
              logoBytes: _logoBytes,
              centerId: centerProvider.centerId,
              regionId: centerProvider.regionId,
            )
            .timeout(const Duration(seconds: 30));
      }
    } catch (e) {
      widget.busy.value = false;
      ToastService().showErrorGlobal('خطا در ارتباط با سرور');
      return;
    } finally {
      widget.busy.value = false;
    }

    if (result['success']) {
      if (_grantController.hasChanges && centerProvider.isGlobalScope) {
        final grantError = await _grantController.grant(
          audienceType: 'REGION',
          owner: _isEdit ? widget.region : result['region'],
        );
        if (grantError != null) {
          ToastService().showErrorGlobal(grantError);
        }
      }

      // پس از ایجاد موسسه، دیالوگ گردش‌کار اختصاصی باز می‌شود — موسسه باید
      // شناسه داشته باشد تا نقش‌های همان دامنه خوانده شوند و گردش‌کار به
      // دامنهٔ خودش (center_id=-1, region_id) نسبت داده شود.
      String workflowNote = '';
      if (!_isEdit && _workflowPlan != null && mounted) {
        final created = result['region'];
        final newRegionId = created == null ? null : created.id as int?;
        if (newRegionId != null && newRegionId > 0) {
          final res = await showOrgWorkflowSetupDialog(
            context,
            deferred: false,
            centerId: -1,
            regionId: newRegionId,
            requesterCenterId: centerProvider.centerId,
            requesterRegionId: centerProvider.regionId,
            entityLabel: 'موسسه',
            workflowTitle: 'گردش‌کار ${_nameController.text.trim()}',
            initialSteps: _workflowPlan,
          );
          if (res?.saved == true) {
            workflowNote = ' و گردش‌کار اختصاصی آن ساخته شد';
          }
        }
      }

      if (mounted) {
        ToastService().showSuccessGlobal(
          '${result['message'] ?? 'موسسه با موفقیت ذخیره شد'}$workflowNote',
        );
        widget.onSuccess?.call();
        if (mounted) {
          Navigator.of(context, rootNavigator: true).pop(true);
        }
      }
    } else {
      if (mounted) {
        final rawError = result['error'];
        String errorMessage = 'خطا در ذخیره موسسه';

        if (rawError is String && rawError.trim().isNotEmpty) {
          errorMessage = rawError;
        } else if (rawError is Map) {
          if (rawError['message'] is String &&
              (rawError['message'] as String).trim().isNotEmpty) {
            errorMessage = rawError['message'] as String;
          }

          final errorsMap = result['errors'] ?? rawError['errors'];
          if (errorsMap is Map && errorsMap.isNotEmpty) {
            final nameErrors = errorsMap['name'];
            if (nameErrors is List && nameErrors.isNotEmpty) {
              errorMessage = nameErrors.first.toString();
            } else {
              for (final entry in errorsMap.entries) {
                final value = entry.value;
                if (value is List && value.isNotEmpty) {
                  errorMessage = value.first.toString();
                  break;
                } else if (value is String && value.trim().isNotEmpty) {
                  errorMessage = value;
                  break;
                }
              }
            }
          }
        }

        ToastService().showErrorGlobal(errorMessage);
      }
    }
  }

  // ============================================================
  // 📌 ویجت‌های فرم
  // ============================================================

  /// بخش گردش‌کار موسسه:
  ///  • ویرایش → نمایش وضعیت و دیالوگ نقش/مرحلهٔ گردش‌کار اختصاصی خودِ موسسه.
  ///  • ایجاد → دکمهٔ انتخاب مرحله‌ها (بی‌تیک) که پس از ذخیره کامل می‌شود.
  Widget _buildWorkflowField() {
    final centerProvider = Provider.of<CenterProvider>(context);

    if (_isEdit && widget.region != null && widget.region.id > 0) {
      final name = '${widget.region.name ?? ''}'.trim();
      return OrgWorkflowField(
        // دامنهٔ مقصد: خودِ موسسه (center_id=-1, region_id=منطقه) — به خودش
        // ارجاع داده می‌شود، نه به هیچ مرکز زیرمجموعه‌ای.
        centerId: -1,
        regionId: widget.region.id,
        // دامنهٔ نشست: خودِ کاربر (فقط برای بررسی دسترسی)
        requesterCenterId: centerProvider.centerId,
        requesterRegionId: centerProvider.regionId,
        entityLabel: 'موسسه',
        workflowTitle:
            'گردش‌کار ${name.isNotEmpty ? name : 'موسسه ${widget.region.id}'}',
      );
    }

    return OrgWorkflowCreateField(
      entityLabel: 'موسسه',
      plan: _workflowPlan,
      onPick: () => _pickWorkflowPlan(centerProvider),
      onClear: () => setState(() => _workflowPlan = null),
    );
  }

  /// دیالوگ انتخاب مرحله‌ها در حالت ایجاد (deferred): دامنه هنوز شناسه ندارد،
  /// پس فقط مرحله‌ها سنجیده می‌شوند و انتخاب نقش به دیالوگِ پس از ذخیره
  /// می‌ماند (همان‌جا نقش‌های واقعی همین موسسه در dropdown می‌آیند).
  Future<void> _pickWorkflowPlan(CenterProvider centerProvider) async {
    final res = await showOrgWorkflowSetupDialog(
      context,
      deferred: true,
      centerId: -1,
      regionId: 0,
      requesterCenterId: centerProvider.centerId,
      requesterRegionId: centerProvider.regionId,
      entityLabel: 'موسسه',
      workflowTitle: 'گردش‌کار ${_nameController.text.trim()}',
      initialSteps: _workflowPlan,
    );
    if (res != null && mounted) setState(() => _workflowPlan = res.steps);
  }

  /// بخش نقش‌های موسسه: فهرست نقش‌های همین موسسه + ایجاد/ویرایش آن‌ها با همان
  /// دیالوگ ایجاد نقش. فقط در حالت ویرایش (پیش از ایجاد، موسسه شناسه‌ای ندارد
  /// که نقش‌ها به آن نسبت داده شوند).
  Widget _buildRolesField() {
    final centerProvider = Provider.of<CenterProvider>(context);
    final name = '${widget.region.name ?? ''}'.trim();
    return OrgRolesField(
      // دامنهٔ مقصد: خودِ موسسه (center_id=-1, region_id=منطقه)
      centerId: -1,
      regionId: widget.region.id,
      requesterCenterId: centerProvider.centerId,
      requesterRegionId: centerProvider.regionId,
      entityLabel: 'موسسه',
      entityName: name.isNotEmpty ? name : 'موسسه ${widget.region.id}',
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
          style: const TextStyle(fontFamily: DialogKit.font, fontSize: 12.5),
        ),
      ],
    );
  }

  Widget _buildLogoField() {
    final palette = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitFieldLabel('لوگو', required: true),
        GestureDetector(
          onTap: _pickImage,
          child: Container(
            width: double.infinity,
            height: 120,
            decoration: BoxDecoration(
              color: palette.surfaceContainerLow,
              borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
              border: Border.all(
                color: _logoErrorVisible && !_hasLogo()
                    ? palette.error
                    : DialogKit.inputBorder,
                width: _logoErrorVisible && !_hasLogo() ? 1.6 : 1,
              ),
            ),
            child: _LogoPreviewWidget(
              memoryBytes: _logoBytes,
              file: _logoFile,
              url: _logoUrl,
              height: 120,
              width: double.infinity,
            ),
          ),
        ),
        if (_logoErrorVisible && !_hasLogo())
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'لطفاً لوگو را انتخاب کنید',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                color: palette.error,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDateTile() {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitFieldLabel('تاریخ انقضا'),
        InkWell(
          onTap: _pickExpiryDate,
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
                    _expiredAt == null
                        ? 'انتخاب تاریخ انقضا'
                        : CommerceFormat.date(_expiredAt),
                    style: const TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 14,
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

  Widget _buildColorField() {
    final palette = context.palette;
    final selectedColorItem = _availableColors.firstWhere(
      (item) => item.hexCode == _selectedColor,
      orElse: () => _availableColors.first,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitFieldLabel('رنگ اصلی'),
        InkWell(
          onTap: _pickColor,
          child: Container(
            height: DialogKit.inputHeight,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
              border: Border.all(color: DialogKit.inputBorder),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: selectedColorItem.color,
                    shape: BoxShape.circle,
                    border: Border.all(color: palette.outlineVariant, width: 1),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    selectedColorItem.hexCode,
                    style: const TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: palette.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // 📌 build اصلی
  // ============================================================

  /// بنر وضعیت دسترسی. فرم هرگز بلوکه نمی‌شود: عوض شدن شاخهٔ `build`
  /// (اسپینر ↔ فرم) زیردرخت را از نو می‌ساخت و بخش پلن‌ها هیچ‌وقت به
  /// نتیجهٔ خواندن نمی‌رسید.
  Widget? _permissionNotice() {
    if (!_permLoading && !_permError && (_canAdd || _canEdit)) return null;

    final text = _permLoading
        ? 'در حال خواندن دسترسی‌ها…'
        : _permError
        ? 'دسترسی‌ها خوانده نشد؛ ارتباط با سرور را بررسی کنید.'
        : 'شما دسترسی لازم برای ایجاد یا ویرایش موسسه را ندارید.';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DialogKit.noticeBg,
        borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
        border: Border.all(color: DialogKit.noticeBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (_permLoading)
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2.2),
            )
          else
            Icon(
              _permError ? Icons.error_outline_rounded : Icons.shield_outlined,
              size: 18,
              color: DialogKit.noticeText,
            ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12.5,
                color: DialogKit.noticeText,
              ),
            ),
          ),
          if (_permError)
            TextButton(
              onPressed: _retryPermissions,
              child: const Text('تلاش دوباره'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notice = _permissionNotice();

    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (notice != null) ...[notice, const SizedBox(height: 12)],
          KitTextField(
            controller: _nameController,
            label: 'نام موسسه',
            hint: 'مثال: موسسه شمال',
            icon: Icons.map_outlined,
            required: true,
            errorText: _nameErr,
            onChanged: (_) {
              if (_nameErr != null) setState(() => _nameErr = null);
            },
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: _descriptionController,
            label: 'توضیحات',
            hint: 'توضیحات کامل موسسه...',
            icon: Icons.description_outlined,
            maxLines: 3,
            required: true,
            errorText: _descriptionErr,
            onChanged: (_) {
              if (_descriptionErr != null) {
                setState(() => _descriptionErr = null);
              }
            },
          ),
          const SizedBox(height: 12),
          _buildLogoField(),
          const SizedBox(height: 12),
          KitTextField(
            controller: _addressController,
            label: 'آدرس',
            hint: 'آدرس کامل موسسه',
            icon: Icons.location_on_outlined,
            required: true,
            errorText: _addressErr,
            onChanged: (_) {
              if (_addressErr != null) setState(() => _addressErr = null);
            },
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: _domainController,
            label: 'دامنه',
            hint: 'مثال: shiraz',
            icon: Icons.public_rounded,
            required: true,
            ltr: true,
            errorText: _domainErr,
            onChanged: (_) {
              if (_domainErr != null) setState(() => _domainErr = null);
            },
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'فقط حروف انگلیسی و خط تیره (مثلاً shiraz یا tehran)',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 11.5,
                color: context.palette.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 4),
          _buildColorField(),
          const SizedBox(height: 12),
          KitTextField(
            controller: _socialMediaController,
            label: 'شبکه‌های اجتماعی',
            hint: 'هر لینک در یک خط جدید\nhttps://instagram.com/username',
            icon: Icons.share_outlined,
            maxLines: 3,
          ),
          const SizedBox(height: 12),
          _buildDateTile(),
          const SizedBox(height: 16),
          _sw('فعال', _isActive, (v) => setState(() => _isActive = v)),
          const SizedBox(height: 14),
          _buildWorkflowField(),
          if (_isEdit && widget.region != null && widget.region.id > 0) ...[
            const SizedBox(height: 14),
            _buildRolesField(),
          ],
          if (Provider.of<CenterProvider>(context).isGlobalScope) ...[
            const SizedBox(height: 14),
            SubscriptionAssignField(
              audienceType: 'REGION',
              controller: _grantController,
              owner: _isEdit ? widget.region : null,
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// 📌 شبکهٔ انتخاب رنگ (بدنهٔ دیالوگ رنگ روی شل مشترک)
// ============================================================
class _ColorPickerGrid extends StatefulWidget {
  const _ColorPickerGrid({required this.selected});

  final String selected;

  @override
  State<_ColorPickerGrid> createState() => _ColorPickerGridState();
}

class _ColorPickerGridState extends State<_ColorPickerGrid> {
  late String _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.selected;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    // فهرستِ رنگ بلند می‌شود؛ شبکه باید خودش اسکرول شود، وگرنه ردیف‌های
    // اضافه زیر لبهٔ شیتِ گوشیِ کوتاه پیکسل اورفلو می‌گیرند.
    return GridView.builder(
      padding: const EdgeInsets.only(bottom: 8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 6,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
      ),
      itemCount: _availableColors.length,
      itemBuilder: (context, index) {
        final item = _availableColors[index];
        final isSelected = _selected == item.hexCode;
        return GestureDetector(
          onTap: () {
            setState(() => _selected = item.hexCode);
            Navigator.of(context, rootNavigator: true).pop(item.hexCode);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(
              color: item.color,
              shape: BoxShape.circle,
              border: isSelected
                  ? Border.all(color: palette.primary500, width: 3)
                  : Border.all(color: palette.outlineVariant, width: 1.5),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: item.color.withOpacity(0.35),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
            child: isSelected
                ? const Icon(Icons.check, color: Colors.white, size: 20)
                : null,
          ),
        );
      },
    );
  }
}
