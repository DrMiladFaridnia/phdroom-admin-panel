// lib/app/pages/customer/applicants_browse_models.dart
//
// مدل‌های مرورگر متقاضیان (توکن مشتری) — ساختار پاسخ /customers/applicants/
// و سازندهٔ کوئری فیلتر از مقادیر پنل فیلتر.

class ApplicantOption {
  final String value;
  final String label;
  const ApplicantOption(this.value, this.label);

  factory ApplicantOption.fromJson(Map<String, dynamic> j) =>
      ApplicantOption('${j['value'] ?? ''}', '${j['label'] ?? ''}');
}

class ApplicantFilterDef {
  final String field;
  final String label;

  /// choice | json | text | geo | number
  final String kind;
  final String section;
  final List<ApplicantOption> options;

  const ApplicantFilterDef({
    required this.field,
    required this.label,
    required this.kind,
    required this.section,
    this.options = const [],
  });

  factory ApplicantFilterDef.fromJson(Map<String, dynamic> j) =>
      ApplicantFilterDef(
        field: '${j['field'] ?? ''}',
        label: '${j['label'] ?? ''}',
        kind: '${j['kind'] ?? 'text'}',
        section: '${j['section'] ?? 'سایر'}',
        options: (j['options'] as List? ?? const [])
            .map((o) => ApplicantOption.fromJson(Map<String, dynamic>.from(o)))
            .toList(),
      );

  bool get isRange => kind == 'number' || field == 'age';

  /// چندانتخابی: گزینه‌دارها (choice/json) مثل شیت فیلتر پرونده‌ها با
  /// چک‌باکس‌اند؛ بک‌اند هم برای هر دو با getlist و OR رفتار می‌کند.
  bool get isMulti => kind == 'json' || kind == 'choice';
}

class ApplicantRangeDef {
  final String field;
  final String label;
  final num min;
  final num max;

  const ApplicantRangeDef({
    required this.field,
    required this.label,
    required this.min,
    required this.max,
  });

  factory ApplicantRangeDef.fromJson(Map<String, dynamic> j) =>
      ApplicantRangeDef(
        field: '${j['field'] ?? ''}',
        label: '${j['label'] ?? ''}',
        min: j['min'] is num ? j['min'] as num : 0,
        max: j['max'] is num ? j['max'] as num : 0,
      );
}

class ApplicantRow {
  final int id;
  final String? code;
  final int? age;
  final String? gender;
  final String? province;
  final String? city;

  /// ردیف‌های «برچسب: مقدار» — بک‌اند بر اساس سطح اشتراک فیلتر کرده است.
  final List<MapEntry<String, String>> rows;

  /// مسیر نسبی تصویر پروفایل (فقط سطح full؛ بک‌اند بجا null می‌دهد).
  final String? photo;

  /// شاخص سخت‌گیری (۰..۱۰۰) و بخش‌های اولویت‌دار — مثل کارت لیست پرونده‌ها.
  final int? strictness;
  final List<String> priorityCategories;

  /// درصد اهمیت هر بخش سخت‌گیری (کلید بخش → ۰..۱۰۰) — برای تولتیپ
  /// کاشی‌های اولویت، دقیقاً مثل strictnessSections در لیست پرونده‌ها.
  final Map<String, double> strictnessSections;

  const ApplicantRow({
    required this.id,
    this.code,
    this.age,
    this.gender,
    this.province,
    this.city,
    this.rows = const [],
    this.photo,
    this.strictness,
    this.priorityCategories = const [],
    this.strictnessSections = const {},
  });

  bool get isMale => gender == 'male';

  factory ApplicantRow.fromJson(Map<String, dynamic> j) {
    final rows = <MapEntry<String, String>>[];
    for (final r in (j['rows'] as List? ?? const [])) {
      final m = Map<String, dynamic>.from(r);
      rows.add(
        MapEntry('${m['label'] ?? ''}', '${m['value'] ?? ''}'),
      );
    }
    return ApplicantRow(
      id: j['id'] is int ? j['id'] as int : int.tryParse('${j['id']}') ?? 0,
      code: j['code'] == null ? null : '${j['code']}',
      age: j['age'] is int ? j['age'] as int : int.tryParse('${j['age'] ?? ''}'),
      gender: j['gender'] == null ? null : '${j['gender']}',
      province: j['province'] == null ? null : '${j['province']}',
      city: j['city'] == null ? null : '${j['city']}',
      rows: rows,
      photo: (j['photo'] == null || '${j['photo']}'.isEmpty)
          ? null
          : '${j['photo']}',
      strictness: j['strictness'] is num
          ? (j['strictness'] as num).round()
          : int.tryParse('${j['strictness'] ?? ''}'),
      priorityCategories: (j['priority_categories'] as List? ?? const [])
          .map((c) => '$c')
          .toList(),
      strictnessSections: {
        for (final e in (j['strictness_sections'] as Map? ?? const {}).entries)
          '${e.key}': e.value is num ? (e.value as num).toDouble() : 0.0,
      },
    );
  }

