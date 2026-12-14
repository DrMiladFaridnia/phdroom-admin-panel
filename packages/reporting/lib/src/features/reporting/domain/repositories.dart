import 'entities.dart';

abstract class ReportingRepository {
  Future<List<ReportDefinitionData>> listDefinitions({
    required int centerId,
    required int regionId,
  });

  Future<List<IndicatorSnapshot>> dashboard({
    required int centerId,
    required int regionId,
    Map<String, dynamic>? filters,
  });

  Future<AnalyticsDashboardData> analytics({
    required int centerId,
    required int regionId,
    Map<String, dynamic>? filters,
  });

  Future<List<ReportRunData>> listRuns({
    required int centerId,
    required int regionId,
  });

  Future<ReportRunData> createRun({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<ReportRunData> getRun(
    int id, {
    required int centerId,
    required int regionId,
  });
}
