// Shared Form Builder field chrome — path_wizard / Matchmaking chip+soft-input look.

import 'package:flutter/material.dart';
import 'package:form_builder/form_builder.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/matchmaking_form_widgets.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

IconData formBuilderPaletteIcon(FormFieldUiType type) {
  switch (type) {
    case FormFieldUiType.text:
      return Icons.short_text_rounded;
    case FormFieldUiType.textarea:
      return Icons.notes_rounded;
    case FormFieldUiType.number:
      return Icons.pin_outlined;
    case FormFieldUiType.select:
      return Icons.radio_button_checked_outlined;
    case FormFieldUiType.multiselect:
      return Icons.checklist_rounded;
    case FormFieldUiType.boolean:
      return Icons.toggle_on_outlined;
    case FormFieldUiType.date:
      return Icons.calendar_month_outlined;
    case FormFieldUiType.section:
      return Icons.title_rounded;
  }
}

bool formBuilderShowIf(
  Map<String, dynamic>? showIf,
  Map<String, dynamic> answers,
) {
  if (showIf == null || showIf.isEmpty) return true;
  if (showIf.containsKey('and') && showIf['and'] is List) {
    return (showIf['and'] as List)
        .whereType<Map>()
        .every((p) => formBuilderShowIf(Map<String, dynamic>.from(p), answers));
  }
  if (showIf.containsKey('or') && showIf['or'] is List) {
    return (showIf['or'] as List)
        .whereType<Map>()
        .any((p) => formBuilderShowIf(Map<String, dynamic>.from(p), answers));
  }
  final field = '${showIf['field'] ?? showIf['key'] ?? ''}';
  if (field.isEmpty) return true;
  final value = answers[field];
  if (showIf.containsKey('equals')) return value == showIf['equals'];
  if (showIf.containsKey('in') && showIf['in'] is List) {
    return (showIf['in'] as List).contains(value);
  }
  if (showIf.containsKey('not_equals')) {
    return value != showIf['not_equals'];
  }
  if (showIf['filled'] == true) {
    return value != null && value != '' && value != [] && value != {};
  }
  return true;
}

String formBuilderPurposeFa(String p) {
  switch (p) {
    case 'intake':
      return 'پذیرش';
    case 'pre_session':
      return 'پیش از جلسه';
    case 'survey':
      return 'نظرسنجی';
    case 'screening':
      return 'غربالگری';
    case 'assessment':
      return 'ارزیابی';
    default:
      return 'سایر';
  }
}

String formBuilderStatusFa(String s) {
  switch (s) {
    case 'draft':
      return 'پیش‌نویس';
    case 'published':
      return 'منتشرشده';
    case 'archived':
      return 'بایگانی';
    case 'locked':
      return 'قفل‌شده';
    case 'submitted':
      return 'ثبت‌شده';
    default:
      return s;
  }
}

(Color, Color) formBuilderStatusColors(String status) {
  switch (status) {
    case 'published':
    case 'submitted':
      return (AdminTokens.greenPale, AdminTokens.green);
    case 'draft':
      return (AdminTokens.bluePale, AdminTokens.blue);
    case 'archived':
      return (AdminTokens.border, AdminTokens.muted);
    case 'locked':
      return (AdminTokens.purplePale, AdminTokens.purple);
    default:
      return (AdminTokens.orangePale, AdminTokens.orange);
  }
}

String formBuilderJalaliDate(String? iso) {
  if (iso == null || iso.isEmpty) return '—';
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return iso;
  final j = Jalali.fromDateTime(dt);
  String two(int n) => n < 10 ? '0$n' : '$n';
  return '${j.year}/${two(j.month)}/${two(j.day)} · ${two(dt.hour)}:${two(dt.minute)}';
}

String formBuilderAnswerDisplay(Map<String, dynamic> field, dynamic value) {
  if (value == null || value == '') return '—';
  final type = FormFieldUiType.fromApi('${field['type'] ?? 'text'}');
  if (type == FormFieldUiType.boolean) {
    return value == true ? 'بله' : 'خیر';
  }
  if (type == FormFieldUiType.section) return '—';
  if (type.hasOptions) {
    final options = (field['options'] as List?) ?? const [];
    if (value is List) {
      final labels = <String>[];
      for (final v in value) {
        labels.add(_optionLabel(options, v));
      }
      return labels.isEmpty ? '—' : labels.join('، ');
    }
    return _optionLabel(options, value);
  }
  return '$value';
}

bool formBuilderValueFilled(dynamic value) {
  if (value == null) return false;
  if (value is String) return value.trim().isNotEmpty;
  if (value is List) return value.isNotEmpty;
  if (value is Map) return value.isNotEmpty;
  return true;
}

