// Visual Form Builder — desktop creator workspace.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:form_builder/form_builder.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/form_builder/pages/form_builder_field_widgets.dart';
import 'package:smart_admin_app/app/admin/features/form_builder/pages/form_builder_studio_controller.dart';
import 'package:smart_admin_app/app/admin/features/form_builder/pages/form_builder_studio_shared.dart';

export 'package:smart_admin_app/app/admin/features/form_builder/pages/form_builder_studio_controller.dart' show FormBuilderStudioResult;

class FormBuilderStudioView extends StatefulWidget {
  const FormBuilderStudioView({
    super.key,
    this.existing,
    required this.onCancel,
    required this.onSave,
  });

  final FormDefinitionData? existing;
  final VoidCallback onCancel;
  final Future<void> Function(FormBuilderStudioResult result) onSave;

  @override
  State<FormBuilderStudioView> createState() => _FormBuilderStudioViewState();
}

class _FormBuilderStudioViewState extends State<FormBuilderStudioView> {
  late final FormBuilderStudioController _c =
      FormBuilderStudioController(existing: widget.existing);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _save() => _c.save(widget.onSave);

  Future<void> _preview() =>
      showFormBuilderStudioPreview(context, controller: _c);

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          return Scaffold(
            backgroundColor: context.studioMist,
            body: Stack(
              children: [
                const Positioned.fill(child: _StudioAtmosphere()),
                Column(
                  children: [
                    _StudioCommandBar(
                      controller: _c,
                      onPreview: _preview,
                      onSave: _save,
                      onCancel: widget.onCancel,
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final wide = constraints.maxWidth >= 1180;
                            if (!wide) {
                              return ListView(
                                children: [
                                  _SettingsPanel(controller: _c, expand: false),
                                  const SizedBox(height: 14),
                                  _PalettePanel(controller: _c, expand: false),
                                  const SizedBox(height: 14),
                                  SizedBox(
                                    height: math.max(
                                      420,
                                      constraints.maxHeight * 0.55,
                                    ),
                                    child: _CanvasPanel(controller: _c),
                                  ),
                                  const SizedBox(height: 14),
                                  _PropertiesPanel(
                                    controller: _c,
                                    expand: false,
                                  ),
                                ],
                              );
                            }
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SizedBox(
                                  width: 268,
                                  child: Column(
                                    children: [
                                      Expanded(
                                        flex: 5,
                                        child: _PalettePanel(controller: _c),
                                      ),
                                      const SizedBox(height: 14),
                                      Expanded(
                                        flex: 4,
                                        child: _SettingsPanel(controller: _c),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(child: _CanvasPanel(controller: _c)),
                                const SizedBox(width: 16),
                                SizedBox(
                                  width: 330,
                                  child: _PropertiesPanel(controller: _c),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ── Atmosphere ───────────────────────────────────────────────────────────────

class _StudioAtmosphere extends StatelessWidget {
  const _StudioAtmosphere();

  @override
  Widget build(BuildContext context) {
    final primary = context.primary;
    return IgnorePointer(
      child: Stack(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  Color.alphaBlend(
                    primary.withValues(alpha: 0.07),
                    context.studioMist,
                  ),
                  context.studioMist,
                  Color.alphaBlend(
                    context.atelierInk.withValues(alpha: 0.04),
                    context.studioMist,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: -120,
            left: -80,
            child: _GlowOrb(
              size: 320,
              color: primary.withValues(alpha: 0.12),
            ),
          ),
          Positioned(
            bottom: -100,
            right: -60,
            child: _GlowOrb(
              size: 280,
              color: context.atelierInk.withValues(alpha: 0.08),
            ),
          ),
          CustomPaint(
            painter: _DotGridPainter(
              color: context.onSurface.withValues(alpha: 0.035),
            ),
            child: const SizedBox.expand(),
          ),
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  _DotGridPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const step = 28.0;
    for (var x = 0.0; x < size.width; x += step) {
      for (var y = 0.0; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 1.1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter oldDelegate) =>
      oldDelegate.color != color;
}

// ── Command bar ─────────────────────────────────────────────────────────────

class _StudioCommandBar extends StatelessWidget {
  const _StudioCommandBar({
    required this.controller,
    required this.onPreview,
    required this.onSave,
    required this.onCancel,
  });

  final FormBuilderStudioController controller;
  final Future<void> Function() onPreview;
  final Future<void> Function() onSave;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Container(
      margin: const EdgeInsets.fromLTRB(18, 16, 18, 6),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: context.cardBackground.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: context.outlineVariant.withValues(alpha: 0.7),
        ),
        boxShadow: [
          BoxShadow(
            color: context.atelierInk.withValues(alpha: 0.06),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  context.primary,
                  Color.lerp(context.primary, context.atelierInk, 0.35)!,
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: context.primary.withValues(alpha: 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(
              Icons.auto_awesome_mosaic_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        c.isEdit ? 'ویرایش فرم' : 'استودیو فرم‌ساز',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: context.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FormBuilderStatusPill(status: c.status),
                    const SizedBox(width: 8),
                    _MetaChip(
                      icon: Icons.layers_outlined,
                      label: '${c.fields.length} فیلد',
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  c.titleCtrl.text.trim().isEmpty
                      ? 'فرم بدون عنوان · پالت → بوم → ویژگی'
                      : c.titleCtrl.text.trim(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    color: context.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _GhostAction(
                    label: 'پیش‌نمایش',
                    icon: Icons.visibility_outlined,
                    onPressed: c.saving ? null : onPreview,
                  ),
                  const SizedBox(width: 8),
                  _GhostAction(
                    label: c.saving ? 'در حال ذخیره…' : 'ذخیره',
                    icon: Icons.save_rounded,
                    onPressed: c.saving ? null : onSave,
                  ),
                  const SizedBox(width: 8),
                  _GhostAction(
                    label: 'بازگشت',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: c.saving ? null : onCancel,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: context.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: context.primary.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: context.primary),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: context.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _GhostAction extends StatelessWidget {
  const _GhostAction({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontWeight: FontWeight.w700,
          fontSize: 13.5,
        ),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: context.onSurface,
        side: BorderSide(color: context.outlineVariant),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

// ── Shared panel chrome ─────────────────────────────────────────────────────

class _GlassPanel extends StatelessWidget {
  const _GlassPanel({
    required this.title,
    required this.icon,
    required this.child,
    this.subtitle,
    this.actions,
    this.expandBody = true,
    this.accent,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final Widget child;
  final List<Widget>? actions;
  final bool expandBody;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final tint = accent ?? context.primary;
    return Container(
      decoration: BoxDecoration(
        color: context.cardBackground.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: context.outlineVariant.withValues(alpha: 0.75),
        ),
        boxShadow: [
          BoxShadow(
            color: context.atelierInk.withValues(alpha: 0.05),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: expandBody ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(11),
                    color: tint.withValues(alpha: 0.12),
                  ),
                  child: Icon(icon, size: 18, color: tint),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: context.onSurface,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 11.5,
                            color: context.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                ...?actions,
              ],
            ),
          ),
          Divider(
            height: 1,
            color: context.outlineVariant.withValues(alpha: 0.7),
          ),
          if (expandBody) Expanded(child: child) else child,
        ],
      ),
    );
  }
}

// ── Palette ─────────────────────────────────────────────────────────────────

Color _paletteAccent(FormFieldUiType type, BuildContext context) {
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
      return const Color(0xFF9B5DE5);
    case FormFieldUiType.boolean:
      return const Color(0xFF2A9D8F);
    case FormFieldUiType.date:
      return const Color(0xFFE76F51);
    case FormFieldUiType.section:
      return context.atelierInk;
  }
}

class _PalettePanel extends StatelessWidget {
  const _PalettePanel({required this.controller, this.expand = true});

  final FormBuilderStudioController controller;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final body = GridView.builder(
      shrinkWrap: !expand,
      physics: expand
          ? const ClampingScrollPhysics()
          : const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.15,
      ),
      itemCount: FormFieldUiType.values.length,
      itemBuilder: (context, index) {
        final type = FormFieldUiType.values[index];
        final accent = _paletteAccent(type, context);
        return Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => controller.addField(type),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    accent.withValues(alpha: 0.14),
                    accent.withValues(alpha: 0.04),
                  ],
                ),
                border: Border.all(color: accent.withValues(alpha: 0.22)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(
                                color: accent.withValues(alpha: 0.18),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Icon(
                            formBuilderPaletteIcon(type),
                            size: 17,
                            color: accent,
                          ),
                        ),
                        const Spacer(),
                        Icon(Icons.add_rounded, size: 16, color: accent),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      type.labelFa,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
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

    return _GlassPanel(
      title: 'پالت فیلدها',
      subtitle: 'برای افزودن لمس کنید',
      icon: Icons.widgets_rounded,
      expandBody: expand,
      child: body,
    );
  }
}

// ── Settings ────────────────────────────────────────────────────────────────

class _SettingsPanel extends StatelessWidget {
  const _SettingsPanel({required this.controller, this.expand = true});

  final FormBuilderStudioController controller;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final purposeLabel = FormBuilderStudioController.purposeItems
        .firstWhere(
          (e) => e.$1 == c.purpose,
          orElse: () => FormBuilderStudioController.purposeItems.last,
        )
        .$2;
    final body = ListView(
      shrinkWrap: !expand,
      physics: expand
          ? const ClampingScrollPhysics()
          : const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(14),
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
          key: ValueKey('studio_purpose_${c.purpose}'),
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
            TaxonomyOption(value: c.purpose, label: purposeLabel),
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
          maxLines: 2,
        ),
        const SizedBox(height: 12),
        _KitSwitchRow(
          title: 'قفل پس از ثبت',
          value: c.lockOnSubmit,
          onChanged: c.setLockOnSubmit,
        ),
        if (!c.isEdit || c.existing?.status == 'draft') ...[
          const SizedBox(height: 8),
          _KitSwitchRow(
            title: 'انتشار پس از ذخیره',
            value: c.publishAfterSave,
            onChanged: c.setPublishAfterSave,
          ),
        ],
        if (c.error != null) ...[
          const SizedBox(height: 12),
          KitNotice(title: c.error!, tone: KitNoticeTone.danger),
        ],
      ],
    );

    return _GlassPanel(
      title: 'تنظیمات فرم',
      subtitle: 'شناسه و رفتار انتشار',
      icon: Icons.tune_rounded,
      expandBody: expand,
      child: body,
    );
  }
}

// ── Canvas ──────────────────────────────────────────────────────────────────

class _CanvasPanel extends StatelessWidget {
  const _CanvasPanel({required this.controller});

  final FormBuilderStudioController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return _GlassPanel(
      title: 'بوم فرم',
      subtitle: 'پیش‌نمایش زنده فیلدها',
      icon: Icons.view_agenda_rounded,
      accent: const Color(0xFF457B9D),
      actions: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: context.surfaceContainerLow,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '${c.fields.length} مورد',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: context.onSurfaceVariant,
            ),
          ),
        ),
      ],
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            context.primary.withValues(alpha: 0.02),
            context.surfaceContainerLowest,
          ),
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(22),
          ),
        ),
        child: c.fields.isEmpty
            ? const _CanvasEmptyState()
            : ReorderableListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                buildDefaultDragHandles: false,
                itemCount: c.fields.length,
                onReorderItem: (oldIndex, newIndex) {
                  c.reorderField(oldIndex, newIndex);
                },
                itemBuilder: (context, index) {
                  final field = c.fields[index];
                  return Padding(
                    key: ValueKey('canvas_${field.key}_$index'),
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _CanvasFieldCard(
                      field: field,
                      index: index,
                      selected: index == c.selectedIndex,
                      onTap: () => c.selectField(index),
                      onMoveUp:
                          index == 0 ? null : () => c.moveField(index, -1),
                      onMoveDown: index == c.fields.length - 1
                          ? null
                          : () => c.moveField(index, 1),
                      onDuplicate: () => c.duplicateField(index),
                      onDelete: () => c.removeField(index),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _CanvasEmptyState extends StatelessWidget {
  const _CanvasEmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    context.primary.withValues(alpha: 0.18),
                    context.primary.withValues(alpha: 0.05),
                  ],
                ),
                border: Border.all(
                  color: context.primary.withValues(alpha: 0.2),
                ),
              ),
              child: Icon(
                Icons.dashboard_customize_outlined,
                size: 38,
                color: context.primary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'بوم خالی است',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: context.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: Text(
                'از پالت کنار صفحه یک نوع فیلد اضافه کنید تا پیش‌نمایش زنده فرم اینجا شکل بگیرد.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  height: 1.6,
                  color: context.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CanvasFieldCard extends StatelessWidget {
  const _CanvasFieldCard({
    required this.field,
    required this.index,
    required this.selected,
    required this.onTap,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onDuplicate,
    required this.onDelete,
  });

  final VisualFormField field;
  final int index;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final accent = _paletteAccent(field.type, context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
          decoration: BoxDecoration(
            color: selected
                ? Color.alphaBlend(
                    accent.withValues(alpha: 0.08),
                    context.cardBackground,
                  )
                : context.cardBackground,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? accent : context.outlineVariant,
              width: selected ? 1.6 : 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.18),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: context.atelierInk.withValues(alpha: 0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ReorderableDragStartListener(
                    index: index,
                    child: Tooltip(
                      message: 'کشیدن برای جابه‌جایی',
                      child: Icon(
                        Icons.drag_indicator_rounded,
                        color: context.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(11),
                      color: accent.withValues(alpha: 0.14),
                    ),
                    child: Icon(
                      formBuilderPaletteIcon(field.type),
                      size: 17,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          field.label,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: context.onSurface,
                          ),
                        ),
                        Text(
                          field.type.labelFa,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 11.5,
                            color: context.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (field.type.isInput)
                    Container(
                      margin: const EdgeInsetsDirectional.only(end: 4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${field.effectiveColumnSpan} از ۳',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                    ),
                  if (field.required && field.type.isInput)
                    Container(
                      margin: const EdgeInsetsDirectional.only(end: 4),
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
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: context.error,
                        ),
                      ),
                    ),
                  _IconTiny(
                    tooltip: 'بالا',
                    icon: Icons.keyboard_arrow_up_rounded,
                    onPressed: onMoveUp,
                  ),
                  _IconTiny(
                    tooltip: 'پایین',
                    icon: Icons.keyboard_arrow_down_rounded,
                    onPressed: onMoveDown,
                  ),
                  _IconTiny(
                    tooltip: 'کپی',
                    icon: Icons.copy_all_outlined,
                    onPressed: onDuplicate,
                  ),
                  _IconTiny(
                    tooltip: 'حذف',
                    icon: Icons.delete_outline_rounded,
                    color: context.error,
                    onPressed: onDelete,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _FieldPreview(field: field, accent: accent),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconTiny extends StatelessWidget {
  const _IconTiny({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.color,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
      onPressed: onPressed,
      icon: Icon(icon, size: 17, color: color ?? context.onSurfaceVariant),
    );
  }
}

class _FieldPreview extends StatelessWidget {
  const _FieldPreview({required this.field, required this.accent});

  final VisualFormField field;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    switch (field.type) {
      case FormFieldUiType.section:
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: accent.withValues(alpha: 0.08),
          ),
          child: Text(
            field.placeholder.isEmpty ? 'توضیح بخش' : field.placeholder,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12.5,
              color: context.onSurfaceVariant,
            ),
          ),
        );
      case FormFieldUiType.boolean:
        return Row(
          children: [
            _PreviewChip(label: 'بله', active: true, accent: accent),
            const SizedBox(width: 8),
            _PreviewChip(label: 'خیر', active: false, accent: accent),
          ],
        );
      case FormFieldUiType.select:
      case FormFieldUiType.multiselect:
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final opt in field.options.take(4))
              _PreviewChip(label: opt.label, active: false, accent: accent),
            if (field.options.length > 4)
              _PreviewChip(
                label: '+${field.options.length - 4}',
                active: false,
                accent: accent,
              ),
          ],
        );
      case FormFieldUiType.date:
        return _FakeInput(
          icon: Icons.calendar_month_outlined,
          hint: field.placeholder.isEmpty ? 'انتخاب تاریخ' : field.placeholder,
          accent: accent,
        );
      case FormFieldUiType.number:
        return _FakeInput(
          icon: Icons.pin_outlined,
          hint: field.placeholder.isEmpty ? '۰' : field.placeholder,
          accent: accent,
        );
      case FormFieldUiType.textarea:
        return _FakeInput(
          icon: Icons.notes_rounded,
          hint: field.placeholder.isEmpty ? 'متن بلند…' : field.placeholder,
          accent: accent,
          tall: true,
        );
      case FormFieldUiType.text:
        return _FakeInput(
          icon: Icons.short_text_rounded,
          hint: field.placeholder.isEmpty ? 'متن کوتاه…' : field.placeholder,
          accent: accent,
        );
    }
  }
}

class _PreviewChip extends StatelessWidget {
  const _PreviewChip({
    required this.label,
    required this.active,
    required this.accent,
  });

  final String label;
  final bool active;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: active
            ? accent.withValues(alpha: 0.16)
            : context.surfaceContainerLow,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: active
              ? accent.withValues(alpha: 0.4)
              : context.outlineVariant,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: active ? accent : context.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _FakeInput extends StatelessWidget {
  const _FakeInput({
    required this.icon,
    required this.hint,
    required this.accent,
    this.tall = false,
  });

  final IconData icon;
  final String hint;
  final Color accent;
  final bool tall;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: tall ? 72 : 42,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: tall ? Alignment.topRight : Alignment.centerRight,
      decoration: BoxDecoration(
        color: context.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.outlineVariant.withValues(alpha: 0.9)),
      ),
      child: Padding(
        padding: EdgeInsets.only(top: tall ? 12 : 0),
        child: Row(
          crossAxisAlignment:
              tall ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: accent.withValues(alpha: 0.8)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                hint,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12.5,
                  color: context.onSurfaceVariant.withValues(alpha: 0.85),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Properties ──────────────────────────────────────────────────────────────

class _PropertiesPanel extends StatelessWidget {
  const _PropertiesPanel({required this.controller, this.expand = true});

  final FormBuilderStudioController controller;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final field = controller.selected;
    final body = field == null
        ? const _PropertiesEmpty()
        : ListView(
            shrinkWrap: !expand,
            physics: expand
                ? const ClampingScrollPhysics()
                : const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.all(14),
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
                key: ValueKey('prop_type_${controller.selectedIndex ?? 0}'),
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
                  TaxonomyOption(value: field.type.name, label: field.type.labelFa),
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
                _KitSwitchRow(
                  title: 'اجباری باشد',
                  value: field.required,
                  onChanged: controller.setSelectedRequired,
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
            ],
          );

    return _GlassPanel(
      title: 'ویژگی فیلد',
      subtitle: field == null ? 'هنوز انتخابی نیست' : field.type.labelFa,
      icon: Icons.tune_outlined,
      accent: const Color(0xFF9B5DE5),
      expandBody: expand,
      child: body,
    );
  }
}

class _PropertiesEmpty extends StatelessWidget {
  const _PropertiesEmpty();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.touch_app_outlined,
              size: 36,
              color: context.onSurfaceVariant.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 12),
            Text(
              'یک فیلد را از بوم انتخاب کنید',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: context.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Form controls (Dialog Kit / discounts pattern) ──────────────────────────

class _KitSwitchRow extends StatelessWidget {
  const _KitSwitchRow({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        KitToggle(value: value, onChanged: onChanged),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: context.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
