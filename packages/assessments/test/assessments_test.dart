import "package:assessments/assessments.dart";
import "package:flutter_test/flutter_test.dart";

class _FakeRepo implements AssessmentsRepository {
  @override
  Future<List<AssessmentInstrumentData>> listInstruments({
    required int centerId,
    required int regionId,
  }) async =>
      [
        AssessmentInstrumentData.fromJson({
          "id": 1,
          "name": "PHQ-demo",
          "version": 1,
          "scoring_schema": {
            "questions": {
              "q1": {
                "options": {"0": 0, "1": 1, "2": 2},
              },
            },
            "scales": {
              "total": {
                "items": ["q1"],
                "method": "sum",
              },
            },
          },
          "data_class": "clinical",
          "is_active": true,
          "center_id": centerId,
          "region_id": regionId,
        }),
      ];

  @override
  Future<AssessmentInstrumentData> createInstrument(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      AssessmentInstrumentData.fromJson({
        ...body,
        "id": 2,
        "center_id": centerId,
        "region_id": regionId,
        "is_active": true,
      });

  @override
  Future<AssessmentInstrumentData> updateInstrument(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      AssessmentInstrumentData.fromJson({
        "id": id,
        "name": body["name"] ?? "x",
        "version": body["version"] ?? 1,
        "scoring_schema": body["scoring_schema"] ?? {},
        "data_class": "clinical",
        "is_active": true,
        "center_id": centerId,
        "region_id": regionId,
      });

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
      [
        AssessmentResultData.fromJson({
          "id": 9,
          "clinical_case": clinicalCaseId,
          "instrument": 1,
          "instrument_name": "PHQ-demo",
          "instrument_version": 1,
          "answers": {"q1": "2"},
          "score": {
            "total": 2,
            "scales": {"total": 2},
          },
          "taken_at": "2026-01-01T00:00:00Z",
          "center_id": centerId,
          "region_id": regionId,
        }),
      ];

  @override
  Future<AssessmentResultData> administer(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      AssessmentResultData.fromJson({
        "id": 10,
        "clinical_case": body["clinical_case_id"],
        "instrument": body["instrument_id"],
        "instrument_version": 1,
        "answers": body["answers"],
        "score": {"total": 2},
        "taken_at": "2026-01-02T00:00:00Z",
        "center_id": centerId,
        "region_id": regionId,
      });
}

void main() {
  test("fake repository lists instruments", () async {
    final repo = _FakeRepo();
    final rows = await repo.listInstruments(centerId: 3, regionId: 4);
    expect(rows.single.centerId, 3);
    expect(rows.single.name, "PHQ-demo");
    expect(rows.single.version, 1);
  });

  test("AssessmentResultData.totalScore reads nested scales", () {
    final row = AssessmentResultData.fromJson({
      "id": 1,
      "clinical_case": 2,
      "instrument": 3,
      "instrument_version": 1,
      "answers": {},
      "score": {
        "scales": {"total": 7.5},
      },
      "taken_at": "2026-01-01",
      "center_id": 1,
      "region_id": 1,
    });
    expect(row.totalScore, 7.5);
  });
}