bool formBuilderFieldVisible(
  Map<String, dynamic> field,
  Map<String, dynamic> answers,
) {
  final showIf = field['show_if'] is Map
      ? Map<String, dynamic>.from(field['show_if'] as Map)
      : null;
  return formBuilderShowIf(showIf, answers);
}

/// Visible input fields that already have a value, and the visible input total.
(int answered, int total) formBuilderFillProgress(
  List<Map<String, dynamic>> fields,
  Map<String, dynamic> answers,
) {
  var total = 0;
  var answered = 0;
  for (final field in fields) {
    if (!formBuilderFieldVisible(field, answers)) continue;
    if (!FormFieldUiType.fromApi('${field['type']}').isInput) continue;
    total++;
    final key = '${field['key'] ?? field['name'] ?? field['id'] ?? ''}';
    if (formBuilderValueFilled(answers[key])) answered++;
  }
  return (answered, total);
}

/// First visible required input that is still empty, or null when the form can submit.
String? formBuilderMissingRequired(
  List<Map<String, dynamic>> fields,
  Map<String, dynamic> answers,
) {
  for (final field in fields) {
    if (field['required'] != true) continue;
    if (!formBuilderFieldVisible(field, answers)) continue;
    if (!FormFieldUiType.fromApi('${field['type']}').isInput) continue;
    final key = '${field['key'] ?? field['name'] ?? field['id'] ?? ''}';
    if (key.isEmpty || formBuilderValueFilled(answers[key])) continue;
    final label = '${field['label'] ?? ''}'.trim();
    return label.isEmpty
        ? 'یک فیلد الزامی خالی است'
        : '«$label» الزامی است';
  }
  return null;
}

class FormBuilderAnswerProgress extends StatelessWidget {
  const FormBuilderAnswerProgress({
    super.key,
    required this.answered,
    required this.total,
  });

  final int answered;
  final int total;

  @override
  Widget build(BuildContext context) {
    final frac = total == 0 ? 0.0 : (answered / total).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              'پیشرفت',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: context.onSurfaceVariant,
              ),
            ),
            const Spacer(),
            Text(
              total == 0 ? 'فیلد ورودی ندارد' : '$answered از $total',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: context.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: frac,
            minHeight: 8,
            backgroundColor: context.outlineVariant,
            color: context.primary,
          ),
        ),
      ],
    );
  }
}

String _optionLabel(List options, dynamic value) {
  for (final o in options) {
    if (o is Map) {
      if ('${o['value']}' == '$value') {
        return '${o['label'] ?? o['value']}';
      }
    } else if ('$o' == '$value') {
      return '$o';
    }
  }
  return '$value';
}

class FormBuilderStatusPill extends StatelessWidget {
  const FormBuilderStatusPill({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = formBuilderStatusColors(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        formBuilderStatusFa(status),
        style: AdminText.ts(AdminText.caption, FontWeight.w600, fg),
      ),
    );
  }
}

/// Soft path_wizard-style form card shell for preview / fill.
class FormBuilderWizardCard extends StatelessWidget {
  const FormBuilderWizardCard({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.primary.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: context.onSurface.withValues(alpha: 0.05),
            blurRadius: 24,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [
                      context.primary,
                      Color.lerp(context.primary, const Color(0xFF04283B), 0.35)!,
                    ],
                  ),
                ),
                child: Icon(
                  Icons.dynamic_form_rounded,
                  color: context.onPrimary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: context.onSurface,
                        height: 1.3,
                      ),
                    ),
                    if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: context.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 18),
          Divider(height: 1, color: context.outlineVariant.withValues(alpha: 0.7)),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}

/// Interactive field editor matching path_wizard chip / soft-input language.
class FormBuilderFieldEditor extends StatelessWidget {
  const FormBuilderFieldEditor({
    super.key,
    required this.field,
    required this.answers,
    required this.onChanged,
    this.readOnly = false,
  });

  final Map<String, dynamic> field;
  final Map<String, dynamic> answers;
  final VoidCallback onChanged;
  final bool readOnly;

  String get _key => '${field['key'] ?? field['name'] ?? field['id'] ?? ''}';
  String get _label {
    final label = '${field['label'] ?? ''}'.trim();
    // Never surface raw field keys/IDs in the fill/preview UI.
    return label.isEmpty ? 'پرسش' : label;
  }
  bool get _required => field['required'] == true;
  String get _placeholder => '${field['placeholder'] ?? field['hint'] ?? ''}';
  FormFieldUiType get _type =>
      FormFieldUiType.fromApi('${field['type'] ?? 'text'}');

