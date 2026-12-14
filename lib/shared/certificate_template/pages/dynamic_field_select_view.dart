// lib/app/pages/customer/certificate_template/dynamic_field_select_view.dart
//
// «انتخاب فیلد پویا» — Dialog / Modal دسکتاپ فارسی RTL
// Canvas مرجع ≈ 1536×1280 | Modal ≈ 93% عرض (max 1460) | ارتفاع ≈ 90vh
// ستون چپ (49%): جستجو + ۶ کارت فیلد | ستون راست (51%): پیش‌نمایش گواهینامه

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

const String _kFont = 'Vazirmatn';

const Color _kNavy = Color(0xFF0B214A);
const Color _kTextPrimary = Color(0xFF0A1E46);
const Color _kMuted = Color(0xFF7D899D);
const Color _kKeyColor = Color(0xFF6E7D96);
const Color _kModalBorder = Color(0xFFE8EDF3);
const Color _kInfoBg = Color(0xFFF3F5FE);
const Color _kInfoIcon = Color(0xFF7280E6);
const Color _kPillBg = Color(0xFFEEF2F9);

// ============================================================
// 🗂 مدل فیلد پویا
// ============================================================

class _DynamicField {
  const _DynamicField({
    required this.id,
    required this.title,
    required this.key,
    required this.display,
    required this.description,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.isRequired,
  });

  final String id;
  final String title;
  final String key;
  final String display;
  final String description;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final bool isRequired;
}

const List<_DynamicField> _kFields = [
  _DynamicField(
    id: 'student_name',
    title: 'نام دریافت‌کننده',
    key: 'student_name',
    display: 'نام دریافت‌کننده',
    description: 'نام و نام خانوادگی فرد دریافت‌کننده گواهینامه',
    icon: Icons.person_outline_rounded,
    iconBg: MDialogs.mintTint,
    iconColor: MDialogs.mintInk,
    isRequired: true,
  ),
  _DynamicField(
    id: 'course_title',
    title: 'عنوان دوره',
    key: 'course_title',
    display: 'عنوان دوره',
    description: 'عنوان کامل دوره آموزشی',
    icon: Icons.school_outlined,
    iconBg: MDialogs.lightBlue,
    iconColor: MDialogs.azureInk,
    isRequired: true,
  ),
  _DynamicField(
    id: 'issue_date',
    title: 'تاریخ صدور',
    key: 'issue_date',
    display: 'تاریخ صدور',
    description: 'تاریخ صدور گواهینامه',
    icon: Icons.calendar_today_outlined,
    iconBg: MDialogs.lightPurple,
    iconColor: MDialogs.violetInk,
    isRequired: true,
  ),
  _DynamicField(
    id: 'completion_date',
    title: 'تاریخ تکمیل دوره',
    key: 'completion_date',
    display: 'تاریخ تکمیل دوره',
    description: 'تاریخ اتمام و تکمیل دوره توسط کاربر',
    icon: Icons.event_available_outlined,
    iconBg: MDialogs.goldTint,
    iconColor: MDialogs.amberInk,
    isRequired: false,
  ),
  _DynamicField(
    id: 'certificate_number',
    title: 'شماره گواهینامه',
    key: 'certificate_number',
    display: 'شماره گواهینامه',
    description: 'شماره یکتای گواهینامه صادر شده',
    icon: Icons.description_outlined,
    iconBg: MDialogs.pinkTint,
    iconColor: MDialogs.roseInk,
    isRequired: true,
  ),
  _DynamicField(
    id: 'verification_code',
    title: 'کد اعتبارسنجی',
    key: 'verification_code',
    display: 'کد اعتبارسنجی',
    description: 'کد بررسی صحت و اعتبار گواهینامه',
    icon: Icons.shield_outlined,
    iconBg: MDialogs.mintTint,
    iconColor: MDialogs.emeraldInk,
    isRequired: false,
  ),
];

// ============================================================
// 📄 صفحه میزبان (Route) — دسکتاپ: Modal | موبایل: Bottom Sheet
// ============================================================

