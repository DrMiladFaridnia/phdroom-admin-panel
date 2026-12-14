// lib/app/pages/customer/certificate_template/certificate_details_view.dart
//
// «جزئیات گواهینامه» — Dialog / Modal بسیار بزرگ دسکتاپ، فارسی RTL
// بازسازی Screenshot مرجع 1536×1024:
//   Modal ≈ 1520×1000 | Header 88px | Workspace دو ستونه
//   Sidebar اطلاعات و عملیات (29%) | Certificate Preview (71%)
//   بدون Header/Sidebar/Navbar/Breadcrumb/Footer سایت — فقط خود Modal

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/shared/_host/app/core/helpers/file_download.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/course/models/certificate_models.dart';
import 'package:smart_admin_app/shared/course/services/certificate_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

// ============================================================
// 🧾 حالت «پیش‌نمایش قالب» — ورودی از Certificate Designer
// ============================================================

/// یک عنصر روی بوم پیش‌نمایش — مختصات منطقی Canvas دیزاینر
class CertPreviewItem {
  const CertPreviewItem({
    required this.kind, // text | dynamic_text | image | qr_code
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    this.rotation = 0,
    this.opacity = 1,
    this.text = '',
    this.fieldKey,
    this.imageUrl,
    this.imageB64,
    this.fontSize = 24,
    this.bold = false,
    this.color = const Color(0xFF1F2937),
    this.textAlign = 'center',
  });

  final String kind;
  final double x, y, width, height, rotation, opacity, fontSize;
  final bool bold;
  final Color color;
  final String textAlign;
  final String text;
  final String? fieldKey;
  final String? imageUrl;

  /// base64 تصویر انتخاب‌شدهٔ هنوز-آپلودنشده
  final String? imageB64;
}

/// داده کامل پیش‌نمایش یک قالب (شامل مقادیر نمونه برای فیلدهای پویا)
class CertificateTemplatePreview {
  const CertificateTemplatePreview({
    this.templateId,
    this.title = 'پیش‌نمایش قالب',
    this.canvasWidth = 1032,
    this.canvasHeight = 730,
    this.backgroundUrl,
    this.backgroundB64,
    this.values = const {},
    this.elements = const [],
  });

  final int? templateId;
  final String title;
  final double canvasWidth, canvasHeight;
  final String? backgroundUrl;
  final String? backgroundB64;
  final Map<String, String> values;
  final List<CertPreviewItem> elements;
}

// ============================================================
// 🎨 پالت رنگ — مطابق مشخصات مرجع
// ============================================================

const String _kFont = 'Vazirmatn';

const Color _kWorkspaceBg = Color(0xFFF8FAFD);
const Color _kPreviewBg = Color(0xFFF7F9FC);
const Color _kBorder = Color(0xFFE7EBF1);
const Color _kBorderSoft = Color(0xFFEDF0F4);
const Color _kBorderCtrl = Color(0xFFE2E7EF);

const Color _kNavy = Color(0xFF10264E);
const Color _kTextSecondary = Color(0xFF7C899D);
const Color _kCtrlFg = Color(0xFF162B50);

// رنگ‌های اختصاصی خود گواهینامه
const Color _kCertCream = Color(0xFFFFFDF7);
const Color _kCertNavy = Color(0xFF062C56);
const Color _kCertGold = Color(0xFFB98A2E);
const Color _kCertGoldSoft = Color(0xFFC9A24B);
const Color _kCertGoldLight = Color(0xFFEACB74);

const double _kCertW = 1000;
const double _kCertH = 742;

// ============================================================
// 🚀 ورودی استاندارد — دسکتاپ: KitModal | موبایل: MobileDialogSheet
// ============================================================

Future<void> showCertificateDetailsDialog(
  BuildContext context, {
  int? certificateId,
  CertificateTemplatePreview? preview,
}) {
  final dialog =
      CertificateDetailsDialog(certificateId: certificateId, preview: preview);
  if (DialogKit.isDesktopShell(context)) {
    return DialogKit.show<void>(context, (_) => dialog);
  }
  return showMobileDialog<void>(context, dialog);
}

class CertificateDetailsView extends StatelessWidget {
  const CertificateDetailsView({super.key, this.certificateId});

  final int? certificateId;

  @override
  Widget build(BuildContext context) {
    if (DialogKit.isDesktopShell(context)) {
      return DeclarativeDialogPage(
        dialog: (_) => CertificateDetailsDialog(certificateId: certificateId),
      );
    }
    return MobileDialogOpenerPage(
      dialog: CertificateDetailsDialog(certificateId: certificateId),
    );
  }
}

// ============================================================
// 🪟 CertificateDetailsDialog — بدنه اصلی Modal
// ============================================================

class CertificateDetailsDialog extends StatefulWidget {
  const CertificateDetailsDialog(
      {super.key, this.certificateId, this.preview});

  /// گواهینامه واقعی از API — null یعنی حالت نمایشی (بدون فراخوانی)
  final int? certificateId;

  /// پیش‌نمایش زنده از Designer — اگر داده شود، بومِ طراحی‌شده نمایش
  /// داده می‌شود (به‌جای طرح ثابت نمایشی)
  final CertificateTemplatePreview? preview;

  @override
  State<CertificateDetailsDialog> createState() =>
      _CertificateDetailsDialogState();
}

class _CertificateDetailsDialogState extends State<CertificateDetailsDialog> {
  final GlobalKey _downloadBtnKey = GlobalKey();
  final GlobalKey _zoomMenuKey = GlobalKey();
  final CertificateService _service = CertificateService();

  double _zoom = 1.0;
  bool _revoked = false;
  bool _revokeCardOpen = true;