  List<Map<String, String>> get _chipOptions {
    final options = (field['options'] as List?) ?? const [];
    return [
      for (final o in options)
        if (o is Map)
          {
            'value': '${o['value'] ?? ''}',
            'label': '${o['label'] ?? o['value'] ?? ''}',
          }
        else
          {'value': '$o', 'label': '$o'},
    ];
  }

  @override
  Widget build(BuildContext context) {
    switch (_type) {
      case FormFieldUiType.section:
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 4),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: context.accentContainer,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.primary.withValues(alpha: 0.18)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _label,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: context.onSurface,
                ),
              ),
              if (_placeholder.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  _placeholder,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    color: context.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
              ],
            ],
          ),
        );
      case FormFieldUiType.boolean:
        return MatchmakingChipsRow(
          label: _label,
          icon: Icons.toggle_on_outlined,
          required: _required,
          readOnly: readOnly,
          value: answers[_key] == true
              ? 'yes'
              : answers[_key] == false
                  ? 'no'
                  : null,
          options: const [
            {'value': 'yes', 'label': 'بله'},
            {'value': 'no', 'label': 'خیر'},
          ],
          onChanged: (v) {
            if (v == null) {
              answers.remove(_key);
            } else {
              answers[_key] = v == 'yes';
            }
            onChanged();
          },
        );
      case FormFieldUiType.select:
        return MatchmakingChipsRow(
          label: _label,
          icon: Icons.radio_button_checked_outlined,
          required: _required,
          readOnly: readOnly,
          value: answers[_key]?.toString(),
          options: _chipOptions,
          onChanged: (v) {
            answers[_key] = v;
            onChanged();
          },
        );
      case FormFieldUiType.multiselect:
        final selected = <String>[
          ...((answers[_key] is List)
              ? (answers[_key] as List).map((e) => '$e')
              : const <String>[]),
        ];
        return MatchmakingMultiChipsRow(
          label: _label,
          icon: Icons.checklist_rounded,
          required: _required,
          readOnly: readOnly,
          selected: selected,
          options: _chipOptions,
          onChanged: (v) {
            answers[_key] = v;
            onChanged();
          },
        );
      case FormFieldUiType.date:
        DateTime? parsed;
        final raw = '${answers[_key] ?? ''}';
        if (raw.contains('/')) {
          final parts = raw.split('/');
          if (parts.length == 3) {
            final y = int.tryParse(parts[0]);
            final m = int.tryParse(parts[1]);
            final d = int.tryParse(parts[2]);
            if (y != null && m != null && d != null) {
              try {
                parsed = Jalali(y, m, d).toDateTime();
              } catch (_) {}
            }
          }
        } else {
          parsed = DateTime.tryParse(raw);
        }
        return MatchmakingDateField(
          label: _label,
          icon: Icons.calendar_month_outlined,
          value: parsed,
          hint: _placeholder.isEmpty ? 'انتخاب تاریخ' : _placeholder,
          includeTime: false,
          onChanged: (dt) {
            if (readOnly) return;
            final j = Jalali.fromDateTime(dt);
            String two(int n) => n < 10 ? '0$n' : '$n';
            answers[_key] = '${j.year}/${two(j.month)}/${two(j.day)}';
            onChanged();
          },
        );
      case FormFieldUiType.number:
      case FormFieldUiType.textarea:
      case FormFieldUiType.text:
        return _SoftTextField(
          key: ValueKey('fb_soft_$_key'),
          label: _label,
          icon: _type == FormFieldUiType.number
              ? Icons.pin_outlined
              : _type == FormFieldUiType.textarea
                  ? Icons.notes_rounded
                  : Icons.short_text_rounded,
          required: _required,
          readOnly: readOnly,
          hint: _placeholder,
          multiline: _type == FormFieldUiType.textarea,
          keyboardType: _type == FormFieldUiType.number
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          initialValue: answers[_key] == null ? '' : '${answers[_key]}',
          onChanged: (v) {
            if (_type == FormFieldUiType.number) {
              final t = v.trim();
              answers[_key] = t.isEmpty ? null : (num.tryParse(t) ?? t);
            } else {
              answers[_key] = v;
            }
            onChanged();
          },
        );
    }
  }
}

class _SoftTextField extends StatefulWidget {
  const _SoftTextField({
    super.key,
    required this.label,
    required this.icon,
    required this.initialValue,
    required this.onChanged,
    required this.hint,
    this.required = false,
    this.readOnly = false,
    this.multiline = false,
    this.keyboardType,
  });

