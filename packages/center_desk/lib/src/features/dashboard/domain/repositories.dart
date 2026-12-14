import "entities.dart";

abstract class DeskRepository {
  Future<DeskDashboardSnapshot> fetchDashboard({
    required int centerId,
    required int regionId,
    int days = 7,
    int? providerId,
  });
}
