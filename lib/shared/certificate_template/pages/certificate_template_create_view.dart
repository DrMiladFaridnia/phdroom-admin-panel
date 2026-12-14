// lib/app/pages/customer/certificate_template/certificate_template_create_view.dart
//
// «ایجاد قالب گواهینامه» — Dialog / Modal دسکتاپ فارسی RTL
// بازسازی نزدیک به Screenshot مرجع 1448×1086:
//   Modal ≈ 1235×935 | Header 91px | Body ~735px | Footer 108px
//   ستون فرم سمت راست (47%) | ستون Preview سمت چپ (53%)
//   بدون Header/Sidebar/Navbar/Breadcrumb/Footer سایت — فقط خود Modal
//   تمام رنگ‌ها از تم پروژه (AppColorPalette / context.palette) خوانده می‌شود.

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/course/models/certificate_models.dart';
import 'package:smart_admin_app/shared/course/services/certificate_service.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/certificate_template/pages/certificate_preview_painter.dart';

// ============================================================
// 📐 ابعاد مرجع و ثابت‌ها (رنگ‌ها از تم)
// ============================================================

const String _kFont = 'Vazirmatn';

const double _kModalW = 1235;
const double _kModalH = 935;

const List<String> _kAllowedExtensions = ['jpg', 'jpeg', 'png'];
const int _kMaxFileSize = 5 * 1024 * 1024; // 5MB

// ============================================================
// 🎛 مدل داده و Validation های مستقل
// ============================================================

enum CertOrientation { portrait, landscape }

enum _CertFileStatus { valid, invalid }

class _CertFileData {
  const _CertFileData({
    required this.fileName,
    required this.sizeBytes,
    required this.mimeType,
    this.aspectRatio,
    this.bytes,
    this.isDemo = false,
    this.status = _CertFileStatus.valid,
  });

  final String fileName;
  final int sizeBytes;
  final String mimeType;
  final double? aspectRatio; // width / height
  final Uint8List? bytes;
  final bool isDemo;
  final _CertFileStatus status;

  factory _CertFileData.demo() => const _CertFileData(
        fileName: 'background-certificate.jpg',
        sizeBytes: 1174405, // ≈ 1.12 مگابایت
        mimeType: 'image/jpeg',
        aspectRatio: 1122 / 794,
        bytes: null,
        isDemo: true,
        status: _CertFileStatus.valid,
      );

  String get sizeLabel => _formatFileSize(sizeBytes);
}

String _formatFileSize(int bytes) {
  final mb = bytes / (1024 * 1024);
  if (mb >= 1) return '${mb.toStringAsFixed(2)} مگابایت';
  return '${(bytes / 1024).toStringAsFixed(0)} کیلوبایت';
}

String _mimeTypeFor(String fileName) {
  final ext = _extensionOf(fileName);
  return (ext == 'png') ? 'image/png' : 'image/jpeg';
}

String _extensionOf(String fileName) {
  final i = fileName.lastIndexOf('.');
  return i < 0 ? '' : fileName.substring(i + 1).toLowerCase();
}

String? validateTemplateName(String value) {
  final v = value.trim();
  if (v.isEmpty) return 'نام قالب الزامی است.';
  if (v.length > 100) {
    return 'نام قالب نمی‌تواند بیشتر از ۱۰۰ کاراکتر باشد.';
  }
  if (v.length < 3) return 'نام قالب باید حداقل ۳ کاراکتر باشد.';
  return null;
}

String? validateImageFile({
  required String fileName,
  required int sizeBytes,
}) {
  if (!_kAllowedExtensions.contains(_extensionOf(fileName))) {
    return 'فرمت فایل مجاز نیست. فقط JPG، JPEG و PNG قابل قبول است.';
  }
  if (sizeBytes > _kMaxFileSize) {
    return 'حجم فایل نباید بیشتر از ۵ مگابایت باشد.';
  }
  return null;
}

String? validateAspectForOrientation({
  required double? aspectRatio,
  required CertOrientation orientation,
}) {
  if (aspectRatio == null || aspectRatio <= 0) return null;
  // قوانین بک‌اند: نسبت دقیق A4 (210:297) با تلورانس ۲٪
  const tolerance = 0.02;
  final target =
      orientation == CertOrientation.landscape ? 297 / 210 : 210 / 297;
  final diff = ((aspectRatio - target) / target).abs();
  if (diff > tolerance) {
    final want = orientation == CertOrientation.landscape
        ? 'افقی ۲۹۷:۲۱۰ (≈۱.۴۱۴)'
        : 'عمودی ۲۱۰:۲۹۷ (≈۰.۷۰۷)';
    final actual = (aspectRatio * 100).round() / 100;
    return 'نسبت تصویر باید A4 و $want باشد؛ نسبت فایل فعلی: '
        '$actual — حداکثر ۲٪ انحراف مجاز است.';
  }
  return null;
}