  final String label;
  final IconData icon;
  final String initialValue;
  final ValueChanged<String> onChanged;
  final String hint;
  final bool required;
  final bool readOnly;
  final bool multiline;
  final TextInputType? keyboardType;

  @override
  State<_SoftTextField> createState() => _SoftTextFieldState();
}

class _SoftTextFieldState extends State<_SoftTextField> {
  late final TextEditingController _ctrl;
  late final FocusNode _focus;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialValue);
    _focus = FocusNode();
    _focus.addListener(_handleFocus);
  }

  void _handleFocus() {
    if (_disposed || !mounted) return;
    setState(() {});
  }

  @override
  void didUpdateWidget(covariant _SoftTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialValue != widget.initialValue &&
        widget.initialValue != _ctrl.text) {
      _ctrl.text = widget.initialValue;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _focus.removeListener(_handleFocus);
    _focus.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focus.hasFocus;
    final borderColor = focused ? context.primary : context.outlineVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(widget.icon, size: 16, color: context.onSurfaceVariant),
            const SizedBox(width: 6),
            Text.rich(
              TextSpan(
                text: widget.label,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: AdminText.sectionTitle,
                  fontWeight: FontWeight.w800,
                  color: context.onSurface,
                ),
                children: [
                  if (widget.required)
                    const TextSpan(
                      text: ' *',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: widget.multiline ? 96 : 50,
          decoration: BoxDecoration(
            color: context.cardBackground,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: borderColor,
              width: focused ? 1.5 : 1,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          child: TextField(
            controller: _ctrl,
            focusNode: _focus,
            readOnly: widget.readOnly,
            maxLines: widget.multiline ? 4 : 1,
            keyboardType: widget.keyboardType,
            onChanged: widget.onChanged,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              color: context.onSurface,
            ),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: widget.hint.isEmpty ? null : widget.hint,
              hintStyle: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13.5,
                color: context.onSurfaceVariant.withValues(alpha: 0.55),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One visible field per step, with قبل / بعد — same rhythm as assessment administer.
class FormBuilderPathWizard extends StatefulWidget {
  const FormBuilderPathWizard({
    super.key,
    required this.fields,
    required this.answers,
    required this.onChanged,
    this.readOnly = false,
    this.onSubmit,
    this.submitting = false,
    this.submitLabel = FormBuilderStrings.submit,
  });

  final List<Map<String, dynamic>> fields;
  final Map<String, dynamic> answers;
  final VoidCallback onChanged;
  final bool readOnly;
  final Future<void> Function()? onSubmit;
  final bool submitting;
  final String submitLabel;

  @override
  State<FormBuilderPathWizard> createState() => _FormBuilderPathWizardState();
}

class _FormBuilderPathWizardState extends State<FormBuilderPathWizard> {
  int _step = 0;
  String? _stepError;

  List<Map<String, dynamic>> get _visible => [
        for (final field in widget.fields)
          if (formBuilderFieldVisible(field, widget.answers)) field,
      ];

  List<FormFieldLayoutRow<Map<String, dynamic>>> get _rows =>
      FormSchemaCodec.packSchemaRows(_visible);

  String _labelOf(Map<String, dynamic> field) {
    final label = '${field['label'] ?? ''}'.trim();
    return label.isEmpty ? 'پرسش' : label;
  }

  String _keyOf(Map<String, dynamic> field) =>
      '${field['key'] ?? field['name'] ?? field['id'] ?? ''}';

  String? _blockAdvance(Map<String, dynamic> field) {
    if (widget.readOnly) return null;
    if (field['required'] != true) return null;
    if (!FormFieldUiType.fromApi('${field['type']}').isInput) return null;
    if (formBuilderValueFilled(widget.answers[_keyOf(field)])) return null;
    return '«${_labelOf(field)}» الزامی است';
  }

  String? _blockRow(FormFieldLayoutRow<Map<String, dynamic>> row) {
    for (final item in row.items) {
      final blocked = _blockAdvance(item.$2);
      if (blocked != null) return blocked;
    }
    return null;
  }

  void _go(int next) {
    final steps = _rows;
    if (steps.isEmpty) return;
    final current = _step.clamp(0, steps.length - 1);
    if (next > current) {
      final blocked = _blockRow(steps[current]);
      if (blocked != null) {
        setState(() => _stepError = blocked);
        return;
      }
    }
    setState(() {
      _step = next.clamp(0, steps.length - 1);
      _stepError = null;
    });
  }

  Future<void> _finish(FormFieldLayoutRow<Map<String, dynamic>> row) async {
    final blocked = _blockRow(row);
    if (blocked != null) {
      setState(() => _stepError = blocked);
      return;
    }
    final submit = widget.onSubmit;
    if (submit == null || widget.submitting) return;
    await submit();
  }

  @override
  Widget build(BuildContext context) {
    final steps = _rows;
    if (steps.isEmpty) {
      return Text(
        'این فرم هنوز فیلدی ندارد. از فرم‌ساز بصری فیلد اضافه کنید.',
        style: adminSoftCellStyle(),
      );
    }
    final index = _step.clamp(0, steps.length - 1);
    if (index != _step) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _step = index);
      });
    }
    final row = steps[index];
    final last = index >= steps.length - 1;
    final progress = formBuilderFillProgress(widget.fields, widget.answers);
    // App / narrow browser: always stack — never squeeze side-by-side columns.
    final stackFields = MediaQuery.widthOf(context) < 768;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormBuilderAnswerProgress(answered: progress.$1, total: progress.$2),
        const SizedBox(height: 12),
        Text(
          'گام ${index + 1} از ${steps.length}',
          style: adminCellStyle(bold: true),
        ),
        const SizedBox(height: 12),
        FormBuilderFieldRow(
          stack: stackFields,
          children: [
            for (final item in row.items)
              FormBuilderFieldSlot(
                span: item.$3,
                child: FormBuilderFieldEditor(
                  field: item.$2,
                  answers: widget.answers,
                  readOnly: widget.readOnly,
                  onChanged: () {
                    if (_stepError != null) {
                      setState(() => _stepError = null);
                    }
                    widget.onChanged();
                  },
                ),
              ),
          ],
        ),
        if (_stepError != null && _stepError!.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            _stepError!,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: context.error,
            ),
          ),
        ],
        const SizedBox(height: 18),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            KitSecondaryButton(
              label: FormBuilderStrings.prevStep,
              width: 110,
              onPressed: index <= 0 ? null : () => _go(index - 1),
            ),
            if (!last)
              KitPrimaryButton(
                label: FormBuilderStrings.nextStep,
                icon: Icons.arrow_back,
                trailingIcon: true,
                width: 120,
                onPressed: () => _go(index + 1),
              )
            else if (widget.onSubmit != null)
              KitPrimaryButton(
                label: widget.submitLabel,
                icon: Icons.check_rounded,
                width: 140,
                loading: widget.submitting,
                onPressed: widget.submitting ? null : () => _finish(row),
              ),
          ],
        ),
      ],
    );
  }
}