  CertificateModel? _cert;
  bool _loading = true;
  bool _downloading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    final id = widget.certificateId;
    if (id == null) {
      setState(() => _loading = false);
      return;
    }
    final result = await _service.getCertificate(id);
    if (!mounted) return;
    if (result['success'] == true) {
      final cert = result['data'] as CertificateModel;
      setState(() {
        _cert = cert;
        _revoked = cert.isRevoked;
        _loading = false;
      });
      _loadTemplateName();
    } else {
      setState(() {
        _error = result['error']?.toString() ?? 'خطا در دریافت گواهینامه';
        _loading = false;
      });
    }
  }

  String get _recipientName {
    final c = _cert;
    if (c == null) return '—';
    return (c.studentName?.isNotEmpty == true) ? c.studentName! : '—';
  }

  String get _courseTitle => _cert?.courseTitle ?? '—';
  String get _number => _cert?.certificateNumber ?? 'HG-1403-2587';
  String get _code => _cert?.verificationCode ?? 'A8F3-K9D2-M7H4';

  /// نام قالب استفاده‌شده — از API قالب (snapshot یا request جدا)
  String _templateTitle = '—';

  Future<void> _loadTemplateName() async {
    final tid = _cert?.templateId;
    if (tid == null) return;
    final result = await _service.getTemplateDetail(tid);
    if (!mounted) return;
    if (result['success'] == true) {
      final data = result['data'] as Map<String, dynamic>;
      setState(() =>
          _templateTitle = (data['template'] as CertificateTemplateModel).title);
    }
  }

  String get _issuedDate {
    final dt = _cert?.issuedAt?.toLocal();
    if (dt == null) return '۱۴۰۳/۰۶/۱۵';
    final j = Jalali.fromDateTime(dt);
    return '${_faNumStr('${j.year}')}/${_faNumStr(j.month.toString().padLeft(2, '0'))}/'
        '${_faNumStr(j.day.toString().padLeft(2, '0'))}';
  }

  static String _faNumStr(String s) {
    const digits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    final b = StringBuffer();
    for (final ch in s.split('')) {
      final v = int.tryParse(ch);
      b.write(v == null ? ch : digits[v]);
    }
    return b.toString();
  }

  // ── Close / ESC ──────────────────────────────────────────────

  KeyEventResult _handleRootKey(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      Navigator.of(context).maybePop();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  // ── Zoom ─────────────────────────────────────────────────────

  int get _zoomPercent => (_zoom * 100).round();

  void _applyZoom(double target) {
    final double clamped = target.clamp(0.3, 3.0);
    if ((clamped - _zoom).abs() < 0.005) return;
    setState(() => _zoom = clamped);
  }

  void _zoomStep(int dir) {
    final double step = dir > 0 ? 0.10 : -0.10;
    double target = _zoom + step;
    target = (target * 100).roundToDouble() / 100;
    _applyZoom(target);
  }

  Future<void> _showZoomMenu() async {
    final RenderObject? ro = _zoomMenuKey.currentContext?.findRenderObject();
    if (ro is! RenderBox || !ro.attached) return;
    final OverlayState overlay =
        Overlay.of(context, rootOverlay: true);
    final RenderBox overlayBox =
        overlay.context.findRenderObject() as RenderBox;
    final Rect btnRect =
        ro.localToGlobal(Offset.zero, ancestor: overlayBox) & ro.size;

    const List<double> presets = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];
    final String? picked = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        btnRect.left,
        btnRect.bottom + 6,
        overlayBox.size.width - btnRect.right,
        0,
      ),
      constraints: const BoxConstraints(minWidth: 190),
      color: Colors.white,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      items: presets
          .map(
            (p) => PopupMenuItem<String>(
              value: '$p',
              height: 42,
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  children: [
                    if ((p - _zoom).abs() < 0.02)
                      Icon(Icons.check_rounded,
                          size: 17, color: context.palette.primary500)
                    else
                      const SizedBox(width: 17),
                    const SizedBox(width: 8),
                    Text(
                      '${(p * 100).round()}%',
                      style: const TextStyle(
                        fontFamily: _kFont,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: _kNavy,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
    if (picked == null || !mounted) return;
    _applyZoom(double.parse(picked));
  }

  // ── دانلود تصویر (Dropdown PNG/JPG) ─────────────────────────

  Future<void> _showDownloadMenu() async {
    final RenderObject? ro = _downloadBtnKey.currentContext?.findRenderObject();
    if (ro is! RenderBox || !ro.attached) return;
    final OverlayState overlay = Overlay.of(context, rootOverlay: true);
    final RenderBox overlayBox =
        overlay.context.findRenderObject() as RenderBox;
    final Rect btnRect =
        ro.localToGlobal(Offset.zero, ancestor: overlayBox) & ro.size;

    final String? picked = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        btnRect.right - 210,
        btnRect.bottom + 6,
        overlayBox.size.width - btnRect.right,
        0,
      ),
      constraints: const BoxConstraints(minWidth: 210),
      color: Colors.white,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      items: [
        _formatMenuItem('png', 'PNG', 'کیفیت بالا'),
        _formatMenuItem('jpg', 'JPG', 'حجم کمتر'),
        if (widget.preview?.templateId != null)
          _formatMenuItem(
              'pdf', 'PDF', 'با رندر واقعی بک‌اند'),
      ],
    );
    if (picked == null || !mounted) return;
    if (picked == 'pdf') {
      await _exportTemplatePdf();
      return;
    }
    _showAppToast(
      context,
      message: 'تصویر گواهینامه با فرمت $picked دانلود شد.',
      success: true,
    );
  }

  /// PDF پیش‌نمایش قالب — همان Renderer واقعی صدور (بدون هیچ نوشتن در DB)
  Future<void> _exportTemplatePdf() async {
    final tid = widget.preview?.templateId;
    if (tid == null) return;
    if (_downloading) return;
    setState(() => _downloading = true);
    final result = await _service.previewTemplatePdf(tid);
    if (!mounted) return;
    setState(() => _downloading = false);
    if (result['success'] == true && result['data'] is Uint8List) {
      try {
        final saved = await FileDownload.saveBytes(
          result['data'] as Uint8List,
          'template-$tid-preview.pdf',
          mimeType: 'application/pdf',
        );
        if (!mounted) return;
        if (saved != null) {
          _showAppToast(
            context,
            message: FileDownload.successMessage(saved),
            success: true,
          );
        } else {
          _showAppToast(
            context,
            message: 'ذخیره فایل در پوشه دانلودها ناموفق بود.',
            success: false,
          );
        }
      } catch (_) {
        if (!mounted) return;
        _showAppToast(context,
            message: 'خطا در ذخیره فایل.', success: false);
      }
    } else {
      _showAppToast(
        context,
        message: result['error']?.toString() ??
            'تولید پیش‌نمایش PDF ناموفق بود.',
        success: false,
      );
    }
  }

  Future<void> _downloadCertificate() async {
    final id = widget.certificateId;
    if (id == null) {
      _showAppToast(
        context,
        message: 'فایل واقعی برای این نمایش وجود ندارد.',
        success: false,
      );
      return;
    }
    if (_downloading) return;
    setState(() => _downloading = true);
    final result = await _service.downloadCertificate(id);
    if (!mounted) return;
    setState(() => _downloading = false);
    if (result['success'] == true && result['data'] is Uint8List) {
      try {
        final saved = await FileDownload.saveBytes(
          result['data'] as Uint8List,
          'certificate-$_number.pdf',
          mimeType: 'application/pdf',
        );
        if (!mounted) return;
        if (saved != null) {
          _showAppToast(
            context,
            message: FileDownload.successMessage(saved),
            success: true,
          );
        } else {
          _showAppToast(
            context,
            message: 'ذخیره فایل در پوشه دانلودها ناموفق بود.',
            success: false,
          );
        }
      } catch (_) {
        if (!mounted) return;
        _showAppToast(context,
            message: 'خطا در ذخیره فایل.', success: false);
      }
    } else {
      _showAppToast(
        context,
        message: result['error']?.toString() ??
            'فایل گواهینامه هنوز تولید نشده است.',
        success: false,
      );
    }
  }

  // ── بررسی اعتبار / لغو ───────────────────────────────────────

  Future<void> _verifyFlow() async {
    final code = _cert?.verificationCode;
    if (code == null) {
      _showAppToast(context,
          message: 'کد اعتبارسنجی در دسترس نیست.', success: false);
      return;
    }
    final result = await _service.verifyCertificate(code);
    if (!mounted) return;
    if (result['success'] == true) {
      final data = result['data'] as Map<String, dynamic>;
      final valid = data['valid'] == true;
      _showAppToast(
        context,
        message: valid
            ? 'گواهینامه معتبر است ✓'
            : 'گواهینامه فاقد اعتبار (لغوشده) است',
        success: valid,
      );
    } else {
      _showAppToast(
        context,
        message: result['error']?.toString() ?? 'خطا در اعتبارسنجی',
        success: false,
      );
    }
  }

  Future<void> _revokeFlow() async {
    final id = widget.certificateId;
    if (id == null) {
      setState(() => _revoked = true);
      return;
    }
    final reason = await showDialog<String>(
      context: context,
      useRootNavigator: true,
      barrierColor: const Color(0x5A10264E),
      barrierDismissible: true,
      barrierLabel: 'بستن',
      builder: (_) => const _RevokeConfirmDialog(),
    );
    if (reason == null || !mounted) return;

    final result = await _service.revokeCertificate(id, reason: reason);
    if (!mounted) return;
    if (result['success'] == true) {
      setState(() => _revoked = true);
      _showAppToast(
        context,
        message: 'گواهینامه با موفقیت لغو شد.',
        success: false,
      );
    } else {
      _showAppToast(
        context,
        message: result['error']?.toString() ?? 'خطا در لغو گواهینامه',
        success: false,
      );
    }
  }

  Future<void> _showFullscreen() async {
    await showDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierColor: const Color(0xE6101B33),
      barrierDismissible: true,
      barrierLabel: 'بستن',
      builder: (_) =>
          _FullscreenCertificateView(preview: widget.preview),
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
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Focus(
        autofocus: true,
        onKeyEvent: _handleRootKey,
        child: KitModal(
          title: 'جزئیات گواهینامه',
          subtitle: 'مشاهده اطلاعات و پیش‌نمایش گواهینامه صادر شده',
          headerLeading: const KitLeadingIcon(
            icon: Icons.workspace_premium_rounded,
          ),
          onClose: () => Navigator.of(context).maybePop(),
          width: 1520,
          height: 1000,
          body: _buildWorkspace(),
          footer: Row(
            children: [
              KitSecondaryButton(
                label: _revoked ? 'لغو شده' : 'بررسی اعتبار',
                icon: Icons.verified_user_outlined,
                width: 0,
                height: 46,
                onPressed: _revoked ? null : _verifyFlow,
              ),
              const Spacer(),
              KitSecondaryButton(
                label: 'بستن',
                width: 0,
                height: 46,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(width: 12),
              KitPrimaryButton(
                label: 'دانلود گواهینامه',
                icon: Icons.download_rounded,
                width: 0,
                height: 46,
                onPressed: _downloadCertificate,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── موبایل: MobileDialogSheet ────────────────────────────────

  Widget _buildMobileSheet() {
    return MobileDialogSheet(
      headerIcon: Icons.workspace_premium_rounded,
      title: 'جزئیات گواهینامه',
      subtitle: 'پیش‌نمایش و اطلاعات گواهینامه صادر شده',
      onClose: () => Navigator.of(context).maybePop(),
      children: [
        // ── پیش‌نمایش گواهینامه ──
        MDialogCard(
          padding: const EdgeInsets.all(10),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(MDialogs.innerRadius),
            child: AspectRatio(
              aspectRatio: _kCertW / _kCertH,
              child: FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: _kCertW,
                  height: _kCertH,
                  child: const _CertificateCanvas(),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: MDialogs.blockGap),
        // ── اطلاعات ──
        MDialogCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Column(
            children: [
              MDialogFieldRow(
                icon: Icons.person_outline_rounded,
                label: 'دریافت‌کننده',
                value: _recipientName,
              ),
              MDialogFieldRow(
                icon: Icons.school_outlined,
                label: 'عنوان دوره',
                value: _courseTitle,
              ),
              MDialogFieldRow(
                icon: Icons.tag_rounded,
                label: 'شماره گواهینامه',
                value: _number,
              ),
              MDialogFieldRow(
                icon: Icons.calendar_today_outlined,
                label: 'تاریخ صدور',
                value: _issuedDate,
              ),
              MDialogFieldRow(
                icon: Icons.shield_outlined,
                label: 'کد اعتبارسنجی',
                value: _code,
              ),
              MDialogFieldRow(
                icon: Icons.palette_outlined,
                label: 'قالب استفاده‌شده',
                value: _templateTitle,
                showDivider: false,
              ),
            ],
          ),
        ),
        const SizedBox(height: MDialogs.innerGap),
        MDialogCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Icon(
                _revoked ? Icons.block_rounded : Icons.verified_rounded,
                size: 20,
                color: _revoked ? context.error : context.success,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _revoked
                      ? 'این گواهینامه لغو شده است'
                      : 'این گواهینامه معتبر است',
                  style: MDialogs.text(
                    MDialogs.bodySize,
                    FontWeight.w700,
                    _revoked ? context.error : context.success,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: MDialogs.blockGap),
        MDialogPrimaryButton(
          label: 'دانلود گواهینامه',
          icon: Icons.download_rounded,
          background: context.primary,
          onPressed: _downloadCertificate,
        ),
        const SizedBox(height: MDialogs.innerGap),
        MDialogPrimaryButton(
          label: 'بررسی اعتبار',
          icon: Icons.verified_user_outlined,
          background: MDialogs.sheetBg,
          textColor: MDialogs.navy,
          borderColor: MDialogs.border,
          onPressed: _verifyFlow,
        ),
      ],
    );
  }

  // ── 2. Main Workspace (دو ستونه) ─────────────────────────────

  Widget _buildWorkspace() {
    return Container(
      color: _kWorkspaceBg,
      padding: const EdgeInsets.all(14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bool twoColumns = constraints.maxWidth >= 1100;
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(constraints.maxHeight, 520),
              ),
              child: IntrinsicHeight(
                child: twoColumns
                    ? _buildTwoColumns()
                    : _buildSingleColumn(),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTwoColumns() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(flex: 29, child: _buildSidebar()),
        const SizedBox(width: 18),
        Expanded(flex: 71, child: _buildPreviewPanel()),
      ],
    );
  }

  Widget _buildSingleColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: 620, child: _buildPreviewPanel()),
        const SizedBox(height: 14),
        _buildSidebar(),
      ],
    );
  }

  // ── 3. Sidebar سمت راست ──────────────────────────────────────

  Widget _buildSidebar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildInfoCard(),
        const SizedBox(height: 13),
        _buildActionsCard(),
        const SizedBox(height: 13),
        _buildRevokeCard(),
      ],
    );
  }

  Widget _cardHeader({required IconData icon, required String title}) {
    final palette = context.palette;
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: palette.outlineVariant),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 17, color: palette.primary500),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1.4,
              letterSpacing: 0,
              color: palette.onSurface,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  // ── 3.1 Card «اطلاعات گواهینامه» ─────────────────────────────

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardHeader(
            icon: Icons.description_outlined,
            title: 'اطلاعات گواهینامه',
          ),
          const SizedBox(height: 6),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                _error!,
                style: const TextStyle(
                    fontFamily: _kFont, fontSize: 13, color: _kNavy),
              ),
            )
          else ...[
            _infoRow(
              icon: Icons.person_outline_rounded,
              label: 'نام دریافت‌کننده',
              value: _recipientName,
            ),
            _infoRow(
              icon: Icons.school_outlined,
              label: 'عنوان دوره',
              value: _courseTitle,
            ),
            _infoRow(
              icon: Icons.tag_rounded,
              label: 'شماره گواهینامه',
              value: _number,
              ltr: true,
            ),
            _infoRow(
              icon: Icons.calendar_today_outlined,
              label: 'تاریخ صدور',
              value: _issuedDate,
            ),
            _infoRow(
              icon: Icons.shield_outlined,
              label: 'کد اعتبارسنجی',
              value: _code,
              ltr: true,
            ),
            _infoRow(
              icon: Icons.palette_outlined,
              label: 'قالب استفاده‌شده',
              value: _templateTitle,
            ),
            if (_cert?.revocationReason?.isNotEmpty == true)
              _infoRow(
                icon: Icons.block_outlined,
                label: 'دلیل لغو',
                value: _cert!.revocationReason!,
              ),
            _statusRow(),
          ],
        ],
      ),
    );
  }

  Widget _infoRow({
    required IconData icon,
    required String label,
    required String value,
    bool ltr = false,
  }) {
    return Container(
      height: 48,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _kBorderSoft)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: const Color(0xFF5A6B85)),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              fontFamily: _kFont,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Color(0xFF6B7891),
            ),
          ),
          const Spacer(),
          if (ltr)
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                value,
                style: const TextStyle(
                  fontFamily: _kFont,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1B2F55),
                  letterSpacing: 0.3,
                ),
              ),
            )
          else
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.left,
                style: const TextStyle(
                  fontFamily: _kFont,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1B2F55),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }

  Widget _statusRow() {
    return SizedBox(
      height: 50,
      child: Row(
        children: [
          const Icon(Icons.verified_outlined,
              size: 17, color: Color(0xFF5A6B85)),
          const SizedBox(width: 8),
          const Text(
            'وضعیت',
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Color(0xFF6B7891),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color:
                  _revoked ? context.palette.error : context.palette.success,
            ),
          ),
          const Spacer(),
          _StatusBadge(revoked: _revoked),
        ],
      ),
    );
  }

  // ── 3.2 Card «عملیات» ────────────────────────────────────────

  Widget _buildActionsCard() {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _cardHeader(icon: Icons.settings_outlined, title: 'عملیات'),
          const SizedBox(height: 14),
          KitPrimaryButton(
            label: 'دانلود گواهینامه',
            icon: Icons.download_rounded,
            width: double.infinity,
            height: 52,
            background: palette.success,
            onPressed: _downloadCertificate,
          ),
          const SizedBox(height: 10),
          KitSecondaryButton(
            label: 'بررسی اعتبار',
            icon: Icons.verified_user_outlined,
            width: double.infinity,
            height: 50,
            background: palette.primary50,
            foregroundColor: palette.primary500,
            borderColor: palette.primaryOutline,
            onPressed: _verifyFlow,
          ),
          const SizedBox(height: 10),
          KitSecondaryButton(
            label: 'لغو گواهینامه',
            icon: Icons.block_rounded,
            width: double.infinity,
            height: 50,
            background: palette.errorContainer,
            foregroundColor: palette.error,
            borderColor: palette.error.withValues(alpha: 0.45),
            onPressed: _revoked ? null : _revokeFlow,
          ),
        ],
      ),
    );
  }

  // ── 3.3 Card «اطلاعات لغو گواهینامه» (Collapsible) ───────────

  Widget _buildRevokeCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF9F9),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFF5D5D8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Pressable(
            semanticLabel: 'باز و بسته کردن اطلاعات لغو',
            onTap: () => setState(() => _revokeCardOpen = !_revokeCardOpen),
            cursor: SystemMouseCursors.click,
            builder: (context, {required bool hovered, required bool focused}) {
              return Row(
                children: [
                  Icon(Icons.warning_amber_rounded,
                      size: 20, color: context.palette.error),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'اطلاعات لغو گواهینامه',
                      style: TextStyle(
                        fontFamily: _kFont,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF9E2A34),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  AnimatedRotation(
                    turns: _revokeCardOpen ? 0 : -0.5,
                    duration: const Duration(milliseconds: 180),
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 22,
                      color: Color(0xFFB2606A),
                    ),
                  ),
                ],
              );
            },
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _revokeCardOpen
                ? Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF5F5),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFF4DADD)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _revokeStatusRow(),
                        const SizedBox(height: 12),
                        _revokeInfoRow(
                          icon: Icons.calendar_today_outlined,
                          label: 'تاریخ لغو',
                          value: '۱۴۰۳/۰۷/۲۰',
                        ),
                        const SizedBox(height: 12),
                        _revokeInfoRow(
                          icon: Icons.description_outlined,
                          label: 'دلیل لغو',
                          value: 'درخواست شرکت‌کننده',
                        ),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  Widget _revokeStatusRow() {
    return Row(
      children: [
        const Text(
          'وضعیت',
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: Color(0xFFA14551),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: context.palette.error,
          ),
        ),
        const Spacer(),
        Container(
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFFFE5E8),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.close_rounded, size: 13, color: Color(0xFFD92032)),
              SizedBox(width: 5),
              Text(
                'لغو شده',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFD92032),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _revokeInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: const Color(0xFFC4535E)),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontFamily: _kFont,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: Color(0xFFA14551),
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
            fontFamily: _kFont,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF7A2E36),
          ),
        ),
      ],
    );
  }

  // ── 4. Preview Panel سمت چپ ──────────────────────────────────

  Widget _buildPreviewPanel() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _kPreviewBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildPreviewToolbar(),
          const SizedBox(height: 18),
          Expanded(child: _buildCertificateArea()),
        ],
      ),
    );
  }

  // ── 5. Toolbar بالای Preview ─────────────────────────────────

  Widget _buildPreviewToolbar() {
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          // سمت راست Toolbar: دکمه Dropdown دانلود
          _Pressable(
            key: _downloadBtnKey,
            semanticLabel: 'دانلود تصویر',
            onTap: _showDownloadMenu,
            builder: (context, {required bool hovered, required bool focused}) {
              return Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: hovered
                        ? const Color(0xFFC6D2E2)
                        : const Color(0xFFE0E6EE),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.download_rounded,
                        size: 20, color: Color(0xFF17294B)),
                    SizedBox(width: 8),
                    Text(
                      'دانلود تصویر',
                      style: TextStyle(
                        fontFamily: _kFont,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF17294B),
                      ),
                    ),
                    SizedBox(width: 8),
                    Icon(Icons.keyboard_arrow_down_rounded,
                        size: 20, color: Color(0xFF5A6B85)),
                  ],
                ),
              );
            },
          ),
          const Spacer(),
          // سمت چپ Toolbar: Fullscreen + Zoom Controller
          _Pressable(
            semanticLabel: 'نمایش تمام‌صفحه گواهینامه',
            onTap: _showFullscreen,
            builder: (context, {required bool hovered, required bool focused}) {
              return Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: hovered
                        ? const Color(0xFFC6D2E2)
                        : _kBorderCtrl,
                  ),
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.fullscreen_rounded,
                    size: 24, color: _kCtrlFg),
              );
            },
          ),
          const SizedBox(width: 10),
          _buildZoomController(),
        ],
      ),
    );
  }

  Widget _buildZoomController() {
    return Container(
      width: 205,
      height: 42,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _kBorderCtrl),
      ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            _zoomIconButton(Icons.remove_rounded, () => _zoomStep(-1)),
            _zoomDivider(),
            Expanded(
              child: Center(
                child: Text(
                  '$_zoomPercent%',
                  style: const TextStyle(
                    fontFamily: _kFont,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF17294B),
                  ),
                ),
              ),
            ),
            _zoomDivider(),
            _Pressable(
              key: _zoomMenuKey,
              semanticLabel: 'درصدهای زوم',
              onTap: _showZoomMenu,
              builder: (context, {required bool hovered, required bool focused}) {
                return SizedBox(
                  width: 34,
                  height: 42,
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 19,
                    color: hovered ? _kCtrlFg : const Color(0xFF5A6B85),
                  ),
                );
              },
            ),
            _zoomDivider(),
            _zoomIconButton(Icons.add_rounded, () => _zoomStep(1)),
          ],
        ),
      ),
    );
  }

  Widget _zoomIconButton(IconData icon, VoidCallback onTap) {
    return _Pressable(
      semanticLabel: 'زوم',
      onTap: onTap,
      builder: (context, {required bool hovered, required bool focused}) {
        return SizedBox(
          width: 40,
          height: 42,
          child: Icon(
            icon,
            size: 20,
            color: hovered ? _kCtrlFg : const Color(0xFF2A3C5E),
          ),
        );
      },
    );
  }

  Widget _zoomDivider() {
    return Container(width: 1, height: 22, color: _kBorderCtrl);
  }

  // ── 6. فضای نمایش Certificate ────────────────────────────────

  Widget _buildCertificateArea() {
    final preview = widget.preview;
    if (preview != null) {
      return _buildTemplatePreviewArea(preview);
    }
    const double ratio = _kCertW / _kCertH;
    return ClipRect(
      child: Center(
        child: Transform(
          transform: Matrix4.diagonal3Values(_zoom, _zoom, 1),
          alignment: Alignment.center,
          child: AspectRatio(
            aspectRatio: ratio,
            child: Container(
              decoration: BoxDecoration(
                color: _kCertCream,
                borderRadius: BorderRadius.circular(3),
                border: Border.all(color: const Color(0xFFD9C58A)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0D000000),
                    offset: Offset(0, 2),
                    blurRadius: 5,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: const FittedBox(
                  fit: BoxFit.fill,
                  child: SizedBox(
                    width: _kCertW,
                    height: _kCertH,
                    child: _CertificateCanvas(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// حالت پیش‌نمایش Designer — همان Zoom/Fit با عناصر واقعی قالب
  Widget _buildTemplatePreviewArea(CertificateTemplatePreview preview) {
    final ratio = preview.canvasWidth / preview.canvasHeight;
    return ClipRect(
      child: Center(
        child: Transform(
          transform: Matrix4.diagonal3Values(_zoom, _zoom, 1),
          alignment: Alignment.center,
          child: AspectRatio(
            aspectRatio: ratio,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(3),
                border: Border.all(color: const Color(0xFFD9C58A)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0D000000),
                    offset: Offset(0, 2),
                    blurRadius: 5,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: _TemplatePreviewSurface(preview: preview),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 🖼 _TemplatePreviewSurface — رندر بومِ طراحی‌شده در Designer
// ============================================================

String _faDigits(String s) {
  const fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  final b = StringBuffer();
  for (final r in s.runes) {
    if (r >= 0x30 && r <= 0x39) {
      b.write(fa[r - 0x30]);
    } else {
      b.writeCharCode(r);
    }
  }
  return b.toString();
}

TextDirection _dirOf(String s) {
  for (final r in s.runes) {
    final arabic =
        (r >= 0x0600 && r <= 0x06FF) || (r >= 0xFB50 && r <= 0xFDFF);
    final latin = (r >= 0x41 && r <= 0x5A) || (r >= 0x61 && r <= 0x7A);
    if (arabic) return TextDirection.rtl;
    if (latin) return TextDirection.ltr;
  }
  return TextDirection.rtl;
}

class _TemplatePreviewSurface extends StatelessWidget {
  const _TemplatePreviewSurface({required this.preview});

  final CertificateTemplatePreview preview;

  String _resolve(CertPreviewItem e) {
    if (e.kind == 'dynamic_text') {
      final k = e.fieldKey ?? '';
      return preview.values[k] ?? k;
    }
    var text = e.text;
    text = text.replaceAllMapped(RegExp(r'\{\{\s*([^}]+?)\s*\}\}'), (m) {
      final k = m.group(1)!;
      return preview.values[k] ?? k;
    });
    return text;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, cons) {
        final z = cons.maxWidth / preview.canvasWidth;
        return SizedBox(
          width: cons.maxWidth,
          height: preview.canvasHeight * z,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              // ── Background قالب ──
              Positioned.fill(
                child: ColoredBox(color: const Color(0xFFFDFBF5)),
              ),
              if (preview.backgroundB64 != null &&
                  preview.backgroundB64!.isNotEmpty)
                Positioned.fill(
                  child: Image.memory(
                    base64Decode(preview.backgroundB64!),
                    fit: BoxFit.fill,
                    errorBuilder: (c, e, s) => const SizedBox.shrink(),
                  ),
                )
              else if (preview.backgroundUrl != null &&
                  preview.backgroundUrl!.isNotEmpty)
                Positioned.fill(
                  child: CachedNetImage(
                    MediaUrl.resolve(preview.backgroundUrl) ?? '',
                    fit: BoxFit.fill,
                    cacheWidth:
                        (preview.canvasWidth * 2).round(),
                    errorBuilder: (c, e, s) => const SizedBox.shrink(),
                  ),
                ),
              // ── عناصر چیدمان‌شده ──
              for (final e in preview.elements)
                Positioned(
                  left: e.x * z,
                  top: e.y * z,
                  width: e.width * z,
                  height: e.height * z,
                  child: Transform.rotate(
                    angle: e.rotation * math.pi / 180,
                    alignment: Alignment.center,
                    child: Opacity(
                      opacity: e.opacity.clamp(0.05, 1),
                      child: _element(e, z),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _element(CertPreviewItem e, double z) {
    switch (e.kind) {
      case 'image':
        final Widget img;
        if (e.imageB64 != null && e.imageB64!.isNotEmpty) {
          img = Image.memory(base64Decode(e.imageB64!),
              fit: BoxFit.fill,
              errorBuilder: (c, er, s) => const SizedBox.shrink());
        } else if (e.imageUrl != null && e.imageUrl!.isNotEmpty) {
          img = CachedNetImage(MediaUrl.resolve(e.imageUrl) ?? '',
              fit: BoxFit.fill,
              errorBuilder: (c, er, s) => const SizedBox.shrink());
        } else {
          img = const SizedBox.shrink();
        }
        return img;
      case 'qr_code':
        final data = preview.values['verification_code'];
        return Center(
          child: SizedBox(
            width: math.min(e.width * z, e.height * z),
            height: math.min(e.width * z, e.height * z),
            child: QrImageView(
              data: data == null || data.isEmpty
                  ? 'https://example.org/course/certificates/verify/SAMPLE/'
                  : 'https://example.org/course/certificates/'
                      'verify/$data/',
              version: QrVersions.auto,
              size: math.min(e.width * z, e.height * z),
              backgroundColor: Colors.white,
            ),
          ),
        );
      default:
        final resolved = _faDigits(_resolve(e));
        final align = switch (e.textAlign) {
          'right' => TextAlign.right,
          'left' => TextAlign.left,
          _ => TextAlign.center,
        };
        return Align(
          alignment: Alignment.center,
          child: SizedBox(
            width: double.infinity,
            child: Text(
              resolved,
              textAlign: align,
              softWrap: true,
              textDirection: _dirOf(resolved),
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: e.fontSize * z,
                color: e.color,
                fontWeight: e.bold ? FontWeight.w700 : FontWeight.w400,
                height: 1.4,
              ),
            ),
          ),
        );
    }
  }
}

// ============================================================
// 🎓 _CertificateCanvas — خود گواهینامه (بوم ثابت 1000×742)
// ============================================================

class _CertificateCanvas extends StatelessWidget {
  const _CertificateCanvas();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // حاشیه طلایی چندلایه + گوشه‌های سرمه‌ای/طلایی + اسلیمی محو
        const Positioned.fill(
          child: CustomPaint(painter: _CertificateFramePainter()),
        ),
        // بالای سمت راست: سه خط متن + خط عمودی طلایی
        Positioned(
          top: 58,
          right: 60,
          child: Row(
            children: [
              Container(width: 3, height: 66, color: _kCertGoldSoft),
              const SizedBox(width: 10),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CertText('آموزش', 15, FontWeight.w600, Color(0xFF16355E)),
                  SizedBox(height: 5),
                  _CertText('توانمندسازی', 15, FontWeight.w600,
                      Color(0xFF16355E)),
                  SizedBox(height: 5),
                  _CertText(
                      'آینده روشن‌تر', 15, FontWeight.w600, Color(0xFF16355E)),
                ],
              ),
            ],
          ),
        ),
        // لوگوی موسسه (کمی سمت چپ مرکز)
        const Positioned(
          top: 40,
          left: 300,
          width: 320,
          child: Column(
            children: [
              SizedBox(
                width: 130,
                height: 48,
                child: CustomPaint(painter: _LogoTrioPainter()),
              ),
              SizedBox(height: 6),
              _CertText('موسسه جانا گستر', 27, FontWeight.w800,
                  Color(0xFF0F2C55)),
              SizedBox(height: 2),
              _CertText(
                  'همراهی برای آینده‌ای بهتر', 14.5, FontWeight.w400,
                  Color(0xFF87919F)),
            ],
          ),
        ),
        // جریان مرکزی: عنوان، نام، دوره
        Positioned(
          top: 186,
          left: 80,
          right: 80,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _CertText(
                  'گواهینامه پایان دوره', 52, FontWeight.w800, Color(0xFFA97823),
                  height: 1.1),
              SizedBox(height: 8),
              _CertText(
                  'بدین وسیله گواهی می‌شود که', 22.5, FontWeight.w500,
                  Color(0xFF14406E)),
              SizedBox(height: 12),
              _CertText('علی محمدی', 44, FontWeight.w800, Color(0xFF0B2450)),
              SizedBox(height: 10),
              SizedBox(
                width: 350,
                height: 16,
                child: CustomPaint(painter: _GoldDividerPainter()),
              ),
              SizedBox(height: 12),
              _CertText('با موفقیت دوره آموزشی', 19, FontWeight.w500,
                  Color(0xFF1A4677)),
              SizedBox(height: 8),
              CustomPaint(
                foregroundPainter: _CornerTicksPainter(),
                child: Container(
                  width: 560,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFDF7),
                    borderRadius: BorderRadius.circular(2),
                    border: Border.all(
                        color: Color(0xFFDCC183), width: 1.2),
                  ),
                  alignment: Alignment.center,
                  child: const _CertText('هوش مصنوعی در کسب‌وکار', 26.5,
                      FontWeight.w800, Color(0xFF0E2A55)),
                ),
              ),
              SizedBox(height: 10),
              _CertText(
                'را گذرانده و کلیه الزامات این دوره را با موفقیت به پایان رسانده است.',
                16.5,
                FontWeight.w400,
                Color(0xFF24395A),
              ),
            ],
          ),
        ),
        // پایین: امضا / QR (چپ) ، مهر مرکزی ، اطلاعات صدور (راست)
        Positioned(
          left: 60,
          bottom: 92,
          width: 250,
          child: Column(
            children: const [
              SizedBox(
                width: 190,
                height: 50,
                child: CustomPaint(painter: _SignaturePainter()),
              ),
              SizedBox(height: 6),
              _CertText('دکتر رضا کیانی', 19, FontWeight.w700,
                  Color(0xFF10264E)),
              SizedBox(height: 2),
              _CertText('مدیرعامل', 14.5, FontWeight.w500,
                  Color(0xFF465876)),
              SizedBox(height: 2),
              _CertText('موسسه جانا گستر', 13.5, FontWeight.w400,
                  Color(0xFF7C899D)),
            ],
          ),
        ),
        Positioned(
          left: 56,
          bottom: 18,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CertText('برای بررسی اعتبار گواهینامه', 12,
                      FontWeight.w600, Color(0xFF40536F)),
                  SizedBox(height: 3),
                  _CertText('کد را اسکن کنید', 12, FontWeight.w600,
                      Color(0xFF40536F)),
                ],
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 66,
                height: 66,
                child: CustomPaint(painter: _QrPainter()),
              ),
            ],
          ),
        ),
        const Positioned(
          left: 385,
          bottom: 4,
          width: 230,
          height: 180,
          child: CustomPaint(painter: _MedalPainter()),
        ),
        const Positioned(
          right: 170,
          bottom: 84,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _CertText('تاریخ صدور: ۱۴۰۳/۰۶/۱۵', 15, FontWeight.w600,
                  Color(0xFF14325A)),
              SizedBox(height: 8),
              _CertIssueNumberRow(),
            ],
          ),
        ),
      ],
    );
  }
}

class _CertIssueNumberRow extends StatelessWidget {
  const _CertIssueNumberRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: const [
        _CertText('شماره گواهینامه: ', 15, FontWeight.w600,
            Color(0xFF14325A)),
        Directionality(
          textDirection: TextDirection.ltr,
          child: _CertText(
              'HG-1403-2587', 15, FontWeight.w600, Color(0xFF14325A)),
        ),
      ],
    );
  }
}

class _CertText extends StatelessWidget {
  const _CertText(
    this.text,
    this.size,
    this.weight,
    this.color, {
    this.height = 1.25,
  });

  final String text;
  final double size;
  final FontWeight weight;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: _kFont,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      ),
    );
  }
}

