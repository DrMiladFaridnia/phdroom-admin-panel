// Shared Form Builder studio state — used by desktop + mobile app shells.

import 'package:flutter/widgets.dart';
import 'package:form_builder/form_builder.dart';

class FormBuilderStudioResult {
  const FormBuilderStudioResult({
    required this.code,
    required this.titleFa,
    required this.purpose,
    required this.description,
    required this.schema,
    required this.lockOnSubmit,
    required this.publishAfterSave,
  });

  final String code;
  final String titleFa;
  final String purpose;
  final String description;
  final Map<String, dynamic> schema;
  final bool lockOnSubmit;
  final bool publishAfterSave;
}

class FormBuilderStudioController extends ChangeNotifier {
  FormBuilderStudioController({FormDefinitionData? existing})
      : existing = existing {
    final e = existing;
    titleCtrl = TextEditingController(text: e?.titleFa ?? '');
    codeCtrl = TextEditingController(text: e?.code ?? '');
    descCtrl = TextEditingController(
      text: e?.schema['description']?.toString() ?? '',
    );
    fieldLabelCtrl = TextEditingController();
    fieldHintCtrl = TextEditingController();
    optionCtrl = TextEditingController();
    purpose = e?.purpose ?? 'intake';
    lockOnSubmit = e?.lockOnSubmit ?? true;
    publishAfterSave = false;
    fields = e != null
        ? FormSchemaCodec.decode(e.schema)
        : <VisualFormField>[];
    if (!isEdit) {
      codeCtrl.text = FormSchemaCodec.suggestCode('', purpose);
    } else {
      codeTouched = true;
    }
    if (fields.isNotEmpty) selectField(0);
    titleCtrl.addListener(_onTitleChanged);
  }

  final FormDefinitionData? existing;

  late final TextEditingController titleCtrl;
  late final TextEditingController codeCtrl;
  late final TextEditingController descCtrl;
  late final TextEditingController fieldLabelCtrl;
  late final TextEditingController fieldHintCtrl;
  late final TextEditingController optionCtrl;

  late String purpose;
  late bool lockOnSubmit;
  late bool publishAfterSave;
  late List<VisualFormField> fields;

  bool codeTouched = false;
  bool saving = false;
  String? error;
  int? selectedIndex;

  bool get isEdit => existing != null;

  String get status => existing?.status ?? 'draft';

  VisualFormField? get selected =>
      (selectedIndex != null &&
              selectedIndex! >= 0 &&
              selectedIndex! < fields.length)
          ? fields[selectedIndex!]
          : null;

  static const purposeItems = <(String, String)>[
    ('intake', 'پذیرش'),
    ('pre_session', 'پیش از جلسه'),
    ('survey', 'نظرسنجی'),
    ('screening', 'غربالگری'),
    ('assessment', 'ارزیابی'),
    ('other', 'سایر'),
  ];

  void _onTitleChanged() {
    if (!isEdit && !codeTouched) {
      final next = FormSchemaCodec.suggestCode(titleCtrl.text, purpose);
      if (codeCtrl.text != next) {
        codeCtrl.value = TextEditingValue(
          text: next,
          selection: TextSelection.collapsed(offset: next.length),
        );
      }
    }
    notifyListeners();
  }

  void selectField(int? index) {
    selectedIndex = index;
    final f = selected;
    fieldLabelCtrl.text = f?.label ?? '';
    fieldHintCtrl.text = f?.placeholder ?? '';
    optionCtrl.clear();
    notifyListeners();
  }

  void setPurpose(String value) {
    purpose = value;
    if (!isEdit && !codeTouched) {
      codeCtrl.text = FormSchemaCodec.suggestCode(titleCtrl.text, purpose);
    }
    notifyListeners();
  }

  void setLockOnSubmit(bool value) {
    lockOnSubmit = value;
    notifyListeners();
  }

  void setPublishAfterSave(bool value) {
    publishAfterSave = value;
    notifyListeners();
  }

  void markCodeTouched() {
    codeTouched = true;
  }

  void addField(FormFieldUiType type) {
    final i = fields.length;
    final field = VisualFormField(
      key: 'field_${i + 1}_${DateTime.now().microsecondsSinceEpoch % 10000}',
      label: type == FormFieldUiType.section ? 'عنوان بخش' : 'فیلد جدید',
      type: type,
      required: type.isInput,
      placeholder: type == FormFieldUiType.section ? 'توضیح کوتاه بخش' : '',
      options: type.hasOptions
          ? [
              const FormFieldOption(value: 'opt1', label: 'گزینه ۱'),
              const FormFieldOption(value: 'opt2', label: 'گزینه ۲'),
            ]
          : null,
    );
    fields.add(field);
    selectField(fields.length - 1);
  }

  void moveField(int index, int delta) {
    final next = index + delta;
    if (next < 0 || next >= fields.length) return;
    final item = fields.removeAt(index);
    fields.insert(next, item);
    selectField(next);
  }