Future<String?> showDynamicFieldSelectDialog(BuildContext context) {
  if (DialogKit.isDesktopShell(context)) {
    return DialogKit.show<String>(
      context,
      (_) => const DynamicFieldSelectDialog(),
    );
  }
  return showMobileDialog<String>(context, const DynamicFieldSelectDialog());
}

class DynamicFieldSelectView extends StatelessWidget {
  const DynamicFieldSelectView({super.key});

  @override
  Widget build(BuildContext context) {
    if (DialogKit.isDesktopShell(context)) {
      return DeclarativeDialogPage(dialog: (_) => DynamicFieldSelectDialog());
    }
    return const MobileDialogOpenerPage(dialog: DynamicFieldSelectDialog());
  }
}

// ============================================================
// 🪟 دیالوگ اصلی
// ============================================================

class DynamicFieldSelectDialog extends StatefulWidget {
  const DynamicFieldSelectDialog({super.key});

  @override
  State<DynamicFieldSelectDialog> createState() =>
      _DynamicFieldSelectDialogState();
}

class _DynamicFieldSelectDialogState extends State<DynamicFieldSelectDialog> {
  String _query = '';
  String _selectedId = 'student_name';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  _DynamicField get _selected => _kFields.firstWhere(
    (f) => f.id == _selectedId,
    orElse: () => _kFields.first,
  );

  List<_DynamicField> get _filtered {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _kFields;
    return _kFields
        .where(
          (f) =>
              f.title.toLowerCase().contains(q) ||
              f.key.toLowerCase().contains(q) ||
              f.display.toLowerCase().contains(q) ||
              f.description.toLowerCase().contains(q),
        )
        .toList();
  }

  void _select(_DynamicField field) {
    if (field.id == _selectedId) return;
    setState(() => _selectedId = field.id);
  }