// ============================================================
// 🖌 Painter ها — حاشیه، مهر، امضا، QR، لوگو و Divider
// ============================================================

class _CertificateFramePainter extends CustomPainter {
  const _CertificateFramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // پس‌زمینه ivory
    canvas.drawRect(Offset.zero & size, Paint()..color = _kCertCream);

    // اسلیمی خیلی کم‌رنگ گوشه بالا-راست و پایین-چپ
    _drawArabesque(canvas, Offset(w, 0), math.pi / 2);
    _drawArabesque(canvas, Offset(0, h), -math.pi / 2);

    // ترکیب موجی سرمه‌ای + طلایی (بالا-چپ و قرینه پایین-راست)
    _drawCornerWave(canvas);
    canvas.save();
    canvas.translate(w, h);
    canvas.rotate(math.pi);
    _drawCornerWave(canvas);
    canvas.restore();

    // کادر طلایی بیرونی و داخلی
    final Rect outer =
        Rect.fromLTWH(18, 18, w - 36, h - 36);
    final Rect inner =
        Rect.fromLTWH(28, 28, w - 56, h - 56);
    canvas.drawRect(
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = _kCertGold,
    );
    canvas.drawRect(
      inner,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = _kCertGoldSoft.withValues(alpha: 0.9),
    );