  void reorderField(int oldIndex, int newIndex) {
    final item = fields.removeAt(oldIndex);
    fields.insert(newIndex, item);
    selectField(newIndex);
  }

  void duplicateField(int index) {
    final copy = fields[index].copy();
    copy.key =
        '${copy.key}_copy_${DateTime.now().microsecondsSinceEpoch % 1000}';
    copy.label = '${copy.label} (کپی)';
    fields.insert(index + 1, copy);
    selectField(index + 1);
  }

  void removeField(int index) {
    fields.removeAt(index);
    if (fields.isEmpty) {
      selectField(null);
    } else {
      selectField(index.clamp(0, fields.length - 1));
    }
  }

  void updateSelectedLabel(String value) {
    final f = selected;
    if (f == null) return;
    f.label = value;
    notifyListeners();
  }

  void updateSelectedHint(String value) {
    final f = selected;
    if (f == null) return;
    f.placeholder = value;
    notifyListeners();
  }

  void suggestSelectedKeyFromLabel() {
    final f = selected;
    if (f == null) return;
    if (!RegExp(r'^field_').hasMatch(f.key)) return;
    final next = FormSchemaCodec.suggestFieldKey(
      f.label,
      selectedIndex ?? 0,
    );
    if (next.isEmpty || next == f.key) return;
    f.key = next;
    notifyListeners();
  }

  void updateSelectedType(FormFieldUiType type) {
    final f = selected;
    if (f == null) return;
    f.type = type;
    if (!type.hasOptions) f.options.clear();
    if (type.hasOptions && f.options.isEmpty) {
      f.options.addAll(const [
        FormFieldOption(value: 'opt1', label: 'گزینه ۱'),
        FormFieldOption(value: 'opt2', label: 'گزینه ۲'),
      ]);
    }
    if (!type.isInput) {
      f.required = false;
      f.columnSpan = kFormFieldGridColumns;
    }
    notifyListeners();
  }

  void setSelectedRequired(bool value) {
    final f = selected;
    if (f == null) return;
    f.required = value;
    notifyListeners();
  }

  void setSelectedColumnSpan(int span) {
    final f = selected;
    if (f == null) return;
    f.columnSpan = clampFormFieldColumnSpan(
      span,
      isSection: f.type == FormFieldUiType.section,
    );
    notifyListeners();
  }

  void removeOption(int optionIndex) {
    final f = selected;
    if (f == null) return;
    f.options.removeAt(optionIndex);
    notifyListeners();
  }

  void addOptionFromInput() {
    final f = selected;
    if (f == null) return;
    final text = optionCtrl.text.trim();
    if (text.isEmpty) return;
    final slug = FormSchemaCodec.suggestFieldKey(text, f.options.length);
    f.options.add(
      FormFieldOption(
        value: slug.isEmpty ? 'opt_${f.options.length + 1}' : slug,
        label: text,
      ),
    );
    optionCtrl.clear();
    notifyListeners();
  }

  Future<bool> save(
    Future<void> Function(FormBuilderStudioResult result) onSave,
  ) async {
    final title = titleCtrl.text.trim();
    final code = codeCtrl.text.trim();
    if (title.isEmpty) {
      error = 'عنوان فرم الزامی است';
      notifyListeners();
      return false;
    }
    if (!isEdit && code.isEmpty) {
      error = 'کد فرم الزامی است';
      notifyListeners();
      return false;
    }
    for (var i = 0; i < fields.length; i++) {
      final f = fields[i];
      if (f.label.trim().isEmpty) {
        error = 'عنوان فیلد ${i + 1} را وارد کنید';
        notifyListeners();
        return false;
      }
      if (f.key.trim().isEmpty) {
        f.key = FormSchemaCodec.suggestFieldKey(f.label, i);
      }
      if (f.type.hasOptions && f.options.isEmpty) {
        error = 'برای «${f.label}» حداقل یک گزینه اضافه کنید';
        notifyListeners();
        return false;
      }
    }
    saving = true;
    error = null;
    notifyListeners();
    final schema = FormSchemaCodec.encode(fields);
    final desc = descCtrl.text.trim();
    if (desc.isNotEmpty) schema['description'] = desc;
    try {
      await onSave(
        FormBuilderStudioResult(
          code: code,
          titleFa: title,
          purpose: purpose,
          description: desc,
          schema: schema,
          lockOnSubmit: lockOnSubmit,
          publishAfterSave: publishAfterSave,
        ),
      );
      return true;
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    titleCtrl.removeListener(_onTitleChanged);
    titleCtrl.dispose();
    codeCtrl.dispose();
    descCtrl.dispose();
    fieldLabelCtrl.dispose();
    fieldHintCtrl.dispose();
    optionCtrl.dispose();
    super.dispose();
  }
}
