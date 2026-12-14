import 'package:clinical_cases/clinical_cases.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_detail_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_members_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_parties_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_notes_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_documents_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_cases_list_responsive_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:provider/provider.dart' as p;
import 'package:tenancy/tenancy.dart';

class _AllowAll implements ActionChecker {
  const _AllowAll();
  @override
  bool can(String code) => true;
}

class _FakeRepo implements ClinicalCasesRepository {
  @override
  Future<List<ClinicalCaseData>> listCases({
    required int centerId,
    required int regionId,
    int? clientId,
    String? status,
    bool? activeOnly,
    String? q,
  }) async =>
      [
        ClinicalCaseData.fromJson({
          'id': 1,
          'code': 'CC-1-00001',
          'primary_client': 9,
          'status': 'open',
          'opened_at': '2026-01-01T00:00:00Z',
          'data_class': 'clinical',
          'center_id': centerId,
          'region_id': regionId,
        }),
      ];

  @override
  Future<ClinicalCaseData> patchCase(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      (await listCases(centerId: centerId, regionId: regionId)).first;

  @override
  Future<ClinicalCaseData> openFromIntake(
    int intakeId, {
    required int centerId,
    required int regionId,
  }) async =>
      (await listCases(centerId: centerId, regionId: regionId)).first;

  @override
  Future<ClinicalCaseData> openFromClient(
    int clientId, {
    required int centerId,
    required int regionId,
  }) async =>
      (await listCases(centerId: centerId, regionId: regionId)).first;

  @override
  Future<ClinicalCaseData> openFromFormResponse(
    int formResponseId, {
    required int centerId,
    required int regionId,
  }) async =>
      (await listCases(centerId: centerId, regionId: regionId)).first;

  @override
  Future<CaseTimelinePage> listTimeline(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
    int page = 1,
    int pageSize = 40,
    List<String>? types,
  }) async =>
      const CaseTimelinePage(
        results: [],
        count: 0,
        totalPages: 1,
        currentPage: 1,
        hasNext: false,
        hasPrevious: false,
      );