// ============================================================
// 🚀 ورودی استاندارد — دسکتاپ: KitModal | موبایل: MobileDialogSheet
// ============================================================

Future<bool?> showCertificateTemplateCreateDialog(
  BuildContext context, {
  CertificateTemplateModel? template,
}) {
  if (DialogKit.isDesktopShell(context)) {
    return DialogKit.show<bool>(
      context,
      (_) => CreateCertificateTemplateDialog(template: template),
    );
  }
  return showMobileDialog<bool>(
    context,
    CreateCertificateTemplateDialog(template: template),
  );
}

class CertificateTemplateCreateView extends StatelessWidget {
  const CertificateTemplateCreateView({super.key});

  @override
  Widget build(BuildContext context) {
    if (DialogKit.isDesktopShell(context)) {
      return DeclarativeDialogPage(
        dialog: (_) => const CreateCertificateTemplateDialog(),
      );
    }
    return const MobileDialogOpenerPage(
      dialog: CreateCertificateTemplateDialog(),
    );
  }
}

// ============================================================
// 🪟 CreateCertificateTemplateDialog
// ============================================================

class CreateCertificateTemplateDialog extends StatefulWidget {
  const CreateCertificateTemplateDialog({
    super.key,
    this.template,
    this.demoMode = false,
    this.simulateServerFailure = false,
    this.onSubmit,
    this.onTemplateCreated,
  });

  /// ویرایش قالب موجود — null = ایجاد جدید
  final CertificateTemplateModel? template;

  /// حالت دمو برای بازسازی دقیق Screenshot مرجع (فایل پرشده اولیه).
  final bool demoMode;

  /// برای تست خطای سرور (Toast قرمز + باز ماندن Modal).
  final bool simulateServerFailure;

  /// در صورت تنظیم، ارسال واقعی داده به سرور انجام می‌شود.
  final Future<void> Function(Map<String, dynamic> payload)? onSubmit;

  /// پس از ایجاد موفق، Template جدید به ابتدای لیست میزبان اضافه می‌شود.
  final void Function(Map<String, dynamic> template)? onTemplateCreated;

  @override
  State<CreateCertificateTemplateDialog> createState() =>
      _CreateCertificateTemplateDialogState();
}