    // Ornament لوزی در چهار گوشه کادر داخلی
    final gold = Paint()..color = _kCertGold;
    for (final Offset c in [
      const Offset(28, 28),
      Offset(w - 28, 28),
      Offset(28, h - 28),
      Offset(w - 28, h - 28),
    ]) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(math.pi / 4);
      canvas.drawRect(
        const Rect.fromLTWH(-4.5, -4.5, 9, 9),
        gold,
      );
      canvas.restore();
    }

    // نقاط تزئینی طلایی کم‌رنگ وسط هر ضلع
    final dot = Paint()
      ..color = _kCertGoldSoft.withValues(alpha: 0.45);
    for (final Offset p in [
      Offset(w / 2, 28),
      Offset(w / 2, h - 28),
      Offset(28, h / 2),
      Offset(w - 28, h / 2),
    ]) {
      canvas.drawCircle(p, 2.4, dot);
    }
  }

  void _drawArabesque(Canvas canvas, Offset corner, double startAngle) {
    canvas.save();
    canvas.translate(corner.dx, corner.dy);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = _kCertGoldSoft.withValues(alpha: 0.16);
    for (final double r in const [46, 34, 22]) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: r),
        startAngle,
        math.pi / 2,
        false,
        paint,
      );
      canvas.drawCircle(
        Offset(r * 0.72 * math.cos(startAngle + math.pi / 4),
            r * 0.72 * math.sin(startAngle + math.pi / 4)),
        2,
        paint,
      );
    }
    canvas.restore();
  }

  void _drawCornerWave(Canvas canvas) {
    final navy = Paint()..color = _kCertNavy;
    final Path wedge = Path()
      ..moveTo(0, 0)
      ..lineTo(0, 206)
      ..cubicTo(52, 194, 98, 166, 132, 122)
      ..cubicTo(166, 78, 176, 36, 194, 0)
      ..close();
    canvas.drawPath(wedge, navy);

    // Ribbon طلایی درخشان مورب
    final Path ribbon = Path()
      ..moveTo(-8, 148)
      ..cubicTo(58, 148, 118, 94, 148, 44)
      ..cubicTo(166, 14, 184, 0, 206, -8);
    canvas.drawPath(
      ribbon,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 13
        ..color = _kCertGoldSoft,
    );
    canvas.drawPath(
      ribbon,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = _kCertGoldLight,
    );

    // نقوش floral طلایی کم‌رنگ روی سرمه‌ای
    final floral = Paint()
      ..color = const Color(0xFFD9B15C).withValues(alpha: 0.55);
    for (final Offset p in const [
      Offset(38, 152),
      Offset(78, 150),
      Offset(118, 118),
      Offset(146, 66),
      Offset(56, 188),
      Offset(14, 100),
    ]) {
      canvas.drawCircle(p, 4.2, floral);
    }
    for (final Offset p in const [
      Offset(96, 160),
      Offset(140, 96),
    ]) {
      canvas.drawCircle(p, 2.2, Paint()..color = _kCertGoldLight);
    }
  }

  @override
  bool shouldRepaint(covariant _CertificateFramePainter oldDelegate) => false;
}

