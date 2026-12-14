// lib/app/pages/customer/certificate_template/certificate_text_add_view.dart
//
// «افزودن متن» — Dialog / Modal دسکتاپ فارسی RTL (بازسازی Screenshot مرجع 1536×1280):
//   Modal ≈ 1445×1175 | Header | Body دو ستونه (فرم 55٪ راست / پیش‌نمایش 45٪ چپ) | Footer
//   ستون فرم: متن، فونت، اندازه، استایل، تراز افقی/عمودی، Decoration، فاصله حروف/خطوط
//   ستون پیش‌نمایش: Canvas شطرنجی با متن زنده + Divider تزئینی + Info box
//   🎨 تمام رنگ‌ها از تم اصلی اپ (AppColorPalette / context.palette) گرفته می‌شود
//     تا با role_list_view و shell_route_wrapper هم‌تم باشد (شامل Dark Mode).
//   بدون Header/Sidebar/Navbar/Breadcrumb/Footer سایت — فقط خود Modal

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

// ============================================================
// 📐 ثابت‌های ساختاری (رنگ‌ها از تم خوانده می‌شوند)
// ============================================================

const String _kFont = 'Vazirmatn';

// ابعاد مرجع
const double _kModalMaxWidth = 1450;
const double _kModalMaxHeight = 1180;
const double _kControlHeight = 58;

// فونت‌های قابل انتخاب — نگاشت به فونت‌های Bundled شده
const List<String> _kFontOptions = [
  'IRANYekan',
  'IRANYekanX',
  'Dana',
  'Vazirmatn',
  'Inter',
  'Nastaliq',
  'نستعلیق',
];

const Map<String, String> _kFontFamilies = {
  'IRANYekan': 'Vazirmatn',
  'IRANYekanX': 'Vazirmatn',
  'Dana': 'Vazirmatn',
  'Vazirmatn': 'Vazirmatn',
  'Inter': 'Inter',
  'Nastaliq': 'Nastaliq',
  'نستعلیق': 'Nastaliq',
};

const int _kMaxCharacters = 500;
const String _kSampleText = 'متن نمونه شما';

// ============================================================
// 🧮 مدل ترازها
// ============================================================

enum _TextHAlign { right, center }

enum _TextVAlign { top, center, bottom }

String _formatNumber(double value, int maxDecimals) {
  final rounded = double.parse(value.toStringAsFixed(maxDecimals));
  if (rounded == rounded.roundToDouble()) {
    return rounded.round().toString();
  }
  return rounded.toString();
}

String? _parsePersianNumber(String input) {
  final buffer = StringBuffer();
  for (final ch in input.trim().runes) {
    const persianZero = 0x06F0;
    const arabicZero = 0x0660;
    if (ch >= persianZero && ch <= persianZero + 9) {
      buffer.writeCharCode(ch - persianZero + 0x30);
    } else if (ch >= arabicZero && ch <= arabicZero + 9) {
      buffer.writeCharCode(ch - arabicZero + 0x30);
    } else {
      buffer.writeCharCode(ch);
    }
  }
  final v = buffer.toString().replaceAll(',', '');
  if (v.isEmpty) return null;
  return v;
}

// ============================================================
// 🚀 ورودی استاندارد — دسکتاپ: KitModal | موبایل: MobileDialogSheet
// ============================================================

Future<bool?> showCertificateTextAddDialog(
  BuildContext context, {
  Future<void> Function(Map<String, dynamic> payload)? onSubmit,
  void Function(Map<String, dynamic> payload)? onTextAdded,
}) {
  final dialog = CertificateTextAddDialog(
    onSubmit: onSubmit,
    onTextAdded: onTextAdded,
  );
  if (DialogKit.isDesktopShell(context)) {
    return DialogKit.show<bool>(context, (_) => dialog);
  }
  return showMobileDialog<bool>(context, dialog);
}

class CertificateTextAddView extends StatelessWidget {
  const CertificateTextAddView({super.key});

