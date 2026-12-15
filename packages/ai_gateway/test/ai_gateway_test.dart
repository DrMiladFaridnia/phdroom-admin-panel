import "package:ai_gateway/ai_gateway.dart";
import "package:flutter/widgets.dart";
import "package:flutter_test/flutter_test.dart";

class _FakeRepo implements AiGatewayRepository {
  AiConfigData _config = const AiConfigData(
    name: "stub",
    isActive: true,
    credentialsFileRef: "/etc/secrets/ai_creds.json",
    credentialsConfigured: true,
    baseUrlConfigured: false,
    providerReady: false,
    waitingForOperator: true,
  );

  final List<AiDraftData> _drafts = [
    const AiDraftData(
      id: 1,
      targetType: "clinical_case",
      targetId: 9,
      body: "[REDACTED] summary",
      isApproved: false,
      templateCode: "case_summary",
      templateVersion: 1,
    ),
  ];

  @override
  Future<AiConfigData> getConfig({
    required int centerId,
    required int regionId,
  }) async =>
      _config;

  @override
  Future<AiConfigData> updateConfig({
    required String name,
    String credentialsFileRef = "",
    bool isActive = true,
    required int centerId,
    required int regionId,
  }) async {
    _config = AiConfigData(
      name: name,
      isActive: isActive,
      credentialsFileRef: credentialsFileRef,
      credentialsConfigured: credentialsFileRef.isNotEmpty,
      baseUrlConfigured: false,
      providerReady: false,
      waitingForOperator: true,
    );
    return _config;
  }

  @override
  Future<List<AiCallLogData>> listLogs({
    required int centerId,
    required int regionId,
  }) async =>
      [
        const AiCallLogData(
          id: 3,
          templateCode: "case_summary",
          templateVersion: 1,
          requestRedacted: "name: [REDACTED]",
          responseRedacted: "[fake-completion]",
          modelName: "fake-model",
          status: "ok",
          promptTokens: 4,
          completionTokens: 2,
        ),
      ];

  @override
  Future<List<AiDraftData>> listDrafts({
    bool pendingOnly = false,
    required int centerId,
    required int regionId,
  }) async {
    if (pendingOnly) {
      return _drafts.where((d) => d.isPending).toList();
    }
    return List.of(_drafts);
  }

  @override
  Future<AiDraftData> approveDraft(
    int draftId, {
    required int centerId,
    required int regionId,
  }) async {
    final idx = _drafts.indexWhere((d) => d.id == draftId);
    final current = _drafts[idx];
    final approved = AiDraftData(
      id: current.id,
      targetType: current.targetType,
      targetId: current.targetId,
      body: current.body,
      isApproved: true,
      templateCode: current.templateCode,
      templateVersion: current.templateVersion,
      humanApprovedAt: "2026-11-30T12:00:00Z",
      callId: current.callId,
    );
    _drafts[idx] = approved;
    return approved;
  }

  @override
  Future<AiDraftData> applyDraft(
    int draftId, {
    required int centerId,
    required int regionId,
  }) async {
    final idx = _drafts.indexWhere((d) => d.id == draftId);
    final current = _drafts[idx];
    if (!current.isApproved) {
      throw StateError("human approval required");
    }
    final applied = AiDraftData(
      id: current.id,
      targetType: current.targetType,
      targetId: current.targetId,
      body: current.body,
      isApproved: true,
      templateCode: current.templateCode,
      templateVersion: current.templateVersion,
      humanApprovedAt: current.humanApprovedAt,
      appliedAt: "2026-11-30T12:05:00Z",
      callId: current.callId,
    );
    _drafts[idx] = applied;
    return applied;
  }
}

class _FakeFeaturesRepo implements AiGatewayFeaturesRepository {
  @override
  Future<AiFeatureDraftResult> createBookingSuggestion({
    required int serviceId,
    required int providerId,
    String windowFrom = "",
    String windowTo = "",
    int durationMinutes = 50,
    String preferredNotes = "",
    required int centerId,
    required int regionId,
  }) async {
    return AiFeatureDraftResult(
      draft: AiDraftData(
        id: 11,
        targetType: "booking_suggestion",
        targetId: providerId,
        body: "slot draft for service=$serviceId",
        isApproved: false,
        templateCode: "booking_suggestion",
        templateVersion: 1,
      ),
      isDraft: true,
      autoApplied: false,
    );
  }

