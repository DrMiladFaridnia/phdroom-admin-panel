// lib/app/pages/story_editor/story_editor_fields.dart
//
// آتم‌های فرمِ ادیتور استوری. قانون پروژه این است که هیچ صفحهٔ ادمینی اینپوت،
// درراپ یا دکمهٔ دست‌ساز نسازد؛ پس همه‌چیز از `AdminTokens`/`AdminText` و
// `AdminDropdown`/`AdminButton` ارث می‌برد و این فایل فقط همان قطعات را به
// «قلمِ سند ادیتور» وصل می‌کند.
//
// دو قرارداد:
// ۱) هیچ مقدار مجازی از اینپوت در سند نوشته نمی‌شود؛ فیلد یا مقدار را
//    برمی‌گرداند یا هیچ (اعتبارسنج سرور allowlist دارد).
// ۲) فیلدهای متنی/عددی `onChanged` را با هر ضربه صدا می‌زنند و والد تصمیم
//    می‌گیرد قدم تاریخچه `burst` باشد یا نه.

import 'package:flex_color_picker/flex_color_picker.dart';
import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/story/widgets/story_engine/story_geometry.dart';
import 'package:smart_admin_app/shared/story/models/story_models.dart';

/// برچسب بالای هر قلم — سرتیتر/زیرتیتر از مقیاس مرجع ادمین.
class EditorLabel extends StatelessWidget {
  const EditorLabel(this.text, {super.key, this.help});

  final String text;
  final String? help;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: AdminText.header),
          if (help != null && help!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(help!, style: AdminText.headerHelp),
            ),
        ],
      ),
    );
  }
}

/// یک بلوک عنوان‌دار از قلم‌ها — ستون‌های پنل راست/چپ.
class EditorGroup extends StatelessWidget {
  const EditorGroup({
    super.key,
    required this.title,
    required this.children,
    this.trailing,
  });

  final String title;
  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AdminTokens.gap),
      decoration: AdminTokens.box(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title, style: AdminText.header),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 10),
          for (final child in children) ...[child, const SizedBox(height: 10)],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
//  متن / عدد
// ---------------------------------------------------------------------------

/// تکست‌فیلدِ «یک‌بار مقدار اولیه، بعد فقط شنیدن تغییرات». والد با `ValueKey`
/// عوض‌شدن لایه را اعلام می‌کند تا کنترلر دوباره از سند seed شود.
class EditorTextField extends StatefulWidget {
  const EditorTextField({
    super.key,
    required this.label,
    required this.initial,
    required this.onChanged,
    this.hint = '',
    this.help,
    this.maxLines = 1,
    this.maxLength,
    this.ltr = false,
  });

  final String label;
  final String initial;
  final ValueChanged<String> onChanged;
  final String hint;
  final String? help;
  final int maxLines;
  final int? maxLength;
  final bool ltr;

  @override
  State<EditorTextField> createState() => _EditorTextFieldState();
}

class _EditorTextFieldState extends State<EditorTextField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );
  final FocusNode _focus = FocusNode();

  @override
  void didUpdateWidget(covariant EditorTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // بی‌رونق بودن یعنی کاربر در حال تایپ نیست؛ پس می‌توان مقدار بیرونی
    // (بازگشت/برگشت، عوض‌شدن اسلاید، اعمال قالب) را نشان داد.
    if (widget.initial != _controller.text && !_focus.hasFocus) {
      _controller.text = widget.initial;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EditorLabel(widget.label, help: widget.help),
        Directionality(
          textDirection: widget.ltr ? TextDirection.ltr : TextDirection.rtl,
          child: TextField(
            controller: _controller,
            focusNode: _focus,
            maxLines: widget.maxLines,
            maxLength: widget.maxLength,
            style: AdminText.ts(
              AdminText.field,
              FontWeight.w500,
              AdminTokens.ink,
            ),
            decoration: editorInputDecoration(hint: widget.hint),
            onChanged: widget.onChanged,
          ),
        ),
      ],
    );
  }
}

