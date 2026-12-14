// Widget regression: tab switch + dialog open/close must not assert
// `_dependents.isEmpty`, and KPI counts come from the full forms list.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_builder/form_builder.dart';
import 'package:smart_admin_app/app/admin/features/form_builder/pages/form_builder_manage_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:provider/provider.dart' as p;

class _FakeRepo implements FormBuilderRepository {
  _FakeRepo(this.forms);

  List<FormDefinitionData> forms;

  @override
  Future<List<FormDefinitionData>> listForms({
    required int centerId,
    required int regionId,
    String? purpose,
    String? code,
  }) async =>
      List<FormDefinitionData>.from(forms);

  @override
  Future<FormDefinitionData> createForm(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final created = FormDefinitionData.fromJson({
      ...body,
      'id': forms.length + 1,
      'version': 1,
      'status': 'draft',
      'center_id': centerId,
      'region_id': regionId,
      'is_active': true,
      'lock_on_submit': body['lock_on_submit'] ?? true,
    });
    forms = [...forms, created];
    return created;
  }

  @override
  Future<FormDefinitionData> patchForm(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      forms.firstWhere((f) => f.id == id);

  @override
  Future<FormDefinitionData> publishForm(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      forms.firstWhere((f) => f.id == id);

  @override
  Future<FormDefinitionData> archiveForm(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      forms.firstWhere((f) => f.id == id);

  @override
  Future<void> deleteForm(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    forms = forms.where((f) => f.id != id).toList();
  }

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
      const [];

  @override
  Future<FormResponseData> createResponse(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      FormResponseData.fromJson({
        'id': 1,
        'form': body['form_id'],
        'form_version': 1,
        'schema': const {'fields': []},
        'subject_type': body['subject_type'],
        'subject_id': body['subject_id'],
        'answers': body['answers'] ?? {},
        'status': 'locked',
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
        'status': 'draft',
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
      const FormShareLink(
        shareToken: 'token-1',
        sharePath: '/form-builder/public/token-1',
        apiPath: '/api/v1/form-builder/public/token-1/',
      );

  @override
  Future<PublicFormData> fetchPublicForm(String token) async =>
      PublicFormData.fromJson({
        'title_fa': 'فرم',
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
  TestWidgetsFlutterBinding.ensureInitialized();

  final seed = FormDefinitionData.fromJson({
    'id': 7,
    'code': 'form_two',
    'title_fa': 'فرم دو',
    'purpose': 'survey',
    'version': 1,
    'schema': {
      'fields': [
        {'key': 'q1', 'type': 'text', 'label': 'سؤال', 'required': true},
      ],
    },
    'status': 'published',
    'is_active': true,
    'lock_on_submit': true,
    'center_id': 46,
    'region_id': 34,
  });

  testWidgets(
    'KPI shows full list count; tab switch + preview dialog do not crash',
    (tester) async {
      final repo = _FakeRepo([seed]);
      final center = CenterProvider()
        ..setCenter(centerId: 46, regionId: 34);

      await tester.binding.setSurfaceSize(const Size(1400, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        p.MultiProvider(
          providers: [
            p.ChangeNotifierProvider<CenterProvider>.value(value: center),
            p.ChangeNotifierProvider<AuthProvider>(
              create: (_) => AuthProvider(),
            ),
          ],
          child: ProviderScope(
            overrides: [
              formBuilderRepositoryProvider.overrideWithValue(repo),
              canManageFormsProvider.overrideWithValue(true),
              canViewFormResponsesProvider.overrideWithValue(true),
              canFillFormsProvider.overrideWithValue(true),
            ],
            child: const MaterialApp(
              home: Scaffold(body: FormBuilderManageView()),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('فرم دو'), findsWidgets);
      expect(find.text('کل فرم‌ها'), findsOneWidget);

      await tester.tap(find.text('پاسخ‌ها').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('تعاریف فرم').first);
      await tester.pumpAndSettle();

      final preview = find.byTooltip('پیش‌نمایش');
      expect(preview, findsWidgets);
      await tester.tap(preview.first);
      await tester.pumpAndSettle();
      expect(find.text('بستن'), findsOneWidget);
      await tester.tap(find.text('بستن'));
      await tester.pumpAndSettle();

      expect(find.text('فرم دو'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