  @override
  Future<ClinicalCaseData> getCase(
    int id, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      (await listCases(centerId: centerId, regionId: regionId)).first;

  @override
  Future<List<CaseMemberData>> listMembers(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      [
        CaseMemberData.fromJson({
          'id': 1,
          'clinical_case': caseId,
          'user': 2,
          'role_in_case': 'provider',
          'valid_from': '2026-01-01T00:00:00Z',
        }),
      ];

  @override
  Future<CaseMemberData> addMember(
    int caseId,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      (await listMembers(
        caseId,
        centerId: centerId,
        regionId: regionId,
      )).first;

  @override
  Future<CaseMemberData> revokeMember(
    int caseId,
    int memberId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      (await listMembers(
        caseId,
        centerId: centerId,
        regionId: regionId,
      )).first;

  @override
  Future<ClinicalCaseData> transition(
    int caseId,
    String toStatus, {
    required int centerId,
    required int regionId,
    String reasonCode = '',
    String note = '',
    String? holdUntil,
    String? destinationType,
    int? destinationId,
    String? destinationLabel,
    String? handoverNote,
    String? closingSummary,
    bool? cancelFutureSessions,
    bool? leaveUnpaidOpen,
    Map<String, dynamic>? extras,
  }) async =>
      (await listCases(centerId: centerId, regionId: regionId)).first;

  @override
  Future<ClinicalCaseData> assignCounselor(
    int caseId, {
    required int userId,
    required String reason,
    String? note,
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      (await listCases(centerId: centerId, regionId: regionId)).first;

  @override
  Future<CloseImpactData> closeImpact(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      const CloseImpactData(
        futureSessionsCount: 0,
        futureSessions: [],
        unpaidInvoicesCount: 0,
        unpaidAmount: 0,
        unpaidInvoices: [],
      );

  @override
  Future<List<StaffLookup>> listStaff({
    required int centerId,
    required int regionId,
  }) async =>
      const [
        StaffLookup(userId: 4, fullName: 'مشاور تست'),
      ];

  @override
  Future<List<CasePartyData>> listParties(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      [
        CasePartyData.fromJson({
          'id': 1,
          'clinical_case': caseId,
          'client': 9,
          'role': 'self',
          'confidential': true,
          'treatable': true,
        }),
      ];

  @override
  Future<CasePartyData> addParty(
    int caseId,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      (await listParties(
        caseId,
        centerId: centerId,
        regionId: regionId,
      )).first;

  @override
  Future<CasePartyData> patchParty(
    int caseId,
    int partyId,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      (await listParties(
        caseId,
        centerId: centerId,
        regionId: regionId,
      )).first;

  @override
  Future<CasePartyData> removeParty(
    int caseId,
    int partyId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      CasePartyData.fromJson({
        'id': partyId,
        'clinical_case': caseId,
        'role': 'self',
        'confidential': true,
        'revoked_at': '2026-01-02T00:00:00Z',
      });

  @override
  Future<CaseMyViewData> myView(
    int caseId, {
    required int centerId,
    required int regionId,
  }) async =>
      CaseMyViewData.fromJson({
        'case': {'id': caseId, 'code': 'CC-1-00001', 'status': 'open'},
        'party': {
          'id': 1,
          'role': 'self',
          'client_id': 9,
          'confidential': true,
          'treatable': true,
          'treatable_missing': [],
        },
        'notes': [
          {
            'id': 1,
            'subject_party_id': 1,
            'body': 'note-a',
            'confidential': true,
          },
        ],
        'other_parties': [
          {'id': 2, 'role': 'spouse'},
        ],
      });

  @override
  Future<List<CasePartyNoteData>> listPartyNotes(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      const [];

  @override
  Future<CasePartyNoteData> createPartyNote(
    int caseId, {
    required int subjectPartyId,
    required String body,
    bool confidential = true,
    List<int> visibleToPartyIds = const [],
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      CasePartyNoteData.fromJson({
        'id': 1,
        'clinical_case': caseId,
        'subject_party': subjectPartyId,
        'body': body,
        'confidential': confidential,
        'center_id': centerId,
        'region_id': regionId,
      });
}

class _FakeNotesRepo implements ClinicalNotesRepository {
  @override
  Future<List<ClinicalNoteData>> listNotes(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      [
        ClinicalNoteData.fromJson({
          'id': 1,
          'clinical_case': caseId,
          'author': 2,
          'body': 'یادداشت قفل‌شده نمونه',
          'note_type': 'general',
          'status': 'finalized',
          'finalized_at': '2026-01-02T00:00:00Z',
          'center_id': centerId,
          'region_id': regionId,
        }),
      ];

  @override
  Future<ClinicalNoteData> createDraft(
    int caseId, {
    required String body,
    String title = '',
    String noteType = 'general',
    bool confidential = false,
    int? serviceSessionId,
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      (await listNotes(
        caseId,
        centerId: centerId,
        regionId: regionId,
      )).first;

  @override
  Future<ClinicalNoteData> updateDraft(
    int caseId,
    int noteId, {
    String? body,
    String? title,
    String? noteType,
    bool? confidential,
    int? serviceSessionId,
    bool setServiceSessionId = false,
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      (await listNotes(
        caseId,
        centerId: centerId,
        regionId: regionId,
      )).first;

  @override
  Future<ClinicalNoteData> finalizeNote(
    int caseId,
    int noteId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      (await listNotes(
        caseId,
        centerId: centerId,
        regionId: regionId,
      )).first;

  @override
  Future<ClinicalNoteData> addAddendum(
    int caseId,
    int noteId, {
    required String body,
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      (await listNotes(
        caseId,
        centerId: centerId,
        regionId: regionId,
      )).first;

  @override
  Future<List<ClinicalCaseDocumentData>> listDocuments(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      [
        ClinicalCaseDocumentData.fromJson({
          'id': 1,
          'clinical_case': caseId,
          'title': 'پیوست نمونه',
          'content_type': 'text/plain',
          'size_bytes': 10,
          'center_id': centerId,
          'region_id': regionId,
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
      'sample'.codeUnits;

  @override
  Future<void> deleteDocument(
    int caseId,
    int docId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {}
}

Widget _wrap(Widget child, {Size size = const Size(1024, 800)}) {
  return MediaQuery(
    data: MediaQueryData(size: size),
    child: ProviderScope(
      overrides: [
        actionCheckerProvider.overrideWithValue(const _AllowAll()),
        clinicalCasesRepositoryProvider.overrideWithValue(_FakeRepo()),
        clinicalNotesRepositoryProvider.overrideWithValue(_FakeNotesRepo()),
      ],
      child: p.MultiProvider(
        providers: [
          p.ChangeNotifierProvider(create: (_) => CenterProvider()),
        ],
        child: MaterialApp(home: child),
      ),
    ),
  );
}

void main() {
  testWidgets('list responsive desktop shows case code', (tester) async {
    await tester.pumpWidget(
      _wrap(const ClinicalCasesListResponsiveView(), size: const Size(1024, 800)),
    );
    await tester.pumpAndSettle();
    expect(find.text('CC-1-00001'), findsOneWidget);
  });

  testWidgets('list responsive mobile shows case code', (tester) async {
    await tester.pumpWidget(
      _wrap(const ClinicalCasesListResponsiveView(), size: const Size(390, 800)),
    );
    await tester.pumpAndSettle();
    expect(find.text('CC-1-00001'), findsOneWidget);
  });

  testWidgets('detail and members responsive mount', (tester) async {
    await tester.pumpWidget(
      _wrap(const ClinicalCaseDetailResponsiveView(caseId: 1)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('وضعیت'), findsWidgets);

    await tester.pumpWidget(
      _wrap(const ClinicalCaseMembersResponsiveView(caseId: 1)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('فعال'), findsOneWidget);
  });

  testWidgets('parties responsive mounts desktop and mobile', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const ClinicalCasePartiesResponsiveView(caseId: 1),
        size: const Size(1024, 800),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('فعال'), findsOneWidget);

    await tester.pumpWidget(
      _wrap(
        const ClinicalCasePartiesResponsiveView(caseId: 1),
        size: const Size(390, 800),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('فعال'), findsOneWidget);
  });

  testWidgets('notes and documents responsive mount', (tester) async {
    await tester.pumpWidget(
      _wrap(const ClinicalCaseNotesResponsiveView(caseId: 1)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('یادداشت'), findsWidgets);

    await tester.pumpWidget(
      _wrap(
        const ClinicalCaseNotesResponsiveView(caseId: 1),
        size: const Size(390, 800),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('یادداشت'), findsWidgets);

    await tester.pumpWidget(
      _wrap(const ClinicalCaseDocumentsResponsiveView(caseId: 1)),
    );
    await tester.pumpAndSettle();
    expect(find.text('پیوست نمونه'), findsOneWidget);
  });
}
