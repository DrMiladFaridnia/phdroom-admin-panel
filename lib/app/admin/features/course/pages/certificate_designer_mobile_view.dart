// lib/app/pages/customer/certificate_designer_mobile_view.dart
//
// SCREEN 01 (موبایل) — «ویرایش قالب گواهینامه دوره»
//
// نسخهٔ موبایلِ ویرایشگر قالب گواهینامه — کاملاً متصل به بک‌اند
// از طریق همان CertDesignerController ای که ویوی دسکتاپ استفاده می‌کند
// (certificate_designer_view.dart). یعنی دقیقاً همان مسیر لود/ذخیره:
//   - loadFromApi() → GET certificate-templates/{id}/ (متادیتا + fields + elements)
//   - save()        → PATCH متادیتا + PUT layout (Bulk) + Conflict Handling
// هیچ دادهٔ فیکی وجود ندارد: تمام متن‌ها، فیلدها، موقعیت و استایل عناصر
// از سرور می‌آیند و در سرور ذخیره می‌شوند.
//
// صفحه داخل MobilePageScaffold قرار می‌گیرد تا هدر استاندارد، فاصله ۱۶
// پیکسلی از چپ/راست و منوی پایین مشتری حفظ شود و رنگ‌ها از تم پویای
// اپ (context.*) بیایند.

import 'dart:convert';
import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/mobile_page_scaffold/mobile_page_scaffold.dart';
import 'package:smart_admin_app/app/admin/features/course/pages/certificate_designer_view.dart';

const String _kFont = 'Vazirmatn';

// ── پالتِ خودِ گواهینامه (محتوا — ثابت) ──────────────────────────────
const Color _kPaper = Color(0xFFFDFBF3); // عاجی/کرم
const Color _kGold = Color(0xFFB78B33);

class CertificateDesignerMobileView extends StatefulWidget {
  const CertificateDesignerMobileView({super.key, this.templateId});

  /// قالبی که از صفحه لیست باز شده — برای بارگذاری Layout از API
  /// (دقیقاً مثل CertificateDesignerView دسکتاپ)
  final int? templateId;

  @override
  State<CertificateDesignerMobileView> createState() =>
      _CertificateDesignerMobileViewState();
}