class _GoldDividerPainter extends CustomPainter {
  const _GoldDividerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double midY = size.height / 2;
    final double cx = size.width / 2;
    final line = Paint()
      ..color = _kCertGoldSoft
      ..strokeWidth = 1.3;
    canvas.drawLine(Offset(4, midY), Offset(cx - 16, midY), line);
    canvas.drawLine(Offset(cx + 16, midY), Offset(size.width - 4, midY), line);

    // لوزی مرکزی
    final diamond = Paint()..color = _kCertGold;
    final Path d = Path()
      ..moveTo(cx, midY - 7)
      ..lineTo(cx + 6, midY)
      ..lineTo(cx, midY + 7)
      ..lineTo(cx - 6, midY)
      ..close();
    canvas.drawPath(d, diamond);
    canvas.drawCircle(Offset(cx, midY), 1.6, Paint()..color = _kCertCream);

    // Ornament کوچک دو طرف
    final dot = Paint()..color = _kCertGold;
    canvas.drawCircle(Offset(cx - 22, midY), 1.8, dot);
    canvas.drawCircle(Offset(cx + 22, midY), 1.8, dot);
  }

  @override
  bool shouldRepaint(covariant _GoldDividerPainter oldDelegate) => false;
}

class _CornerTicksPainter extends CustomPainter {
  const _CornerTicksPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = _kCertGoldSoft;
    const double len = 11;
    final Path p = Path()
      ..moveTo(0, len)
      ..lineTo(0, 0)
      ..lineTo(len, 0)
      ..moveTo(size.width - len, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, len)
      ..moveTo(size.width, size.height - len)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width - len, size.height)
      ..moveTo(len, size.height)
      ..lineTo(0, size.height)
      ..lineTo(0, size.height - len);
    canvas.drawPath(p, paint);
  }

  @override
  bool shouldRepaint(covariant _CornerTicksPainter oldDelegate) => false;
}