  KeyEventResult _handleRootKey(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      Navigator.of(context).maybePop();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _confirmAdd() async {
    _showToast('فیلد «${_selected.title}» به قالب گواهینامه اضافه شد.');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (mounted) Navigator.of(context).pop(_selected.key);
  }

  void _showToast(String message) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => Positioned.fill(
        child: IgnorePointer(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 44),
              child: Material(
                color: Colors.transparent,
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E9F78),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x330E9F78),
                          blurRadius: 24,
                          offset: Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 22,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            message,
                            style: const TextStyle(
                              fontFamily: _kFont,
                              fontSize: 15.5,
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
        ),
      ),
    );
    overlay.insert(entry);
    Timer(const Duration(milliseconds: 2600), () {
      if (entry.mounted) entry.remove();
    });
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
          title: 'انتخاب فیلد پویا',
          subtitle: 'فیلد مورد نظر را انتخاب کنید تا به قالب اضافه شود',
          headerLeading: const KitLeadingIcon(icon: Icons.data_object_rounded),
          onClose: () => Navigator.of(context).maybePop(),
          width: 1450,
          height: 1180,
          body: _buildBody(),
          footer: Row(
            children: [
              KitSecondaryButton(
                label: 'انصراف',
                width: 0,
                height: 46,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              const Spacer(),
              KitPrimaryButton(
                label: 'افزودن فیلد',
                icon: Icons.add_rounded,
                trailingIcon: true,
                width: 0,
                height: 46,
                onPressed: _confirmAdd,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── موبایل: MobileDialogSheet ────────────────────────────────

  Widget _buildMobileSheet() {
    final field = _selected;
    return MobileDialogSheet(
      headerIcon: Icons.data_object_rounded,
      title: 'انتخاب فیلد پویا',
      subtitle: 'فیلد مورد نظر را برای افزودن به قالب انتخاب کنید',
      onClose: () => Navigator.of(context).maybePop(),
      children: [
        MDialogTextField(
          controller: _searchCtrl,
          hint: 'جستجوی فیلد...',
          onChanged: (v) => setState(() => _query = v),
          suffix: const Icon(
            Icons.search_rounded,
            size: 20,
            color: MDialogs.secondary,
          ),
        ),
        const SizedBox(height: MDialogs.innerGap),
        if (_filtered.isEmpty)
          const MDialogAlert(text: 'فیلدی با این جستجو یافت نشد.')
        else
          for (final f in _filtered)
            Padding(
              padding: const EdgeInsets.only(bottom: MDialogs.innerGap),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _select(f),
                child: MDialogCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  borderColor: f.id == _selectedId
                      ? context.success
                      : MDialogs.border,
                  child: Row(
                    children: [
                      MDialogIconSquare(
                        icon: f.icon,
                        background: f.iconBg,
                        color: f.iconColor,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              f.title,
                              style: MDialogs.text(
                                MDialogs.bodySize,
                                FontWeight.w700,
                                MDialogs.navy,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              f.description,
                              style: MDialogs.text(
                                MDialogs.microSize,
                                FontWeight.w400,
                                MDialogs.secondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (f.isRequired)
                        MDialogPill(
                          text: 'الزامی',
                          background: context.errorContainer,
                          color: context.error,
                          fontSize: 10.5,
                        ),
                      const SizedBox(width: 6),
                      Icon(
                        f.id == _selectedId
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 20,
                        color: f.id == _selectedId
                            ? context.success
                            : MDialogs.muted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        const SizedBox(height: MDialogs.innerGap),
        MDialogCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Column(
            children: [
              MDialogFieldRow(
                icon: field.icon,
                iconColor: field.iconColor,
                iconBg: field.iconBg,
                label: 'نمایش در قالب',
                value: field.display,
              ),
              MDialogFieldRow(
                icon: Icons.key_rounded,
                label: 'کلید فیلد',
                value: field.key,
                showDivider: false,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const MDialogAlert(
          text:
              'ظاهر فیلد در پیش‌نمایش ممکن است با فونت و استایل قالب متفاوت باشد.',
        ),
        const SizedBox(height: MDialogs.blockGap),
        MDialogPrimaryButton(
          label: 'افزودن فیلد',
          icon: Icons.add_rounded,
          background: context.success,
          onPressed: _confirmAdd,
        ),
      ],
    );
  }

  // ── 2. Body دو ستونه ─────────────────────────────────────────

  Widget _buildBody() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool stacked = constraints.maxWidth < 1100;
        if (stacked) {
          return SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(28, 6, 28, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: 480, child: _buildFieldsColumn()),
                const SizedBox(height: 22),
                _buildPreviewColumn(),
              ],
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(28, 6, 28, 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 49, child: _buildFieldsColumn()),
              const SizedBox(width: 22),
              Expanded(flex: 51, child: _buildPreviewColumn()),
            ],
          ),
        );
      },
    );
  }

  // ── 3/4/5. ستون چپ: جستجو + لیست فیلدها ─────────────────────

  Widget _buildFieldsColumn() {
    final fields = _filtered;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSearchBox(),
        const SizedBox(height: 16),
        Expanded(
          child: fields.isEmpty
              ? _buildEmptyState(
)
              : SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (int i = 0; i < fields.length; i++) ...[
                        if (i > 0) const SizedBox(height: 12),
                        _FieldCard(
                          field: fields[i],
                          selected: fields[i].id == _selectedId,
                          onTap: () => _select(fields[i]),
                        ),
                      ],
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildSearchBox() {
    return SizedBox(
      height: 60,
      child: TextField(
        onChanged: (v) => setState(() => _query = v),
        textAlign: TextAlign.right,
        textAlignVertical: TextAlignVertical.center,
        cursorColor: context.palette.primary500,
        style: const TextStyle(
          fontFamily: _kFont,
          fontSize: 17,
          fontWeight: FontWeight.w500,
          color: _kTextPrimary,
        ),
        decoration: InputDecoration(
          hintText: 'جستجو در فیلدهای پویا...',
          hintStyle: const TextStyle(
            fontFamily: _kFont,
            fontSize: 16.5,
            fontWeight: FontWeight.w400,
            color: Color(0xFF93A1B5),
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 16,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFD8E0EA)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(
              color: context.palette.primary500,
              width: 1.4,
            ),
          ),
          suffixIcon: const Padding(
            padding: EdgeInsets.only(left: 18),
            child: Icon(
              Icons.search_rounded,
              size: 27,
              color: Color(0xFF8A97AB),
            ),
          ),
          suffixIconConstraints: const BoxConstraints(
            minWidth: 58,
            minHeight: 58,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(
) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.search_off_rounded, size: 46, color: Color(0xFFB7C2CE)),
          SizedBox(height: 12),
          Text(
            'فیلدی با این عنوان پیدا نشد.',
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 15.5,
              fontWeight: FontWeight.w500,
              color: _kMuted,
            ),
          ),
        ],
      ),
    );
  }

  // ── 12-16. ستون راست: کارت پیش‌نمایش ─────────────────────────

  Widget _buildPreviewColumn() {
    final field = _selected;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFBFCFE),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE3E8EF)),
      ),
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'پیش‌نمایش فیلد',
                        style: TextStyle(
                          fontFamily: _kFont,
                          fontSize: 23,
                          fontWeight: FontWeight.w700,
                          color: _kNavy,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'نمایش نحوه قرارگیری فیلد انتخاب‌شده در گواهینامه',
                        style: TextStyle(
                          fontFamily: _kFont,
                          fontSize: 17,
                          color: _kMuted,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Icon(
                    Icons.visibility_outlined,
                    size: 27,
                    color: _kNavy,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildCertificatePreview(field),
            const SizedBox(height: 14),
            _buildInfoBox(field),
            const SizedBox(height: 16),
            _buildInfoAlert(),
          ],
        ),
      ),
    );
  }

  // ── 13/14. تصویر گواهینامه + Text Box انتخاب‌شده ────────────

  Widget _buildCertificatePreview(_DynamicField field) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double areaW = constraints.maxWidth;
        final double areaH = (areaW / 1.775).clamp(340.0, 405.0);
        final double boxW = (areaW * 0.66).clamp(300.0, 660.0);
        const double boxH = 88;
        final double fontSize = (boxW / 13).clamp(24.0, 38.0);
        return Container(
          height: areaH,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _kModalBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: CustomPaint(
                    size: const Size(1420, 800),
                    painter: const _LuxuryCertificatePainter(),
                  ),
                ),
              ),
              Transform.translate(
                offset: Offset(0, -areaH * 0.045),
                child: _SelectionBox(
                  accent: context.palette.primary500,
                  label: '{{${field.display}}}',
                  width: boxW,
                  height: boxH,
                  fontSize: fontSize,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── 15. اطلاعات فیلد ─────────────────────────────────────────

  Widget _buildInfoBox(_DynamicField field) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE3E8EF)),
      ),
      child: Column(
        children: [
          _buildInfoRow('کلید فیلد:', '{{${field.key}}}', isCode: true),
          const SizedBox(height: 10),
          _buildInfoRow('نمایش در گواهینامه:', '{{${field.display}}}'),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {bool isCode = false}) {
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: _kFont,
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: _kMuted,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _kPillBg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    fontFamily: _kFont,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: _kTextPrimary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── 16. نوت اطلاع‌رسانی ──────────────────────────────────────

  Widget _buildInfoAlert() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: _kInfoBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'ظاهر فیلد در پیش‌نمایش ممکن است با فونت و استایل قالب متفاوت باشد.',
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF6E7B93),
                height: 1.7,
              ),
            ),
          ),
          const SizedBox(width: 16),
          const Icon(Icons.info_outline_rounded, size: 27, color: _kInfoIcon),
        ],
      ),
    );
  }
}