/// فیلد عددی با حد پایین/بالای همان چیزی که اعتبارسنج سرور می‌پذیرد.
class EditorNumberField extends StatefulWidget {
  const EditorNumberField({
    super.key,
    required this.label,
    required this.initial,
    required this.onChanged,
    this.min,
    this.max,
    this.suffix,
    this.help,
    this.isDouble = false,
  });

  final String label;
  final num initial;
  final void Function(num value) onChanged;
  final num? min;
  final num? max;
  final String? suffix;
  final String? help;
  final bool isDouble;

  @override
  State<EditorNumberField> createState() => _EditorNumberFieldState();
}

class _EditorNumberFieldState extends State<EditorNumberField> {
  late final TextEditingController _controller = TextEditingController(
    text: _format(widget.initial),
  );
  bool _invalid = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static String _format(num value) =>
      value is double && value == value.roundToDouble()
      ? value.toInt().toString()
      : '$value';

  void _apply(String raw) {
    final parsed = widget.isDouble
        ? double.tryParse(raw.trim().isEmpty ? '0' : raw)
        : int.tryParse(raw.trim());
    if (parsed == null) {
      setState(() => _invalid = true);
      return;
    }
    var value = parsed;
    final min = widget.min;
    final max = widget.max;
    if (min != null && value < min) value = min;
    if (max != null && value > max) value = max;
    setState(() => _invalid = false);
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EditorLabel(widget.label, help: widget.help),
        Directionality(
          textDirection: TextDirection.ltr,
          child: TextField(
            controller: _controller,
            keyboardType: TextInputType.numberWithOptions(
              decimal: widget.isDouble,
              signed: true,
            ),
            style: AdminText.ts(
              AdminText.field,
              FontWeight.w500,
              AdminTokens.ink,
            ),
            decoration: editorInputDecoration(
              hint: _format(widget.initial),
              error: _invalid ? 'مقدار عددی معتبر نیست' : null,
              suffix: widget.suffix,
            ),
            onChanged: _apply,
          ),
        ),
      ],
    );
  }
}

InputDecoration editorInputDecoration({
  String hint = '',
  String? error,
  String? suffix,
}) {
  const border = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(AdminTokens.radius)),
    borderSide: BorderSide(color: AdminTokens.border),
  );
  return InputDecoration(
    isDense: true,
    filled: true,
    fillColor: Colors.white,
    hintText: hint.isEmpty ? null : hint,
    hintStyle: AdminText.ts(
      AdminText.field,
      FontWeight.w400,
      AdminTokens.muted,
    ),
    errorText: error,
    errorStyle: AdminText.ts(
      AdminText.caption,
      FontWeight.w500,
      AdminTokens.red,
    ),
    errorBorder: border.copyWith(
      borderSide: const BorderSide(color: AdminTokens.red),
    ),
    focusedErrorBorder: border.copyWith(
      borderSide: const BorderSide(color: AdminTokens.red),
    ),
    suffixText: suffix,
    suffixStyle: AdminText.ts(
      AdminText.caption,
      FontWeight.w500,
      AdminTokens.muted,
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
    enabledBorder: border,
    focusedBorder: border.copyWith(
      borderSide: const BorderSide(color: AdminTokens.blue, width: 1.4),
    ),
    border: border,
  );
}

// ---------------------------------------------------------------------------
//  انتخاب از رجیستری (انتخاب، نه تایپ)
// ---------------------------------------------------------------------------

/// درراپ روی `List<StoryChoice>` سرور — مقدار ارسالی همان `value` است.
class EditorChoiceField extends StatelessWidget {
  const EditorChoiceField({
    super.key,
    required this.label,
    required this.choices,
    required this.value,
    required this.onSelected,
    this.help,
  });

  final String label;
  final List<StoryChoice> choices;
  final String value;
  final ValueChanged<String> onSelected;
  final String? help;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EditorLabel(label, help: help),
        SizedBox(
          height: AdminTokens.inputHeight,
          child: AdminDropdown<String>(
            value: value,
            items: [for (final choice in choices) (choice.value, choice.label)],
            onChanged: (next) {
              if (next != null && next != value) onSelected(next);
            },
          ),
        ),
      ],
    );
  }
}