  @override
  Widget build(BuildContext context) {
    if (DialogKit.isDesktopShell(context)) {
      return DeclarativeDialogPage(
        dialog: (_) => const CertificateTextAddDialog(),
      );
    }
    return const MobileDialogOpenerPage(dialog: CertificateTextAddDialog());
  }
}

// ============================================================
// 🪟 CertificateTextAddDialog
// ============================================================

class CertificateTextAddDialog extends StatefulWidget {
  const CertificateTextAddDialog({super.key, this.onSubmit, this.onTextAdded});

  /// در صورت تنظیم، ارسال واقعی داده به سرور انجام می‌شود.
  final Future<void> Function(Map<String, dynamic> payload)? onSubmit;

  /// پس از افزودن موفق متن فراخوانی می‌شود.
  final void Function(Map<String, dynamic> payload)? onTextAdded;

  @override
  State<CertificateTextAddDialog> createState() =>
      _CertificateTextAddDialogState();
}

class _CertificateTextAddDialogState extends State<CertificateTextAddDialog> {
  final TextEditingController _textController = TextEditingController(
    text: _kSampleText,
  );
  final TextEditingController _sizeController = TextEditingController(
    text: '36',
  );
  final TextEditingController _letterController = TextEditingController(
    text: '0',
  );
  final TextEditingController _lineController = TextEditingController(
    text: '1.6',
  );
  final FocusNode _rootFocus = FocusNode(debugLabel: 'certificate-text-add');