  String get where {
    final parts = [
      if ((city ?? '').isNotEmpty) city!,
      if ((province ?? '').isNotEmpty) province!,
    ];
    return parts.join('، ');
  }
}

/// مقادیر پنل فیلتر:
/// - choice/json → `List<String>` (چندانتخابی، مثل شیت فیلتر پرونده‌ها)
/// - text/geo → String (خالی = بدون فیلتر)
/// - number/age → `Map<String, String>`{'min','max'}
class ApplicantsFilterValues {
  final Map<String, dynamic> _v;

  ApplicantsFilterValues([Map<String, dynamic>? initial])
    : _v = Map<String, dynamic>.from(initial ?? const {});

  Map<String, dynamic> get raw => _v;

  String single(String field) => '${_v[field] ?? ''}';
  List<String> multi(String field) =>
      _v[field] is List ? List<String>.from(_v[field] as List) : const [];

  Map<String, String> range(String field) {
    final r = _v[field];
    if (r is Map) {
      return {
        'min': '${r['min'] ?? ''}',
        'max': '${r['max'] ?? ''}',
      };
    }
    return const {'min': '', 'max': ''};
  }

  void setSingle(String field, String? value) {
    if (value == null || value.isEmpty) {
      _v.remove(field);
    } else {
      _v[field] = value;
    }
  }

  void setMulti(String field, List<String> values) {
    if (values.isEmpty) {
      _v.remove(field);
    } else {
      _v[field] = List<String>.unmodifiable(values);
    }
  }

  void toggleMulti(String field, String option) {
    final list = multi(field).toList();
    if (list.contains(option)) {
      list.remove(option);
    } else {
      list.add(option);
    }
    if (list.isEmpty) {
      _v.remove(field);
    } else {
      _v[field] = list;
    }
  }

  void setRange(String field, String? min, String? max) {
    if ((min ?? '').isEmpty && (max ?? '').isEmpty) {
      _v.remove(field);
    } else {
      _v[field] = {'min': min ?? '', 'max': max ?? ''};
    }
  }

  int get activeCount => _v.length;

  void clear() => _v.clear();

  /// تبدیل به query-paramهای پایان‌نقطهٔ /customers/applicants/
  Map<String, String> toQuery() {
    final q = <String, String>{};
    for (final e in _v.entries) {
      final v = e.value;
      if (v is String) {
        if (v.isNotEmpty) q[e.key] = v;
      } else if (v is List) {
        if (v.isNotEmpty) q[e.key] = v.join(',');
      } else if (v is Map) {
        final min = '${v['min'] ?? ''}';
        final max = '${v['max'] ?? ''}';
        if (min.isNotEmpty) q['${e.key}_min'] = min;
        if (max.isNotEmpty) q['${e.key}_max'] = max;
      }
    }
    return q;
  }
}

class ApplicantsSchema {
  final String oppositeGender;
  final String level;
  final List<String> sections;
  final List<ApplicantFilterDef> filters;
  final List<ApplicantRangeDef> ranges;

  const ApplicantsSchema({
    required this.oppositeGender,
    required this.level,
    required this.sections,
    required this.filters,
    required this.ranges,
  });

  factory ApplicantsSchema.fromJson(Map<String, dynamic> j) => ApplicantsSchema(
    oppositeGender: '${j['opposite_gender'] ?? ''}',
    level: '${j['level'] ?? 'full'}',
    sections: (j['sections'] as List? ?? const [])
        .map((s) => '$s')
        .toList(),
    filters: (j['filters'] as List? ?? const [])
        .map((f) => ApplicantFilterDef.fromJson(Map<String, dynamic>.from(f)))
        .toList(),
    ranges: (j['ranges'] as List? ?? const [])
        .map((r) => ApplicantRangeDef.fromJson(Map<String, dynamic>.from(r)))
        .toList(),
  );

  ApplicantRangeDef? rangeFor(String field) {
    for (final r in ranges) {
      if (r.field == field) return r;
    }
    return null;
  }

  String get rangeLabel => switch (oppositeGender) {
    'female' => 'خانم‌ها',
    'male' => 'آقایان',
    _ => 'متقاضیان',
  };
}
