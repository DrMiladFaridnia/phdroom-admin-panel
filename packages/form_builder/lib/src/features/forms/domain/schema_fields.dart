/// Visual field model ↔ backend `schema.fields[]` JSON (no raw JSON in UI).

class FormFieldOption {
  const FormFieldOption({required this.value, required this.label});

  final String value;
  final String label;

  Map<String, dynamic> toJson() => {'value': value, 'label': label};

  factory FormFieldOption.fromJson(dynamic raw) {
    if (raw is Map) {
      final v = '${raw['value'] ?? raw['label'] ?? ''}';
      final l = '${raw['label'] ?? raw['value'] ?? v}';
      return FormFieldOption(value: v, label: l);
    }
    final s = '$raw';
    return FormFieldOption(value: s, label: s);
  }
}

/// Canonical UI field types (map to backend `type` strings).
enum FormFieldUiType {
  text,
  textarea,
  number,
  select,
  multiselect,
  boolean,
  date,
  section;

  String get apiType {
    switch (this) {
      case FormFieldUiType.text:
        return 'text';
      case FormFieldUiType.textarea:
        return 'textarea';
      case FormFieldUiType.number:
        return 'number';
      case FormFieldUiType.select:
        return 'select';
      case FormFieldUiType.multiselect:
        return 'multiselect';
      case FormFieldUiType.boolean:
        return 'boolean';
      case FormFieldUiType.date:
        return 'date';
      case FormFieldUiType.section:
        return 'section';
    }
  }

  String get labelFa {
    switch (this) {
      case FormFieldUiType.text:
        return 'متن کوتاه';
      case FormFieldUiType.textarea:
        return 'متن بلند';
      case FormFieldUiType.number:
        return 'عدد';
      case FormFieldUiType.select:
        return 'تک‌انتخابی';
      case FormFieldUiType.multiselect:
        return 'چندانتخابی';
      case FormFieldUiType.boolean:
        return 'بله/خیر';
      case FormFieldUiType.date:
        return 'تاریخ شمسی';
      case FormFieldUiType.section:
        return 'توضیح/تیتر بخش';
    }
  }

  bool get hasOptions =>
      this == FormFieldUiType.select || this == FormFieldUiType.multiselect;

  bool get isInput => this != FormFieldUiType.section;

  static FormFieldUiType fromApi(String? raw) {
    switch ((raw ?? 'text').toLowerCase()) {
      case 'textarea':
      case 'long_text':
      case 'longtext':
        return FormFieldUiType.textarea;
      case 'number':
      case 'integer':
        return FormFieldUiType.number;
      case 'select':
      case 'radio':
      case 'choice':
        return FormFieldUiType.select;
      case 'multiselect':
      case 'checkbox_group':
      case 'multi':
        return FormFieldUiType.multiselect;
      case 'boolean':
      case 'bool':
      case 'yes_no':
        return FormFieldUiType.boolean;
      case 'date':
      case 'jalali':
      case 'jalali_date':
        return FormFieldUiType.date;
      case 'section':
      case 'heading':
      case 'title':
      case 'divider':
        return FormFieldUiType.section;
      default:
        return FormFieldUiType.text;
    }
  }
}

Map<String, dynamic>? _cloneShowIf(dynamic raw) {
  if (raw is! Map || raw.isEmpty) return null;
  dynamic clone(dynamic value) {
    if (value is Map) {
      return <String, dynamic>{
        for (final entry in value.entries) '${entry.key}': clone(entry.value),
      };
    }
    if (value is List) {
      return <dynamic>[for (final item in value) clone(item)];
    }
    return value;
  }

  final cloned = clone(raw);
  if (cloned is! Map) return null;
  return Map<String, dynamic>.from(cloned);
}

/// Grid units per row (1–3). Desktop can place up to three fields side-by-side.
const int kFormFieldGridColumns = 3;

/// Clamp layout width for a field. Sections are always full-width.
int clampFormFieldColumnSpan(
  dynamic raw, {
  required bool isSection,
}) {
  if (isSection) return kFormFieldGridColumns;
  final parsed = switch (raw) {
    int v => v,
    num v => v.toInt(),
    String v => int.tryParse(v.trim()),
    _ => null,
  };
  // Default full width so legacy schemas stay unchanged.
  if (parsed == null) return kFormFieldGridColumns;
  if (parsed < 1) return 1;
  if (parsed > kFormFieldGridColumns) return kFormFieldGridColumns;
  return parsed;
}

/// One horizontal row of fields in the 3-column grid.
class FormFieldLayoutRow<T> {
  const FormFieldLayoutRow(this.items);

  /// `(sourceIndex, field, span)` — span already clamped.
  final List<(int, T, int)> items;
}

/// Pack consecutive fields into rows whose spans sum to ≤ [kFormFieldGridColumns].
List<FormFieldLayoutRow<T>> packFormFieldRows<T>(
  List<T> fields, {
  required int Function(T field) spanOf,
  required bool Function(T field) isSection,
}) {
  final rows = <FormFieldLayoutRow<T>>[];
  var bucket = <(int, T, int)>[];
  var used = 0;

  void flush() {
    if (bucket.isEmpty) return;
    rows.add(FormFieldLayoutRow(List<(int, T, int)>.from(bucket)));
    bucket = <(int, T, int)>[];
    used = 0;
  }

  for (var i = 0; i < fields.length; i++) {
    final field = fields[i];
    if (isSection(field)) {
      flush();
      rows.add(FormFieldLayoutRow([(i, field, kFormFieldGridColumns)]));
      continue;
    }
    final span = spanOf(field);
    if (used + span > kFormFieldGridColumns) flush();
    bucket.add((i, field, span));
    used += span;
    if (used >= kFormFieldGridColumns) flush();
  }
  flush();
  return rows;
}

