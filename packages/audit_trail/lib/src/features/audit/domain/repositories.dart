import 'entities.dart';

abstract class AuditTrailRepository {
  Future<AuditPage<DataAccessLogEntry>> listDataAccess({
    required int centerId,
    required int regionId,
    int page = 1,
    String? actorType,
    String? entityType,
    String? dataClass,
    String? dateFrom,
    String? dateTo,
  });

  Future<AuditPage<SecurityEventEntry>> listSecurityEvents({
    required int centerId,
    required int regionId,
    int page = 1,
    String? eventType,
    String? severity,
    String? actorType,
    String? dateFrom,
    String? dateTo,
  });

  Future<SecurityEventEntry> handleSecurityEvent(
    int id, {
    required int centerId,
    required int regionId,
  });
}
