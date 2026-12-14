import "entities.dart";

abstract class AssessmentsRepository {
  Future<List<AssessmentInstrumentData>> listInstruments({
    required int centerId,
    required int regionId,
  });

  Future<AssessmentInstrumentData> createInstrument(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<AssessmentInstrumentData> updateInstrument(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<void> deleteInstrument(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<List<AssessmentResultData>> listResults({
    required int clinicalCaseId,
    required int centerId,
    required int regionId,
    String? reasonCode,
  });

  Future<AssessmentResultData> administer(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  });
}