class _CertificateDesignerMobileViewState
    extends State<CertificateDesignerMobileView> {
  late final CertDesignerController _c =
      CertDesignerController(templateId: widget.templateId);

  bool _loading = false;
  int _tool = 0; // 0 متن | 1 جابه‌جایی | 2 تصویر/QR | 3 پس‌زمینه | 4 اطلاعات خودکار
  int _guideStep = 0;
  String? _lastAutoToolId; // برای سوئیچ خودکار ابزار هنگام انتخاب جدید

  /// نوار بالای صفحه جمع است تا بوم بزرگ‌تر دیده شود؛ با فلش باز می‌شود.
  bool _topExpanded = false;

  /// شیت پایین ابزارها — جمع = فقط نوار ابزار؛ با کشیدن به بالا باز می‌شود.
  bool _sheetExpanded = false;

  /// زوم پینچ روی بوم موبایل (InteractiveViewer)
  final TransformationController _canvasTransform = TransformationController();
  double _canvasZoom = 1.0;

  final TextEditingController _textCtrl = TextEditingController();
  String? _trackedId; // عنصری که TextEditingController با هم sync است

  static const List<int> _kSizes = [14, 16, 18, 20, 22, 24, 28, 32, 36, 40, 48];
  static const _guideLabels = <(String, String)>[
    ('قالب', 'نام و ظاهر کلی'),
    ('متن‌ها', 'ویرایش نوشته‌ها'),
    ('تصاویر', 'لوگو و کد QR'),
    ('ظاهر', 'پس‌زمینه و چیدمان'),
    ('پیش‌نمایش', 'دیدن نتیجه'),
    ('ذخیره', 'ثبت تغییرات'),
  ];

  @override
  void initState() {
    super.initState();
    _canvasTransform.addListener(_onCanvasTransformChanged);
    // بازسازی دقیقاً مثل دسکتاپ: هر تغییر در کنترلر → rebuild
    // (load, save, undo/redo, drag, style edits همگی notifyListeners می‌زنند)
    _c.addListener(_onControllerChanged);
    _c.onToast = (msg, {error = false}) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(msg,
                style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(14),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14)),
            backgroundColor: error ? context.error : context.primary,
          ),
        );
    };
    _c.onConflict = () {
      if (mounted) _showConflictDialog();
    };
    if (widget.templateId != null) {
      _loading = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final ok = await _c.loadFromApi();
        if (!mounted) return;
        setState(() => _loading = false);
        if (ok && _c.pendingDraft != null) {
          _showDraftRecoverDialog();
        }
      });
    }
  }

  @override
  void dispose() {
    _c.removeListener(_onControllerChanged);
    _canvasTransform.removeListener(_onCanvasTransformChanged);
    _canvasTransform.dispose();
    _textCtrl.dispose();
    _c.dispose();
    super.dispose();
  }

  void _onCanvasTransformChanged() {
    final z = _canvasTransform.value.getMaxScaleOnAxis();
    if ((z - _canvasZoom).abs() < 0.01) return;
    if (!mounted) return;
    setState(() => _canvasZoom = z);
  }

  void _resetCanvasZoom() {
    _canvasTransform.value = Matrix4.identity();
    setState(() => _canvasZoom = 1.0);
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  /// همگام‌سازی فیلد متن با عنصر انتخاب‌شدهٔ واقعی
  void _syncControllers() {
    final sel = _c.selected;
    final id = sel?.id;
    if (id != _trackedId) {
      _trackedId = id;
      final editable = sel != null && !sel.isImage && !sel.isQr;
      _textCtrl.text = editable ? sel.content : '';
    }
    // انتخاب جدید → باز کردن پنل مرتبط (بدون آزمون‌وخطا برای مبتدی)
    if (id != null && id != _lastAutoToolId) {
      _lastAutoToolId = id;
      final next = (sel!.isImage || sel.isQr)
          ? 2
          : (sel.dynamicField != null ? 4 : 0);
      if (_tool != next) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _tool = next);
        });
      }
    } else if (id == null) {
      _lastAutoToolId = null;
    }
  }

  void _attemptBack() {
    void go() {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    }

    if (!_c.dirty) {
      go();
      return;
    }
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: context.cardBackground,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: const Text('تغییرات ذخیره نشده'),
          content: const Text(
            'تغییراتی که اعمال کرده‌اید هنوز ذخیره نشده‌اند. '
            'می‌توانید ذخیره کنید، به ویرایش برگردید، یا بدون ذخیره خارج شوید.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('ادامه ویرایش'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                go();
              },
              child: Text(
                'خروج بدون ذخیره',
                style: TextStyle(color: context.error),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: context.primary),
              onPressed: () async {
                Navigator.of(ctx).pop();
                await _c.save();
                if (!mounted) return;
                if (!_c.dirty && _c.saveStatus == CertSaveStatus.saved) {
                  go();
                }
              },
              child: const Text('ذخیره و خروج'),
            ),
          ],
        ),
      ),
    );
  }

  void _applyGuideStep(int step) {
    setState(() => _guideStep = step);
    switch (step) {
      case 0:
        _c.clearSelection();
        _tool = 3;
        break;
      case 1:
        _tool = 0;
        final text = _c.elements
            .where((e) => !e.isImage && !e.isQr && e.visible)
            .firstOrNull;
        if (text != null) _c.select(text.id);
        break;
      case 2:
        _tool = 2;
        break;
      case 3:
        _tool = 1;
        break;
      case 4:
        _openPreviewSheet();
        break;
      case 5:
        _c.save();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    _syncControllers();
    final saving = _c.saveStatus == CertSaveStatus.saving;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _attemptBack();
      },
      child: MobilePageScaffold(
        title:
            _c.templateName.isNotEmpty ? _c.templateName : 'قالب گواهینامه دوره',
        backgroundColor: context.surface,
        maxBodyWidth: 470,
        fullBleedHorizontal: true,
        bodyScrollable: false,
        bodyPadding: const EdgeInsets.only(top: 6, bottom: 0),
        body: _loading
            ? _buildLoading(context)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: _buildTopChrome(context),
                  ),
                  const SizedBox(height: 8),
                  // بوم تمام فضای میانی را می‌گیرد (مثل ادیتورهای تصویری)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: _buildPreviewCard(context),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'دو انگشت: زوم · یک انگشت: جابه‌جایی · دابل‌تپ: بازگشت زوم',
                      textAlign: TextAlign.center,
                      style: context.ts.bodyMuted.style.copyWith(fontSize: 11),
                    ),
                  ),
                  const SizedBox(height: 6),
                  _buildBottomToolSheet(context),
                  if (_c.dirty || saving)
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                        child: SizedBox(
                          height: 48,
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: saving ? null : () => _c.save(),
                            style: FilledButton.styleFrom(
                              backgroundColor: context.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: saving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(IconsaxPlusLinear.tick_circle,
                                    size: 20),
                            label: Text(
                              saving ? 'در حال ذخیره…' : 'ذخیره تغییرات',
                              style: const TextStyle(
                                fontFamily: _kFont,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  /// بالای صفحه: نوار فشردهٔ ابزار + با باز کردن، راهنما و جزئیات وضعیت
  Widget _buildTopChrome(BuildContext context) {
    return _card(
      context,
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: _buildPrimaryToolbar(context, compact: true)),
              const SizedBox(width: 4),
              InkWell(
                onTap: () => setState(() => _topExpanded = !_topExpanded),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  child: Icon(
                    _topExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 22,
                    color: context.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity, height: 0),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildActionHeader(context),
                  const SizedBox(height: 10),
                  _buildGuideStrip(context),
                ],
              ),
            ),
            crossFadeState: _topExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 220),
            sizeCurve: Curves.easeOutCubic,
          ),
        ],
      ),
    );
  }

  /// شیت پایین: دستگیره + ابزارها؛ با کشیدن به بالا پنل ویرایش باز می‌شود
  Widget _buildBottomToolSheet(BuildContext context) {
    final mediaH = MediaQuery.sizeOf(context).height;
    final expandedH = (mediaH * 0.42).clamp(260.0, 420.0);
    final collapsedH = 118.0;

    return GestureDetector(
      onVerticalDragUpdate: (d) {
        final dy = d.primaryDelta ?? 0;
        if (dy < -10 && !_sheetExpanded) {
          setState(() => _sheetExpanded = true);
        } else if (dy > 10 && _sheetExpanded) {
          setState(() => _sheetExpanded = false);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        height: _sheetExpanded ? expandedH : collapsedH,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: context.cardBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          border: Border(
            top: BorderSide(color: context.outlineVariant),
          ),
          boxShadow: context.lightShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: () => setState(() => _sheetExpanded = !_sheetExpanded),
              child: Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 6),
                child: Column(
                  children: [
                    _buildDragHandle(context),
                    const SizedBox(height: 4),
                    Text(
                      _sheetExpanded
                          ? 'برای بزرگ‌تر شدن بوم، به پایین بکشید'
                          : 'ابزارها را به بالا بکشید',
                      style: context.ts.bodyMuted.style.copyWith(fontSize: 10.5),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: _buildToolStrip(context),
            ),
            if (_sheetExpanded) ...[
              const SizedBox(height: 8),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  children: [
                    ..._buildEditingPanel(context),
                    const SizedBox(height: 14),
                    _buildBottomActions(context),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildGuideStrip(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'مرحله ${_guideStep + 1} از ${_guideLabels.length}: ${_guideLabels[_guideStep].$2}',
          style: context.ts.caption.style.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          reverse: true,
          child: Row(
            children: [
              for (var i = 0; i < _guideLabels.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                GestureDetector(
                  onTap: () => _applyGuideStep(i),
                  child: Container(
                    height: 34,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: i == _guideStep
                          ? context.primary
                          : context.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${i + 1}. ${_guideLabels[i].$1}',
                      style: TextStyle(
                        fontFamily: _kFont,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: i == _guideStep
                            ? Colors.white
                            : context.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // ── حالت بارگذاری واقعی قالب از سرور ─────────────────────────────
  Widget _buildLoading(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(top: 80),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text('در حال دریافت قالب از سرور…',
                style: context.ts.bodyMuted.style),
          ],
        ),
      ),
    );
  }

  // ── ردیف بالای محتوا: نام قالب + وضعیت + دکمهٔ «ذخیره» ────────────
  Widget _buildActionHeader(BuildContext context) {
    final saving = _c.saveStatus == CertSaveStatus.saving;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _c.connected
                    ? _c.templateName
                    : 'حالت محلی (بدون اتصال به سرور)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.ts.caption.style,
              ),
              const SizedBox(height: 4),
              // Wrap نه Row — تا در عرض‌های کم چیپ‌ها به خط بعد بروند
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _StatusChip(label: _c.templateStatusLabel),
                  _StatusChip(
                    label: _c.dirty ? 'ذخیره نشده' : 'ذخیره شده',
                    accent: _c.dirty,
                  ),
                  if (_c.connected)
                    _StatusChip(label: 'نسخه ${_c.templateVersion}'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: saving ? null : () => _c.save(),
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [context.primary, context.primary700],
              ),
              boxShadow: context.brandShadow,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(IconsaxPlusLinear.tick_circle,
                        size: 20, color: Colors.white),
                const SizedBox(width: 8),
                Text(
                  saving ? 'در حال ذخیره…' : 'ذخیره تغییرات',
                  style: context.ts.button.style
                      .copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── TOOLBAR ردیف اول (۶ ابزار) — همه واقعی ───────────────────────
  Widget _buildPrimaryToolbar(BuildContext context, {bool compact = false}) {
    final tools = <(IconData, String, VoidCallback)>[
      (IconsaxPlusLinear.eye, 'پیش‌نمایش', _openPreviewSheet),
      (IconsaxPlusLinear.undo, 'برگشت', _c.undo),
      (IconsaxPlusLinear.redo, 'جلو', _c.redo),
      (IconsaxPlusLinear.layer, 'فهرست', _openLayersSheet),
      (IconsaxPlusLinear.grid_1, 'خطوط راهنما', _c.toggleGrid),
      (IconsaxPlusLinear.text, 'متن جدید', () {
        _c.addTextElement();
        setState(() {
          _tool = 0;
          _guideStep = 1;
          _sheetExpanded = true;
        });
      }),
    ];
    return Row(
      children: [
        for (var i = 0; i < tools.length; i++) ...[
          if (i > 0) SizedBox(width: compact ? 2 : 6),
          Expanded(
            child: _TopToolButton(
              icon: tools[i].$1,
              label: tools[i].$2,
              active: i == 4 && _c.showGrid,
              dimmed: (i == 1 && !_c.canUndo) || (i == 2 && !_c.canRedo),
              compact: compact,
              onTap: tools[i].$3,
            ),
          ),
        ],
      ],
    );
  }

  // ── بوم گواهینامه: عناصر واقعی روی مختصات ذخیره‌شده در سرور ────────
  Widget _buildPreviewCard(BuildContext context) {
    return _card(
      context,
      padding: const EdgeInsets.all(6),
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: _buildCanvas(resolved: false, enableZoom: true),
            ),
          ),
          // نشانگر زوم + ریست
          PositionedDirectional(
            top: 8,
            end: 8,
            child: Material(
              color: context.cardBackground.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                onTap: _canvasZoom > 1.02 || _canvasZoom < 0.98
                    ? _resetCanvasZoom
                    : null,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        IconsaxPlusLinear.search_zoom_in_1,
                        size: 14,
                        color: context.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${(_canvasZoom * 100).round()}%',
                        style: TextStyle(
                          fontFamily: _kFont,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: context.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCanvas({required bool resolved, bool enableZoom = false}) {
    final canvasBody = LayoutBuilder(
      builder: (ctx, constraints) {
        return AspectRatio(
          aspectRatio: _c.cw / _c.ch,
          child: FittedBox(
            fit: BoxFit.contain,
            alignment: Alignment.center,
            child: SizedBox(
              width: _c.cw,
              height: _c.ch,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                        painter: _MobileCertBgPainter(size: _c.canvasSize)),
                  ),
                  if (_c.backgroundUrl != null &&
                      _c.backgroundUrl!.isNotEmpty)
                    Positioned.fill(
                      child: CachedNetImage(
                        MediaUrl.resolve(_c.backgroundUrl) ?? '',
                        fit: BoxFit.fill,
                        gaplessPlayback: true,
                        errorBuilder: (c, e, s) =>
                            const SizedBox.shrink(),
                      ),
                    ),
                  if (_c.showGrid)
                    const Positioned.fill(
                      child: IgnorePointer(
                          child: CustomPaint(painter: _GuidesPainter())),
                    ),
                  for (final e in _c.sortedElements)
                    if (e.visible)
                      _MobileElementPaint(
                        element: e,
                        selected: _c.selectedIds.contains(e.id),
                        resolved: resolved,
                        fields: _c.fields,
                        onTap: () => _c.select(e.id),
                        onPanUpdate: (localPos, startEl) {
                          _c.dragElement(
                            e.id,
                            startEl.dx + localPos.dx,
                            startEl.dy + localPos.dy,
                          );
                        },
                        onPanEnd: _c.endDrag,
                      ),
                  if (_c.elements.isEmpty)
                    Positioned.fill(
                      child: Center(
                        child: IgnorePointer(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 16),
                            decoration: BoxDecoration(
                              color: context.cardBackground
                                  .withValues(alpha: .93),
                              borderRadius: BorderRadius.circular(12),
                              border:
                                  Border.all(color: context.outlineVariant),
                            ),
                            child: Text(
                              'قالب هنوز عنصری ندارد — با «افزودن متن» شروع کنید',
                              style: context.ts.bodyMuted.style,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (!enableZoom) return canvasBody;

    return GestureDetector(
      onDoubleTap: _resetCanvasZoom,
      child: InteractiveViewer(
        transformationController: _canvasTransform,
        minScale: 0.55,
        maxScale: 4.0,
        boundaryMargin: const EdgeInsets.all(120),
        clipBehavior: Clip.hardEdge,
        panEnabled: true,
        scaleEnabled: true,
        child: canvasBody,
      ),
    );
  }

  Widget _buildDragHandle(BuildContext context) {
    return Center(
      child: Container(
        width: 46,
        height: 5,
        decoration: BoxDecoration(
          color: context.outlineVariant,
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }

  // ── TOOL STRIP ردیف دوم (۵ ابزار واقعی) ──────────────────────────
  Widget _buildToolStrip(BuildContext context) {
    final items = <(IconData, String)>[
      (IconsaxPlusLinear.text, 'متن'),
      (IconsaxPlusLinear.element_3, 'جابه‌جایی'),
      (IconsaxPlusLinear.image, 'لوگو/تصویر'),
      (IconsaxPlusLinear.bucket, 'پس‌زمینه'),
      (IconsaxPlusLinear.sticker, 'اطلاعات خودکار'),
    ];
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: _ToolChip(
              icon: items[i].$1,
              label: items[i].$2,
              selected: _tool == i,
              onTap: () => setState(() {
                _tool = i;
                _sheetExpanded = true;
              }),
            ),
          ),
        ],
      ],
    );
  }

  // ── پنل ویرایش بر اساس ابزار فعال — همه روی عنصر انتخاب‌شده ────────
  List<Widget> _buildEditingPanel(BuildContext context) {
    switch (_tool) {
      case 1:
        return _buildArrangePanel(context);
      case 2:
        return _buildImagePanel(context);
      case 3:
        return _buildBackgroundPanel(context);
      case 4:
        return _buildFieldPanel(context);
      default:
        return _buildTextPanel(context);
    }
  }

  // ── ابزار «متن»: ویرایش محتوا و تایپوگرافی عنصر انتخاب‌شده ─────────
  List<Widget> _buildTextPanel(BuildContext context) {
    final sel = _c.selected;
    if (sel == null) {
      return [
        _SectionTitle(context, 'ویرایش متن'),
        const SizedBox(height: 10),
        _emptyHint(
          context,
          'روی یکی از نوشته‌های گواهینامه بالا بزنید تا اینجا ویرایش شود',
        ),
      ];
    }
    if (sel.isImage || sel.isQr) {
      return [
        _SectionTitle(context, 'ویرایش متن'),
        const SizedBox(height: 10),
        _emptyHint(
          context,
          'این مورد تصویر یا کد QR است. برای ویرایش آن، تب «لوگو/تصویر» را باز کنید.',
        ),
      ];
    }
    return [
      _SectionTitle(context, 'ویرایش «${sel.name}»'),
      const SizedBox(height: 10),
      _buildSelectedTextInput(context, sel),
      const SizedBox(height: 18),
      _SectionTitle(context, 'اندازه، رنگ و ظاهر'),
      const SizedBox(height: 10),
      _buildTypographyRow(context, sel),
      const SizedBox(height: 12),
      _buildColorAndOpacity(context, sel),
    ];
  }

  Widget _buildSelectedTextInput(BuildContext context, CertElement sel) {
    return _card(
      context,
      padding: EdgeInsets.zero,
      child: TextField(
        controller: _textCtrl,
        textAlign: TextAlign.right,
        style: TextStyle(fontFamily: _kFont, color: context.onSurface),
        onChanged: (v) {
          _c.updateElement(sel.id, (e) => e.content = v, burst: true);
        },
        decoration: InputDecoration(
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          hintText: 'متن را وارد کنید…',
          hintStyle: TextStyle(
            fontFamily: _kFont,
            color: context.onSurfaceVariant.withValues(alpha: 0.7),
          ),
        ),
      ),
    );
  }

  Widget _buildTypographyRow(BuildContext context, CertElement sel) {
    return _card(
      context,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _StyleToggle(
              active: sel.bold,
              onTap: () => _c.updateElement(sel.id, (e) => e.bold = !e.bold),
              child: Text('B',
                  style: TextStyle(
                      fontFamily: _kFont,
                      fontWeight: FontWeight.w800,
                      fontSize: 17)),
            ),
            const SizedBox(width: 6),
            _StyleToggle(
              active: sel.underline,
              onTap: () => _c.updateElement(sel.id,
                  (e) => e.underline = !e.underline),
              child: Text('U',
                  style: TextStyle(
                      fontFamily: _kFont,
                      fontSize: 17,
                      decoration: TextDecoration.underline)),
            ),
            const SizedBox(width: 6),
            _StyleToggle(
              active: sel.italic,
              onTap: () => _c.updateElement(sel.id, (e) => e.italic = !e.italic),
              child: Text('I',
                  style: TextStyle(
                      fontFamily: _kFont,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w600,
                      fontSize: 17)),
            ),
            const SizedBox(width: 12),
            Container(width: 1, height: 30, color: context.outlineVariant),
            const SizedBox(width: 12),
            _AlignSegment(
              value: sel.textAlign,
              onChanged: (v) =>
                  _c.updateElement(sel.id, (e) => e.textAlign = v),
            ),
            const SizedBox(width: 12),
            _DropdownPill(
              icon: IconsaxPlusLinear.text,
              value: '${sel.fontSize.round()}',
              options: _kSizes.map((e) => '$e').toList(),
              onSelect: (v) => _c.updateElement(
                  sel.id, (e) => e.fontSize = int.parse(v).toDouble()),
            ),
            const SizedBox(width: 8),
            _DropdownPill(
              icon: IconsaxPlusLinear.weight,
              value: sel.fontFamily,
              options: kFontOptions,
              onSelect: (v) =>
                  _c.updateElement(sel.id, (e) => e.fontFamily = v),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildColorAndOpacity(BuildContext context, CertElement sel) {
    final hex = _hexOf(sel.color);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('رنگ متن', style: context.ts.label.style),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => _openColorSheet(sel),
                child: Container(
                  height: 46,
                  decoration: _fieldBox(context),
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: sel.color,
                            shape: BoxShape.circle,
                            border: Border.all(color: context.outlineVariant),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            hex,
                            textAlign: TextAlign.left,
                            style: TextStyle(
                              fontFamily: _kFont,
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                              color: context.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('کم‌رنگ‌تر کردن', style: context.ts.label.style),
              const SizedBox(height: 8),
              Container(
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: _fieldBox(context),
                child: Row(
                  children: [
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 6,
                          activeTrackColor: context.primary,
                          inactiveTrackColor: context.accentContainer,
                          thumbColor: context.primary,
                          overlayColor:
                              context.primary.withValues(alpha: 0.12),
                          trackShape: const RoundedRectSliderTrackShape(),
                        ),
                        child: Slider(
                          min: 0,
                          max: 1,
                          value: sel.opacity.clamp(0.0, 1.0),
                          onChanged: (v) => _c.updateElement(
                              sel.id, (e) => e.opacity = v,
                              burst: true),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 42,
                      child: Text(
                        '${(sel.opacity * 100).round()}٪',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: _kFont,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                          color: context.primary700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _openColorSheet(CertElement sel) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        const presets = <Color>[
          Color(0xFF0F5132),
          Color(0xFF0F8F62),
          Color(0xFF0E1B4D),
          Color(0xFF17213A),
          Color(0xFFB78B33),
          Color(0xFFA9801F),
          Color(0xFF1E3A5F),
          Color(0xFF7C879A),
          Color(0xFF111111),
          Color(0xFFB3261E),
          Color(0xFFE94B7C),
          Color(0xFFFFFFFF),
        ];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('انتخاب رنگ متن', style: context.ts.sectionHeader.style),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final c in presets)
                      GestureDetector(
                        onTap: () {
                          _c.updateElement(sel.id, (e) => e.color = c);
                          Navigator.of(sheetCtx).pop();
                        },
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: c,
                            border: Border.all(
                              color: context.outlineVariant,
                              width: sel.color == c ? 0 : 1,
                            ),
                            boxShadow: sel.color == c
                                ? [
                                    BoxShadow(
                                      color: context.primary
                                          .withValues(alpha: 0.55),
                                      blurRadius: 0,
                                      spreadRadius: 3,
                                    ),
                                  ]
                                : null,
                          ),
                          child: sel.color == c
                              ? Icon(Icons.check,
                                  size: 20,
                                  color: c.computeLuminance() > 0.6
                                      ? context.onSurface
                                      : Colors.white)
                              : null,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── ابزار «جابه‌جایی»: تراز و ترتیب نمایش عنصر انتخاب‌شده ──────────
  List<Widget> _buildArrangePanel(BuildContext context) {
    final sel = _c.selected;
    if (sel == null) {
      return [
        _SectionTitle(context, 'جابه‌جایی و تراز'),
        const SizedBox(height: 10),
        _emptyHint(
          context,
          'یک مورد را روی گواهینامه انتخاب کنید، یا آن را لمس‌کرده بکشید',
        ),
      ];
    }
    final itemStyle = context.ts.label.style;
    return [
      _SectionTitle(context, 'جابه‌جایی «${sel.name}»'),
      const SizedBox(height: 10),
      _card(
        context,
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _MiniButton(
                    label: 'راست',
                    icon: IconsaxPlusLinear.textalign_right,
                    onTap: _c.alignRight,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MiniButton(
                    label: 'وسط',
                    icon: IconsaxPlusLinear.textalign_center,
                    onTap: _c.alignCenterH,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MiniButton(
                    label: 'چپ',
                    icon: IconsaxPlusLinear.textalign_left,
                    onTap: _c.alignLeft,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _MiniButton(
                    label: 'بالا',
                    icon: IconsaxPlusLinear.arrow_up,
                    onTap: _c.alignTop,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MiniButton(
                    label: 'وسط عمودی',
                    icon: IconsaxPlusLinear.element,
                    onTap: _c.alignMiddle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MiniButton(
                    label: 'پایین',
                    icon: IconsaxPlusLinear.arrow_down,
                    onTap: _c.alignBottom,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(height: 1, color: context.outlineVariant),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _MiniButton(
                    label: 'به جلو',
                    icon: IconsaxPlusLinear.arrow_up_2,
                    onTap: _c.bringForward,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MiniButton(
                    label: 'به عقب',
                    icon: IconsaxPlusLinear.arrow_down_2,
                    onTap: _c.sendBackward,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _MiniButton(
                    label: sel.locked ? 'باز کردن قفل' : 'قفل کردن',
                    icon: sel.locked
                        ? IconsaxPlusLinear.unlock
                        : IconsaxPlusLinear.lock,
                    onTap: () => _c.updateElement(
                        sel.id, (e) => e.locked = !e.locked),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MiniButton(
                    label: sel.visible ? 'مخفی کردن' : 'نمایش',
                    icon: sel.visible
                        ? IconsaxPlusLinear.eye_slash
                        : IconsaxPlusLinear.eye,
                    onTap: () => _c.updateElement(
                        sel.id, (e) => e.visible = !e.visible),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'موقعیت: x=${sel.x.round()} y=${sel.y.round()} — اندازه: '
              '${sel.width.round()}×${sel.height.round()}',
              style: itemStyle.copyWith(color: context.onSurfaceVariant),
            ),
          ],
        ),
      ),
    ];
  }

  // ── ابزار «تصویر»: افزودن/جایگزینی تصویر و کد QR ──────────────────
  List<Widget> _buildImagePanel(BuildContext context) {
    final sel = _c.selected;
    return [
      _SectionTitle(context, 'لوگو، تصویر و کد QR'),
      const SizedBox(height: 10),
      _card(
        context,
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            _ListAction(
              icon: IconsaxPlusLinear.gallery,
              label: 'افزودن لوگو یا تصویر',
              onTap: () {
                _c.addImageElement();
                setState(() => _guideStep = 2);
              },
            ),
            if (sel != null && sel.isImage)
              _ListAction(
                icon: IconsaxPlusLinear.refresh,
                label: 'عوض کردن تصویر انتخاب‌شده',
                onTap: () => _c.replaceElementImage(sel.id),
              ),
            const Divider(height: 20),
            _ListAction(
              icon: IconsaxPlusLinear.scan_barcode,
              label: 'افزودن کد QR برای اعتبارسنجی',
              onTap: _c.addQrElement,
            ),
          ],
        ),
      ),
      if (sel != null && (sel.isImage || sel.isQr)) ...[
        const SizedBox(height: 12),
        _emptyHint(
          context,
          'برای جابه‌جایی تصویر، آن را روی گواهینامه لمس کنید و بکشید.',
        ),
      ],
    ];
  }

  // ── ابزار «پس‌زمینه»: تصویر پس‌زمینهٔ واقعی قالب ─────────────────────
  List<Widget> _buildBackgroundPanel(BuildContext context) {
    final hasBg =
        (_c.backgroundUrl ?? '').isNotEmpty || _c.pendingBackground != null;
    return [
      _SectionTitle(context, 'پس‌زمینه قالب'),
      const SizedBox(height: 10),
      _card(
        context,
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            _ListAction(
              icon: IconsaxPlusLinear.gallery_add,
              label:
                  hasBg ? 'تغییر تصویر پس‌زمینه' : 'انتخاب تصویر پس‌زمینه',
              onTap: _pickBackground,
            ),
            if (hasBg)
              _ListAction(
                icon: IconsaxPlusLinear.trash,
                label: 'حذف پس‌زمینه (بازگشت به طرح پیش‌فرض)',
                destructive: true,
                onTap: _c.requestRemoveBackground,
              ),
            const SizedBox(height: 10),
            Text(
              hasBg
                  ? 'پس‌زمینهٔ تصویری روی قالب تنظیم شده است.'
                  : 'در حال حاضر طرح برداری پیش‌فرض نمایش داده می‌شود.',
              style: context.ts.bodyMuted.style,
            ),
          ],
        ),
      ),
    ];
  }

  /// انتخاب تصویر پس‌زمینه از گالری — فایل روی کنترلر نگه داشته می‌شود
  /// و با «ذخیره» از طریق PATCH واقعی آپلود می‌شود.
  Future<void> _pickBackground() async {
    try {
      final picked =
          await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked != null) _c.setPendingBackground(picked);
    } catch (e) {
      _c.onToast?.call('خطا در انتخاب تصویر پس‌زمینه', error: true);
    }
  }

  // ── ابزار «اطلاعات خودکار»: فیلدهای واقعی قالب از سرور ─────────────
  List<Widget> _buildFieldPanel(BuildContext context) {
    final fields = _c.fields;
    return [
      _SectionTitle(context, 'اطلاعات خودکار'),
      const SizedBox(height: 8),
      Text(
        'این موارد هنگام صدور گواهینامه با اطلاعات واقعی (نام، دوره، تاریخ…) پر می‌شوند.',
        style: context.ts.bodyMuted.style,
      ),
      const SizedBox(height: 10),
      _card(
        context,
        padding: const EdgeInsets.all(12),
        child: fields.isEmpty
            ? Text('هنوز اطلاعات خودکاری برای این قالب تعریف نشده است.',
                style: context.ts.bodyMuted.style)
            : Column(
                children: [
                  for (final f in fields)
                    _ListAction(
                      icon: IconsaxPlusLinear.data_2,
                      label: f.label,
                      onTap: () => _c.addDynamicFieldFromDialogKey(f.key),
                    ),
                ],
              ),
      ),
    ];
  }

  // ── شیت پیش‌نمایش: قالب با دادهٔ نمونهٔ فیلدها ───────────────────────
  void _openPreviewSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.cardBackground,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('پیش‌نمایش قالب (با دادهٔ نمونه)',
                    style: context.ts.sectionHeader.style),
                const SizedBox(height: 12),
                Flexible(child: _buildCanvas(resolved: true)),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── شیت لایه‌ها: عناصر واقعی + انتخاب + چسباندن ───────────────────
  void _openLayersSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.cardBackground,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        final list = [..._c.elements]..sort((a, b) => b.zIndex.compareTo(a.zIndex));
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('لایه‌ها (${list.length})',
                        style: context.ts.sectionHeader.style),
                    if (_c.clipboardJson != null)
                      TextButton(
                        onPressed: () {
                          _c.paste();
                          Navigator.of(sheetCtx).pop();
                        },
                        child: const Text('چسباندن'),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (list.isEmpty)
                  Text('قابلتی عنصری ندارد.', style: context.ts.bodyMuted.style)
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: list.length,
                      separatorBuilder: (_, _) =>
                          Divider(height: 1, color: context.outlineVariant),
                      itemBuilder: (_, i) {
                        final e = list[i];
                        final selected = _c.selectedIds.contains(e.id);
                        return InkWell(
                          onTap: () {
                            _c.select(e.id);
                            Navigator.of(sheetCtx).pop();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                Icon(
                                  e.isImage
                                      ? IconsaxPlusLinear.image
                                      : e.isQr
                                          ? IconsaxPlusLinear.scan_barcode
                                          : e.isDynamic
                                              ? IconsaxPlusLinear.data_2
                                              : IconsaxPlusLinear.text,
                                  size: 18,
                                  color: selected
                                      ? context.primary700
                                      : context.onSurfaceVariant,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    e.name.isEmpty ? e.kindLabel : e.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: _kFont,
                                      fontSize: 13.5,
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: selected
                                          ? context.primary700
                                          : context.onSurface,
                                    ),
                                  ),
                                ),
                                Icon(
                                  e.visible
                                      ? IconsaxPlusLinear.eye
                                      : IconsaxPlusLinear.eye_slash,
                                  size: 16,
                                  color: context.onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  e.locked
                                      ? IconsaxPlusLinear.lock
                                      : IconsaxPlusLinear.unlock,
                                  size: 16,
                                  color: context.onSurfaceVariant,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── دیالوگ تعارض نسخه (دقیقاً مثل دسکتاپ) ─────────────────────────
  void _showConflictDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: context.cardBackground,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          title: const Text('تعارض نسخه'),
          content: const Text(
            'این قالب پس از باز کردن شما روی سرور ذخیره شده است. '
            'تغییرات شما حفظ شده اما ذخیره نشده — یک گزینه را انتخاب کنید.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                _c.reloadAfterConflict();
                Navigator.of(ctx).pop();
              },
              child: const Text('بارگذاری نسخه سرور'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: context.primary),
              onPressed: () {
                _c.overwriteConflict();
                Navigator.of(ctx).pop();
              },
              child: const Text('ذخیرهٔ بازنویسی'),
            ),
          ],
        ),
      ),
    );
  }

  // ── دیالوگ بازیابی Draft ذخیره‌نشده (مثل دسکتاپ) ───────────────────
  void _showDraftRecoverDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: context.cardBackground,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          title: const Text('بازیابی تغییرات ذخیره‌نشده'),
          content: const Text(
            'نشست قبلی با تغییرات ذخیره‌نشده بسته شده است. '
            'می‌خواهید آن‌ها را بازیابی کنم یا نسخهٔ سرور بارگذاری شود؟',
          ),
          actions: [
            TextButton(
              onPressed: () {
                _c.discardDraft();
                Navigator.of(ctx).pop();
              },
              child: const Text('بی‌خیال (نسخه سرور)'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: context.primary),
              onPressed: () {
                _c.recoverDraft();
                Navigator.of(ctx).pop();
              },
              child: const Text('بازیابی تغییرات'),
            ),
          ],
        ),
      ),
    );
  }

  // ── دکمه‌های پایین: کپی | بیاور جلو | حذف ─────────────────────────
  Widget _buildBottomActions(BuildContext context) {
    final sel = _c.selected;
    return Row(
      children: [
        Expanded(
          child: _SoftAction(
            icon: IconsaxPlusLinear.copy,
            label: 'کپی',
            onTap: _c.hasSelection ? _c.copySelection : null,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SoftAction(
            icon: IconsaxPlusLinear.layer,
            label: 'بیاور جلو',
            onTap: sel != null ? _c.bringForward : null,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SoftAction(
            icon: IconsaxPlusLinear.trash,
            label: 'حذف',
            destructive: true,
            onTap: _c.hasSelection ? _c.deleteSelection : null,
          ),
        ),
      ],
    );
  }

  // ── helpers ───────────────────────────────────────────────────────
  Widget _emptyHint(BuildContext context, String text) {
    return _card(
      context,
      padding: const EdgeInsets.symmetric(vertical: 26),
      child: Column(
        children: [
          Icon(IconsaxPlusLinear.element_2,
              size: 30, color: context.onSurfaceVariant),
          const SizedBox(height: 10),
          Text(text, style: context.ts.bodyMuted.style),
        ],
      ),
    );
  }

  BoxDecoration _fieldBox(BuildContext context) => BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.outlineVariant),
      );
}

String _hexOf(Color c) {
  final v = c.toARGB32() & 0xFFFFFF;
  return '#${v.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

// ============================================================
// کارت پایه — سفید، حاشیهٔ ظریف، گوشهٔ گرد، سایهٔ بسیار نرم
// ============================================================
Widget _card(
  BuildContext context, {
  required Widget child,
  EdgeInsetsGeometry padding = const EdgeInsets.all(12),
}) {
  return Container(
    padding: padding,
    decoration: BoxDecoration(
      color: context.cardBackground,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: context.outlineVariant),
      boxShadow: context.lightShadow,
    ),
    child: child,
  );
}

// ============================================================
// چیپ وضعیت قالب (کوچک)
// ============================================================
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, this.accent = false});
  final String label;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: accent
            ? context.accentContainer
            : context.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: context.outlineVariant),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: _kFont,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: accent ? context.primary700 : context.onSurfaceVariant,
        ),
      ),
    );
  }
}

// ============================================================
// ابزار ردیف اول
// ============================================================
class _TopToolButton extends StatelessWidget {
  const _TopToolButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    this.dimmed = false,
    this.compact = false,
  });

  final IconData icon;
  final String label;
  final bool active;
  final bool dimmed;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 36.0 : 42.0;
    return Tooltip(
      message: label,
      child: GestureDetector(
        onTap: dimmed ? null : onTap,
        behavior: HitTestBehavior.opaque,
        child: Opacity(
          opacity: dimmed ? 0.4 : 1,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color:
                      active ? context.accentContainer : context.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(compact ? 11 : 13),
                  border: Border.all(
                    color: active ? context.primary : context.outlineVariant,
                  ),
                ),
                child: Icon(
                  icon,
                  size: compact ? 18 : 21,
                  color: active ? context.primary700 : context.onSurface,
                ),
              ),
              if (!compact) ...[
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: context.ts.micro.style,
                ),
              ] else ...[
                // برای تست/دسترس‌پذیری لیبل را نگه می‌داریم ولی خیلی فشرده
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: context.ts.micro.style.copyWith(fontSize: 9),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// چیپ ابزار ردیف دوم
// ============================================================
class _ToolChip extends StatelessWidget {
  const _ToolChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? context.accentContainer : context.cardBackground,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: selected ? context.primary : context.outlineVariant,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 22,
              color: selected ? context.primary700 : context.onSurface,
            ),
            const SizedBox(height: 7),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: context.ts.micro.style.copyWith(
                color: selected ? context.primary700 : context.onSurface,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.context, this.title);
  // ignore: non_constant_identifier_names
  final BuildContext context;
  final String title;

  @override
  Widget build(BuildContext ctx) => Text(
        title,
        style: context.ts.sectionHeader.style,
      );
}

// ============================================================
// کنترل‌های تایپوگرافی
// ============================================================
class _StyleToggle extends StatelessWidget {
  const _StyleToggle({
    required this.active,
    required this.onTap,
    required this.child,
  });

  final bool active;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? context.accentContainer : context.cardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? context.primary : context.outlineVariant,
          ),
        ),
        child: DefaultTextStyle(
          style: TextStyle(
            color: active ? context.primary700 : context.onSurface,
          ),
          child: child,
        ),
      ),
    );
  }
}

class _AlignSegment extends StatelessWidget {
  const _AlignSegment({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final items = <(String, IconData)>[
      ('right', IconsaxPlusLinear.textalign_right),
      ('center', IconsaxPlusLinear.textalign_center),
      ('left', IconsaxPlusLinear.textalign_left),
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final it in items)
            GestureDetector(
              onTap: () => onChanged(it.$1),
              child: Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: value == it.$1
                      ? context.accentContainer
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  it.$2,
                  size: 18,
                  color: value == it.$1
                      ? context.primary700
                      : context.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DropdownPill extends StatelessWidget {
  const _DropdownPill({
    required this.icon,
    required this.value,
    required this.options,
    required this.onSelect,
  });

  final IconData icon;
  final String value;
  final List<String> options;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      color: context.cardBackground,
      position: PopupMenuPosition.under,
      initialValue: value,
      onSelected: onSelect,
      itemBuilder: (ctx) => [
        for (final o in options)
          PopupMenuItem<String>(
            value: o,
            child: Text(
              o,
              style: TextStyle(
                fontFamily: _kFont,
                color: context.onSurface,
                fontWeight: o == value ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
      ],
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: context.cardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.outlineVariant),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: context.onSurfaceVariant),
            const SizedBox(width: 7),
            Text(
              value,
              style: TextStyle(
                fontFamily: _kFont,
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
                color: context.onSurface,
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.keyboard_arrow_down_rounded,
                size: 18, color: context.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// دکمهٔ کوچک پنل چیدمان
// ============================================================
class _MiniButton extends StatelessWidget {
  const _MiniButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: context.cardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.outlineVariant),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: context.primary700),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: context.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// آیتم لیست در پنل‌های تصویر/پس‌زمینه/فیلد
// ============================================================
class _ListAction extends StatelessWidget {
  const _ListAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? context.error : context.onSurface;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        child: Row(
          children: [
            Icon(icon, size: 19, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
            Icon(Icons.keyboard_arrow_left_rounded,
                size: 18, color: context.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

class _SoftAction extends StatelessWidget {
  const _SoftAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? context.error : context.onSurface;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Opacity(
        opacity: onTap == null ? 0.4 : 1,
        child: Container(
          height: 74,
          decoration: BoxDecoration(
            color: destructive
                ? context.errorContainer
                : context.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: destructive
                  ? context.error.withValues(alpha: 0.25)
                  : context.outlineVariant,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 24, color: color),
              const SizedBox(height: 8),
              Text(
                label,
                style: context.ts.label.style.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// رندر یک عنصر واقعی روی بوم — مثل _ElementPaint دسکتاپ
// (موقعیت/اندازه/استایل همگی از سرور)
// ============================================================
class _MobileElementPaint extends StatefulWidget {
  const _MobileElementPaint({
    required this.element,
    required this.selected,
    required this.resolved,
    required this.fields,
    required this.onTap,
    required this.onPanUpdate,
    required this.onPanEnd,
  });

  final CertElement element;
  final bool selected;
  final bool resolved;
  final List<CertFieldDef> fields;
  final VoidCallback onTap;
  final void Function(Offset localPos, Offset startEl) onPanUpdate;
  final VoidCallback onPanEnd;

  @override
  State<_MobileElementPaint> createState() => _MobileElementPaintState();
}

class _MobileElementPaintState extends State<_MobileElementPaint> {
  Offset? _panStartLocal;
  Offset? _panStartElement;

  @override
  Widget build(BuildContext context) {
    final e = widget.element;
    return Positioned(
      left: e.x,
      top: e.y,
      width: e.width,
      height: e.height,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onPanStart: (details) {
          _panStartLocal = details.localPosition;
          _panStartElement = Offset(e.x, e.y);
          widget.onTap();
        },
        onPanUpdate: (details) {
          final start = _panStartLocal;
          final startEl = _panStartElement;
          if (start == null || startEl == null) return;
          widget.onPanUpdate(details.localPosition - start, startEl);
        },
        onPanEnd: (_) {
          _panStartLocal = null;
          _panStartElement = null;
          widget.onPanEnd();
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Transform.rotate(
              angle: e.rotation * math.pi / 180,
              alignment: Alignment.center,
              child: _content(),
            ),
            if (widget.selected)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                        color: context.primary, width: 1.5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _content() {
    final e = widget.element;
    switch (e.kind) {
      case CertKind.image:
        return _imageContent(e);
      case CertKind.qrCode:
        return Opacity(
          opacity: e.opacity.clamp(0.05, 1),
          child: _QrPreviewBox(element: e),
        );
      case CertKind.text:
      case CertKind.dynamicText:
        return _textContent(e);
    }
  }

  Widget _imageContent(CertElement e) {
    final Widget img;
    if (e.imageData != null && e.imageData!.isNotEmpty) {
      img = Image.memory(
        base64Decode(e.imageData!),
        fit: BoxFit.fill,
        gaplessPlayback: true,
        errorBuilder: (ctx, err, st) => _brokenImage(),
      );
    } else if (e.imageUrl != null && e.imageUrl!.isNotEmpty) {
      img = CachedNetImage(
        MediaUrl.resolve(e.imageUrl) ?? '',
        fit: BoxFit.fill,
        gaplessPlayback: true,
        errorBuilder: (ctx, err, st) => _brokenImage(),
      );
    } else {
      img = _brokenImage();
    }
    return Opacity(
      opacity: e.opacity.clamp(0.05, 1),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: SizedBox(width: e.width, height: e.height, child: img),
      ),
    );
  }

  Widget _brokenImage() {
    return Container(
      color: context.surfaceContainerHigh,
      alignment: Alignment.center,
      child: Icon(Icons.image_outlined,
          size: 22, color: context.onSurfaceVariant.withValues(alpha: .6)),
    );
  }

  Widget _textContent(CertElement e) {
    String content = e.content;
    if (widget.resolved) {
      content = resolveTokens(content, fields: widget.fields);
    }
    final hAlign = switch (e.textAlign) {
      'right' => TextAlign.right,
      'left' => TextAlign.left,
      _ => TextAlign.center,
    };
    final vAlign = switch (e.vAlign) {
      'top' => Alignment.topCenter,
      'bottom' => Alignment.bottomCenter,
      _ => Alignment.center,
    };
    final def = e.kind == CertKind.dynamicText
        ? widget.fields
            .firstWhereOrNull((f) => f.key == e.dynamicField)
        : null;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Align(
          alignment: vAlign,
          child: SizedBox(
            width: double.infinity,
            child: Opacity(
              opacity: e.opacity.clamp(0.05, 1),
              child: Text(
                toPersianDigits(content),
                textAlign: hAlign,
                softWrap: true,
                textDirection: detectTextDirection(content),
                style: TextStyle(
                  fontFamily: e.fontFamily,
                  fontFamilyFallback: const [_kFont],
                  fontSize: e.fontSize,
                  color: e.color,
                  fontWeight: e.bold ? FontWeight.w700 : FontWeight.w400,
                  fontStyle:
                      e.italic ? FontStyle.italic : FontStyle.normal,
                  decoration: e.underline
                      ? TextDecoration.underline
                      : (e.strike ? TextDecoration.lineThrough : null),
                  height: e.lineHeight,
                  letterSpacing: e.letterSpacing,
                ),
              ),
            ),
          ),
        ),
        if (def != null && !widget.resolved)
          PositionedDirectional(
            top: -14,
            start: 0,
            child: IgnorePointer(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: context.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Text(def.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontFamily: _kFont,
                        fontSize: 7.5,
                        fontWeight: FontWeight.w700,
                        color: context.onSurfaceVariant)),
              ),
            ),
          ),
      ],
    );
  }
}

// ============================================================
// کد QR — پیش‌نمایش (مثل دسکتاپ؛ کد واقعی هنگام صدور ساخته می‌شود)
// ============================================================
class _QrPreviewBox extends StatelessWidget {
  const _QrPreviewBox({required this.element});
  final CertElement element;

  @override
  Widget build(BuildContext context) {
    const sample = 'https://example.org/course/certificates/verify/SAMPLE/';
    return Container(
      width: element.width,
      height: element.height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: const Color(0xFFD8DEE9)),
      ),
      alignment: Alignment.center,
      child: element.width < 24 || element.height < 24
          ? const Icon(Icons.qr_code_2_rounded, size: 14)
          : SizedBox(
              width: element.width,
              height: element.height,
              child: QrImageView(
                data: sample,
                version: QrVersions.auto,
                size: math.min(element.width, element.height),
                padding: EdgeInsets.all(element.width > 90 ? 6.0 : 3.0),
                backgroundColor: Colors.white,
                eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square, color: Color(0xFF0B3B2E)),
                dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: Color(0xFF0B3B2E)),
              ),
            ),
    );
  }
}

// ============================================================
// پس‌زمینهٔ برداری گواهینامه — وقتی تصویر واقعی Background وجود ندارد
// (فقط تزئینات ثابت قاب؛ محتوای متنی همه از سرور می‌آید)
// ============================================================
class _MobileCertBgPainter extends CustomPainter {
  const _MobileCertBgPainter({this.size = const Size(1032, 730)});
  final Size size;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    canvas.drawRect(Offset.zero & s, Paint()..color = _kPaper);

    // بافت نقطه‌ای بسیار ظریف
    final dot = Paint()..color = const Color(0x05000000);
    final rnd = math.Random(7);
    for (var i = 0; i < 200; i++) {
      canvas.drawCircle(
          Offset(rnd.nextDouble() * w, rnd.nextDouble() * h),
          rnd.nextDouble() * 0.8 + 0.2,
          dot);
    }

    // حاشیهٔ طلایی دوبل
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(12, 12, w - 24, h - 24), const Radius.circular(6)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..color = _kGold,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(22, 22, w - 44, h - 44), const Radius.circular(4)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = _kGold.withValues(alpha: 0.7),
    );
  }

  @override
  bool shouldRepaint(covariant _MobileCertBgPainter oldDelegate) => false;
}

class _GuidesPainter extends CustomPainter {
  const _GuidesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF2E5E9E).withValues(alpha: 0.18)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 30) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (double y = 0; y < size.height; y += 30) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
    canvas.drawLine(
      Offset(size.width / 2, 0),
      Offset(size.width / 2, size.height),
      Paint()
        ..color = const Color(0xFF0F8F62).withValues(alpha: 0.35)
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _GuidesPainter oldDelegate) => false;
}