/// انتخاب چندتایی از رجیستری (نقش‌ها، جنسیت، …).
class EditorMultiChoiceField extends StatelessWidget {
  const EditorMultiChoiceField({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onToggle,
    this.help,
    this.emptyLabel = '—',
  });

  final String label;
  final List<(String, String)> options;
  final Set<String> selected;
  final void Function(String value, bool on) onToggle;
  final String? help;
  final String emptyLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EditorLabel(label, help: help),
        if (options.isEmpty)
          Text(
            emptyLabel,
            style: AdminText.ts(
              AdminText.field,
              FontWeight.w500,
              AdminTokens.muted,
            ),
          )
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (value, text) in options)
                ChoiceChip(
                  label: Text(
                    text,
                    style: AdminText.ts(
                      AdminText.field,
                      FontWeight.w500,
                      selected.contains(value) ? Colors.white : AdminTokens.ink,
                    ),
                  ),
                  selected: selected.contains(value),
                  showCheckmark: false,
                  backgroundColor: Colors.white,
                  selectedColor: AdminTokens.blue,
                  side: const BorderSide(color: AdminTokens.border),
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(
                      Radius.circular(AdminTokens.radius),
                    ),
                  ),
                  onSelected: (on) => onToggle(value, on),
                ),
            ],
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
//  کشویی / کلید
// ---------------------------------------------------------------------------