/// One cell in the 3-column form grid.
class FormBuilderFieldSlot extends StatelessWidget {
  const FormBuilderFieldSlot({
    super.key,
    required this.span,
    required this.child,
  });

  final int span;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Desktop: fields share a row by [FormBuilderFieldSlot.span]. Mobile: always stack.
class FormBuilderFieldRow extends StatelessWidget {
  const FormBuilderFieldRow({
    super.key,
    required this.children,
    this.stack = false,
    this.gap = 12,
  });

  final List<FormBuilderFieldSlot> children;
  final bool stack;
  final double gap;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    if (stack || children.length == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(height: gap),
            children[i],
          ],
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) SizedBox(width: gap),
          Expanded(
            flex: children[i].span.clamp(1, kFormFieldGridColumns),
            child: children[i],
          ),
        ],
      ],
    );
  }
}

class FormBuilderAnswersReadout extends StatelessWidget {
  const FormBuilderAnswersReadout({
    super.key,
    required this.schema,
    required this.answers,
  });

  final Map<String, dynamic> schema;
  final Map<String, dynamic> answers;

  String _fieldLabel(Map<String, dynamic> field) {
    final label = '${field['label'] ?? ''}'.trim();
    // Persian label only — never dump raw keys/IDs into the response UI.
    return label.isEmpty ? 'پرسش' : label;
  }

  String _answerKey(Map<String, dynamic> field) =>
      '${field['key'] ?? field['name'] ?? field['id'] ?? ''}';

  @override
  Widget build(BuildContext context) {
    final fields = FormSchemaCodec.rawFields(schema)
        .where((f) => FormFieldUiType.fromApi('${f['type']}') != FormFieldUiType.section)
        .toList();
    if (fields.isEmpty) {
      return Text('فیلدی در این نسخه تعریف نشده است.', style: adminCellStyle());
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final field in fields)
          if (formBuilderShowIf(
            field['show_if'] is Map
                ? Map<String, dynamic>.from(field['show_if'] as Map)
                : null,
            answers,
          ))
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(
                color: context.cardBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _fieldLabel(field),
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formBuilderAnswerDisplay(field, answers[_answerKey(field)]),
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: context.onSurface,
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}