// ============================================================
// 🗂 کارت فیلد
// ============================================================

class _FieldCard extends StatefulWidget {
  const _FieldCard({
    required this.field,
    required this.selected,
    required this.onTap,
  });

  final _DynamicField field;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_FieldCard> createState() => _FieldCardState();
}

class _FieldCardState extends State<_FieldCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final f = widget.field;
    final selected = widget.selected;
    final palette = context.palette;
    return Semantics(
      button: true,
      checked: selected,
      label: f.title,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            constraints: const BoxConstraints(minHeight: 118),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              color: selected ? palette.primary50 : palette.cardBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                width: selected ? 1.5 : 1,
                color: selected
                    ? palette.primaryOutline
                    : (_hover ? palette.outline : palette.outlineVariant),
              ),
            ),
            child: Row(
              children: [
                Expanded(child: _buildTextBlock(f)),
                const SizedBox(width: 16),
                _buildIconSquare(f),
                const SizedBox(width: 16),
                KitRadioDot(selected: selected, size: 26),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextBlock(_DynamicField f) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                f.title,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: _kFont,
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: _kNavy,
                ),
              ),
            ),
            if (f.isRequired) ...[
              const SizedBox(width: 10),
              Container(
                height: 30,
                padding: const EdgeInsets.symmetric(horizontal: 13),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.palette.errorContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'ضروری',
                  style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: context.palette.error,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 7),
        Text(
          '{{${f.key}}}',
          textDirection: TextDirection.ltr,
          style: const TextStyle(
            fontFamily: _kFont,
            fontSize: 18,
            fontWeight: FontWeight.w500,
            color: _kKeyColor,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          f.description,
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 17,
            fontWeight: FontWeight.w400,
            color: _kMuted,
            height: 1.6,
          ),
        ),
      ],
    );
  }

  Widget _buildIconSquare(_DynamicField f) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: f.iconBg,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Icon(f.icon, size: 32, color: f.iconColor),
    );
  }
}

