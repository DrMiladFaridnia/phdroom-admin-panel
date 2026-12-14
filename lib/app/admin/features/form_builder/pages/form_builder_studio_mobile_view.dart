// Visual Form Builder — dedicated mobile app experience (not a squeezed desktop).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:form_builder/form_builder.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/form_builder/pages/form_builder_field_widgets.dart';
import 'package:smart_admin_app/app/admin/features/form_builder/pages/form_builder_studio_controller.dart';
import 'package:smart_admin_app/app/admin/features/form_builder/pages/form_builder_studio_shared.dart';

class FormBuilderStudioMobileView extends StatefulWidget {
  const FormBuilderStudioMobileView({
    super.key,
    this.existing,
    required this.onCancel,
    required this.onSave,
  });

  final FormDefinitionData? existing;
  final VoidCallback onCancel;
  final Future<void> Function(FormBuilderStudioResult result) onSave;

  @override
  State<FormBuilderStudioMobileView> createState() =>
      _FormBuilderStudioMobileViewState();
}

class _FormBuilderStudioMobileViewState
    extends State<FormBuilderStudioMobileView> {
  late final FormBuilderStudioController _c =
      FormBuilderStudioController(existing: widget.existing);

  /// 0 = بوم · 1 = تنظیمات
  int _tab = 0;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final ok = await _c.save(widget.onSave);
    if (!ok && mounted && _c.error != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              _c.error!,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontWeight: FontWeight.w700,
              ),
            ),
            behavior: SnackBarBehavior.floating,
            backgroundColor: context.error,
            margin: const EdgeInsets.all(14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        );
    }
  }

  Future<void> _preview() =>
      showFormBuilderStudioPreview(context, controller: _c);

  Future<void> _openPaletteSheet() async {
    final type = await showAdminDialog<FormFieldUiType>(
      context,
      title: 'افزودن فیلد',
      subtitle: 'نوع پرسش را انتخاب کنید',
      icon: Icons.add_box_outlined,
      width: 620,
      height: 600,
      body: const _PaletteSheetBody(),
      actions: [
        KitSecondaryButton(
          label: 'بستن',
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
    if (type != null && mounted) {
      _c.addField(type);
      HapticFeedback.selectionClick();
      await _openPropertiesSheet();
    }
  }

  Future<void> _openPropertiesSheet() async {
    if (_c.selected == null) return;
    await showAdminDialog<void>(
      context,
      title: 'ویژگی فیلد',
      subtitle: _c.selected?.type.labelFa,
      icon: Icons.tune_outlined,
      width: 620,
      height: 600,
      body: _PropertiesSheetBody(controller: _c),
      actions: [
        KitSecondaryButton(
          label: 'تمام',
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.dark.copyWith(
              statusBarColor: Colors.transparent,
            ),
            child: Scaffold(
              backgroundColor: context.studioMist,
              body: Stack(
                children: [
                  const Positioned.fill(child: _MobileAtmosphere()),
                  SafeArea(
                    bottom: false,
                    child: Column(
                      children: [
                        _MobileAppHeader(
                          controller: _c,
                          onBack: widget.onCancel,
                          onPreview: _c.saving ? null : _preview,
                          onSave: _c.saving ? null : _save,
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                          child: _SegmentTabs(
                            index: _tab,
                            onChanged: (i) => setState(() => _tab = i),
                            fieldCount: _c.fields.length,
                          ),
                        ),
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            child: _tab == 0
                                ? _MobileCanvas(
                                    key: const ValueKey('canvas'),
                                    controller: _c,
                                    onEditField: () async {
                                      await _openPropertiesSheet();
                                    },
                                  )
                                : _MobileSettings(
                                    key: const ValueKey('settings'),
                                    controller: _c,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _MobileDock(
                      bottomInset: bottomInset,
                      onAdd: _openPaletteSheet,
                      onEditSelected: _c.selected == null
                          ? null
                          : _openPropertiesSheet,
                      hasSelection: _c.selected != null,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Atmosphere ───────────────────────────────────────────────────────────────

class _MobileAtmosphere extends StatelessWidget {
  const _MobileAtmosphere();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.alphaBlend(
                context.primary.withValues(alpha: 0.08),
                context.studioMist,
              ),
              context.studioMist,
              Color.alphaBlend(
                context.atelierInk.withValues(alpha: 0.03),
                context.studioMist,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Header ──────────────────────────────────────────────────────────────────

class _MobileAppHeader extends StatelessWidget {
  const _MobileAppHeader({
    required this.controller,
    required this.onBack,
    required this.onPreview,
    required this.onSave,
  });

  final FormBuilderStudioController controller;
  final VoidCallback onBack;
  final Future<void> Function()? onPreview;
  final Future<void> Function()? onSave;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Row(
        children: [
          _RoundIconButton(
            icon: Icons.arrow_forward_rounded,
            onPressed: c.saving ? null : onBack,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.isEdit ? 'ویرایش فرم' : 'فرم‌ساز',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: context.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    FormBuilderStatusPill(status: c.status),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        c.titleCtrl.text.trim().isEmpty
                            ? 'فرم جدید'
                            : c.titleCtrl.text.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12,
                          color: context.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          _RoundIconButton(
            icon: Icons.visibility_outlined,
            onPressed: onPreview == null
                ? null
                : () {
                    onPreview!();
                  },
          ),
          const SizedBox(width: 6),
          OutlinedButton(
            onPressed: onSave == null
                ? null
                : () {
                    onSave!();
                  },
            style: OutlinedButton.styleFrom(
              foregroundColor: context.onSurface,
              side: BorderSide(color: context.outlineVariant),
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              c.saving ? '…' : 'ذخیره',
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.cardBackground,
      shape: const CircleBorder(),
      elevation: 0,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Ink(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: context.outlineVariant),
          ),
          child: Icon(icon, size: 20, color: context.onSurface),
        ),
      ),
    );
  }
}

// ── Tabs ────────────────────────────────────────────────────────────────────

class _SegmentTabs extends StatelessWidget {
  const _SegmentTabs({
    required this.index,
    required this.onChanged,
    required this.fieldCount,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final int fieldCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.outlineVariant.withValues(alpha: 0.8)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegItem(
              label: 'بوم ($fieldCount)',
              icon: Icons.view_agenda_rounded,
              selected: index == 0,
              onTap: () => onChanged(0),
            ),
          ),
          Expanded(
            child: _SegItem(
              label: 'تنظیمات',
              icon: Icons.tune_rounded,
              selected: index == 1,
              onTap: () => onChanged(1),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegItem extends StatelessWidget {
  const _SegItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: selected ? context.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: context.primary.withValues(alpha: 0.28),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: selected ? Colors.white : context.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : context.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Canvas tab ──────────────────────────────────────────────────────────────

class _MobileCanvas extends StatelessWidget {
  const _MobileCanvas({
    super.key,
    required this.controller,
    required this.onEditField,
  });

  final FormBuilderStudioController controller;
  final VoidCallback onEditField;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    if (c.fields.isEmpty) {
      return const _MobileEmptyCanvas();
    }
    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
      buildDefaultDragHandles: false,
      itemCount: c.fields.length,
      onReorderItem: (oldIndex, newIndex) => c.reorderField(oldIndex, newIndex),
      itemBuilder: (context, index) {
        final field = c.fields[index];
        final selected = index == c.selectedIndex;
        final accent = _mobileAccent(field.type, context);
        return Padding(
          key: ValueKey('m_canvas_${field.key}_$index'),
          padding: const EdgeInsets.only(bottom: 12),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                c.selectField(index);
                onEditField();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.cardBackground,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selected ? accent : context.outlineVariant,
                    width: selected ? 1.6 : 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: selected
                          ? accent.withValues(alpha: 0.16)
                          : context.atelierInk.withValues(alpha: 0.05),
                      blurRadius: selected ? 18 : 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ReorderableDragStartListener(
                      index: index,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Icon(
                          Icons.drag_indicator_rounded,
                          color: context.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: [
                            accent.withValues(alpha: 0.22),
                            accent.withValues(alpha: 0.08),
                          ],
                        ),
                      ),
                      child: Icon(
                        formBuilderPaletteIcon(field.type),
                        color: accent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            field.label,
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: context.onSurface,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            field.type.labelFa,
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 12,
                              color: context.onSurfaceVariant,
                            ),
                          ),
                          if (field.type.isInput) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'دسکتاپ: ${field.effectiveColumnSpan} از ۳',
                                    style: TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: accent,
                                    ),
                                  ),
                                ),
                                if (field.required)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: context.error.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      'اجباری',
                                      style: TextStyle(
                                        fontFamily: 'Vazirmatn',
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: context.error,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'حذف',
                      onPressed: () => c.removeField(index),
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: context.error,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MobileEmptyCanvas extends StatelessWidget {
  const _MobileEmptyCanvas();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 12, 28, 120),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    context.primary.withValues(alpha: 0.2),
                    context.primary.withValues(alpha: 0.05),
                  ],
                ),
              ),
              child: Icon(
                Icons.add_box_outlined,
                size: 40,
                color: context.primary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'هنوز فیلدی ندارید',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: context.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'با دکمه «افزودن فیلد» در پایین صفحه، نوع فیلد را انتخاب کنید.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13.5,
                height: 1.6,
                color: context.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Settings tab ────────────────────────────────────────────────────────────

class _MobileSettings extends StatelessWidget {
  const _MobileSettings({super.key, required this.controller});

  final FormBuilderStudioController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
      children: [
        _MobileCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KitTextField(
                controller: c.titleCtrl,
                label: 'عنوان فرم',
                hint: 'مثلاً فرم پذیرش',
                icon: Icons.title_rounded,
                required: true,
              ),
              const SizedBox(height: 12),
              KitTextField(
                controller: c.codeCtrl,
                label: 'کد فرم',
                hint: 'خودکار / قابل ویرایش',
                icon: Icons.tag_rounded,
                ltr: true,
                enabled: !c.isEdit,
                onChanged: (_) => c.markCodeTouched(),
              ),
              const SizedBox(height: 12),
              AdminOptionPicker(
                key: ValueKey('mobile_studio_purpose_${c.purpose}'),
                label: 'هدف',
                hint: 'انتخاب هدف فرم',
                searchHint: 'جستجوی هدف…',
                multiple: false,
                required: true,
                icon: Icons.flag_outlined,
                staticOptions: [
                  for (final item in FormBuilderStudioController.purposeItems)
                    TaxonomyOption(value: item.$1, label: item.$2),
                ],
                selected: [
                  TaxonomyOption(
                    value: c.purpose,
                    label: FormBuilderStudioController.purposeItems
                        .firstWhere(
                          (e) => e.$1 == c.purpose,
                          orElse: () =>
                              FormBuilderStudioController.purposeItems.last,
                        )
                        .$2,
                  ),
                ],
                onChanged: (v) {
                  if (v.isEmpty) return;
                  c.setPurpose('${v.first.value}');
                },
              ),
              const SizedBox(height: 12),
              KitTextField(
                controller: c.descCtrl,
                label: 'توضیحات',
                hint: 'اختیاری',
                icon: Icons.notes_outlined,
                maxLines: 3,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _MobileCard(
          child: Column(
            children: [
              _kitSwitchRow(
                context,
                'قفل پس از ثبت',
                c.lockOnSubmit,
                c.setLockOnSubmit,
              ),
              if (!c.isEdit || c.existing?.status == 'draft') ...[
                const SizedBox(height: 10),
                _kitSwitchRow(
                  context,
                  'انتشار پس از ذخیره',
                  c.publishAfterSave,
                  c.setPublishAfterSave,
                ),
              ],
            ],
          ),
        ),
        if (c.error != null) ...[
          const SizedBox(height: 12),
          KitNotice(title: c.error!, tone: KitNoticeTone.danger),
        ],
      ],
    );
  }
}

class _MobileCard extends StatelessWidget {
  const _MobileCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.outlineVariant.withValues(alpha: 0.8)),
        boxShadow: [
          BoxShadow(
            color: context.atelierInk.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

// ── Bottom dock ─────────────────────────────────────────────────────────────

class _MobileDock extends StatelessWidget {
  const _MobileDock({
    required this.bottomInset,
    required this.onAdd,
    required this.onEditSelected,
    required this.hasSelection,
  });

  final double bottomInset;
  final VoidCallback onAdd;
  final VoidCallback? onEditSelected;
  final bool hasSelection;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + bottomInset),
      decoration: BoxDecoration(
        color: context.cardBackground.withValues(alpha: 0.96),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: context.outlineVariant.withValues(alpha: 0.7)),
        ),
        boxShadow: [
          BoxShadow(
            color: context.atelierInk.withValues(alpha: 0.1),
            blurRadius: 24,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: Row(
        children: [
          if (hasSelection) ...[
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onEditSelected,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text(
                  'ویرایش فیلد',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontWeight: FontWeight.w800,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: context.onSurface,
                  side: BorderSide(color: context.outlineVariant),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            flex: hasSelection ? 1 : 1,
            child: FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded, size: 20),
              label: Text(
                hasSelection ? 'افزودن' : 'افزودن فیلد',
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: context.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Dialog bodies (showAdminDialog) ─────────────────────────────────────────

class _PaletteSheetBody extends StatelessWidget {
  const _PaletteSheetBody();

  @override
  Widget build(BuildContext context) {
    // Bounded on desktop KitModal; on mobile sheets height can be unbounded —
    // shrinkWrap + NeverScrollable avoids GridView crash / stuck barrier.
    return LayoutBuilder(
      builder: (context, constraints) {
        final bounded = constraints.maxHeight.isFinite;
        return GridView.builder(
          padding: const EdgeInsets.only(bottom: 8),
          shrinkWrap: !bounded,
          physics: bounded
              ? const ClampingScrollPhysics()
              : const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.55,
          ),
          itemCount: FormFieldUiType.values.length,
          itemBuilder: (context, index) {
            final type = FormFieldUiType.values[index];
            final accent = _mobileAccent(type, context);
            return Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () =>
                    Navigator.of(context, rootNavigator: true).pop(type),
                child: Ink(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        accent.withValues(alpha: 0.16),
                        accent.withValues(alpha: 0.05),
                      ],
                    ),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          formBuilderPaletteIcon(type),
                          color: accent,
                          size: 22,
                        ),
                        const Spacer(),
                        Text(
                          type.labelFa,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: context.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _PropertiesSheetBody extends StatelessWidget {
  const _PropertiesSheetBody({required this.controller});

  final FormBuilderStudioController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final field = controller.selected;
        if (field == null) {
          return const SizedBox.shrink();
        }
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Focus(
                onFocusChange: (hasFocus) {
                  if (!hasFocus) controller.suggestSelectedKeyFromLabel();
                },
                child: KitTextField(
                  controller: controller.fieldLabelCtrl,
                  label: 'عنوان',
                  icon: Icons.text_fields_rounded,
                  required: true,
                  onChanged: controller.updateSelectedLabel,
                ),
              ),
              const SizedBox(height: 12),
              KitTextField(
                controller: controller.fieldHintCtrl,
                label: 'متن راهنما',
                icon: Icons.notes_outlined,
                onChanged: controller.updateSelectedHint,
              ),
              const SizedBox(height: 12),
              AdminOptionPicker(
                key: ValueKey('m_prop_type_${controller.selectedIndex ?? 0}'),
                label: 'نوع',
                hint: 'نوع فیلد',
                searchHint: 'جستجوی نوع…',
                multiple: false,
                required: true,
                icon: formBuilderPaletteIcon(field.type),
                staticOptions: [
                  for (final t in FormFieldUiType.values)
                    TaxonomyOption(value: t.name, label: t.labelFa),
                ],
                selected: [
                  TaxonomyOption(
                    value: field.type.name,
                    label: field.type.labelFa,
                  ),
                ],
                onChanged: (v) {
                  if (v.isEmpty) return;
                  final name = '${v.first.value}';
                  final next = FormFieldUiType.values.firstWhere(
                    (t) => t.name == name,
                    orElse: () => FormFieldUiType.text,
                  );
                  controller.updateSelectedType(next);
                },
              ),
              if (field.type.isInput) ...[
                const SizedBox(height: 14),
                const KitFieldLabel('عرض در دسکتاپ'),
                const SizedBox(height: 8),
                FormBuilderColumnSpanPicker(
                  value: field.effectiveColumnSpan,
                  onChanged: controller.setSelectedColumnSpan,
                ),
                const SizedBox(height: 12),
                _kitSwitchRow(
                  context,
                  'اجباری باشد',
                  field.required,
                  controller.setSelectedRequired,
                ),
              ],
              if (field.type.hasOptions) ...[
                const SizedBox(height: 14),
                const KitFieldLabel('گزینه‌ها'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < field.options.length; i++)
                      InputChip(
                        label: Text(field.options[i].label),
                        onDeleted: () => controller.removeOption(i),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: KitTextField(
                        controller: controller.optionCtrl,
                        label: 'گزینه جدید',
                        icon: Icons.add_circle_outline_rounded,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: controller.addOptionFromInput,
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: KitSecondaryButton(
                      label: 'کپی',
                      icon: Icons.copy_all_outlined,
                      onPressed: () {
                        final i = controller.selectedIndex;
                        if (i == null) return;
                        controller.duplicateField(i);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: KitSecondaryButton(
                      label: 'حذف',
                      icon: Icons.delete_outline_rounded,
                      onPressed: () {
                        final i = controller.selectedIndex;
                        if (i == null) return;
                        controller.removeField(i);
                        Navigator.of(context, rootNavigator: true).pop();
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Shared mobile helpers ───────────────────────────────────────────────────

Color _mobileAccent(FormFieldUiType type, BuildContext context) {
  switch (type) {
    case FormFieldUiType.text:
      return context.primary;
    case FormFieldUiType.textarea:
      return const Color(0xFF2A9D8F);
    case FormFieldUiType.number:
      return const Color(0xFF457B9D);
    case FormFieldUiType.select:
      return const Color(0xFFD4A017);
    case FormFieldUiType.multiselect:
      return const Color(0xFF7B5EA7);
    case FormFieldUiType.boolean:
      return const Color(0xFF2A9D8F);
    case FormFieldUiType.date:
      return const Color(0xFFE76F51);
    case FormFieldUiType.section:
      return context.atelierInk;
  }
}

Widget _kitSwitchRow(
  BuildContext context,
  String title,
  bool value,
  ValueChanged<bool> onChanged,
) {
  return Row(
    children: [
      KitToggle(value: value, onChanged: onChanged),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          title,
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: context.onSurface,
          ),
        ),
      ),
    ],
  );
}