class _CreateCertificateTemplateDialogState
    extends State<CreateCertificateTemplateDialog> {
  final TextEditingController _nameController = TextEditingController();
  final FocusNode _nameFocus = FocusNode();
  final CertificateService _certService = CertificateService();

  String? _nameError;
  CertOrientation _orientation = CertOrientation.landscape;
  _CertFileData? _file;
  String? _uploadError;
  String? _aspectWarning;

  bool _isDirty = false;
  bool _isSubmitting = false;
  bool _dragOver = false;

  @override
  void initState() {
    super.initState();
    // حالت ویرایش — prefill از قالب موجود
    final existing = widget.template;
    if (existing != null) {
      _nameController.text = existing.title;
      _orientation = existing.isLandscape
          ? CertOrientation.landscape
          : CertOrientation.portrait;
    } else if (widget.demoMode) {
      _file = _CertFileData.demo();
    }
    _nameFocus.addListener(_onNameFocusChanged);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nameFocus.removeListener(_onNameFocusChanged);
    _nameFocus.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      !_isSubmitting &&
      _nameController.text.trim().length >= 3 &&
      _file != null &&
      _file!.status != _CertFileStatus.invalid &&
      // نسبت A4 مطابقت ندارد → ارسال نمی‌کنیم (بک‌اند با ۴۰۰ رد می‌کند)
      _aspectWarning == null;

  // ── رفتار نام قالب ───────────────────────────────────────────

  void _onNameFocusChanged() {
    if (_nameFocus.hasFocus) return;
    setState(() {
      _nameError = validateTemplateName(_nameController.text);
    });
  }

  void _onNameChanged(String value) {
    setState(() {
      if (_nameError != null) {
        _nameError = validateTemplateName(value);
      }
    });
  }

  // ── رفتار جهت کاغذ ───────────────────────────────────────────

  void _setOrientation(CertOrientation orientation) {
    if (_isSubmitting || orientation == _orientation) return;
    setState(() {
      _orientation = orientation;
      _isDirty = true;
      _aspectWarning = validateAspectForOrientation(
        aspectRatio: _file?.aspectRatio,
        orientation: orientation,
      );
    });
  }

  // ── Upload تصویر ─────────────────────────────────────────────

  Future<void> _openPicker() async {
    if (_isSubmitting) return;
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
      );
      if (picked == null) return;
      await _applyPickedFile(picked);
    } catch (e) {
      // لغو کاربر یا خطای فایل‌پیکر — فقط لاگ
      debugPrint('certificate template picker failed: $e');
    }
  }

  Future<void> _handleDroppedFiles(List<XFile> files) async {
    if (_isSubmitting || files.isEmpty) return;
    await _applyPickedFile(files.first);
  }

  Future<void> _applyPickedFile(XFile picked) async {
    if (_isSubmitting) return;
    try {
      // خواندن بایت‌محور — روی همهٔ پلتفرم‌ها (file/content/blob) کار می‌کند
      final bytes = await picked.readAsBytes();
      final size = bytes.length;
      final name = picked.name.isNotEmpty ? picked.name : 'certificate-bg.jpg';

      // فایل نامعتبر: Preview قبلی حفظ می‌شود
      final error = validateImageFile(fileName: name, sizeBytes: size);
      if (error != null) {
        if (!mounted) return;
        setState(() => _uploadError = error);
        return;
      }

      double? aspect;
      try {
        final codec = await ui.instantiateImageCodec(bytes);
        final frame = await codec.getNextFrame();
        aspect = frame.image.width / frame.image.height;
        frame.image.dispose();
        codec.dispose();
      } catch (_) {
        aspect = null;
      }

      if (!mounted) return;
      setState(() {
        _file = _CertFileData(
          fileName: name,
          sizeBytes: size,
          mimeType: picked.mimeType ?? _mimeTypeFor(name),
          bytes: bytes,
          aspectRatio: aspect,
          status: _CertFileStatus.valid,
        );
        _uploadError = null;
        _isDirty = true;
        _aspectWarning = validateAspectForOrientation(
          aspectRatio: aspect,
          orientation: _orientation,
        );
      });
    } catch (e) {
      debugPrint('certificate template image read failed: $e');
      if (!mounted) return;
      setState(() => _uploadError = 'خواندن فایل انجام نشد. دوباره تلاش کنید.');
    }
  }

  Future<void> _confirmDeleteImage() async {
    if (_isSubmitting || _file == null) return;
    final confirmed = await _showConfirmDialog(
      context,
      title: 'حذف تصویر',
      message: 'آیا از حذف تصویر پس‌زمینه مطمئن هستید؟',
      confirmLabel: 'حذف',
      cancelLabel: 'انصراف',
      danger: true,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _file = null;
      _uploadError = null;
      _aspectWarning = null;
      _isDirty = true;
    });
  }

  // ── Close / ESC ──────────────────────────────────────────────

  KeyEventResult _handleRootKey(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      _requestClose();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _requestClose() async {
    if (_isSubmitting) return;
    if (_isDirty) {
      final leave = await _showConfirmDialog(
        context,
        title: 'خروج از فرم',
        message: 'تغییرات ذخیره نشده‌اند. آیا از بستن فرم مطمئن هستید؟',
        confirmLabel: 'ادامه و خروج',
        cancelLabel: 'بازگشت',
        danger: false,
      );
      if (!leave) return;
    }
    if (mounted) Navigator.of(context).maybePop();
  }

  // ── ایجاد قالب ───────────────────────────────────────────────

  Future<void> _submit() async {
    if (_isSubmitting) return;

    // ۱) اجرای مجدد تمام Validation ها
    final nameError = validateTemplateName(_nameController.text);
    if (nameError != null) {
      setState(() => _nameError = nameError);
      return;
    }
    final existing = widget.template;
    final file = _file;
    // در حالت ویرایش، فایل جدید اختیاری است (background قبلی حفظ می‌شود)
    if (existing == null && (file == null || file.status == _CertFileStatus.invalid)) {
      setState(() => _uploadError = 'تصویر پس‌زمینه گواهینامه الزامی است.');
      return;
    }
    if (file != null && file.status == _CertFileStatus.invalid) {
      setState(() => _uploadError = 'فایل انتخاب‌شده معتبر نیست.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _nameError = null;
      _uploadError = null;
    });

    // ۲) ارسال واقعی به API — bytes فایل را به MultipartFile تبدیل می‌کنیم
    try {
      final isLandscape =
          _orientation == CertOrientation.landscape;
      final width = isLandscape ? 842 : 595;
      final height = isLandscape ? 595 : 842;

      Map<String, dynamic> result;
      if (existing != null) {
        // ویرایش
        result = await _certService.updateTemplate(
          id: existing.id,
          title: _nameController.text.trim(),
          orientation: isLandscape ? 'landscape' : 'portrait',
          width: width,
          height: height,
          background: _fileToXFile(file),
        );
      } else {
        // ایجاد
        result = await _certService.createTemplate(
          title: _nameController.text.trim(),
          orientation: isLandscape ? 'landscape' : 'portrait',
          width: width,
          height: height,
          background: _fileToXFile(file),
        );
      }

      if (!mounted) return;
      if (result['success'] == true) {
        final createdTemplate = result['data'];
        // پس از ایجاد، فیلدهای استاندارد را سید کن تا Designer بدون Hardcode کار کند
        if (existing == null &&
            createdTemplate is CertificateTemplateModel) {
          await _certService.seedDefaultFields(createdTemplate.id);
          if (!mounted) return;
        }
        widget.onTemplateCreated?.call(
          createdTemplate is CertificateTemplateModel
              ? {'template': createdTemplate}
              : {'id': createdTemplate},
        );
        _showAppToast(
          context,
          message: existing != null
              ? 'قالب گواهینامه با موفقیت به‌روزرسانی شد.'
              : 'قالب گواهینامه با موفقیت ایجاد شد.',
          success: true,
        );
        await Future<void>.delayed(const Duration(milliseconds: 450));
        if (mounted) Navigator.of(context).pop(true);
      } else {
        // خطای Backend — به فیلد متصل / Toast
        final errors = result['errors'];
        if (errors is Map<String, dynamic> && errors.isNotEmpty) {
          setState(() {
            if (errors.containsKey('title')) {
              _nameError = (errors['title'] as List?)?.first?.toString() ??
                  'نام قالب نامعتبر است.';
            } else if (errors.containsKey('background')) {
              _uploadError = (errors['background'] as List?)?.first?.toString() ??
                  'تصویر پس‌زمینه نامعتبر است.';
            }
          });
        }
        _showAppToast(
          context,
          message: result['error']?.toString() ??
              'ایجاد قالب انجام نشد. دوباره تلاش کنید.',
          success: false,
        );
      }
    } catch (_) {
      if (!mounted) return;
      _showAppToast(
        context,
        message: 'ایجاد قالب انجام نشد. دوباره تلاش کنید.',
        success: false,
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  /// تبدیل bytes فایل انتخابی به XFile برای multipart
  XFile? _fileToXFile(_CertFileData? file) {
    if (file == null || file.bytes == null) return null;
    return XFile.fromData(
      file.bytes!,
      name: file.fileName,
      mimeType: file.mimeType,
    );
  }

  // ============================================================
  // 🧱 BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    if (!DialogKit.isDesktopShell(context)) {
      return _buildMobileSheet();
    }
    return _buildDesktopModal();
  }

  // ── دسکتاپ: KitModal ─────────────────────────────────────────

  Widget _buildDesktopModal() {
    final editing = widget.template != null;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Focus(
        autofocus: true,
        onKeyEvent: _handleRootKey,
        child: ListenableBuilder(
          listenable: Listenable.merge([_nameController, _nameFocus]),
          builder: (context, _) => KitModal(
            title: editing ? 'ویرایش قالب گواهینامه' : 'ایجاد قالب گواهینامه',
            subtitle: 'نام، جهت کاغذ و تصویر پس‌زمینه قالب را تنظیم کنید',
            headerLeading: const KitLeadingIcon(
              icon: Icons.workspace_premium_rounded,
            ),
            onClose: _requestClose,
            width: _kModalW,
            height: _kModalH,
            body: _buildBody(),
            footer: Row(
              children: [
                KitSecondaryButton(
                  label: 'انصراف',
                  width: 0,
                  onPressed: _isSubmitting ? null : _requestClose,
                ),
                const Spacer(),
                KitPrimaryButton(
                  label: editing ? 'ذخیره تغییرات' : 'ایجاد قالب',
                  icon: Icons.check_rounded,
                  width: 0,
                  loading: _isSubmitting,
                  onPressed: _canSubmit ? _submit : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── موبایل: MobileDialogSheet ────────────────────────────────

  Widget _buildMobileSheet() {
    final editing = widget.template != null;
    return MobileDialogSheet(
      headerIcon: Icons.workspace_premium_rounded,
      title: editing ? 'ویرایش قالب گواهینامه' : 'ایجاد قالب گواهینامه',
      subtitle: 'نام، جهت کاغذ و تصویر پس‌زمینه را تنظیم کنید',
      onClose: _requestClose,
      children: [
        MDialogTextField(
          controller: _nameController,
          label: 'نام قالب',
          required: true,
          hint: 'مثلاً: گواهینامه دوره‌های آموزشی',
          errorText: _nameError,
          onChanged: _onNameChanged,
        ),
        const SizedBox(height: MDialogs.innerGap),
        const MDialogFieldLabel(text: 'جهت کاغذ A4'),
        MDialogOptionChips(
          options: const [('portrait', 'عمودی'), ('landscape', 'افقی')],
          value: _orientation.name,
          onChanged: (v) => _setOrientation(
            v == 'portrait' ? CertOrientation.portrait : CertOrientation.landscape,
          ),
        ),
        if (_aspectWarning != null) ...[
          const SizedBox(height: 8),
          Text(
            _aspectWarning!,
            style: MDialogs.text(
              MDialogs.microSize,
              FontWeight.w500,
              context.error,
            ),
          ),
        ],
        const SizedBox(height: MDialogs.innerGap),
        const MDialogFieldLabel(text: 'تصویر پس‌زمینه گواهینامه'),
        _mobileUploadZone(),
        if (_uploadError != null) ...[
          const SizedBox(height: 8),
          Text(
            _uploadError!,
            style: MDialogs.text(
              MDialogs.microSize,
              FontWeight.w500,
              context.error,
            ),
          ),
        ],
        const SizedBox(height: 10),
        const MDialogAlert(
          text:
              'فرمت‌های مجاز: JPG، PNG — حداکثر حجم ۵ مگابایت — نسبت دقیق A4',
        ),
        const SizedBox(height: MDialogs.blockGap),
        MDialogPrimaryButton(
          label: editing ? 'ذخیره تغییرات' : 'ایجاد قالب',
          icon: Icons.check_rounded,
          background: context.primary,
          onPressed: _canSubmit && !_isSubmitting ? _submit : null,
        ),
        const SizedBox(height: MDialogs.innerGap),
        MDialogPrimaryButton(
          label: 'انصراف',
          icon: Icons.close_rounded,
          background: MDialogs.sheetBg,
          textColor: MDialogs.navy,
          borderColor: MDialogs.border,
          onPressed: _isSubmitting ? null : _requestClose,
        ),
      ],
    );
  }

  Widget _mobileUploadZone() {
    final file = _file;
    if (file == null || (file.bytes == null && !file.isDemo)) {
      return GestureDetector(
        onTap: _isSubmitting ? null : _openPicker,
        child: MDialogCard(
          padding: const EdgeInsets.symmetric(vertical: 26),
          child: Column(
            children: [
              Icon(
                Icons.cloud_upload_outlined,
                size: 40,
                color: context.primary,
              ),
              const SizedBox(height: 8),
              Text(
                'انتخاب تصویر پس‌زمینه',
                style: MDialogs.text(
                  MDialogs.bodySize,
                  FontWeight.w700,
                  MDialogs.navy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'نسبت دقیق A4 (۲۱×۲۹٫۷) — حداکثر ۲٪ خطا',
                style: MDialogs.text(
                  MDialogs.microSize,
                  FontWeight.w400,
                  MDialogs.secondary,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return MDialogCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          if (file.bytes != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(MDialogs.innerRadius),
              child: Image.memory(
                file.bytes!,
                height: 160,
                fit: BoxFit.contain,
              ),
            ),
          MDialogFieldRow(
            icon: Icons.image_outlined,
            label: 'فایل انتخابی',
            value: '${file.fileName} · ${file.sizeLabel}',
            showDivider: false,
            valueMaxLines: 1,
          ),
          MDialogPrimaryButton(
            label: 'تعویض تصویر',
            icon: Icons.refresh_rounded,
            height: 48,
            fontSize: MDialogs.labelSize,
            background: MDialogs.sheetBg,
            textColor: MDialogs.navy,
            borderColor: MDialogs.border,
            onPressed: _isSubmitting ? null : _openPicker,
          ),
        ],
      ),
    );
  }

  // ── 2. Body دو ستونه ─────────────────────────────────────────

  Widget _buildBody() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 47, child: _buildFormColumn()),
          const SizedBox(width: 26),
          Expanded(flex: 53, child: _buildPreviewPanel()),
        ],
      ),
    );
  }

  Widget _buildFormColumn() {
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildNameField(),
          const SizedBox(height: 29),
          _buildOrientationSection(),
          const SizedBox(height: 35),
          _buildUploadSection(),
        ],
      ),
    );
  }

  // ── 3. نام قالب ──────────────────────────────────────────────

  Widget _buildNameField() {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const KitFieldLabel('نام قالب', required: true),
        const SizedBox(height: 10),
        SizedBox(
          height: DialogKit.inputHeight,
          child: TextField(
            controller: _nameController,
            focusNode: _nameFocus,
            textAlign: TextAlign.right,
            cursorColor: palette.primary500,
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: palette.onSurface,
            ),
            decoration: kitInputDecoration(
              context,
              hintText: 'مثلاً: گواهینامه دوره‌های آموزشی',
            ),
            onChanged: _onNameChanged,
          ),
        ),
        if (_nameError != null) _ErrorText(_nameError!),
      ],
    );
  }

  // ── 4. جهت کاغذ A4 ───────────────────────────────────────────

  Widget _buildOrientationSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const KitFieldLabel('جهت کاغذ A4'),
        const SizedBox(height: 13),
        Row(
          children: [
            Expanded(
              child: _OrientationCard(
                label: 'عمودی',
                semanticLabel: 'جهت عمودی کاغذ',
                selected: _orientation == CertOrientation.portrait,
                onSelect: () => _setOrientation(CertOrientation.portrait),
              ),
            ),
            const SizedBox(width: 22),
            Expanded(
              child: _OrientationCard(
                label: 'افقی',
                semanticLabel: 'جهت افقی کاغذ',
                selected: _orientation == CertOrientation.landscape,
                onSelect: () => _setOrientation(CertOrientation.landscape),
              ),
            ),
          ],
        ),
        if (_aspectWarning != null) _ErrorText(_aspectWarning!),
      ],
    );
  }

  // ── 5/6. Upload تصویر پس‌زمینه ───────────────────────────────

  Widget _buildUploadSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const KitFieldLabel('تصویر پس‌زمینه گواهینامه', required: true),
        const SizedBox(height: 13),
        _buildUploadZone(),
        const SizedBox(height: 14),
        Text(
          'فرمت‌های مجاز: JPG, PNG — حداکثر حجم ۵ مگابایت — نسبت دقیق A4',
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 12.5,
            color: context.palette.onSurfaceVariant.withValues(alpha: 0.85),
          ),
        ),
        if (_uploadError != null) _ErrorText(_uploadError!),
      ],
    );
  }

  Widget _buildUploadZone() {
    final palette = context.palette;
    return _FocusRing(
        borderRadius: BorderRadius.circular(10),
        builder: (context, node) => Semantics(
          button: true,
          label: 'انتخاب تصویر پس‌زمینه گواهینامه',
          child: Focus(
            focusNode: node,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: _openPicker,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  width: double.infinity,
                  height: 300,
                  decoration: BoxDecoration(
                    color: _dragOver
                        ? palette.accentContainer
                        : palette.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: CustomPaint(
                    painter: _DashedRectPainter(
                      radius: 10,
                      strokeWidth: 2,
                      color: _dragOver
                          ? palette.primary500
                          : palette.outlineVariant,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.cloud_upload_outlined,
                            size: 73,
                            color: palette.onSurfaceVariant.withValues(
                              alpha: 0.8,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'تصویر پس‌زمینه گواهینامه را انتخاب کنید',
                            style: TextStyle(
                              fontFamily: _kFont,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: palette.onSurface,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'نسبت دقیق A4 (۲۱×۲۹٫۷ سانتی‌متر) — حداکثر ۲٪ خطا',
                            style: TextStyle(
                              fontFamily: _kFont,
                              fontSize: 13,
                              color: palette.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    );
  }

  // ── 7/8/9/10/11. ستون Preview ────────────────────────────────

  Widget _buildPreviewPanel() {
    final palette = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: palette.divider),
      ),
      padding: const EdgeInsets.all(22),
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildPreviewImage(),
            const SizedBox(height: 22),
            _FileMetadata(file: _file),
            const SizedBox(height: 19),
            Container(height: 1, color: palette.divider),
            const SizedBox(height: 18),
            _buildFileActions(),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewImage() {
    final palette = context.palette;
    final file = _file;
    return Container(
      height: 390,
      decoration: BoxDecoration(
        color: palette.cardBackground,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: palette.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: file == null
          ? _buildEmptyPreview()
          : (file.bytes != null
              ? Image.memory(file.bytes!, fit: BoxFit.contain)
              : Center(
                  child: _DemoCertificatePreview(orientation: _orientation),
                )),
    );
  }

  Widget _buildEmptyPreview() {
    final palette = context.palette;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.image_outlined,
            size: 54,
            color: palette.onSurfaceVariant.withValues(alpha: 0.45),
          ),
          const SizedBox(height: 12),
          Text(
            'تصویری انتخاب نشده است',
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: palette.onSurfaceVariant.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFileActions() {
    final palette = context.palette;
    return Row(
      children: [
        Expanded(
          child: KitSecondaryButton(
            label: 'تعویض تصویر',
            icon: Icons.refresh_rounded,
            width: 0,
            height: 46,
            fontSize: 13,
            background: palette.cardBackground,
            foregroundColor: palette.onSurface,
            borderColor: palette.outline,
            onPressed: _isSubmitting ? null : _openPicker,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: KitSecondaryButton(
            label: 'حذف تصویر',
            icon: Icons.delete_outline_rounded,
            width: 0,
            height: 46,
            fontSize: 13,
            background: palette.errorContainer,
            foregroundColor: palette.error,
            borderColor: palette.error.withValues(alpha: 0.45),
            onPressed: _file != null && !_isSubmitting
                ? _confirmDeleteImage
                : null,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// 🧩 ویجت‌های کمکی
// ============================================================

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: _kFont,
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: context.palette.error,
        ),
      ),
    );
  }
}

/// حلقه فوکوس آبی ظریف: 0 0 0 3px selectionColor (primary @ 12%)
class _FocusRing extends StatefulWidget {
  const _FocusRing({
    required this.builder,
    this.borderRadius = BorderRadius.zero,
  });

  final Widget Function(BuildContext context, FocusNode focusNode) builder;
  final BorderRadius borderRadius;

  @override
  State<_FocusRing> createState() => _FocusRingState();
}

class _FocusRingState extends State<_FocusRing> {
  final FocusNode _node = FocusNode();

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ringColor = context.palette.selectionColor;
    return AnimatedBuilder(
      animation: _node,
      builder: (context, child) {
        final hasFocus = _node.hasFocus;
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            boxShadow: hasFocus
                ? [
                    BoxShadow(
                      color: ringColor,
                      blurRadius: 0,
                      spreadRadius: 3,
                    ),
                  ]
                : const <BoxShadow>[],
          ),
          child: child,
        );
      },
      child: widget.builder(context, _node),
    );
  }
}

/// کارت انتخاب جهت کاغذ (Radio Group رفتاری: انتخاب با کلیک / Enter / Space)
class _OrientationCard extends StatefulWidget {
  const _OrientationCard({
    required this.label,
    required this.semanticLabel,
    required this.selected,
    required this.onSelect,
  });

  final String label;
  final String semanticLabel;
  final bool selected;
  final VoidCallback onSelect;

  @override
  State<_OrientationCard> createState() => _OrientationCardState();
}

class _OrientationCardState extends State<_OrientationCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final selected = widget.selected;
    return _FocusRing(
      borderRadius: BorderRadius.circular(8),
      builder: (context, node) => Semantics(
        checked: selected,
        button: true,
        label: widget.semanticLabel,
        child: Focus(
          focusNode: node,
          onKeyEvent: (node, event) {
            if (event is KeyDownEvent &&
                (event.logicalKey == LogicalKeyboardKey.enter ||
                    event.logicalKey == LogicalKeyboardKey.space)) {
              widget.onSelect();
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: GestureDetector(
              onTap: widget.onSelect,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                height: 65,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color:
                      selected ? palette.accentContainer : palette.cardBackground,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    width: selected ? 2 : 1,
                    color: selected
                        ? palette.primary500
                        : (_hovered ? palette.primaryOutline : palette.outline),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.label,
                        style: TextStyle(
                          fontFamily: _kFont,
                          fontSize: 17,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w600,
                          color: palette.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    KitRadioDot(selected: selected, size: 18),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dropzone با Border خط‌چین
class _DashedRectPainter extends CustomPainter {
  const _DashedRectPainter({
    required this.radius,
    required this.strokeWidth,
    required this.color,
  });

  final double radius;
  final double strokeWidth;
  final Color color;

  static const double _dash = 8;
  static const double _gap = 6;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final rrect = RRect.fromRectAndRadius(
      Offset(strokeWidth / 2, strokeWidth / 2) &
          Size(size.width - strokeWidth, size.height - strokeWidth),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      double dist = 0;
      while (dist < metric.length) {
        final next = math.min(dist + _dash, metric.length);
        canvas.drawPath(metric.extractPath(dist, next), paint);
        dist = next + _gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRectPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.radius != radius ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

/// پیش‌نمایش دمو (Placeholder نقاشی‌شده با نسبت A4)
class _DemoCertificatePreview extends StatelessWidget {
  const _DemoCertificatePreview({required this.orientation});

  final CertOrientation orientation;

  @override
  Widget build(BuildContext context) {
    final isLandscape = orientation == CertOrientation.landscape;
    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: isLandscape ? 1122 : 794,
        height: isLandscape ? 794 : 1123,
        child: CustomPaint(
          painter: CertificatePreviewPainter(
            width: isLandscape ? 1122 : 794,
            height: isLandscape ? 794 : 1123,
          ),
        ),
      ),
    );
  }
}

/// 9. اطلاعات فایل زیر Preview
class _FileMetadata extends StatelessWidget {
  const _FileMetadata({required this.file});

  final _CertFileData? file;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final has = file != null;
    final valueColor = has
        ? palette.onSurface
        : palette.onSurfaceVariant.withValues(alpha: 0.62);
    return Column(
      children: [
        _metaRow('نام فایل:', has ? file!.fileName : '—', valueColor,
            labelColor: palette.onSurfaceVariant),
        const SizedBox(height: 12),
        _metaRow('حجم فایل:', has ? file!.sizeLabel : '—', valueColor,
            labelColor: palette.onSurfaceVariant),
        const SizedBox(height: 12),
        _metaRow(
          'وضعیت:',
          null,
          valueColor,
          labelColor: palette.onSurfaceVariant,
          badge: has
              ? (file!.status == _CertFileStatus.valid
                  ? _StatusBadge.valid()
                  : _StatusBadge.invalid())
              : null,
        ),
      ],
    );
  }

  Widget _metaRow(String label, String? value, Color valueColor,
      {required Color labelColor, _StatusBadge? badge}) {
    return SizedBox(
      height: badge != null ? 40 : 32,
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: labelColor,
            ),
          ),
          const Spacer(),
          if (badge != null)
            badge
          else
            Text(
              value ?? '',
              textAlign: TextAlign.left,
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: valueColor,
              ),
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge.valid()
      : isValid = true,
        label = 'معتبر';

  const _StatusBadge.invalid()
      : isValid = false,
        label = 'نامعتبر';

  final bool isValid;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = isValid ? palette.success : palette.error;
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: isValid ? palette.successContainer : palette.errorContainer,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isValid ? Icons.check_circle_rounded : Icons.cancel_rounded,
            size: 20,
            color: color,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}


// ============================================================
// 🔔 Toast (سبز / قرمز) — روی rootOverlay تا پس از بستن Modal بماند
// ============================================================

void _showAppToast(
  BuildContext context, {
  required String message,
  required bool success,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _AppToastView(
      message: message,
      success: success,
      onDismiss: () {
        if (entry.mounted) entry.remove();
      },
    ),
  );
  overlay.insert(entry);
}

class _AppToastView extends StatefulWidget {
  const _AppToastView({
    required this.message,
    required this.success,
    required this.onDismiss,
  });

  final String message;
  final bool success;
  final VoidCallback onDismiss;

  @override
  State<_AppToastView> createState() => _AppToastViewState();
}

class _AppToastViewState extends State<_AppToastView> {
  Timer? _timer;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2800), _dismiss);
  }

  void _dismiss() {
    if (_dismissed) return;
    _dismissed = true;
    widget.onDismiss();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final bg = widget.success
        ? palette.successContainer
        : palette.errorContainer;
    final border = (widget.success ? palette.success : palette.error)
        .withValues(alpha: 0.4);
    final fg = widget.success ? palette.success : palette.error;
    return Positioned(
      top: 26,
      left: 0,
      right: 0,
      child: Align(
        alignment: Alignment.topCenter,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: 1),
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          builder: (context, t, child) => Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, (1 - t) * -14),
              child: child,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: GestureDetector(
              onTap: _dismiss,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: border),
                  boxShadow: [
                    BoxShadow(
                      color: palette.cardShadowColor,
                      offset: const Offset(0, 6),
                      blurRadius: 18,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      widget.success
                          ? Icons.check_circle_rounded
                          : Icons.error_rounded,
                      size: 20,
                      color: fg,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      widget.message,
                      style: TextStyle(
                        fontFamily: _kFont,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: fg,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 🎯 ConfirmDialog کوچک (خروج / حذف تصویر)
// ============================================================

Future<bool> _showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  required bool danger,
}) async {
  final result = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    barrierColor: Colors.black.withValues(alpha: 0.18),
    builder: (dialogContext) => Directionality(
      textDirection: TextDirection.rtl,
      child: _ConfirmDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        danger: danger,
      ),
    ),
  );
  return result == true;
}

class _ConfirmDialog extends StatelessWidget {
  const _ConfirmDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.danger,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final confirmColor = danger ? palette.error : palette.primary500;
    return Dialog(
      backgroundColor: palette.dialogBackground,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: palette.outlineVariant),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: Padding(
          padding: const EdgeInsets.all(26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: palette.onSurface,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                message,
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 14.5,
                  height: 1.9,
                  color: palette.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: _DialogMiniButton(
                      label: confirmLabel,
                      background: confirmColor,
                      foreground: palette.onPrimary,
                      borderColor: confirmColor,
                      onTap: () => Navigator.of(context).pop(true),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _DialogMiniButton(
                      label: cancelLabel,
                      background: palette.dialogBackground,
                      foreground: palette.onSurfaceVariant,
                      borderColor: palette.outline,
                      onTap: () => Navigator.of(context).pop(false),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogMiniButton extends StatelessWidget {
  const _DialogMiniButton({
    required this.label,
    required this.background,
    required this.foreground,
    required this.borderColor,
    required this.onTap,
  });

  final String label;
  final Color background;
  final Color foreground;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: Container(
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: borderColor),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: foreground,
            ),
          ),
        ),
      ),
    );
  }
}
