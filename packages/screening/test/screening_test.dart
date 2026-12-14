import "package:flutter_test/flutter_test.dart";
import "package:screening/screening.dart";

class _FakeRepo implements ScreeningRepository {
  @override
  Future<List<ScreeningEpisodeData>> listEpisodes({
    required int centerId,
    required int regionId,
    String? riskLevel,
  }) async =>
      [
        ScreeningEpisodeData.fromJson({
          "id": 1,
          "client": 10,
          "form_response": 22,
          "score": 10,
          "risk_level": riskLevel ?? "crisis",
          "triage_priority": 100,
          "center_id": centerId,
          "region_id": regionId,
        }),
      ];

  @override
  Future<ScreeningEpisodeData> getEpisode(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      ScreeningEpisodeData.fromJson({
        "id": id,
        "form_response": 22,
        "score": 3,
        "risk_level": "low",
        "triage_priority": 10,
        "center_id": centerId,
        "region_id": regionId,
      });

  @override
  Future<ScreeningEpisodeData> createEpisode(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      ScreeningEpisodeData.fromJson({
        "id": 2,
        "client": body["client_id"],
        "form_response": body["form_response_id"],
        "score": 10,
        "risk_level": "crisis",
        "triage_priority": 100,
        "center_id": centerId,
        "region_id": regionId,
      });

  @override
  Future<ScreeningEpisodeData> acknowledgeEpisode(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      ScreeningEpisodeData.fromJson({
        "id": id,
        "form_response": 22,
        "score": 10,
        "risk_level": "crisis",
        "triage_priority": 100,
        "acknowledged_at": "2026-11-30T00:00:00Z",
        "acknowledged_by": 7,
        "center_id": centerId,
        "region_id": regionId,
      });

  @override
  Future<({ScreeningEpisodeData episode, int? referralId, int? caseId})>
      assignTriage(
    int id, {
    required int centerId,
    required int regionId,
    int? triagePriority,
    String? riskLevel,
    int? toProviderId,
  }) async =>
      (
        episode: ScreeningEpisodeData.fromJson({
          "id": id,
          "form_response": 22,
          "score": 10,
          "risk_level": riskLevel ?? "high",
          "triage_priority": triagePriority ?? 70,
          "center_id": centerId,
          "region_id": regionId,
        }),
        referralId: toProviderId == null ? null : 99,
        caseId: toProviderId == null ? null : 5,
      );

  @override
  Future<List<CrisisProtocolData>> listProtocols({
    required int centerId,
    required int regionId,
  }) async =>
      [
        CrisisProtocolData.fromJson({
          "id": 1,
          "name": "score-crisis",
          "rule_kind": "score",
          "rule": {"min_score": 10, "risk_level": "crisis"},
          "alert_roles": ["clinical_supervisor"],
          "is_active": true,
          "sort_order": 10,
          "center_id": centerId,
          "region_id": regionId,
        }),
      ];

  @override
  Future<CrisisProtocolData> patchProtocol(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      CrisisProtocolData.fromJson({
        "id": id,
        "name": body["name"] ?? "score-crisis",
        "rule_kind": body["rule_kind"] ?? "score",
        "rule": body["rule"] ?? {"min_score": 10, "risk_level": "crisis"},
        "alert_roles": body["alert_roles"] ?? ["clinical_supervisor"],
        "is_active": body["is_active"] ?? true,
        "sort_order": body["sort_order"] ?? 10,
        "center_id": centerId,
        "region_id": regionId,
      });
}

void main() {
  test("fake repository lists crisis episodes", () async {
    final repo = _FakeRepo();
    final rows = await repo.listEpisodes(
      centerId: 3,
      regionId: 4,
      riskLevel: "crisis",
    );
    expect(rows.single.centerId, 3);
    expect(rows.single.isCrisis, isTrue);
  });

  test("acknowledge marks episode", () async {
    final repo = _FakeRepo();
    final row = await repo.acknowledgeEpisode(9, centerId: 1, regionId: 1);
    expect(row.isAcknowledged, isTrue);
    expect(row.acknowledgedById, 7);
  });

  test("protocol patch keeps non-clinical rule shape", () async {
    final repo = _FakeRepo();
    final row = await repo.patchProtocol(
      1,
      {
        "rule": {"min_score": 12, "risk_level": "crisis"},
      },
      centerId: 1,
      regionId: 2,
    );
    expect(row.rule["min_score"], 12);
    expect(row.rule.containsKey("diagnosis"), isFalse);
  });
}
