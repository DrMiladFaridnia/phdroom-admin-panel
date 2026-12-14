import 'package:flutter_test/flutter_test.dart';
import 'package:form_builder/form_builder.dart';

class _FakeRepo implements FormBuilderRepository {
  @override
  Future<List<FormDefinitionData>> listForms({
    required int centerId,
    required int regionId,
    String? purpose,
    String? code,
  }) async =>
      [
        FormDefinitionData.fromJson({
          'id': 1,
          'code': 'intake_v1',
          'title_fa': 'پذیرش',
          'purpose': 'intake',
          'version': 1,
          'schema': {
            'fields': [
              {'key': 'name', 'type': 'text', 'required': true},
            ],
          },
          'is_active': true,
          'status': 'published',
          'lock_on_submit': true,
          'center_id': centerId,
          'region_id': regionId,
        }),
      ];

  @override
  Future<FormDefinitionData> createForm(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      FormDefinitionData.fromJson({
        ...body,
        'id': 2,
        'version': 1,
        'status': 'draft',
        'center_id': centerId,
        'region_id': regionId,
      });

  @override
  Future<FormDefinitionData> patchForm(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      FormDefinitionData.fromJson({
        'id': id,
        'code': 'x',
        'title_fa': body['title_fa'] ?? 't',
        'purpose': 'other',
        'version': 1,
        'schema': const {'fields': []},
        'is_active': true,
        'status': 'draft',
        'center_id': centerId,
        'region_id': regionId,
      });

  @override
  Future<FormDefinitionData> publishForm(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      FormDefinitionData.fromJson({
        'id': id,
        'code': 'x',
        'title_fa': 't',
        'purpose': 'other',
        'version': 1,
        'schema': const {'fields': []},
        'is_active': true,
        'status': 'published',
        'center_id': centerId,
        'region_id': regionId,
      });

  @override
  Future<FormDefinitionData> archiveForm(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      FormDefinitionData.fromJson({
        'id': id,
        'code': 'x',
        'title_fa': 't',
        'purpose': 'other',
        'version': 1,
        'schema': const {'fields': []},
        'is_active': false,
        'status': 'archived',
        'center_id': centerId,
        'region_id': regionId,
      });

  @override
  Future<void> deleteForm(
    int id, {
    required int centerId,
    required int regionId,
  }) async {}

  @override
  Future<List<FormResponseData>> listResponses({
    required int centerId,
    required int regionId,
    int? formId,
    String? status,
    String? subjectType,
    String? subjectId,
    String? purpose,
  }) async =>
      [];

  @override
  Future<FormResponseData> createResponse(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      FormResponseData.fromJson({
        'id': 10,
        'form': body['form_id'],
        'form_version': 1,
        'schema': {
          'fields': [
            {'key': 'name', 'type': 'text', 'required': true},
          ],
        },
        'subject_type': body['subject_type'],
        'subject_id': body['subject_id'],
        'answers': body['answers'] ?? {},
        'status': body['submit'] == true ? 'locked' : 'draft',
        'center_id': centerId,
        'region_id': regionId,
      });

  @override
  Future<FormResponseData> patchResponse(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      FormResponseData.fromJson({
        'id': id,
        'form': 1,
        'form_version': 1,
        'schema': const {'fields': []},
        'subject_type': 'user',
        'subject_id': '1',
        'answers': body['answers'] ?? {},
        'status': body['submit'] == true ? 'locked' : 'draft',
        'center_id': centerId,
        'region_id': regionId,
      });

  @override
  Future<FormShareLink> shareForm(
    int id, {
    required int centerId,
    required int regionId,
    bool regenerate = false,
  }) async =>
      FormShareLink.fromJson({
        'share_token': regenerate ? 'token-new' : 'token-1',
        'share_path': '/form-builder/public/token-1',
        'api_path': '/api/v1/form-builder/public/token-1/',
      });

  @override
  Future<PublicFormData> fetchPublicForm(String token) async =>
      PublicFormData.fromJson({
        'title_fa': 'فرم عمومی',
        'purpose': 'survey',
        'version': 1,
        'schema': const {'fields': []},
      });

  @override
  Future<void> submitPublicForm(
    String token,
    Map<String, dynamic> answers, {
    String subjectType = 'anonymous',
    String? subjectId,
  }) async {}
}

void main() {
  test('fake repository lists forms', () async {
    final repo = _FakeRepo();
    final rows = await repo.listForms(centerId: 5, regionId: 1);
    expect(rows.single.code, 'intake_v1');
    expect(rows.single.centerId, 5);
  });

  test('FormResponseData.isLocked for locked status', () {
    final r = FormResponseData.fromJson({
      'id': 1,
      'form': 1,
      'form_version': 1,
      'schema': const {'fields': []},
      'subject_type': 'user',
      'subject_id': '9',
      'answers': const {},
      'status': 'locked',
      'center_id': 1,
      'region_id': 1,
    });
    expect(r.isLocked, isTrue);
    expect(r.formVersion, 1);
  });

  test('schema snapshot fields preserved on fromJson', () {
    final d = FormDefinitionData.fromJson({
      'id': 1,
      'code': 'a',
      'title_fa': 'ب',
      'purpose': 'survey',
      'version': 2,
      'schema': {
        'fields': [
          {
            'key': 'q1',
            'type': 'text',
            'required': true,
            'show_if': {'field': 'ok', 'equals': true},
          },
        ],
      },
      'center_id': 1,
      'region_id': 1,
    });
    expect(d.version, 2);
    expect((d.schema['fields'] as List).single['key'], 'q1');
  });

  test('FormSchemaCodec round-trips visual fields', () {
    final fields = [
      VisualFormField(
        key: 'name',
        label: 'نام',
        type: FormFieldUiType.text,
        required: true,
        placeholder: 'نام کامل',
      ),
      VisualFormField(
        key: 'kind',
        label: 'نوع',
        type: FormFieldUiType.select,
        options: const [
          FormFieldOption(value: 'a', label: 'الف'),
          FormFieldOption(value: 'b', label: 'ب'),
        ],
      ),
      VisualFormField(
        key: 'ok',
        label: 'موافقم',
        type: FormFieldUiType.boolean,
      ),
    ];
    final schema = FormSchemaCodec.encode(fields);
    final again = FormSchemaCodec.decode(schema);
    expect(again.length, 3);
    expect(again[0].key, 'name');
    expect(again[0].placeholder, 'نام کامل');
    expect(again[1].type, FormFieldUiType.select);
    expect(again[1].options.map((o) => o.value).toList(), ['a', 'b']);
    expect(again[2].type, FormFieldUiType.boolean);
  });

  test('FormSchemaCodec.suggestCode prefers latin title', () {
    expect(FormSchemaCodec.suggestCode('Intake Form', 'intake'), 'intake_form');
    expect(FormSchemaCodec.suggestCode('پذیرش', 'intake').startsWith('intake_'), true);
  });

  test('FormSchemaCodec round-trips show_if', () {
    final showIf = {
      'and': [
        {'field': 'ok', 'equals': true},
        {'field': 'kind', 'in': ['a', 'b']},
      ],
    };
    final schema = {
      'fields': [
        {
          'key': 'partner_name',
          'type': 'text',
          'label': 'نام همراه',
          'required': true,
          'show_if': showIf,
        },
      ],
    };
    final again = FormSchemaCodec.encode(FormSchemaCodec.decode(schema));
    final field = (again['fields'] as List).single as Map;
    expect(field['show_if'], showIf);
    expect(field['required'], isTrue);
  });

  test('section field round-trips and is not an input', () {
    final schema = FormSchemaCodec.encode([
      VisualFormField(
        key: 'intro',
        label: 'بخش اول',
        type: FormFieldUiType.section,
        placeholder: 'توضیح',
      ),
    ]);
    final again = FormSchemaCodec.decode(schema).single;
    expect(again.type, FormFieldUiType.section);
    expect(again.type.isInput, isFalse);
    expect(again.toSchemaMap()['type'], 'section');
  });

  test('starter templates cover the four clinic forms', () {
    expect(
      FormStarterTemplates.all.map((e) => e.code).toList(),
      ['starter_intake', 'starter_family', 'starter_screening', 'starter_survey'],
    );
    expect(
      FormStarterTemplates.all.map((e) => e.purpose).toList(),
      ['intake', 'other', 'screening', 'survey'],
    );
    expect(
      FormStarterTemplates.all.map((e) => e.titleFa).toList(),
      ['پذیرش اولیه', 'تاریخچه خانوادگی', 'غربالگری', 'رضایت‌سنجی'],
    );
    for (final spec in FormStarterTemplates.all) {
      expect(FormSchemaCodec.decode(spec.schema), isNotEmpty);
      final copied = FormStarterTemplates.schemaFor(spec, null);
      expect(copied['description'], isNotEmpty);
      expect(copied['fields'], isA<List>());
    }
  });

  test('share token and public payload parse without internal ids', () {
    final form = FormDefinitionData.fromJson({
      'id': 4,
      'code': 'survey_1',
      'title_fa': 'رضایت',
      'purpose': 'survey',
      'version': 1,
      'schema': const {'fields': []},
      'center_id': 8,
      'region_id': 1,
      'share_token': 'abc',
    });
    expect(form.shareToken, 'abc');
    final link = FormShareLink.fromJson({
      'share_token': 'abc',
      'share_path': '/form-builder/public/abc',
    });
    expect(link.sharePath, '/form-builder/public/abc');
    final pub = PublicFormData.fromJson({
      'title_fa': 'رضایت‌سنجی',
      'purpose': 'survey',
      'version': 1,
      'schema': {
        'fields': [
          {'key': 'overall', 'type': 'select', 'label': 'رضایت کلی'},
        ],
      },
    });
    expect(pub.titleFa, 'رضایت‌سنجی');
    expect((pub.schema['fields'] as List).single['label'], 'رضایت کلی');
  });

  test('column_span packs up to three fields per desktop row', () {
    final fields = [
      VisualFormField(
        key: 'a',
        label: 'الف',
        type: FormFieldUiType.text,
        columnSpan: 1,
      ),
      VisualFormField(
        key: 'b',
        label: 'ب',
        type: FormFieldUiType.text,
        columnSpan: 1,
      ),
      VisualFormField(
        key: 'c',
        label: 'ج',
        type: FormFieldUiType.number,
        columnSpan: 1,
      ),
      VisualFormField(
        key: 'd',
        label: 'د',
        type: FormFieldUiType.select,
        columnSpan: 2,
      ),
      VisualFormField(
        key: 'sec',
        label: 'بخش',
        type: FormFieldUiType.section,
        columnSpan: 1,
      ),
    ];
    final rows = FormSchemaCodec.packVisualRows(fields);
    expect(rows, hasLength(3));
    expect(rows[0].items.map((e) => e.$2.key).toList(), ['a', 'b', 'c']);
    expect(rows[1].items.map((e) => e.$2.key).toList(), ['d']);
    expect(rows[1].items.single.$3, 2);
    expect(rows[2].items.single.$2.key, 'sec');
    expect(rows[2].items.single.$3, 3);

    final encoded = FormSchemaCodec.encode(fields);
    final roundTrip = FormSchemaCodec.decode(encoded);
    expect(roundTrip[0].columnSpan, 1);
    expect(roundTrip[3].columnSpan, 2);
    expect(roundTrip[4].effectiveColumnSpan, 3);
    expect(
      (encoded['fields'] as List).first['column_span'],
      1,
    );
  });

  test('assignment progress maps draft/answers/locked to Persian labels', () {
    FormResponseData row(Map<String, dynamic> answers, String status) {
      return FormResponseData.fromJson({
        'id': 1,
        'form': 2,
        'form_version': 1,
        'form_title_fa': 'PHQ',
        'form_purpose': 'assessment',
        'schema': {
          'fields': [
            {'key': 'q1', 'type': 'select', 'label': 'خلق'},
          ],
          'scoring': {
            'questions': {
              'q1': {
                'options': {'0': 0, '1': 1},
              },
            },
            'scales': {
              'total': {
                'items': ['q1'],
                'method': 'sum',
              },
            },
          },
        },
        'subject_type': 'clinical_case',
        'subject_id': '9',
        'answers': answers,
        'status': status,
        'score': {
          'total': 1,
          'scales': {'total': 1, 'mood': 1},
          'interpretation': {
            'total': {'label': 'خفیف', 'text': 'نیاز به پیگیری'},
          },
        },
        'center_id': 1,
        'region_id': 1,
        'created_at': '2026-01-01T00:00:00Z',
      });
    }

    expect(row(const {}, 'draft').assignmentProgressLabelFa, 'ارسال‌شده');
    expect(
      row(const {'q1': '1'}, 'draft').assignmentProgressLabelFa,
      'در حال تکمیل',
    );
    final done = row(const {'q1': '1'}, 'locked');
    expect(done.assignmentProgressLabelFa, 'تکمیل‌شده');
    expect(done.totalScore, 1);
    expect(done.scoreScales['mood'], 1);
    expect(done.interpretationBands['total']?.label, 'خفیف');
    expect(done.hasScoringRules, isTrue);
  });

  test('filter defaults keep all statuses and purposes visible', () {
    const all = 'همه';
    final forms = [
      FormDefinitionData.fromJson({
        'id': 1,
        'code': 'a',
        'title_fa': 'فرم دو',
        'purpose': 'survey',
        'version': 1,
        'schema': {
          'fields': [
            {'key': 'q', 'type': 'text', 'label': 'س'},
          ],
        },
        'status': 'published',
        'center_id': 46,
        'region_id': 34,
      }),
    ];
    final filtered = forms.where((f) {
      const statusFilter = all;
      const purposeFilter = all;
      if (statusFilter != all && f.status != statusFilter) return false;
      if (purposeFilter != all && f.purpose != purposeFilter) return false;
      return true;
    }).toList();
    expect(filtered, hasLength(1));
    expect(filtered.single.titleFa, 'فرم دو');
  });
}
