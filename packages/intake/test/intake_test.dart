import "package:flutter_test/flutter_test.dart";
import "package:intake/intake.dart";

class _FakeRepo implements IntakeRepository {
  @override
  Future<List<IntakeRequestData>> listRequests({
    required int centerId,
    required int regionId,
  }) async =>
      [
        IntakeRequestData.fromJson({
          "id": 1,
          "client": 10,
          "form_response": 22,
          "status": "draft",
          "notes": "",
          "center_id": centerId,
          "region_id": regionId,
        }),
      ];

  @override
  Future<IntakeRequestData> createRequest(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      IntakeRequestData.fromJson({
        "id": 2,
        "client": body["client_id"],
        "form_response": body["form_response_id"],
        "status": "draft",
        "notes": body["notes"] ?? "",
        "center_id": centerId,
        "region_id": regionId,
      });

  @override
  Future<IntakeRequestData> submitRequest(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      IntakeRequestData.fromJson({
        "id": id,
        "client": 10,
        "form_response": 22,
        "status": "submitted",
        "notes": "",
        "center_id": centerId,
        "region_id": regionId,
      });

  @override
  Future<IntakeRequestData> assignRequest(
    int id,
    int providerId, {
    required int centerId,
    required int regionId,
  }) async =>
      IntakeRequestData.fromJson({
        "id": id,
        "client": 10,
        "form_response": 22,
        "assigned_provider": providerId,
        "status": "assigned",
        "notes": "",
        "center_id": centerId,
        "region_id": regionId,
      });
}

void main() {
  test("fake repository lists intake requests", () async {
    final repo = _FakeRepo();
    final rows = await repo.listRequests(centerId: 3, regionId: 4);
    expect(rows.single.centerId, 3);
    expect(rows.single.formResponseId, 22);
  });

  test("IntakeRequestData.isSubmitted reflects state", () {
    final row = IntakeRequestData.fromJson({
      "id": 99,
      "form_response": 1,
      "status": "assigned",
      "notes": "",
      "center_id": 1,
      "region_id": 1,
    });
    expect(row.isSubmitted, isTrue);
  });
}