  @override
  Future<AiFeatureDraftResult> createSessionNoteDraft({
    required int sessionId,
    String freeText = "",
    required int centerId,
    required int regionId,
  }) async {
    return AiFeatureDraftResult(
      draft: AiDraftData(
        id: 12,
        targetType: "session_note_draft",
        targetId: sessionId,
        body: "note draft ($freeText)",
        isApproved: false,
        templateCode: "session_note_draft",
        templateVersion: 1,
      ),
    );
  }

  @override
  Future<AiFeatureDraftResult> createReportNarrative({
    int? definitionId,
    required int centerId,
    required int regionId,
  }) async {
    return AiFeatureDraftResult(
      draft: AiDraftData(
        id: 13,
        targetType: "report_narrative",
        targetId: definitionId ?? centerId,
        body: "aggregate narrative",
        isApproved: false,
        templateCode: "report_narrative",
        templateVersion: 1,
      ),
    );
  }

  @override
  Future<AiFeatureDraftResult> createPortalAssistantDraft({
    required String question,
    String topic = "",
    String notes = "",
    required int centerId,
    required int regionId,
  }) async {
    return AiFeatureDraftResult(
      draft: AiDraftData(
        id: 14,
        targetType: "portal_assistant",
        targetId: centerId,
        body: "portal draft for: $question",
        isApproved: false,
        templateCode: "portal_assistant",
        templateVersion: 1,
      ),
      isDraft: true,
      autoApplied: false,
    );
  }

  @override
  Future<AiFeatureDraftResult> createLetterDraft({
    required int letterId,
    String brief = "",
    required int centerId,
    required int regionId,
  }) async {
    return AiFeatureDraftResult(
      draft: AiDraftData(
        id: 15,
        targetType: "letter_draft",
        targetId: letterId,
        body: "letter body draft ($brief)",
        isApproved: false,
        templateCode: "letter_draft",
        templateVersion: 1,
      ),
      isDraft: true,
      autoApplied: false,
    );
  }
}

void main() {
  test("config stores file ref without exposing secrets", () async {
    final repo = _FakeRepo();
    final cfg = await repo.updateConfig(
      name: "provider-a",
      credentialsFileRef: "/run/secrets/ai.json",
      centerId: 1,
      regionId: 2,
    );
    expect(cfg.credentialsFileRef, "/run/secrets/ai.json");
    expect(cfg.waitingForOperator, isTrue);
    expect(cfg.name, "provider-a");
  });

  test("pending drafts can be approved", () async {
    final repo = _FakeRepo();
    final pending = await repo.listDrafts(
      pendingOnly: true,
      centerId: 1,
      regionId: 2,
    );
    expect(pending, hasLength(1));
    expect(pending.first.isPending, isTrue);
    final approved = await repo.approveDraft(1, centerId: 1, regionId: 2);
    expect(approved.isApproved, isTrue);
    expect(approved.humanApprovedAt, isNotNull);
  });

  test("logs expose redacted payloads only", () async {
    final logs = await _FakeRepo().listLogs(centerId: 1, regionId: 2);
    expect(logs.first.requestRedacted, contains("[REDACTED]"));
    expect(AiGatewayStrings.statusLabel("ok"), "موفق");
    expect(AiGatewayStrings.notConfigured, contains("پیکربندی"));
  });

  test("feature drafts stay unapproved and not auto-applied", () async {
    final repo = _FakeFeaturesRepo();
    final booking = await repo.createBookingSuggestion(
      serviceId: 3,
      providerId: 9,
      centerId: 1,
      regionId: 2,
    );
    expect(booking.isDraft, isTrue);
    expect(booking.autoApplied, isFalse);
    expect(booking.draft.isApproved, isFalse);
    expect(booking.draft.targetType, "booking_suggestion");

    final note = await repo.createSessionNoteDraft(
      sessionId: 44,
      freeText: "brief",
      centerId: 1,
      regionId: 2,
    );
    expect(note.draft.targetType, "session_note_draft");
    expect(note.draft.body, contains("brief"));

    final narrative = await repo.createReportNarrative(
      centerId: 1,
      regionId: 2,
    );
    expect(narrative.draft.targetType, "report_narrative");
    expect(AiGatewayStrings.draftLabel, "پیش‌نویس");
  });

  testWidgets("DraftBanner shows draft label", (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.rtl,
        child: DraftBanner(body: "sample draft"),
      ),
    );
    expect(find.text(AiGatewayStrings.draftLabel), findsOneWidget);
    expect(find.text("sample draft"), findsOneWidget);
  });
}