// ============================================================
// 🎛 Text Box حالت انتخاب روی گواهینامه
// ============================================================

class _SelectionBox extends StatelessWidget {
  const _SelectionBox({
    required this.label,
    required this.width,
    required this.height,
    required this.fontSize,
    required this.accent,
  });

  final String label;
  final double width;
  final double height;
  final double fontSize;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    const double hs = 12;
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: fontSize,
                    fontWeight: FontWeight.w800,
                    color: _kTextPrimary,
                    height: 1.2,
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _DashedSelectionPainter(accent)),
            ),
          ),
          Positioned(
            left: width / 2 - 1,
            top: -30,
            width: 2,
            height: 30,
            child: ColoredBox(color: accent),
          ),
          Positioned(
            left: width / 2 - 8,
            top: -46,
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: accent, width: 2.2),
              ),
            ),
          ),
          Positioned(left: -hs / 2, top: -hs / 2, child: _buildHandle()),
          Positioned(right: -hs / 2, top: -hs / 2, child: _buildHandle()),
          Positioned(left: -hs / 2, bottom: -hs / 2, child: _buildHandle()),
          Positioned(right: -hs / 2, bottom: -hs / 2, child: _buildHandle()),
          Positioned(
            left: width / 2 - hs / 2,
            top: -hs / 2,
            child: _buildHandle(),
          ),
          Positioned(
            left: width / 2 - hs / 2,
            bottom: -hs / 2,
            child: _buildHandle(),
          ),
          Positioned(
            left: -hs / 2,
            top: height / 2 - hs / 2,
            child: _buildHandle(),
          ),
          Positioned(
            right: -hs / 2,
            top: height / 2 - hs / 2,
            child: _buildHandle(),
          ),
        ],
      ),
    );
  }

  Widget _buildHandle() {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: accent,
        borderRadius: BorderRadius.circular(2.5),
        border: Border.all(color: Colors.white, width: 2),
      ),
    );
  }
}

class _DashedSelectionPainter extends CustomPainter {
  const _DashedSelectionPainter(this.accent);

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)),
      );
    const dash = 7.0;
    const gap = 5.5;
    for (final metric in path.computeMetrics()) {
      double dist = 0;
      while (dist < metric.length) {
        final next = math.min(dist + dash, metric.length);
        canvas.drawPath(metric.extractPath(dist, next), paint);
        dist = next + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedSelectionPainter oldDelegate) => false;
}