/// کشویی پیوسته (opacity، rotation، duration…). `onChangeStart` به والد chance
/// می‌دهد تا تاریخچه را `burst` بنویسد.
class EditorSliderField extends StatelessWidget {
  const EditorSliderField({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    this.divisions,
    this.format,
    this.help,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final VoidCallback? onChangeStart;
  final VoidCallback? onChangeEnd;
  final int? divisions;
  final String Function(double)? format;
  final String? help;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EditorLabel(label, help: help),
        Row(
          children: [
            Expanded(
              child: Slider(
                value: value.clamp(min, max),
                min: min,
                max: max,
                divisions: divisions,
                activeColor: AdminTokens.blue,
                onChanged: onChanged,
                onChangeStart: (_) => onChangeStart?.call(),
                onChangeEnd: onChangeEnd == null ? null : (_) => onChangeEnd!(),
              ),
            ),
            SizedBox(
              width: 56,
              child: Text(
                (format ?? _defaultFormat)(value),
                textAlign: TextAlign.center,
                style: AdminText.ts(
                  AdminText.field,
                  FontWeight.w600,
                  AdminTokens.ink,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  static String _defaultFormat(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toStringAsFixed(2);
}

class EditorSwitchField extends StatelessWidget {
  const EditorSwitchField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.help,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? help;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EditorLabel(label, help: help),
        Row(
          children: [
            Switch(
              value: value,
              activeThumbColor: Colors.white,
              activeTrackColor: AdminTokens.blue,
              onChanged: onChanged,
            ),
            Text(
              value ? 'روشن' : 'خاموش',
              style: AdminText.ts(
                AdminText.field,
                FontWeight.w500,
                AdminTokens.muted,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
//  رنگ
// ---------------------------------------------------------------------------

/// HEX + سواچ + انتخاب‌گر چرخ — همان الگوی طراح مدرک.
class EditorColorField extends StatelessWidget {
  const EditorColorField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.help,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final String? help;

  Future<void> _pick(BuildContext context) async {
    final current = storyParseColor(value) ?? const Color(0xFFFFFFFF);
    final picked = await showColorPickerDialog(
      context,
      current,
      title: Text(
        'انتخاب رنگ',
        style: AdminText.ts(AdminText.button, FontWeight.w700, AdminTokens.ink),
      ),
      showColorCode: true,
      backgroundColor: Colors.white,
      pickersEnabled: const <ColorPickerType, bool>{
        ColorPickerType.primary: true,
        ColorPickerType.accent: false,
        ColorPickerType.wheel: true,
      },
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AdminTokens.radius)),
      ),
    );
    onChanged(storyHexOf(picked));
  }

  @override
  Widget build(BuildContext context) {
    final color = storyParseColor(value) ?? const Color(0xFFFFFFFF);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EditorLabel(label, help: help),
        Row(
          children: [
            InkWell(
              onTap: () => _pick(context),
              borderRadius: const BorderRadius.all(
                Radius.circular(AdminTokens.radius),
              ),
              child: Container(
                width: 44,
                height: AdminTokens.inputHeight,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.all(
                    Radius.circular(AdminTokens.radius),
                  ),
                  border: Border.all(color: AdminTokens.border),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _HexBox(value: value, onChanged: onChanged),
            ),
          ],
        ),
      ],
    );
  }
}

class _HexBox extends StatefulWidget {
  const _HexBox({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  State<_HexBox> createState() => _HexBoxState();
}

class _HexBoxState extends State<_HexBox> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value.toUpperCase(),
  );
  bool _invalid = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit(String raw) {
    final normalized = _normalizeHex(raw);
    if (normalized == null) {
      setState(() => _invalid = true);
      return;
    }
    setState(() {
      _invalid = false;
      _controller.text = normalized;
    });
    widget.onChanged(normalized);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: TextField(
        controller: _controller,
        style: AdminText.ts(AdminText.field, FontWeight.w500, AdminTokens.ink),
        decoration: editorInputDecoration(
          hint: '#RRGGBB',
          error: _invalid ? 'کد رنگ نامعتبر است' : null,
        ),
        onChanged: _submit,
      ),
    );
  }
}

/// ورودی کاربر را به قرارداد سرور (`#RGB`/`#RRGGBB`/`#RRGGBBAA`) نزدیک می‌کند.
String? _normalizeHex(String raw) {
  var body = raw.trim();
  if (body.isEmpty) return null;
  if (!body.startsWith('#')) body = '#$body';
  final digits = body.substring(1);
  if (RegExp(r'^[0-9a-fA-F]{3}$').hasMatch(digits) ||
      RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(digits) ||
      RegExp(r'^[0-9a-fA-F]{8}$').hasMatch(digits)) {
    return body.toUpperCase();
  }
  return null;
}

/// `Color` → هگز سرور؛ alpha فقط وقتی لازم است نوشته می‌شود.
String storyHexOf(Color color) {
  String two(int value) => value.toRadixString(16).padLeft(2, '0');
  final rgb =
      '${two((color.r * 255).round())}${two((color.g * 255).round())}'
              '${two((color.b * 255).round())}'
          .toUpperCase();
  final alpha = (color.a * 255).round();
  if (alpha == 255) return '#$rgb';
  return '#$rgb${two(alpha).toUpperCase()}';
}

// ---------------------------------------------------------------------------
//  گزینه‌های نظرسنجی/آزمون
// ---------------------------------------------------------------------------

/// ویرایشگر گزینه‌ها: سرور ۲..۵ (POLL) و ۲..۶ (QUIZ) می‌خواهد و برای آزمون
/// `correct_index` لازم است — حد و حق‌انتخابی از همان `meta` می‌آید.
class EditorOptionsField extends StatelessWidget {
  const EditorOptionsField({
    super.key,
    required this.question,
    required this.options,
    required this.onQuestion,
    required this.onOptionLabel,
    required this.onAdd,
    required this.onRemove,
    this.minOptions = 2,
    this.maxOptions = 5,
    this.correctIndex,
    this.onCorrect,
    this.showResults = false,
    this.onShowResults,
    this.multi = false,
    this.onMulti,
  });

  final String question;
  final List<Map<String, dynamic>> options;
  final ValueChanged<String> onQuestion;
  final void Function(int index, String label) onOptionLabel;
  final VoidCallback onAdd;
  final void Function(int index) onRemove;
  final int minOptions;
  final int maxOptions;
  final int? correctIndex;
  final ValueChanged<int>? onCorrect;
  final bool showResults;
  final ValueChanged<bool>? onShowResults;
  final bool multi;
  final ValueChanged<bool>? onMulti;

  @override
  Widget build(BuildContext context) {
    final correct = correctIndex;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EditorTextField(
          label: 'پرسش',
          initial: question,
          maxLength: 200,
          onChanged: onQuestion,
        ),
        const SizedBox(height: 10),
        for (var index = 0; index < options.length; index++) ...[
          Row(
            children: [
              if (correct != null)
                Tooltip(
                  message: 'پاسخ صحیح',
                  child: InkWell(
                    onTap: () => onCorrect?.call(index),
                    customBorder: const CircleBorder(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(
                        correct == index
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 20,
                        color: correct == index
                            ? AdminTokens.green
                            : AdminTokens.muted,
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: EditorTextField(
                  key: ValueKey('opt-$index-${options[index]['label']}'),
                  label: correct == null
                      ? 'گزینهٔ ${index + 1}'
                      : 'پاسخ ${index + 1}',
                  initial: '${options[index]['label'] ?? ''}',
                  maxLength: 120,
                  onChanged: (value) => onOptionLabel(index, value),
                ),
              ),
              if (options.length > minOptions)
                IconButton(
                  onPressed: () => onRemove(index),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: AdminTokens.red,
                  ),
                  tooltip: 'حذف گزینه',
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        Row(
          children: [
            Expanded(
              child: AdminButton(
                label: options.length >= maxOptions
                    ? 'حداکثر $maxOptions گزینه'
                    : 'افزودن گزینه',
                icon: Icons.add_rounded,
                kind: AdminButtonKind.ghost,
                onPressed: options.length >= maxOptions ? null : onAdd,
              ),
            ),
            if (correct != null)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  'گزینهٔ صحیح را انتخاب کنید',
                  style: AdminText.ts(
                    AdminText.caption,
                    FontWeight.w500,
                    AdminTokens.muted,
                  ),
                ),
              ),
          ],
        ),
        if (onShowResults != null || onMulti != null)
          const SizedBox(height: 10),
        if (onShowResults != null)
          EditorSwitchField(
            label: 'نمایش نتیجه پس از رأی',
            value: showResults,
            onChanged: onShowResults!,
          ),
        if (onMulti != null)
          EditorSwitchField(
            label: 'انتخاب چندگزینه‌ای',
            value: multi,
            onChanged: onMulti!,
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
//  تاریخ و ساعت
// ---------------------------------------------------------------------------

/// بازهٔ زمانی استوری / لحظهٔ پایان شمارش معکوس.
class EditorDateTimeField extends StatelessWidget {
  const EditorDateTimeField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.onClear,
    this.help,
    this.firstDate,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final VoidCallback? onClear;
  final String? help;
  final DateTime? firstDate;

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: value ?? now,
      firstDate: firstDate ?? DateTime(now.year - 2),
      lastDate: DateTime(now.year + 5),
    );
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: value == null
          ? TimeOfDay.fromDateTime(now)
          : TimeOfDay(hour: value!.hour, minute: value!.minute),
    );
    onChanged(
      DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? (value?.hour ?? 0),
        time?.minute ?? (value?.minute ?? 0),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EditorLabel(label, help: help),
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () => _pick(context),
                borderRadius: const BorderRadius.all(
                  Radius.circular(AdminTokens.radius),
                ),
                child: Container(
                  height: AdminTokens.inputHeight,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.all(
                      Radius.circular(AdminTokens.radius),
                    ),
                    border: Border.all(color: AdminTokens.border),
                    color: Colors.white,
                  ),
                  child: Text(
                    value == null ? 'انتخاب تاریخ و ساعت' : _format(value!),
                    textAlign: TextAlign.center,
                    style: AdminText.ts(
                      AdminText.field,
                      FontWeight.w500,
                      value == null ? AdminTokens.muted : AdminTokens.ink,
                    ),
                  ),
                ),
              ),
            ),
            if (onClear != null && value != null)
              IconButton(
                onPressed: onClear,
                tooltip: 'پاک کردن',
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: AdminTokens.muted,
                ),
              ),
          ],
        ),
      ],
    );
  }

  static String _format(DateTime value) {
    final local = value.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year}/${two(local.month)}/${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}';
  }
}
