import 'entities.dart';

abstract class ServiceCatalogRepository {
  Future<List<ServiceData>> listServices({
    required int centerId,
    required int regionId,
  });

  Future<ServiceData> createService(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<ServiceData> patchService(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<List<ServiceData>> listPublic({required int centerId});
}