class _LogoTrioPainter extends CustomPainter {
  const _LogoTrioPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double cx = size.width / 2;
    final double cy = size.height / 2 + 4;
    final whiteRing = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = _kCertCream;
    final circle = Paint();

    void person(double dx, double dy, Color color) {
      final Offset o = Offset(cx + dx, cy + dy);
      canvas.drawCircle(o, 14, circle..color = color);
      canvas.drawCircle(o, 14, whiteRing);
    }

    person(-24, 4, const Color(0xFFC9962E));
    person(24, 4, const Color(0xFF2FA36B));
    person(0, -4, const Color(0xFF1E7FA8));
  }

  @override
  bool shouldRepaint(covariant _LogoTrioPainter oldDelegate) => false;
}

class _MedalPainter extends CustomPainter {
  const _MedalPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double cx = size.width / 2;
    final double cy = size.height / 2 + 4;
    const double r = 58;

    // سایه خیلی ملایم
    canvas.drawCircle(
      Offset(cx, cy + 4),
      r + 6,
      Paint()
        ..color = const Color(0x14000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );

    // شاخه‌های Laurel طلایی دو طرف
    _drawLaurel(canvas, cx, cy, left: true);
    _drawLaurel(canvas, cx, cy, left: false);

    // مهر دندانه‌دار
    final gold = Paint()..color = _kCertGoldSoft;
    for (int i = 0; i < 24; i++) {
      final double a = i * math.pi / 12;
      canvas.drawCircle(
        Offset(cx + (r - 1) * math.cos(a), cy + (r - 1) * math.sin(a)),
        6.2,
        gold,
      );
    }
    canvas.drawCircle(Offset(cx, cy), r, gold);

    // حلقه‌ها
    canvas.drawCircle(
      Offset(cx, cy),
      r - 8,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFFF2E2B4),
    );
    canvas.drawCircle(
      Offset(cx, cy),
      r - 13,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFFD9B15C).withValues(alpha: 0.85),
    );

    // داخل: پس‌زمینه روشن + لوگوی سازمان (سه فرم انسانی)
    canvas.drawCircle(Offset(cx, cy), r - 20, Paint()..color = const Color(0xFFFCF6E3));
    final white = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = Colors.white;
    final mini = Paint();
    void miniPerson(double dx, double dy, Color color) {
      final Offset o = Offset(cx + dx, cy + dy);
      canvas.drawCircle(o, 8.5, mini..color = color);
      canvas.drawCircle(o, 8.5, white);
    }

    miniPerson(-10, 5, const Color(0xFFC9962E));
    miniPerson(10, 5, const Color(0xFF2FA36B));
    miniPerson(0, -6, const Color(0xFF1E7FA8));

    // لوزی کوچک بالای مهر
    canvas.save();
    canvas.translate(cx, cy - r - 13);
    canvas.rotate(math.pi / 4);
    canvas.drawRect(
      const Rect.fromLTWH(-5, -5, 10, 10),
      Paint()..color = _kCertGold,
    );
    canvas.restore();
  }

  void _drawLaurel(Canvas canvas, double cx, double cy, {required bool left}) {
    final leaf = Paint()..color = _kCertGoldSoft;
    const double radius = 78;

    final double start = left ? 112 : 12;
    final double end = left ? 168 : 68;
    final Rect arcRect = Rect.fromCircle(center: Offset(cx, cy), radius: radius);
    canvas.drawArc(
      arcRect,
      _rad(math.min(start, end)),
      _rad((end - start).abs()),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = _kCertGoldSoft,
    );

    for (int i = 0; i <= 4; i++) {
      final double t = i / 4;
      final double deg = start + (end - start) * t;
      final double a = _rad(deg);
      final Offset p =
          Offset(cx + radius * math.cos(a), cy + radius * math.sin(a));
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(a + math.pi / 2);
      canvas.drawOval(
        const Rect.fromLTWH(-3, -14, 6, 14),
        leaf,
      );
      canvas.restore();
    }
  }

  double _rad(double deg) => deg * math.pi / 180;

  @override
  bool shouldRepaint(covariant _MedalPainter oldDelegate) => false;
}