  String _fontKey = 'IRANYekan';
  bool _bold = true;
  bool _italic = false;
  _TextHAlign _hAlign = _TextHAlign.center;
  _TextVAlign _vAlign = _TextVAlign.center;
  bool _underline = false;
  bool _strikethrough = false;
  bool _colorAccent = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _textController.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _textController.removeListener(_onTextChanged);
    _textController.dispose();
    _sizeController.dispose();
    _letterController.dispose();
    _lineController.dispose();
    _rootFocus.dispose();
    super.dispose();
  }

  // ── رفتار متن ────────────────────────────────────────────────

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  int get _charCount => _textController.text.characters.length;

  String get _previewText {
    final t = _textController.text.trim();
    return t.isEmpty ? _kSampleText : t;
  }

  double get _previewFontSize {
    final parsed =
        double.tryParse(_parsePersianNumber(_sizeController.text) ?? '') ?? 36;
    return (parsed * 1.22).clamp(12, 150);
  }

  double get _letterSpacingValue =>
      double.tryParse(_parsePersianNumber(_letterController.text) ?? '') ?? 0;

  double get _lineHeightValue =>
      double.tryParse(_parsePersianNumber(_lineController.text) ?? '') ?? 1.6;

  // ── Stepper ها ───────────────────────────────────────────────

  void _stepValue({
    required TextEditingController controller,
    required double step,
    required double min,
    required double max,
    required int decimals,
    required bool increment,
  }) {
    final current =
        double.tryParse(_parsePersianNumber(controller.text) ?? '') ?? 0;
    final next = (current + (increment ? step : -step)).clamp(min, max);
    setState(() => controller.text = _formatNumber(next, decimals));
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
    Navigator.of(context).maybePop();
  }

  // ── افزودن متن ───────────────────────────────────────────────

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    final payload = {
      'text': _textController.text.trim(),
      'font': _fontKey,
      'fontSize':
          double.tryParse(_parsePersianNumber(_sizeController.text) ?? '') ??
          36,
      'bold': _bold,
      'italic': _italic,
      'horizontalAlign': _hAlign.name,
      'verticalAlign': _vAlign.name,
      'underline': _underline,
      'strikethrough': _strikethrough,
      'colorAccent': _colorAccent,
      'letterSpacing': _letterSpacingValue,
      'lineHeight': _lineHeightValue,
    };

    try {
      if (widget.onSubmit != null) {
        await widget.onSubmit!(payload);
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 900));
      }
      if (!mounted) return;
      widget.onTextAdded?.call(payload);
      _showAppToast(
        context,
        message: 'متن با موفقیت به قالب اضافه شد.',
        success: true,
      );
      await Future<void>.delayed(const Duration(milliseconds: 450));
      if (mounted) Navigator.of(context).maybePop();
    } catch (_) {
      if (!mounted) return;
      _showAppToast(
        context,
        message: 'افزودن متن انجام نشد. دوباره تلاش کنید.',
        success: false,
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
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
        focusNode: _rootFocus,
        autofocus: true,
        onKeyEvent: _handleRootKey,
        child: KitModal(
          title: 'افزودن متن',
          subtitle: 'متن دلخواه را وارد و تنظیمات ظاهری را انتخاب کنید',
          headerLeading: const KitLeadingIcon(icon: Icons.text_fields_rounded),
          onClose: _requestClose,
          width: _kModalMaxWidth,
          height: _kModalMaxHeight,
          body: _buildBody(),
          footer: Row(
            children: [
              KitSecondaryButton(
                label: 'انصراف',
                width: 0,
                height: 46,
                onPressed: _isSubmitting ? null : _requestClose,
              ),
              const Spacer(),
              KitPrimaryButton(
                label: 'افزودن متن',
                icon: Icons.text_format_rounded,
                width: 0,
                height: 46,
                loading: _isSubmitting,
                onPressed: _isSubmitting ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── 2. Body دو ستونه ─────────────────────────────────────────

  Widget _buildBody() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        if (width < 950) {
          return SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _panel(child: _buildFormColumn()),
                const SizedBox(height: 24),
                _panel(child: _buildPreviewColumn(fixedHeight: 560)),
              ],
            ),
          );
        }
        final int formFlex = width >= 1330 ? 55 : 57;
        final int previewFlex = width >= 1330 ? 45 : 43;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: formFlex,
              child: _panel(child: _buildFormColumn()),
            ),
            const SizedBox(width: 24),
            Expanded(
              flex: previewFlex,
              child: _panel(child: _buildPreviewColumn()),
            ),
          ],
        );
      },
    );
  }

  Widget _panel({required Widget child}) {
    final palette = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: palette.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.outline),
      ),
      padding: const EdgeInsets.all(24),
      child: child,
    );
  }

  // ============================================================
  // 🎛 ستون فرم (راست)
  // ============================================================

  Widget _buildFormColumn() {
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTextField(),
          const SizedBox(height: 30),
          _buildFontRow(),
          const SizedBox(height: 30),
          _buildStyleRow(),
          const SizedBox(height: 30),
          _buildVAlignSection(),
          const SizedBox(height: 30),
          _buildDecorationRow(),
        ],
      ),
    );
  }

  // ── 3. متن (Textarea) ────────────────────────────────────────

  Widget _buildTextField() {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _FieldLabel('متن'),
        const SizedBox(height: 10),
        Container(
          height: 105,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            color: palette.inputBackground,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: palette.outline),
          ),
          child: TextField(
            controller: _textController,
            maxLength: _kMaxCharacters,
            textAlign: TextAlign.right,
            textAlignVertical: TextAlignVertical.top,
            maxLines: 3,
            cursorColor: palette.primary500,
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: palette.onSurface,
              height: 1.5,
            ),
            decoration:
                kitBareInputDecoration(
                  context,
                  hintText: 'متن نمونه شما',
                ).copyWith(
                  counterText: '',
                  isCollapsed: true,
                  hintStyle: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 18,
                    color: palette.onSurfaceVariant.withValues(alpha: 0.55),
                  ),
                ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                'متن مورد نظر خود را وارد کنید.',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 13,
                  color: palette.onSurfaceVariant.withValues(alpha: 0.9),
                ),
              ),
            ),
            Text(
              '$_charCount/$_kMaxCharacters',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: palette.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── 4. فونت و اندازه متن ─────────────────────────────────────

  Widget _buildFontRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          flex: 58,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _FieldLabel('فونت'),
              const SizedBox(height: 10),
              _FontDropdown(
                value: _fontKey,
                onChanged: (v) => setState(() => _fontKey = v),
              ),
            ],
          ),
        ),
        const SizedBox(width: 22),
        Expanded(
          flex: 42,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _FieldLabel('اندازه متن'),
              const SizedBox(height: 10),
              _StepperNumberField(
                controller: _sizeController,
                onUp: () => _stepValue(
                  controller: _sizeController,
                  step: 1,
                  min: 8,
                  max: 300,
                  decimals: 0,
                  increment: true,
                ),
                onDown: () => _stepValue(
                  controller: _sizeController,
                  step: 1,
                  min: 8,
                  max: 300,
                  decimals: 0,
                  increment: false,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── 5. استایل متن و تراز متن ─────────────────────────────────

  Widget _buildStyleRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _FieldLabel('استایل متن'),
              const SizedBox(height: 10),
              Row(
                children: [
                  _TextToggleButton(
                    width: 105,
                    active: _bold,
                    onTap: () => setState(() => _bold = !_bold),
                    child: Text(
                      'B',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        fontStyle: FontStyle.normal,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  _TextToggleButton(
                    width: 105,
                    active: _italic,
                    onTap: () => setState(() => _italic = !_italic),
                    child: Text(
                      'I',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 23,
                        fontWeight: FontWeight.w600,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 24),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _FieldLabel('تراز متن'),
              const SizedBox(height: 10),
              Row(
                children: [
                  _IconToggleButton(
                    width: 105,
                    active: _hAlign == _TextHAlign.right,
                    icon: Icons.format_align_right_rounded,
                    semanticLabel: 'تراز راست',
                    onTap: () => setState(() => _hAlign = _TextHAlign.right),
                  ),
                  const SizedBox(width: 14),
                  _IconToggleButton(
                    width: 105,
                    active: _hAlign == _TextHAlign.center,
                    icon: Icons.format_align_center_rounded,
                    semanticLabel: 'تراز وسط',
                    onTap: () => setState(() => _hAlign = _TextHAlign.center),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── 6. تراز عمودی ────────────────────────────────────────────

  Widget _buildVAlignSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _FieldLabel('تراز عمودی'),
        const SizedBox(height: 10),
        Row(
          children: [
            _IconToggleButton(
              width: 110,
              active: _vAlign == _TextVAlign.top,
              icon: Icons.vertical_align_top_rounded,
              semanticLabel: 'تراز عمودی بالا',
              onTap: () => setState(() => _vAlign = _TextVAlign.top),
            ),
            const SizedBox(width: 14),
            _IconToggleButton(
              width: 110,
              active: _vAlign == _TextVAlign.center,
              icon: Icons.vertical_align_center_rounded,
              semanticLabel: 'تراز عمودی وسط',
              onTap: () => setState(() => _vAlign = _TextVAlign.center),
            ),
            const SizedBox(width: 14),
            _IconToggleButton(
              width: 110,
              active: _vAlign == _TextVAlign.bottom,
              icon: Icons.vertical_align_bottom_rounded,
              semanticLabel: 'تراز عمودی پایین',
              onTap: () => setState(() => _vAlign = _TextVAlign.bottom),
            ),
          ],
        ),
      ],
    );
  }

  // ── 7. Decoration و فاصله‌ها ──────────────────────────────────

  Widget _buildDecorationRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _FieldLabel('Decoration'),
            const SizedBox(height: 10),
            Row(
              children: [
                _TextToggleButton(
                  width: 64,
                  active: _underline,
                  onTap: () => setState(() => _underline = !_underline),
                  child: Text(
                    'U',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline,
                      decorationThickness: 2,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                _TextToggleButton(
                  width: 64,
                  active: _strikethrough,
                  onTap: () => setState(() => _strikethrough = !_strikethrough),
                  child: Text(
                    'S',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.lineThrough,
                      decorationThickness: 2,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                _TextToggleButton(
                  width: 64,
                  active: _colorAccent,
                  onTap: () => setState(() => _colorAccent = !_colorAccent),
                  child: Text(
                    'A',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline,
                      decorationStyle: TextDecorationStyle.solid,
                      decorationThickness: 2,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(width: 24),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _FieldLabel('فاصله حروف'),
              const SizedBox(height: 10),
              _StepperNumberField(
                controller: _letterController,
                decimals: 1,
                allowNegative: true,
                onUp: () => _stepValue(
                  controller: _letterController,
                  step: 0.5,
                  min: -10,
                  max: 50,
                  decimals: 1,
                  increment: true,
                ),
                onDown: () => _stepValue(
                  controller: _letterController,
                  step: 0.5,
                  min: -10,
                  max: 50,
                  decimals: 1,
                  increment: false,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 24),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _FieldLabel('فاصله خطوط'),
              const SizedBox(height: 10),
              _StepperNumberField(
                controller: _lineController,
                decimals: 1,
                onUp: () => _stepValue(
                  controller: _lineController,
                  step: 0.1,
                  min: 0.5,
                  max: 4,
                  decimals: 1,
                  increment: true,
                ),
                onDown: () => _stepValue(
                  controller: _lineController,
                  step: 0.1,
                  min: 0.5,
                  max: 4,
                  decimals: 1,
                  increment: false,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // 👁 ستون پیش‌نمایش زنده (چپ)
  // ============================================================

  Widget _buildPreviewColumn({double? fixedHeight}) {
    final palette = context.palette;
    final Widget canvas = fixedHeight == null
        ? Expanded(
            child: Center(
              child: AspectRatio(aspectRatio: 1, child: _buildCanvas()),
            ),
          )
        : SizedBox(
            height: fixedHeight,
            child: Center(
              child: AspectRatio(aspectRatio: 1, child: _buildCanvas()),
            ),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.visibility_outlined, size: 21, color: palette.onSurface),
            const SizedBox(width: 10),
            Text(
              'پیش‌نمایش زنده',
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: palette.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'نمایش متن با تنظیمات انتخاب‌شده',
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 16,
            color: palette.onSurfaceVariant.withValues(alpha: 0.95),
          ),
        ),
        const SizedBox(height: 22),
        canvas,
        const SizedBox(height: 18),
        _buildInfoBox(),
      ],
    );
  }

  Widget _buildCanvas() {
    final palette = context.palette;
    Alignment alignment;
    EdgeInsets padding;
    switch (_vAlign) {
      case _TextVAlign.top:
        alignment = Alignment.topCenter;
        padding = const EdgeInsets.only(top: 42, bottom: 24);
        break;
      case _TextVAlign.bottom:
        alignment = Alignment.bottomCenter;
        padding = const EdgeInsets.only(top: 24, bottom: 42);
        break;
      case _TextVAlign.center:
        alignment = const Alignment(0, -0.16);
        padding = const EdgeInsets.symmetric(vertical: 40);
        break;
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: palette.outlineVariant),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double canvasWidth = constraints.maxWidth;
            return CustomPaint(
              painter: _CheckerPainter(
                cell: 24,
                colorA: palette.surfaceContainerLowest,
                colorB: palette.surfaceContainerLow,
              ),
              child: Container(
                width: double.infinity,
                height: double.infinity,
                color: Colors.transparent,
                alignment: alignment,
                padding: padding,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _previewText,
                          textDirection: TextDirection.rtl,
                          textAlign: _hAlign == _TextHAlign.right
                              ? TextAlign.right
                              : TextAlign.center,
                          style: TextStyle(
                            fontFamily: _kFontFamilies[_fontKey] ?? _kFont,
                            fontSize: _previewFontSize,
                            fontWeight: _bold
                                ? FontWeight.w700
                                : FontWeight.w400,
                            fontStyle: _italic
                                ? FontStyle.italic
                                : FontStyle.normal,
                            color: _colorAccent
                                ? palette.primary500
                                : palette.onSurface,
                            letterSpacing: _letterSpacingValue,
                            height: _lineHeightValue,
                            decoration: TextDecoration.combine([
                              if (_underline) TextDecoration.underline,
                              if (_strikethrough) TextDecoration.lineThrough,
                            ]),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: canvasWidth * 0.70,
                      height: 20,
                      child: CustomPaint(
                        painter: _OrnamentDividerPainter(
                          color: palette.primary500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildInfoBox() {
    final palette = context.palette;
    return Container(
      height: 80,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: palette.waitingContainer,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: palette.waiting.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 26, color: palette.waiting),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'این پیش‌نمایش تقریبی از نمایش متن در گواهینامه است.',
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                color: palette.onSurfaceVariant,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 📱 موبایل — MobileDialogSheet
  // ============================================================

  Widget _buildMobileSheet() {
    return MobileDialogSheet(
      headerIcon: Icons.text_fields_rounded,
      title: 'افزودن متن',
      subtitle: 'متن و تنظیمات ظاهری را انتخاب کنید',
      onClose: _requestClose,
      children: [
        MDialogTextField(
          controller: _textController,
          label: 'متن',
          hint: 'متن دلخواه...',
          maxLines: 4,
        ),
        const SizedBox(height: MDialogs.innerGap),
        const MDialogFieldLabel(text: 'فونت'),
        MDialogOptionChips(
          options: [for (final f in _kFontOptions) (f, f)],
          value: _fontKey,
          onChanged: (v) => setState(() => _fontKey = v),
        ),
        const SizedBox(height: MDialogs.innerGap),
        Row(
          children: [
            Expanded(
              child: MDialogTextField(
                controller: _sizeController,
                label: 'اندازه',
                hint: '36',
                keyboardType: TextInputType.number,
                ltr: true,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: MDialogTextField(
                controller: _letterController,
                label: 'فاصله حروف',
                hint: '0',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                ltr: true,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: MDialogTextField(
                controller: _lineController,
                label: 'فاصله خطوط',
                hint: '1.6',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                ltr: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: MDialogs.innerGap),
        const MDialogFieldLabel(text: 'تراز افقی'),
        MDialogOptionChips(
          options: const [('right', 'راست'), ('center', 'وسط')],
          value: _hAlign.name,
          onChanged: (v) => setState(
            () => _hAlign = v == 'center'
                ? _TextHAlign.center
                : _TextHAlign.right,
          ),
        ),
        const SizedBox(height: MDialogs.innerGap),
        const MDialogFieldLabel(text: 'تراز عمودی'),
        MDialogOptionChips(
          options: const [
            ('top', 'بالا'),
            ('center', 'وسط'),
            ('bottom', 'پایین'),
          ],
          value: _vAlign.name,
          onChanged: (v) => setState(
            () => _vAlign = v == 'bottom'
                ? _TextVAlign.bottom
                : v == 'center'
                ? _TextVAlign.center
                : _TextVAlign.top,
          ),
        ),
        const SizedBox(height: MDialogs.innerGap),
        MDialogCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Column(
            children: [
              MDialogToggleRow(
                text: 'بولد',
                icon: Icons.format_bold_rounded,
                value: _bold,
                onChanged: (v) => setState(() => _bold = v),
              ),
              MDialogToggleRow(
                text: 'ایتالیک',
                icon: Icons.format_italic_rounded,
                value: _italic,
                onChanged: (v) => setState(() => _italic = v),
              ),
              MDialogToggleRow(
                text: 'زیرخط',
                icon: Icons.format_underlined_rounded,
                value: _underline,
                onChanged: (v) => setState(() => _underline = v),
              ),
              MDialogToggleRow(
                text: 'خط‌خورده',
                icon: Icons.format_strikethrough_rounded,
                value: _strikethrough,
                onChanged: (v) => setState(() => _strikethrough = v),
              ),
              MDialogToggleRow(
                text: 'رنگ تأکیدی',
                icon: Icons.format_color_text_rounded,
                value: _colorAccent,
                onChanged: (v) => setState(() => _colorAccent = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: MDialogs.innerGap),
        MDialogCard(
          padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 14),
          child: Text(
            _previewText,
            textAlign: _hAlign == _TextHAlign.center
                ? TextAlign.center
                : TextAlign.right,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style:
                MDialogs.text(
                  (_previewFontSize * 0.45).clamp(14, 26),
                  _bold ? FontWeight.w800 : FontWeight.w500,
                  _colorAccent ? context.primary : MDialogs.navy,
                ).copyWith(
                  fontFamily: _kFontFamilies[_fontKey] ?? 'Vazirmatn',
                  letterSpacing: _letterSpacingValue,
                  height: _lineHeightValue,
                ),
          ),
        ),
        const SizedBox(height: 10),
        const MDialogAlert(
          text: 'این پیش‌نمایش تقریبی از نمایش متن در گواهینامه است.',
        ),
        const SizedBox(height: MDialogs.blockGap),
        MDialogPrimaryButton(
          label: _isSubmitting ? 'در حال افزودن…' : 'افزودن متن',
          icon: Icons.text_format_rounded,
          background: context.primary,
          onPressed: _isSubmitting ? null : _submit,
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
}

// ============================================================
// 🧩 ویجت‌های کمکی — همگی از تم اپ رنگ می‌گیرند
// ============================================================

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => KitFieldLabel(text);
}

/// Dropdown سفارشی فونت — ارتفاع ۵۸، فلش در سمت چپ
class _FontDropdown extends StatelessWidget {
  const _FontDropdown({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return PopupMenuButton<String>(
      initialValue: value,
      position: PopupMenuPosition.under,
      constraints: const BoxConstraints(minWidth: 260),
      color: palette.popupBackground,
      elevation: 10,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: palette.outlineVariant),
      ),
      onSelected: onChanged,
      itemBuilder: (context) => [
        for (final option in _kFontOptions)
          PopupMenuItem<String>(
            value: option,
            height: 48,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    option,
                    style: TextStyle(
                      fontFamily: _kFontFamilies[option] ?? _kFont,
                      fontSize: option == 'نستعلیق' || option == 'Nastaliq'
                          ? 18
                          : 15.5,
                      fontWeight: FontWeight.w500,
                      color: palette.onSurface,
                      height: option == 'نستعلیق' || option == 'Nastaliq'
                          ? 1.8
                          : null,
                    ),
                  ),
                ),
                if (option == value)
                  Icon(
                    Icons.check_rounded,
                    size: 20,
                    color: palette.primary500,
                  ),
              ],
            ),
          ),
      ],
      child: Container(
        height: _kControlHeight,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: palette.inputBackground,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: palette.outline),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value,
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w500,
                  color: palette.onSurface,
                ),
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 24,
              color: palette.onSurface,
            ),
          ],
        ),
      ),
    );
  }
}

/// فیلد عددی با Stepper عمودی (فلش بالا/پایین در سمت چپ)
class _StepperNumberField extends StatelessWidget {
  const _StepperNumberField({
    required this.controller,
    required this.onUp,
    required this.onDown,
    this.decimals = 0,
    this.allowNegative = false,
  });

  final TextEditingController controller;
  final VoidCallback onUp;
  final VoidCallback onDown;
  final int decimals;
  final bool allowNegative;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      height: _kControlHeight,
      decoration: BoxDecoration(
        color: palette.inputBackground,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: palette.outline),
      ),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: TextField(
                controller: controller,
                textAlign: TextAlign.right,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    RegExp(allowNegative ? r'[\d٠-٩۰-۹.\-]' : r'[\d٠-٩۰-۹.]'),
                  ),
                ],
                cursorColor: palette.primary500,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: palette.onSurface,
                ),
                decoration: kitBareInputDecoration(
                  context,
                ).copyWith(isCollapsed: true),
              ),
            ),
          ),
          SizedBox(
            width: 44,
            height: _kControlHeight,
            child: Column(
              children: [
                Expanded(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(9),
                      ),
                      onTap: onUp,
                      child: SizedBox(
                        width: double.infinity,
                        child: Icon(
                          Icons.keyboard_arrow_up_rounded,
                          size: 20,
                          color: palette.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
                Container(height: 1, color: palette.divider),
                Expanded(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(9),
                      ),
                      onTap: onDown,
                      child: SizedBox(
                        width: double.infinity,
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 20,
                          color: palette.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Toggle Button متنی (B / I / U / S / A)
class _TextToggleButton extends StatelessWidget {
  const _TextToggleButton({
    required this.width,
    required this.active,
    required this.onTap,
    required this.child,
  });

  final double width;
  final bool active;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: active ? palette.accentContainer : palette.inputBackground,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: Container(
          width: width,
          height: _kControlHeight,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: active ? palette.primaryOutline : palette.outline,
            ),
          ),
          child: DefaultTextStyle(
            style: TextStyle(
              color: active ? palette.primary700 : palette.onSurface,
              fontFamily: _kFont,
            ),
            child: IconTheme.merge(
              data: IconThemeData(
                color: active ? palette.primary700 : palette.onSurface,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Toggle Button آیکنی (تراز افقی / عمودی)
class _IconToggleButton extends StatelessWidget {
  const _IconToggleButton({
    required this.width,
    required this.active,
    required this.icon,
    required this.onTap,
    required this.semanticLabel,
  });

  final double width;
  final bool active;
  final IconData icon;
  final VoidCallback onTap;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: active ? palette.accentContainer : palette.inputBackground,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: Semantics(
          button: true,
          selected: active,
          label: semanticLabel,
          child: Container(
            width: width,
            height: _kControlHeight,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: active ? palette.primaryOutline : palette.outline,
              ),
            ),
            child: Icon(
              icon,
              size: 26,
              color: active ? palette.primary700 : palette.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

/// پس‌زمینه شطرنجی Transparency Canvas
class _CheckerPainter extends CustomPainter {
  const _CheckerPainter({
    required this.cell,
    required this.colorA,
    required this.colorB,
  });

  final double cell;
  final Color colorA;
  final Color colorB;

  @override
  void paint(Canvas canvas, Size size) {
    final paintA = Paint()..color = colorA;
    final paintB = Paint()..color = colorB;
    final cols = (size.width / cell).ceil();
    final rows = (size.height / cell).ceil();
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final isEven = (r + c) % 2 == 0;
        canvas.drawRect(
          Rect.fromLTWH(c * cell, r * cell, cell, cell),
          isEven ? paintA : paintB,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CheckerPainter old) =>
      old.cell != cell || old.colorA != colorA || old.colorB != colorB;
}

/// Divider تزئینی: خط — حلقه‌ها — لوزی پر — قرینه — خط
class _OrnamentDividerPainter extends CustomPainter {
  const _OrnamentDividerPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final double cy = size.height / 2;
    final double w = size.width;
    final double lineEnd = w * 0.30;

    // خط افقی دو طرف
    canvas.drawLine(Offset(0, cy), Offset(lineEnd, cy), strokePaint);
    canvas.drawLine(Offset(w - lineEnd, cy), Offset(w, cy), strokePaint);

    // حلقه‌های ∞ شکل دو طرف
    void drawRings(double cx, bool mirror) {
      final dir = mirror ? -1.0 : 1.0;
      canvas.drawCircle(Offset(cx + dir * 4, cy), 4.2, strokePaint);
      canvas.drawCircle(Offset(cx + dir * 10.5, cy), 4.2, strokePaint);
      canvas.drawCircle(Offset(cx + dir * 19, cy), 1.6, fillPaint);
    }

    drawRings(lineEnd + 6, false);
    drawRings(w - lineEnd - 6, true);

    // لوزی پر مرکزی
    final double dx = 7.0;
    final double dy = 9.0;
    final path = Path()
      ..moveTo(w / 2, cy - dy)
      ..lineTo(w / 2 + dx, cy)
      ..lineTo(w / 2, cy + dy)
      ..lineTo(w / 2 - dx, cy)
      ..close();
    canvas.drawPath(path, fillPaint);
  }

  @override
  bool shouldRepaint(covariant _OrnamentDividerPainter old) =>
      old.color != color;
}

// ============================================================
// 🔔 Toast سبک — هم‌تم با الگوی دیالوگ ایجاد قالب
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
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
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