// ============================================================
// 🖼 نقاشی گواهینامه رسمی لوکس (کرم + سرمه‌ای + طلایی)
// ============================================================

class _LuxuryCertificatePainter extends CustomPainter {
  const _LuxuryCertificatePainter();

  static const Color _cNavy = Color(0xFF1E3A5F);
  static const Color _cNavy2 = Color(0xFF27496F);
  static const Color _cNavy3 = Color(0xFF315782);
  static const Color _cGold = Color(0xFFC9A24B);
  static const Color _cCream = Color(0xFFFBF7EC);

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double s = h / 800.0;

    canvas.drawRect(Offset.zero & size, Paint()..color = _cCream);

    _drawFrame(canvas, w, h, 14 * s, 7 * s, _cNavy, 8 * s);
    _drawFrame(canvas, w, h, 27 * s, 1.8 * s, _cGold, 4 * s);
    _drawFrame(
      canvas,
      w,
      h,
      42 * s,
      1.2 * s,
      _cGold.withValues(alpha: 0.85),
      3 * s,
    );

    _drawFabricCorner(canvas, w, h, s, isTopLeft: true);
    _drawFabricCorner(canvas, w, h, s, isTopLeft: false);
    _drawArabesque(canvas, w, h, s, isTopRight: true);
    _drawArabesque(canvas, w, h, s, isTopRight: false);
    _drawMandala(canvas, Offset(w / 2, h * 0.52), s);
    _drawTopOrnament(canvas, Offset(w / 2, 62 * s), s);

    _drawCenteredText(
      canvas,
      w,
      'گواهینامه',
      96 * s,
      74 * s,
      FontWeight.w800,
      _cNavy,
    );
    final linePaint = Paint()
      ..color = _cGold.withValues(alpha: 0.9)
      ..strokeWidth = 1.8 * s;
    canvas.drawLine(
      Offset(w / 2 - 150 * s, 196 * s),
      Offset(w / 2 - 26 * s, 196 * s),
      linePaint,
    );
    canvas.drawLine(
      Offset(w / 2 + 26 * s, 196 * s),
      Offset(w / 2 + 150 * s, 196 * s),
      linePaint,
    );
    canvas.drawCircle(Offset(w / 2, 196 * s), 4 * s, Paint()..color = _cGold);

    _drawCenteredText(
      canvas,
      w,
      'این گواهینامه به‌عنوان قدردانی از تلاش و پشتکار شما اهدا می‌گردد',
      224 * s,
      21 * s,
      FontWeight.w500,
      const Color(0xFF8A97AB),
    );
    _drawCenteredText(
      canvas,
      w,
      'برای تکمیل دوره تخصصی مدیریت کسب‌وکار',
      522 * s,
      24 * s,
      FontWeight.w600,
      const Color(0xFF6E7B93),
    );

    final tpSign = _makeTextPainter('امضاء', 23 * s, FontWeight.w600, _cNavy);
    tpSign.paint(canvas, Offset(150 * s, h - 130 * s));
    final tpDate = _makeTextPainter(
      'تاریخ صدور',
      23 * s,
      FontWeight.w600,
      _cNavy,
    );
    tpDate.paint(canvas, Offset(w - 150 * s - tpDate.width, h - 130 * s));