class VisualFormField {
  VisualFormField({
    required this.key,
    required this.label,
    required this.type,
    this.placeholder = '',
    this.required = false,
    this.columnSpan = kFormFieldGridColumns,
    this.showIf,
    List<FormFieldOption>? options,
  }) : options = options ?? <FormFieldOption>[];

  String key;
  String label;
  FormFieldUiType type;
  String placeholder;
  bool required;

  /// How many of the 3 desktop columns this field occupies (1–3).
  int columnSpan;
  List<FormFieldOption> options;

  /// Conditional visibility (`schema.fields[].show_if`). Preserved on round-trip.
  Map<String, dynamic>? showIf;

  int get effectiveColumnSpan => clampFormFieldColumnSpan(
        columnSpan,
        isSection: type == FormFieldUiType.section,
      );

  VisualFormField copy() => VisualFormField(
        key: key,
        label: label,
        type: type,
        placeholder: placeholder,
        required: required,
        columnSpan: effectiveColumnSpan,
        showIf: _cloneShowIf(showIf),
        options: [
          for (final o in options) FormFieldOption(value: o.value, label: o.label),
        ],
      );

  Map<String, dynamic> toSchemaMap() {
    final map = <String, dynamic>{
      'key': key,
      'type': type.apiType,
      'label': label,
      'required': required,
      'column_span': effectiveColumnSpan,
    };
    if (placeholder.trim().isNotEmpty) {
      map['placeholder'] = placeholder.trim();
    }
    if (type.hasOptions) {
      map['options'] = [for (final o in options) o.toJson()];
    }
    final show = _cloneShowIf(showIf);
    if (show != null) map['show_if'] = show;
    return map;
  }

  factory VisualFormField.fromSchemaMap(Map<String, dynamic> field) {
    final key = '${field['key'] ?? field['name'] ?? field['id'] ?? ''}';
    final label = '${field['label'] ?? key}';
    final type = FormFieldUiType.fromApi('${field['type'] ?? 'text'}');
    final optionsRaw = field['options'];
    final options = <FormFieldOption>[];
    if (optionsRaw is List) {
      for (final o in optionsRaw) {
        options.add(FormFieldOption.fromJson(o));
      }
    }
    return VisualFormField(
      key: key.isEmpty ? 'field_${DateTime.now().microsecondsSinceEpoch}' : key,
      label: label,
      type: type,
      placeholder: '${field['placeholder'] ?? field['hint'] ?? ''}',
      required: field['required'] == true,
      columnSpan: clampFormFieldColumnSpan(
        field['column_span'] ?? field['columnSpan'],
        isSection: type == FormFieldUiType.section,
      ),
      showIf: _cloneShowIf(field['show_if']),
      options: options,
    );
  }
}

class FormSchemaCodec {
  const FormSchemaCodec._();

  static List<Map<String, dynamic>> rawFields(Map<String, dynamic> schema) {
    final raw = schema['fields'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static List<VisualFormField> decode(Map<String, dynamic> schema) {
    return [
      for (final f in rawFields(schema)) VisualFormField.fromSchemaMap(f),
    ];
  }

  static Map<String, dynamic> encode(List<VisualFormField> fields) {
    return {
      'fields': [for (final f in fields) f.toSchemaMap()],
    };
  }

  static int schemaFieldSpan(Map<String, dynamic> field) {
    final type = FormFieldUiType.fromApi('${field['type']}');
    return clampFormFieldColumnSpan(
      field['column_span'] ?? field['columnSpan'],
      isSection: type == FormFieldUiType.section,
    );
  }

  static List<FormFieldLayoutRow<Map<String, dynamic>>> packSchemaRows(
    List<Map<String, dynamic>> fields,
  ) {
    return packFormFieldRows<Map<String, dynamic>>(
      fields,
      spanOf: schemaFieldSpan,
      isSection: (f) =>
          FormFieldUiType.fromApi('${f['type']}') == FormFieldUiType.section,
    );
  }

  static List<FormFieldLayoutRow<VisualFormField>> packVisualRows(
    List<VisualFormField> fields,
  ) {
    return packFormFieldRows<VisualFormField>(
      fields,
      spanOf: (f) => f.effectiveColumnSpan,
      isSection: (f) => f.type == FormFieldUiType.section,
    );
  }

  /// Suggest a stable ASCII code from title + purpose (editable by admin).
  static String suggestCode(String titleFa, String purpose) {
    final latin = titleFa
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'[^a-z0-9_-]'), '');
    if (latin.length >= 3) return latin;
    final p = purpose.trim().isEmpty ? 'form' : purpose.trim();
    final stamp = DateTime.now().millisecondsSinceEpoch % 100000;
    return '${p}_$stamp';
  }

  static String suggestFieldKey(String label, int index) {
    final latin = label
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'[^a-z0-9_-]'), '');
    if (latin.length >= 2) return latin;
    return 'field_${index + 1}';
  }
}
