import 'package:clinical_cases/clinical_cases.dart';
import 'package:consent/consent.dart';
import 'package:documents/documents.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/documents_consent/documents_consent_tab.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:provider/provider.dart' as p;
import 'package:tenancy/tenancy.dart';

class _AllowAll implements ActionChecker {
  const _AllowAll();
  @override
  bool can(String code) => true;
}

class _FakeCases implements ClinicalCasesRepository {
  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeNotes implements ClinicalNotesRepository {
  @override
  Future<List<ClinicalCaseDocumentData>> listDocuments(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      [
        ClinicalCaseDocumentData.fromJson({
          'id': 7,
          'clinical_case': caseId,
          'title': 'کارت ملی',
          'category': 'identity',
          'category_label': 'مدارک هویتی',
          'description': 'اسکن',
          'content_type': 'application/pdf',
          'content_type_label': 'PDF',
          'size_bytes': 1200,
          'uploaded_by_name': 'پذیرش',
          'center_id': centerId,
          'region_id': regionId,
          'created_at': '2026-01-01T00:00:00Z',
        }),
      ];

  @override
  Future<ClinicalCaseDocumentData> uploadDocument(
    int caseId, {
    required String title,
    required List<int> bytes,
    required String filename,
    String? contentType,
    String category = 'other',
    String description = '',
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      (await listDocuments(
        caseId,
        centerId: centerId,
        regionId: regionId,
      )).first;

  @override
  Future<List<int>> downloadDocument(
    int caseId,
    int docId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
    bool preview = false,
  }) async =>
      '%PDF'.codeUnits;

  @override
  Future<void> deleteDocument(
    int caseId,
    int docId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {}

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeConsent implements ConsentRepository {
  @override
  Future<List<ConsentTemplateData>> listTemplates({
    required int centerId,
    required int regionId,
    String? code,
  }) async =>
      [
        ConsentTemplateData.fromJson({
          'id': 1,
          'code': 'treatment',
          'title_fa': 'رضایت درمان',
          'body': 'متن رضایت',
          'version': 1,
          'is_active': true,
          'required_for_services': ['therapy'],
          'center_id': centerId,
          'region_id': regionId,
        }),
      ];

  @override
  Future<ClientConsentListResult> listClientConsents(
    int customerId, {
    required int centerId,
    required int regionId,
  }) async =>
      ClientConsentListResult(
        items: [
          ClientConsentData.fromJson({
            'id': 3,
            'template': 1,
            'template_code': 'treatment',
            'template_title_fa': 'رضایت درمان',
            'template_body': 'متن رضایت',
            'template_version': 1,
            'customer': customerId,
            'status': 'pending',
            'method': 'app',
            'required_for_services': ['therapy'],
            'center_id': centerId,
            'region_id': regionId,
          }),
        ],
        pendingRequiredCount: 1,
      );

  @override
  Future<ClientConsentData> sendForSignature({
    required int customerId,
    required int templateId,
    int? clinicalCaseId,
    required int centerId,
    required int regionId,
  }) async =>
      (await listClientConsents(
        customerId,
        centerId: centerId,
        regionId: regionId,
      )).items.first;

  @override
  Future<ClientConsentData> signInPerson({
    required int customerId,
    int? templateId,
    int? clientConsentId,
    int? clinicalCaseId,
    String notes = '',
    required int centerId,
    required int regionId,
  }) async =>
      ClientConsentData.fromJson({
        'id': clientConsentId ?? 3,
        'template': templateId ?? 1,
        'template_code': 'treatment',
        'template_title_fa': 'رضایت درمان',
        'template_body': 'متن رضایت',
        'template_version': 1,
        'customer': customerId,
        'status': 'signed',
        'method': 'in_person',
        'signed_at': '2026-01-02T00:00:00Z',
        'signed_by_name': 'منشی',
        'center_id': centerId,
        'region_id': regionId,
      });

  @override
  Future<ClientConsentData> getClientConsent(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      (await listClientConsents(
        9,
        centerId: centerId,
        regionId: regionId,
      )).items.first;

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDocs implements DocumentsRepository {
  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _wrap(Widget child) {
  final center = CenterProvider();
  center.setCenter(centerId: 1, regionId: 1);
  return ProviderScope(
    overrides: [
      actionCheckerProvider.overrideWithValue(const _AllowAll()),
      clinicalCasesRepositoryProvider.overrideWithValue(_FakeCases()),
      clinicalNotesRepositoryProvider.overrideWithValue(_FakeNotes()),
      consentRepositoryProvider.overrideWithValue(_FakeConsent()),
      documentsRepositoryProvider.overrideWithValue(_FakeDocs()),
    ],
    child: p.MultiProvider(
      providers: [
        p.ChangeNotifierProvider.value(value: center),
      ],
      child: MaterialApp(home: Scaffold(body: child)),
    ),
  );
}

void main() {
  testWidgets('documents & consents tab shows doc and pending consent', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        DocumentsConsentTab(
          caseId: 11,
          customerId: 9,
          onConsentSigned: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('مدارک پرونده'), findsOneWidget);
    expect(find.text('کارت ملی'), findsOneWidget);
    expect(find.textContaining('مدارک هویتی'), findsWidgets);
    expect(find.text('رضایت‌نامه‌ها'), findsOneWidget);
    expect(find.text('رضایت درمان'), findsOneWidget);
    expect(find.textContaining('نیاز به امضا'), findsOneWidget);
    expect(find.text(ConsentStrings.sendForSign), findsWidgets);
    expect(find.text(ConsentStrings.signInPerson), findsWidgets);
    expect(find.byTooltip('پیش‌نمایش'), findsOneWidget);
    expect(find.byTooltip('دانلود'), findsOneWidget);
    expect(find.byTooltip('حذف'), findsOneWidget);
  });
}