    final thin = Paint()
      ..color = _cNavy.withValues(alpha: 0.5)
      ..strokeWidth = 1.4 * s;
    canvas.drawLine(
      Offset(150 * s + tpSign.width + 24 * s, h - 84 * s),
      Offset(w / 2 - 60 * s, h - 84 * s),
      thin,
    );
    canvas.drawLine(
      Offset(w / 2 + 60 * s, h - 84 * s),
      Offset(w - 150 * s - tpDate.width - 24 * s, h - 84 * s),
      thin,
    );
  }

  void _drawFrame(
    Canvas canvas,
    double w,
    double h,
    double inset,
    double stroke,
    Color color,
    double radius,
  ) {
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(inset, inset, w - inset * 2, h - inset * 2),
      Radius.circular(radius),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = color,
    );
  }

  void _drawFabricCorner(
    Canvas canvas,
    double w,
    double h,
    double s, {
    required bool isTopLeft,
  }) {
    canvas.save();
    if (!isTopLeft) {
      canvas.translate(w, h);
      canvas.scale(-1, -1);
    }
    final radii = <double>[230, 196, 162];
    final colors = <Color>[_cNavy, _cNavy2, _cNavy3];
    for (int i = 0; i < 3; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: radii[i] * s),
        0,
        math.pi / 2,
        true,
        Paint()..color = colors[i],
      );
    }
    final stripe = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2 * s
      ..color = _cGold.withValues(alpha: 0.9);
    for (final r in const [214.0, 180.0, 146.0]) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: r * s),
        0,
        math.pi / 2,
        false,
        stripe,
      );
    }
    final dot = Paint()..color = _cGold;
    for (int i = 0; i <= 6; i++) {
      final angle = (math.pi / 2) * (i / 6);
      canvas.drawCircle(
        Offset(math.cos(angle), math.sin(angle)) * (244 * s),
        3.4 * s,
        dot,
      );
    }
    canvas.restore();
  }

  void _drawArabesque(
    Canvas canvas,
    double w,
    double h,
    double s, {
    required bool isTopRight,
  }) {
    canvas.save();
    if (isTopRight) {
      canvas.translate(w, 0);
      canvas.scale(-1, 1);
    } else {
      canvas.translate(0, h);
      canvas.scale(1, -1);
    }
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * s
      ..color = _cGold.withValues(alpha: 0.55);
    for (final r in const [70.0, 95.0, 120.0]) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: r * s),
        0,
        math.pi / 2,
        false,
        arc,
      );
    }
    canvas.drawCircle(
      Offset(67 * s, 67 * s),
      6 * s,
      Paint()..color = _cGold.withValues(alpha: 0.4),
    );
    canvas.restore();
  }

  void _drawMandala(Canvas canvas, Offset c, double s) {
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2 * s
      ..color = _cNavy.withValues(alpha: 0.06);
    for (final r in const [130.0, 190.0, 250.0, 310.0]) {
      canvas.drawCircle(c, r * s, ring);
    }
    final petal = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4 * s
      ..color = _cGold.withValues(alpha: 0.10);
    const petals = 24;
    for (int i = 0; i < petals; i++) {
      final a = (2 * math.pi / petals) * i;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + dir * (140 * s), c + dir * (250 * s), petal);
    }
  }

  void _drawTopOrnament(Canvas canvas, Offset c, double s) {
    final gold = Paint()..color = _cGold;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(math.pi / 4);
    canvas.drawRect(
      Rect.fromCenter(center: Offset.zero, width: 17 * s, height: 17 * s),
      gold,
    );
    canvas.restore();
    final line = Paint()
      ..strokeWidth = 1.6 * s
      ..color = _cGold.withValues(alpha: 0.8);
    canvas.drawLine(
      Offset(c.dx - 150 * s, c.dy),
      Offset(c.dx - 26 * s, c.dy),
      line,
    );
    canvas.drawLine(
      Offset(c.dx + 26 * s, c.dy),
      Offset(c.dx + 150 * s, c.dy),
      line,
    );
    canvas.drawCircle(Offset(c.dx - 158 * s, c.dy), 3.5 * s, gold);
    canvas.drawCircle(Offset(c.dx + 158 * s, c.dy), 3.5 * s, gold);
  }

  TextPainter _makeTextPainter(
    String text,
    double size,
    FontWeight weight,
    Color color,
  ) {
    return TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: _kFont,
          fontSize: size,
          fontWeight: weight,
          color: color,
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
  }

  void _drawCenteredText(
    Canvas canvas,
    double w,
    String text,
    double y,
    double size,
    FontWeight weight,
    Color color,
  ) {
    final tp = _makeTextPainter(text, size, weight, color);
    tp.paint(canvas, Offset(w / 2 - tp.width / 2, y));
  }

  @override
  bool shouldRepaint(covariant _LuxuryCertificatePainter oldDelegate) => false;
}
