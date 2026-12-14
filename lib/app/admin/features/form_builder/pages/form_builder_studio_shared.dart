// Shared studio chrome: column-span picker + live preview dialog.

import 'package:flutter/material.dart';
import 'package:form_builder/form_builder.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/form_builder/pages/form_builder_field_widgets.dart';
import 'package:smart_admin_app/app/admin/features/form_builder/pages/form_builder_studio_controller.dart';

Future<void> showFormBuilderStudioPreview(
  BuildContext context, {
  required FormBuilderStudioController controller,
}) {
  final title = controller.titleCtrl.text.trim();
  final answers = <String, dynamic>{};
  final fields = [
    for (final f in controller.fields) f.toSchemaMap(),
  ];
  return showAdminDialog<void>(
    context,
    title: 'پیش‌نمایش فرم',
    subtitle: title.isEmpty ? 'فرم بدون عنوان' : title,
    icon: Icons.visibility_outlined,
    width: 780,
    height: 660,
    body: StatefulBuilder(
      builder: (ctx, setLocal) {
        final desc = controller.descCtrl.text.trim();
        return SingleChildScrollView(
          child: FormBuilderWizardCard(
            title: title.isEmpty ? 'پیش‌نمایش' : title,
            subtitle: desc.isEmpty
                ? 'چیدمان دسکتاپ تا ۳ ستون؛ در موبایل زیر هم'
                : desc,
            child: fields.isEmpty
                ? Text(
                    'هنوز فیلدی اضافه نشده است.',
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      color: ctx.onSurfaceVariant,
                    ),
                  )
                : FormBuilderPathWizard(
                    fields: fields,
                    answers: answers,
                    onChanged: () => setLocal(() {}),
                  ),
          ),
        );
      },
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        icon: Icons.close_rounded,
        onPressed: () =>
            Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

/// Visual 1/3 · 2/3 · full-width picker — clearer than ambiguous icons.
class FormBuilderColumnSpanPicker extends StatelessWidget {
  const FormBuilderColumnSpanPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  /// 1–3 grid units.
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final items = const [
      (1, '۱ از ۳', 'تا ۳ فیلد کنار هم'),
      (2, '۲ از ۳', 'نصف ردیف'),
      (3, '۳ از ۳', 'تمام ردیف'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'در دسکتاپ چند ستون اشغال کند؟ موبایل همیشه زیر هم است.',
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 11.5,
            height: 1.45,
            color: context.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _SpanChoiceCard(
                  span: items[i].$1,
                  label: items[i].$2,
                  hint: items[i].$3,
                  selected: value == items[i].$1,
                  onTap: () => onChanged(items[i].$1),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _SpanChoiceCard extends StatelessWidget {
  const _SpanChoiceCard({
    required this.span,
    required this.label,
    required this.hint,
    required this.selected,
    required this.onTap,
  });

  final int span;
  final String label;
  final String hint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = context.primary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.1)
                : context.cardBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? accent : context.outlineVariant,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Column(
            children: [
              _SpanBars(span: span, selected: selected),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: selected ? accent : context.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                hint,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 10.5,
                  height: 1.25,
                  color: context.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpanBars extends StatelessWidget {
  const _SpanBars({required this.span, required this.selected});

  final int span;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final fill = selected ? context.primary : context.onSurfaceVariant;
    final empty = context.outlineVariant.withValues(alpha: 0.55);
    return SizedBox(
      height: 18,
      child: Row(
        children: [
          for (var i = 0; i < kFormFieldGridColumns; i++) ...[
            if (i > 0) const SizedBox(width: 3),
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                decoration: BoxDecoration(
                  color: i < span ? fill : empty,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
