import 'entities.dart';

abstract class ResourcesRepository {
  Future<List<ResourceTypeData>> listTypes({
    required int centerId,
    required int regionId,
  });

  Future<List<ResourceData>> listResources({
    required int centerId,
    required int regionId,
    int? branchId,
  });

  Future<FreeResourcesResult> listFreeResources({
    required int centerId,
    required int regionId,
    required String startAt,
    required String endAt,
    int? branchId,
    int? poolId,
    bool suggest = false,
  });

  Future<ResourceData> createResource(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<ResourceData> patchResource(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    bool confirm = false,
  });

  Future<void> deleteResource(
    int id, {
    required int centerId,
    required int regionId,
    bool confirm = false,
  });

  Future<ResourceImpactData> resourceImpact(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<ResourceTimelineData> resourceTimeline(
    int id, {
    required int centerId,
    required int regionId,
    String? startAt,
    String? endAt,
  });

  Future<List<ResourceUnavailabilityData>> listUnavailability(
    int resourceId, {
    required int centerId,
    required int regionId,
  });

  Future<ResourceUnavailabilityData> createUnavailability(
    int resourceId,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<void> deleteUnavailability(
    int resourceId,
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<UnavailabilityImpactData> unavailabilityImpact(
    int resourceId, {
    required int centerId,
    required int regionId,
    required String startAt,
    required String endAt,
  });

  Future<List<ResourcePoolData>> listPools({
    required int centerId,
    required int regionId,
    int? branchId,
  });

  Future<ResourcePoolData> createPool(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<ResourcePoolData> patchPool(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    bool confirm = false,
  });

  Future<void> deletePool(
    int id, {
    required int centerId,
    required int regionId,
    bool confirm = false,
  });

  Future<ResourceImpactData> poolImpact(
    int id, {
    required int centerId,
    required int regionId,
  });
}