class _SignaturePainter extends CustomPainter {
  const _SignaturePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF1D3F7A);

    final Path p = Path()
      ..moveTo(14, size.height * 0.72)
      ..cubicTo(30, size.height * 0.1, 52, size.height * 0.14, 58,
          size.height * 0.48)
      ..cubicTo(64, size.height * 0.82, 40, size.height * 0.9, 44,
          size.height * 0.55)
      ..cubicTo(48, size.height * 0.18, 78, size.height * 0.08, 92,
          size.height * 0.38)
      ..cubicTo(104, size.height * 0.64, 96, size.height * 0.86, 112,
          size.height * 0.7)
      ..cubicTo(124, size.height * 0.58, 128, size.height * 0.32, 142,
          size.height * 0.44)
      ..cubicTo(154, size.height * 0.56, 158, size.height * 0.74, 176,
          size.height * 0.55);
    canvas.drawPath(p, paint);

    canvas.drawLine(
      Offset(8, size.height * 0.9),
      Offset(size.width - 14, size.height * 0.78),
      paint..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) => false;
}

class _QrPainter extends CustomPainter {
  const _QrPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const int modules = 21;
    const double quiet = 4;
    final double cell = (size.width - quiet * 2) / modules;

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.white,
    );

    final black = Paint()..color = const Color(0xFF111827);
    final white = Paint()..color = Colors.white;
    final rnd = math.Random(1397);

    bool inFinder(int x, int y) =>
        (x < 8 && y < 8) || (x > modules - 9 && y < 8) || (x < 8 && y > modules - 9);

    void cellRect(int x, int y, [Paint? paint]) {
      canvas.drawRect(
        Rect.fromLTWH(
          quiet + x * cell,
          quiet + y * cell,
          cell + 0.4,
          cell + 0.4,
        ),
        paint ?? black,
      );
    }

    void finder(int ox, int oy) {
      for (int x = 0; x < 7; x++) {
        for (int y = 0; y < 7; y++) {
          final bool edge = x == 0 || x == 6 || y == 0 || y == 6;
          final bool core = x >= 2 && x <= 4 && y >= 2 && y <= 4;
          cellRect(ox + x, oy + y, (edge || core) ? black : white);
        }
      }
    }

    for (int x = 0; x < modules; x++) {
      for (int y = 0; y < modules; y++) {
        if (inFinder(x, y)) continue;
        if (x == 6 || y == 6) {
          if ((x + y) % 2 == 0) cellRect(x, y);
          continue;
        }
        if (rnd.nextDouble() < 0.44) cellRect(x, y);
      }
    }

    finder(0, 0);
    finder(modules - 7, 0);
    finder(0, modules - 7);
  }

  @override
  bool shouldRepaint(covariant _QrPainter oldDelegate) => false;
}

// ============================================================
// 🧩 ویجت‌های کمکی
// ============================================================

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.revoked});

  final bool revoked;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 13),
      decoration: BoxDecoration(
        color: revoked ? palette.errorContainer : palette.successContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            revoked ? Icons.close_rounded : Icons.check_rounded,
            size: 14,
            color: revoked ? palette.error : palette.success,
          ),
          const SizedBox(width: 6),
          Text(
            revoked ? 'لغو شده' : 'معتبر',
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: revoked ? palette.error : palette.success,
            ),
          ),
        ],
      ),
    );
  }
}

PopupMenuItem<String> _formatMenuItem(String value, String title, String subtitle) {
  return PopupMenuItem<String>(
    value: value,
    height: 46,
    child: Row(
      children: [
        const Icon(Icons.image_outlined, size: 18, color: Color(0xFF5A6B85)),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontFamily: _kFont,
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
            color: _kNavy,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          subtitle,
          style: const TextStyle(
            fontFamily: _kFont,
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: _kTextSecondary,
          ),
        ),
      ],
    ),
  );
}

/// دکمه/عنصر قابل کلیک با Hover و Focus یکدست
class _Pressable extends StatefulWidget {
  const _Pressable({
    super.key,
    required this.builder,
    this.onTap,
    this.semanticLabel,
    this.cursor = SystemMouseCursors.click,
  });

  final Widget Function(
    BuildContext context, {
    required bool hovered,
    required bool focused,
  }) builder;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final MouseCursor cursor;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  final FocusNode _focusNode = FocusNode();
  bool _hovered = false;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (widget.onTap == null) return KeyEventResult.ignored;
    if (event is KeyDownEvent &&
        (event.logicalKey == LogicalKeyboardKey.enter ||
            event.logicalKey == LogicalKeyboardKey.space)) {
      widget.onTap!();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focusNode,
      onKeyEvent: _onKey,
      child: MouseRegion(
        cursor: widget.cursor,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedBuilder(
            animation: _focusNode,
            builder: (context, _) {
              final bool focused = _focusNode.hasFocus;
              final Widget child = widget.builder(
                context,
                hovered: _hovered,
                focused: focused,
              );
              final Widget wrapped = focused
                  ? DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x241473D2),
                            blurRadius: 0,
                            spreadRadius: 3,
                          ),
                        ],
                      ),
                      child: child,
                    )
                  : child;
              if (widget.semanticLabel == null) return wrapped;
              return Semantics(
                button: true,
                label: widget.semanticLabel,
                child: wrapped,
              );
            },
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 🖥 Fullscreen Certificate
// ============================================================

