import "package:clinical_cases/clinical_cases.dart";
import "package:dio/dio.dart";
import "package:flutter_test/flutter_test.dart";

import "package:clinical_cases/src/features/case/data/clinical_cases_api.dart";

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
          "id": 1,
          "code": "CC-3-00001",
          "primary_client": 10,
          "intake_id": 5,
          "status": "open",
          "opened_at": "2026-01-01T00:00:00Z",
          "data_class": "clinical",
          "center_id": centerId,
          "region_id": regionId,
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
      ClinicalCaseData.fromJson({
        "id": id,
        "code": "CC-3-00001",
        "primary_client": 10,
        "status": "open",
        "risk_level": body["risk_level"] ?? "medium",
        "priority": body["priority"] ?? "normal",
        "opened_at": "2026-01-01T00:00:00Z",
        "data_class": "clinical",
        "center_id": centerId,
        "region_id": regionId,
      });

  @override
  Future<ClinicalCaseData> openFromIntake(
    int intakeId, {
    required int centerId,
    required int regionId,
  }) async =>
      ClinicalCaseData.fromJson({
        "id": 2,
        "code": "CC-3-00002",
        "primary_client": 10,
        "intake_id": intakeId,
        "status": "open",
        "opened_at": "2026-01-01T00:00:00Z",
        "data_class": "clinical",
        "center_id": centerId,
        "region_id": regionId,
      });

  @override
  Future<ClinicalCaseData> openFromClient(
    int clientId, {
    required int centerId,
    required int regionId,
  }) async =>
      ClinicalCaseData.fromJson({
        "id": 3,
        "code": "CC-3-00003",
        "primary_client": clientId,
        "status": "open",
        "opened_at": "2026-01-01T00:00:00Z",
        "data_class": "clinical",
        "center_id": centerId,
        "region_id": regionId,
      });

  @override
  Future<ClinicalCaseData> openFromFormResponse(
    int formResponseId, {
    required int centerId,
    required int regionId,
  }) async =>
      ClinicalCaseData.fromJson({
        "id": 4,
        "code": "CC-3-00004",
        "primary_client": 10,
        "status": "open",
        "opened_at": "2026-01-01T00:00:00Z",
        "data_class": "clinical",
        "center_id": centerId,
        "region_id": regionId,
      });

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
      CaseTimelinePage(
        results: [
          CaseTimelineEventData.fromJson({
            "id": 1,
            "event_type": "opened",
            "event_label": "تشکیل پرونده",
            "created_at": "2026-01-01T00:00:00Z",
            "payload": {"ref_type": "case", "ref_id": caseId},
          }),
        ],
        count: 1,
        totalPages: 1,
        currentPage: page,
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
      ClinicalCaseData.fromJson({
        "id": id,
        "code": "CC-3-00001",
        "primary_client": 10,
        "status": "open",
        "opened_at": "2026-01-01T00:00:00Z",
        "data_class": "clinical",
        "center_id": centerId,
        "region_id": regionId,
      });

  @override
  Future<List<CaseMemberData>> listMembers(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      [
        CaseMemberData.fromJson({
          "id": 9,
          "clinical_case": caseId,
          "user": 3,
          "role_in_case": "provider",
          "valid_from": "2026-01-01T00:00:00Z",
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
      CaseMemberData.fromJson({
        "id": 10,
        "clinical_case": caseId,
        "user": body["user_id"],
        "role_in_case": body["role_in_case"],
        "valid_from": "2026-01-01T00:00:00Z",
      });

  @override
  Future<CaseMemberData> revokeMember(
    int caseId,
    int memberId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      CaseMemberData.fromJson({
        "id": memberId,
        "clinical_case": caseId,
        "user": 3,
        "role_in_case": "provider",
        "valid_from": "2026-01-01T00:00:00Z",
        "revoked_at": "2026-01-02T00:00:00Z",
      });

  @override
  Future<ClinicalCaseData> transition(
    int caseId,
    String toStatus, {
    required int centerId,
    required int regionId,
    String reasonCode = "",
    String note = "",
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
      ClinicalCaseData.fromJson({
        "id": caseId,
        "code": "CC-3-00001",
        "primary_client": 10,
        "status": toStatus,
        "opened_at": "2026-01-01T00:00:00Z",
        "data_class": "clinical",
        "center_id": centerId,
        "region_id": regionId,
      });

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
      ClinicalCaseData.fromJson({
        "id": caseId,
        "code": "CC-3-00001",
        "primary_client": 10,
        "status": "open",
        "counselor_name": "مشاور $userId",
        "opened_at": "2026-01-01T00:00:00Z",
        "data_class": "clinical",
        "center_id": centerId,
        "region_id": regionId,
      });

  @override
  Future<CloseImpactData> closeImpact(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      CloseImpactData.fromJson({
        "future_sessions_count": 0,
        "future_sessions": [],
        "unpaid_invoices_count": 0,
        "unpaid_amount": 0,
        "unpaid_invoices": [],
      });

  @override
  Future<List<StaffLookup>> listStaff({
    required int centerId,
    required int regionId,
  }) async =>
      [
        StaffLookup.fromJson({"user_id": 4, "full_name": "مشاور تست"}),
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
          "id": 1,
          "clinical_case": caseId,
          "client": 10,
          "role": "self",
          "confidential": true,
          "treatable": true,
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
      CasePartyData.fromJson({
        "id": 2,
        "clinical_case": caseId,
        "client": body["client_id"],
        "managed_person": body["managed_person_id"],
        "role": body["role"],
        "confidential": body["confidential"] ?? true,
        "treatable": false,
        "treatable_missing": ["guardian_link"],
      });

  @override
  Future<CasePartyData> patchParty(
    int caseId,
    int partyId,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      CasePartyData.fromJson({
        "id": partyId,
        "clinical_case": caseId,
        "role": body["role"] ?? "self",
        "confidential": body["confidential"] ?? true,
      });

  @override
  Future<CasePartyData> removeParty(
    int caseId,
    int partyId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      CasePartyData.fromJson({
        "id": partyId,
        "clinical_case": caseId,
        "role": "self",
        "confidential": true,
        "revoked_at": "2026-01-02T00:00:00Z",
      });

  @override
  Future<CaseMyViewData> myView(
    int caseId, {
    required int centerId,
    required int regionId,
  }) async =>
      CaseMyViewData.fromJson({
        "case": {
          "id": caseId,
          "code": "CC-3-00001",
          "status": "open",
        },
        "party": {
          "id": 1,
          "role": "self",
          "client_id": 10,
          "confidential": true,
          "treatable": true,
          "treatable_missing": [],
        },
        "notes": [
          {
            "id": 5,
            "subject_party_id": 1,
            "body": "mine",
            "confidential": true,
          },
        ],
        "other_parties": [
          {"id": 2, "role": "spouse"},
        ],
      });

  @override
  Future<List<CasePartyNoteData>> listPartyNotes(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      [
        CasePartyNoteData.fromJson({
          "id": 5,
          "clinical_case": caseId,
          "subject_party": 1,
          "body": "mine",
          "confidential": true,
        }),
      ];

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
        "id": 6,
        "clinical_case": caseId,
        "subject_party": subjectPartyId,
        "body": body,
        "confidential": confidential,
        "visible_to_party_ids": visibleToPartyIds,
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
          "id": 1,
          "clinical_case": caseId,
          "author": 3,
          "body": "draft body",
          "note_type": "general",
          "status": "draft",
          "center_id": centerId,
          "region_id": regionId,
        }),
        ClinicalNoteData.fromJson({
          "id": 2,
          "clinical_case": caseId,
          "author": 3,
          "body": "locked body",
          "note_type": "progress",
          "status": "finalized",
          "finalized_at": "2026-01-02T00:00:00Z",
          "center_id": centerId,
          "region_id": regionId,
        }),
      ];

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
      ClinicalNoteData.fromJson({
        "id": noteId,
        "clinical_case": caseId,
        "author": 3,
        "title": title ?? "",
        "body": body ?? "updated",
        "note_type": noteType ?? "session",
        "confidential": confidential ?? false,
        "service_session_id": setServiceSessionId ? serviceSessionId : null,
        "status": "draft",
        "center_id": centerId,
        "region_id": regionId,
      });

  @override
  Future<ClinicalNoteData> createDraft(
    int caseId, {
    required String body,
    String title = "",
    String noteType = "general",
    bool confidential = false,
    int? serviceSessionId,
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      ClinicalNoteData.fromJson({
        "id": 9,
        "clinical_case": caseId,
        "author": 3,
        "title": title,
        "body": body,
        "note_type": noteType,
        "confidential": confidential,
        "service_session_id": serviceSessionId,
        "status": "draft",
        "center_id": centerId,
        "region_id": regionId,
      });

  @override
  Future<ClinicalNoteData> finalizeNote(
    int caseId,
    int noteId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      ClinicalNoteData.fromJson({
        "id": noteId,
        "clinical_case": caseId,
        "author": 3,
        "body": "locked",
        "note_type": "general",
        "status": "finalized",
        "finalized_at": "2026-01-02T00:00:00Z",
        "center_id": centerId,
        "region_id": regionId,
      });

  @override
  Future<ClinicalNoteData> addAddendum(
    int caseId,
    int noteId, {
    required String body,
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      ClinicalNoteData.fromJson({
        "id": 11,
        "clinical_case": caseId,
        "author": 3,
        "body": body,
        "note_type": "general",
        "status": "addendum",
        "parent_note": noteId,
        "center_id": centerId,
        "region_id": regionId,
      });

  @override
  Future<List<ClinicalCaseDocumentData>> listDocuments(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      [
        ClinicalCaseDocumentData.fromJson({
          "id": 5,
          "clinical_case": caseId,
          "title": "doc",
          "content_type": "text/plain",
          "size_bytes": 12,
          "center_id": centerId,
          "region_id": regionId,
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
      ClinicalCaseDocumentData.fromJson({
        "id": 6,
        "clinical_case": caseId,
        "title": title,
        "category": category,
        "description": description,
        "content_type": contentType ?? "text/plain",
        "size_bytes": bytes.length,
        "center_id": centerId,
        "region_id": regionId,
      });

  @override
  Future<List<int>> downloadDocument(
    int caseId,
    int docId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
    bool preview = false,
  }) async =>
      'hello'.codeUnits;

  @override
  Future<void> deleteDocument(
    int caseId,
    int docId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {}
}

Map<String, dynamic> _caseJson({
  int id = 1,
  int clientId = 10,
  String status = "open",
  String statusLabel = "باز",
  int centerId = 3,
  int regionId = 4,
}) =>
    {
      "id": id,
      "code": "CC-$centerId-${id.toString().padLeft(5, '0')}",
      "primary_client": clientId,
      "status": status,
      "status_label": statusLabel,
      "opened_at": "2026-01-01T00:00:00Z",
      "data_class": "clinical",
      "center_id": centerId,
      "region_id": regionId,
    };

void main() {
  test("fake repository lists clinical cases", () async {
    final repo = _FakeRepo();
    final rows = await repo.listCases(centerId: 3, regionId: 4);
    expect(rows.single.centerId, 3);
    expect(rows.single.code, "CC-3-00001");
    expect(rows.single.isOpen, isTrue);
  });

  test("listCases reads ResponseInterceptor-unwrapped bare list", () async {
    final dio = Dio(BaseOptions(baseUrl: "http://test"));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: [
                _caseJson(id: 5, clientId: 42, status: "on_hold", statusLabel: "تعلیق"),
              ],
            ),
          );
        },
      ),
    );
    final repo = ClinicalCasesApiRepository(dio);
    final rows = await repo.listCases(centerId: 3, regionId: 4);
    expect(rows, hasLength(1));
    expect(rows.single.id, 5);
    expect(rows.single.primaryClientId, 42);
    expect(rows.single.status, "on_hold");
    expect(rows.single.statusLabel, "تعلیق");
  });

  test("fromJson accepts primary_client_id alias", () {
    final row = ClinicalCaseData.fromJson({
      ..._caseJson(id: 3, clientId: 0),
      "primary_client": null,
      "primary_client_id": 77,
      "status": "transferred",
      "status_label": "منتقل‌شده",
    });
    expect(row.primaryClientId, 77);
    expect(row.status, "transferred");
    expect(row.statusLabel, "منتقل‌شده");
  });

  test("listCases still accepts enveloped {data: [...]} payload", () async {
    final dio = Dio(BaseOptions(baseUrl: "http://test"));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {
                "success": true,
                "data": [_caseJson(id: 7)],
              },
            ),
          );
        },
      ),
    );
    final repo = ClinicalCasesApiRepository(dio);
    final rows = await repo.listCases(centerId: 3, regionId: 4);
    expect(rows.single.id, 7);
  });

  test("openFromClient parses unwrapped create response", () async {
    final dio = Dio(BaseOptions(baseUrl: "http://test"));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          expect(options.method, "POST");
          expect(options.data["client_id"], 42);
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 201,
              data: _caseJson(id: 9, clientId: 42),
            ),
          );
        },
      ),
    );
    final repo = ClinicalCasesApiRepository(dio);
    final created = await repo.openFromClient(42, centerId: 3, regionId: 4);
    expect(created.id, 9);
    expect(created.primaryClientId, 42);
  });

  test("CaseMemberData.isActive reflects revoke", () {
    final active = CaseMemberData.fromJson({
      "id": 1,
      "clinical_case": 2,
      "role_in_case": "provider",
      "valid_from": "2026-01-01",
    });
    final revoked = CaseMemberData.fromJson({
      "id": 1,
      "clinical_case": 2,
      "role_in_case": "provider",
      "valid_from": "2026-01-01",
      "revoked_at": "2026-01-02",
    });
    expect(active.isActive, isTrue);
    expect(revoked.isActive, isFalse);
  });

  test("CasePartyData and my-view parse party isolation payload", () async {
    final repo = _FakeRepo();
    final parties = await repo.listParties(1, centerId: 3, regionId: 4);
    expect(parties.single.role, "self");
    final view = await repo.myView(1, centerId: 3, regionId: 4);
    expect(view.notes.single.body, "mine");
    expect(view.otherParties.single.role, "spouse");
    final child = await repo.addParty(
      1,
      {"managed_person_id": 9, "role": "child"},
      centerId: 3,
      regionId: 4,
    );
    expect(child.treatable, isFalse);
    expect(child.treatableMissing, contains("guardian_link"));
  });

  test("ClinicalNoteData lock flags and notes repo", () async {
    final repo = _FakeNotesRepo();
    final notes = await repo.listNotes(7, centerId: 3, regionId: 4);
    expect(notes.first.isDraft, isTrue);
    expect(notes.last.isLocked, isTrue);
    final add = await repo.addAddendum(
      7,
      2,
      body: "fix",
      centerId: 3,
      regionId: 4,
    );
    expect(add.isAddendum, isTrue);
    expect(add.parentNoteId, 2);
    final drafted = await repo.createDraft(
      7,
      body: "متن",
      title: "یادداشت جلسه",
      confidential: true,
      serviceSessionId: 9,
      centerId: 3,
      regionId: 4,
    );
    expect(drafted.title, "یادداشت جلسه");
    expect(drafted.confidential, isTrue);
    expect(drafted.serviceSessionId, 9);
  });

  test("CaseTimelinePage parses paginated timeline payload", () {
    final page = CaseTimelinePage.fromJson({
      "results": [
        {
          "id": 1,
          "event_type": "session_held",
          "event_label": "برگزاری جلسه",
          "created_at": "2026-03-01T10:00:00Z",
          "payload": {"ref_type": "session", "ref_id": 9},
        },
        {
          "id": 2,
          "event_type": "note_added",
          "event_label": "یادداشت: پیشرفت",
          "created_at": "2026-03-01T09:00:00Z",
          "payload": {"ref_type": "note", "ref_id": 3, "title": "پیشرفت"},
        },
      ],
      "count": 2,
      "total_pages": 1,
      "current_page": 1,
      "has_next": false,
      "has_previous": false,
    });
    expect(page.count, 2);
    expect(page.results, hasLength(2));
    expect(page.results.first.eventType, "session_held");
    expect(page.results.first.refType, "session");
    expect(page.results.first.refId, 9);
    expect(page.results.last.payload["title"], "پیشرفت");
  });

  test("listTimeline returns CaseTimelinePage from fake repo", () async {
    final repo = _FakeRepo();
    final page = await repo.listTimeline(1, centerId: 3, regionId: 4);
    expect(page.results, isNotEmpty);
    expect(page.results.first.eventType, "opened");
    expect(page.hasNext, isFalse);
  });
}
