import 'entities.dart';

abstract class ProviderServicesRepository {
  Future<List<ProviderServiceLink>> listServices(
    int providerId, {
    required int centerId,
    required int regionId,
  });

  Future<List<ProviderServiceLink>> putServices(
    int providerId,
    List<ProviderServiceLink> links, {
    required int centerId,
    required int regionId,
  });

  Future<List<ExpiringLicenseRow>> listExpiringLicenses({
    required int centerId,
    required int regionId,
    int withinDays = 30,
  });
}
