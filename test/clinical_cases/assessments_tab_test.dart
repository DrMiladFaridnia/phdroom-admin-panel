import 'package:assessments/assessments.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_builder/form_builder.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/assessments/assessments_tab.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:provider/provider.dart' as p;
import 'package:tenancy/tenancy.dart';

class _AllowAll implements ActionChecker {
  const _AllowAll();
  @override
  bool can(String code) => true;
}

class _FakeFormRepo implements FormBuilderRepository {
  _FakeFormRepo(this.responses);

  final List<FormResponseData> responses;

  @override
  Future<List<FormDefinitionData>> listForms({
    required int centerId,
    required int regionId,
    String? purpose,
    String? code,
  }) async =>
      [
        FormDefinitionData.fromJson({
          'id': 7,
          'code': 'phq',
          'title_fa': 'PHQ کوتاه',
          'purpose': 'assessment',
          'version': 1,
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
          'is_active': true,
          'status': 'published',
          'center_id': centerId,
          'region_id': regionId,
          'share_token': 'tok',
        }),
      ];

  @override
  Future<FormDefinitionData> createForm(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      (await listForms(centerId: centerId, regionId: regionId)).first;

  @override
  Future<FormDefinitionData> patchForm(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      (await listForms(centerId: centerId, regionId: regionId)).first;

  @override
  Future<FormDefinitionData> publishForm(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      (await listForms(centerId: centerId, regionId: regionId)).first;

  @override
  Future<FormDefinitionData> archiveForm(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      (await listForms(centerId: centerId, regionId: regionId)).first;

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
      responses;

  @override
  Future<FormResponseData> createResponse(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      responses.first;

  @override
  Future<FormResponseData> patchResponse(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      responses.first;

  @override
  Future<FormShareLink> shareForm(
    int id, {
    required int centerId,
    required int regionId,
    bool regenerate = false,
  }) async =>
      FormShareLink.fromJson({
        'share_token': 'tok',
        'share_path': '/form-builder/public/tok',
        'api_path': '/api/v1/form-builder/public/tok/',
      });

  @override
  Future<PublicFormData> fetchPublicForm(String token) async =>
      PublicFormData.fromJson({
        'title_fa': 'PHQ کوتاه',
        'purpose': 'assessment',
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

class _FakeAssessmentsRepo implements AssessmentsRepository {
  @override
  Future<List<AssessmentInstrumentData>> listInstruments({
    required int centerId,
    required int regionId,
  }) async =>
      const [];

  @override
  Future<AssessmentInstrumentData> createInstrument(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      throw UnimplementedError();

  @override
  Future<AssessmentInstrumentData> updateInstrument(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      throw UnimplementedError();

  @override
  Future<void> deleteInstrument(
    int id, {
    required int centerId,
    required int regionId,
  }) async {}

  @override
  Future<List<AssessmentResultData>> listResults({
    required int clinicalCaseId,
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      const [];

  @override
  Future<AssessmentResultData> administer(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      throw UnimplementedError();
}

Widget _wrap(Widget child, FormBuilderRepository formRepo) {
  final center = CenterProvider()..setCenter(centerId: 5, regionId: 1);
  return MediaQuery(
    data: const MediaQueryData(size: Size(1024, 800)),
    child: ProviderScope(
      overrides: [
        actionCheckerProvider.overrideWithValue(const _AllowAll()),
        formBuilderRepositoryProvider.overrideWithValue(formRepo),
        assessmentsRepositoryProvider.overrideWithValue(_FakeAssessmentsRepo()),
      ],
      child: p.MultiProvider(
        providers: [
          p.ChangeNotifierProvider<CenterProvider>.value(value: center),
        ],
        child: MaterialApp(home: Scaffold(body: child)),
      ),
    ),
  );
}

void main() {
  final rows = [
    FormResponseData.fromJson({
      'id': 1,
      'form': 7,
      'form_version': 1,
      'form_title_fa': 'PHQ کوتاه',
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
        },
      },
      'subject_type': 'clinical_case',
      'subject_id': '3',
      'answers': const {},
      'status': 'draft',
      'score': const {},
      'center_id': 5,
      'region_id': 1,
      'created_at': '2026-01-02T10:00:00Z',
    }),
    FormResponseData.fromJson({
      'id': 2,
      'form': 7,
      'form_version': 1,
      'form_title_fa': 'PHQ کوتاه',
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
        },
      },
      'subject_type': 'clinical_case',
      'subject_id': '3',
      'answers': {'q1': '1'},
      'status': 'locked',
      'score': {
        'total': 1,
        'scales': {'total': 1},
        'interpretation': {
          'total': {'label': 'خفیف', 'text': 'پیگیری'},
        },
      },
      'submitted_at': '2026-01-03T10:00:00Z',
      'center_id': 5,
      'region_id': 1,
      'created_at': '2026-01-01T10:00:00Z',
    }),
  ];

  testWidgets('assessments tab lists status date and score summary', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const AssessmentsTab(caseId: 3), _FakeFormRepo(rows)),
    );
    await tester.pumpAndSettle();

    expect(find.text('تخصیص آزمون'), findsOneWidget);
    expect(find.text('کارنامه'), findsOneWidget);
    expect(find.text('ارسال‌شده'), findsOneWidget);
    expect(find.text('تکمیل‌شده'), findsOneWidget);
    expect(find.textContaining('نمره: 1'), findsOneWidget);
    expect(find.text('مشاهده پاسخ و نتیجه'), findsWidgets);
  });

  testWidgets('view result dialog shows interpretation when scored', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const AssessmentsTab(caseId: 3), _FakeFormRepo(rows)),
    );
    await tester.pumpAndSettle();

    // Completed row is second (sorted by created_at desc); open its result.
    await tester.tap(find.text('مشاهده پاسخ و نتیجه').at(1));
    await tester.pumpAndSettle();

    expect(find.textContaining('خفیف'), findsOneWidget);
    expect(find.textContaining('پیگیری'), findsOneWidget);
  });
}