class _FullscreenCertificateView extends StatelessWidget {
  const _FullscreenCertificateView({this.preview});

  final CertificateTemplatePreview? preview;

  @override
  Widget build(BuildContext context) {
    final p = preview;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xF00D1830),
        body: Focus(
          autofocus: true,
          onKeyEvent: (node, event) {
            if (event is KeyDownEvent &&
                event.logicalKey == LogicalKeyboardKey.escape) {
              Navigator.of(context).maybePop();
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: Stack(
            children: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final ratio = p != null
                          ? p.canvasWidth / p.canvasHeight
                          : _kCertW / _kCertH;
                      final double w = math.min(
                        constraints.maxWidth,
                        constraints.maxHeight * ratio,
                      );
                      return Container(
                        width: w,
                        height: w / ratio,
                        decoration: BoxDecoration(
                          color: p != null
                              ? Colors.white
                              : _kCertCream,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: const Color(0xFFD9C58A)),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x55000000),
                              offset: Offset(0, 14),
                              blurRadius: 44,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: p != null
                              ? _TemplatePreviewSurface(preview: p)
                              : const FittedBox(
                                  fit: BoxFit.fill,
                                  child: SizedBox(
                                    width: _kCertW,
                                    height: _kCertH,
                                    child: _CertificateCanvas(),
                                  ),
                                ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              Positioned(
                top: 20,
                left: 20,
                child: _Pressable(
                  semanticLabel: 'بستن نمایش تمام‌صفحه',
                  onTap: () => Navigator.of(context).maybePop(),
                  builder:
                      (context, {required bool hovered, required bool focused}) {
                    return Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: hovered
                            ? Colors.white24
                            : Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(Icons.close_rounded,
                          size: 24, color: Colors.white),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ✅ دیالوگ «بررسی اعتبار» — Verification Flow
// ============================================================

class _VerificationDialog extends StatefulWidget {
  const _VerificationDialog();

  @override
  State<_VerificationDialog> createState() => _VerificationDialogState();
}

class _VerificationDialogState extends State<_VerificationDialog> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _loading = false);
    });
  }

  Widget _resultRow(String label, Widget value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: _kFont,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Color(0xFF6B7891),
            ),
          ),
          const Spacer(),
          value,
        ],
      ),
    );
  }

  Widget _valueText(String text, {bool ltr = false}) {
    final Widget t = Text(
      text,
      style: const TextStyle(
        fontFamily: _kFont,
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: Color(0xFF1B2F55),
      ),
    );
    return ltr ? Directionality(textDirection: TextDirection.ltr, child: t) : t;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: palette.dialogBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: Container(
          width: 430,
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: palette.successContainer,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: _loading
                      ? SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.6,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              palette.success,
                            ),
                          ),
                        )
                      : Icon(Icons.verified_rounded,
                          size: 32, color: palette.success),
                ),
              ),
              const SizedBox(height: 14),
              Center(
                child: Text(
                  'بررسی اعتبار گواهینامه',
                  style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: palette.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: Text(
                  _loading
                      ? 'در حال استعلام از سامانه اعتبارسنجی...'
                      : 'گواهینامه معتبر است و اصالت آن تایید شد.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: _loading
                        ? palette.onSurfaceVariant
                        : palette.success,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (!_loading)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: palette.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: palette.outlineVariant),
                  ),
                  child: Column(
                    children: [
                      _resultRow('شماره گواهینامه',
                          _valueText('HG-1403-2587', ltr: true)),
                      Divider(color: palette.divider, height: 1),
                      _resultRow('کد اعتبارسنجی',
                          _valueText('A8F3-K9D2-M7H4', ltr: true)),
                      Divider(color: palette.divider, height: 1),
                      _resultRow('تاریخ صدور', _valueText('۱۴۰۳/۰۶/۱۵')),
                      Divider(color: palette.divider, height: 1),
                      _resultRow('وضعیت', const _StatusBadge(revoked: false)),
                    ],
                  ),
                ),
              const SizedBox(height: 18),
              KitSecondaryButton(
                label: 'بستن',
                width: double.infinity,
                height: 46,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ⛔ دیالوگ تایید «لغو گواهینامه» — Danger Confirmation
// ============================================================

class _RevokeConfirmDialog extends StatefulWidget {
  const _RevokeConfirmDialog();

  @override
  State<_RevokeConfirmDialog> createState() => _RevokeConfirmDialogState();
}

class _RevokeConfirmDialogState extends State<_RevokeConfirmDialog> {
  final TextEditingController _reasonCtrl = TextEditingController();
  bool _reasonError = false;

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  void _confirm() {
    final reason = _reasonCtrl.text.trim();
    if (reason.length < 3) {
      setState(() => _reasonError = true);
      return;
    }
    Navigator.of(context).pop(reason);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: palette.dialogBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: Container(
          width: 430,
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: palette.errorContainer,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(Icons.block_rounded,
                      size: 30, color: palette.error),
                ),
              ),
              const SizedBox(height: 14),
              Center(
                child: Text(
                  'لغو گواهینامه',
                  style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: palette.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'آیا از لغو این گواهینامه مطمئن هستید؟ پس از لغو، اعتبار گواهینامه به‌صورت کامل از بین می‌رود و این عمل قابل بازگشت نیست.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: palette.onSurfaceVariant,
                  height: 1.8,
                ),
              ),
              const SizedBox(height: 16),
              // ── دلیل لغو (الزامی — به API ارسال می‌شود) ──
              Container(
                decoration: BoxDecoration(
                  border: Border.all(
                      color: _reasonError
                          ? palette.error
                          : palette.outlineVariant),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: TextField(
                  controller: _reasonCtrl,
                  maxLines: 2,
                  style: TextStyle(
                      fontFamily: _kFont,
                      fontSize: 13.5,
                      color: palette.onSurface),
                  onChanged: (_) {
                    if (_reasonError) setState(() => _reasonError = false);
                  },
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    hintText: 'دلیل لغو را بنویسید…',
                    hintStyle: TextStyle(
                        fontFamily: _kFont,
                        fontSize: 13,
                        color: palette.onSurfaceVariant),
                    border: InputBorder.none,
                  ),
                ),
              ),
              if (_reasonError) ...[
                const SizedBox(height: 6),
                Text(
                  'ذکر دلیل لغو الزامی است (حداقل ۳ کاراکتر).',
                  style: TextStyle(
                      fontFamily: _kFont,
                      fontSize: 11.5,
                      color: palette.error),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: KitSecondaryButton(
                      label: 'انصراف',
                      width: double.infinity,
                      height: 46,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: KitPrimaryButton(
                      label: 'لغو گواهینامه',
                      width: double.infinity,
                      height: 46,
                      fontSize: 14.5,
                      background: palette.error,
                      onPressed: _confirm,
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

// ============================================================
// 🔔 Toast (سبز / قرمز) — روی rootOverlay
// ============================================================

void _showAppToast(
  BuildContext context, {
  required String message,
  required bool success,
}) {
  final OverlayState? overlay = Overlay.maybeOf(context, rootOverlay: true);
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
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _visible = true);
    });
    Future<void>.delayed(const Duration(milliseconds: 2400), _dismiss);
  }

  void _dismiss() {
    if (!mounted) return;
    setState(() => _visible = false);
    Future<void>.delayed(const Duration(milliseconds: 260), widget.onDismiss);
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 42,
      left: 0,
      right: 0,
      child: Center(
        child: AnimatedSlide(
          offset: _visible ? Offset.zero : const Offset(0, 0.6),
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: _visible ? 1 : 0,
            duration: const Duration(milliseconds: 220),
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                decoration: BoxDecoration(
                  color: widget.success
                      ? context.palette.success
                      : context.palette.error,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x3310264E),
                      offset: Offset(0, 8),
                      blurRadius: 22,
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
                      size: 19,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 9),
                    Flexible(
                      child: Text(
                        widget.message,
                        style: const TextStyle(
                          fontFamily: _kFont,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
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
