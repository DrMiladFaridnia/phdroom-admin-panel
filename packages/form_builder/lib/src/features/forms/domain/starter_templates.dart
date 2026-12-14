import 'dart:convert';

import 'schema_fields.dart';

/// Built-in starter catalog. Server seed (center_id=-1) is preferred when present;
/// this copy lets «قالب‌های آماده» clone a draft even before the seed is loaded.
class FormStarterTemplate {
  const FormStarterTemplate({
    required this.code,
    required this.titleFa,
    required this.purpose,
    required this.blurb,
    required this.schema,
  });

  final String code;
  final String titleFa;
  final String purpose;
  final String blurb;
  final Map<String, dynamic> schema;
}

Map<String, dynamic> _opt(String value, String label) => {
      'value': value,
      'label': label,
    };

Map<String, dynamic> _field(
  String key,
  String type,
  String label, {
  bool required = false,
  String placeholder = '',
  List<Map<String, dynamic>>? options,
  Map<String, dynamic>? showIf,
}) {
  return {
    'key': key,
    'type': type,
    'label': label,
    'required': required,
    if (placeholder.isNotEmpty) 'placeholder': placeholder,
    if (options != null) 'options': options,
    if (showIf != null) 'show_if': showIf,
  };
}

class FormStarterTemplates {
  const FormStarterTemplates._();

  static final List<FormStarterTemplate> all = [
    FormStarterTemplate(
      code: 'starter_intake',
      titleFa: 'پذیرش اولیه',
      purpose: 'intake',
      blurb: 'نام، تماس و دلیل مراجعه',
      schema: {
        'description': 'اطلاعات اولیه مراجع در نخستین مراجعه',
        'fields': [
          _field('intro', 'section', 'پذیرش اولیه', placeholder: 'این بخش را مراجع یا پذیرش تکمیل می‌کند.'),
          _field('full_name', 'text', 'نام و نام خانوادگی', required: true, placeholder: 'نام کامل'),
          _field('phone', 'text', 'تلفن همراه', required: true, placeholder: '۰۹۱۲…'),
          _field('birth_date', 'date', 'تاریخ تولد'),
          _field('visit_reason', 'textarea', 'دلیل مراجعه', required: true, placeholder: 'به زبان خودتان بنویسید'),
          _field(
            'referral_source',
            'select',
            'نحوه آشنایی',
            options: [
              _opt('family', 'خانواده یا دوستان'),
              _opt('doctor', 'معرفی پزشک'),
              _opt('online', 'اینترنت'),
              _opt('other', 'سایر'),
            ],
          ),
        ],
      },
    ),
    FormStarterTemplate(
      code: 'starter_family',
      titleFa: 'تاریخچه خانوادگی',
      purpose: 'other',
      blurb: 'وضعیت خانواده و سابقه مرتبط',
      schema: {
        'description': 'ترکیب خانواده و سابقه مرتبط',
        'fields': [
          _field('intro', 'section', 'تاریخچه خانوادگی', placeholder: 'درباره خانوادهٔ مراجع'),
          _field(
            'marital_status',
            'select',
            'وضعیت تأهل',
            required: true,
            options: [
              _opt('single', 'مجرد'),
              _opt('married', 'متأهل'),
              _opt('divorced', 'جداشده'),
              _opt('widowed', 'همسر ازدست‌داده'),
            ],
          ),
          _field('children_count', 'number', 'تعداد فرزندان', placeholder: '۰'),
          _field('household', 'textarea', 'ترکیب خانواده', placeholder: 'با چه کسانی زندگی می‌کند؟'),
          _field('family_illness', 'textarea', 'سابقه بیماری در خانواده'),
          _field(
            'family_bond',
            'select',
            'کیفیت رابطه با خانواده',
            options: [
              _opt('close', 'نزدیک و حمایتگر'),
              _opt('mixed', 'متغیر'),
              _opt('distant', 'دور یا پرتنش'),
            ],
          ),
          _field('family_note', 'textarea', 'توضیح تکمیلی'),
        ],
      },
    ),
    FormStarterTemplate(
      code: 'starter_screening',
      titleFa: 'غربالگری',
      purpose: 'screening',
      blurb: 'خلق، خواب و ایمنی',
      schema: {
        'description': 'غربال کوتاه خلق، خواب و ایمنی',
        'fields': [
          _field('intro', 'section', 'غربالگری', placeholder: 'پاسخ‌ها محرمانه می‌ماند.'),
          _field(
            'mood',
            'select',
            'خلق غالب این روزها',
            required: true,
            options: [
              _opt('stable', 'پایدار'),
              _opt('low', 'پایین'),
              _opt('anxious', 'مضطرب'),
              _opt('irritable', 'تحریک‌پذیر'),
            ],
          ),
          _field('sleep_problem', 'boolean', 'اختلال خواب دارم'),
          _field('self_harm', 'boolean', 'افکار آسیب به خود دارم', required: true),
          _field(
            'self_harm_note',
            'textarea',
            'توضیح افکار آسیب',
            required: true,
            placeholder: 'اگر بله، مختصر بنویسید',
            showIf: {'field': 'self_harm', 'equals': true},
          ),
          _field(
            'risk_level',
            'select',
            'برداشت از سطح نیاز به پیگیری',
            required: true,
            options: [
              _opt('routine', 'معمولی'),
              _opt('soon', 'نیاز به پیگیری زود'),
              _opt('urgent', 'نیاز به توجه فوری'),
            ],
          ),
          _field('screener_note', 'textarea', 'یادداشت تکمیلی'),
        ],
      },
    ),
    FormStarterTemplate(
      code: 'starter_survey',
      titleFa: 'رضایت‌سنجی',
      purpose: 'survey',
      blurb: 'بازخورد کوتاه از تجربه مراجعه',
      schema: {
        'description': 'بازخورد کوتاه از تجربهٔ مراجعه',
        'fields': [
          _field('intro', 'section', 'رضایت‌سنجی', placeholder: 'نظر شما به بهتر شدن خدمات کمک می‌کند.'),
          _field(
            'overall',
            'select',
            'رضایت کلی',
            required: true,
            options: [
              _opt('5', 'خیلی راضی'),
              _opt('4', 'راضی'),
              _opt('3', 'متوسط'),
              _opt('2', 'ناراضی'),
              _opt('1', 'خیلی ناراضی'),
            ],
          ),
          _field(
            'staff',
            'select',
            'برخورد پرسنل',
            required: true,
            options: [
              _opt('good', 'محترمانه'),
              _opt('ok', 'معمولی'),
              _opt('poor', 'نامناسب'),
            ],
          ),
          _field('recommend', 'boolean', 'این مرکز را به دیگران معرفی می‌کنم'),
          _field('improve', 'textarea', 'پیشنهاد بهبود', placeholder: 'اختیاری'),
          _field('respondent_name', 'text', 'نام (اختیاری)'),
        ],
      },
    ),
  ];

  static FormStarterTemplate? byCode(String code) {
    for (final item in all) {
      if (item.code == code) return item;
    }
    return null;
  }

  /// Full schema copy, including description. Remote seed wins when present.
  static Map<String, dynamic> schemaFor(
    FormStarterTemplate spec,
    Map<String, dynamic>? remote,
  ) {
    final source = remote ?? spec.schema;
    final cloned = jsonDecode(jsonEncode(source));
    if (cloned is Map<String, dynamic>) return cloned;
    if (cloned is Map) return Map<String, dynamic>.from(cloned);
    return FormSchemaCodec.encode(FormSchemaCodec.decode(spec.schema));
  }
}
