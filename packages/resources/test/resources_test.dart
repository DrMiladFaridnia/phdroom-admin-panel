import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resources/resources.dart';
import 'package:tenancy/tenancy.dart';

class _AllowChecker implements ActionChecker {
  _AllowChecker(this._codes);
  final Set<String> _codes;
  @override
  bool can(String code) => _codes.contains(code);
}

class _FakeResourcesRepo implements ResourcesRepository {
  @override
  Future<List<ResourceTypeData>> listTypes({
    required int centerId,
    required int regionId,
  }) async =>
      [
        ResourceTypeData.fromJson({
          'id': 1,
          'code': 'room',
          'title_fa': 'اتاق',
          'is_active': true,
        }),
      ];

  @override
  Future<List<ResourceData>> listResources({
    required int centerId,
    required int regionId,
    int? branchId,
  }) async =>
      [
        ResourceData.fromJson({
          'id': 10,
          'name': 'اتاق ۱',
          'type_id': 1,
          'type_code': 'room',
          'type_title_fa': 'اتاق',
          'capacity': 2,
          'branch_id': null,
          'attributes': {},
          'is_active': true,
          'notes': '',
        }),
        ResourceData.fromJson({
          'id': 11,
          'name': 'اتاق ۲',
          'type_id': 1,
          'type_code': 'room',
          'type_title_fa': 'اتاق',
          'capacity': 1,
          'branch_id': null,
          'attributes': {},
          'is_active': true,
          'notes': '',
        }),
      ];

  @override
  Future<ResourceData> createResource(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      ResourceData.fromJson({
        ...body,
        'id': 11,
        'type_code': 'room',
        'type_title_fa': 'اتاق',
      });

  @override
  Future<ResourceData> patchResource(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    bool confirm = false,
  }) async =>
      ResourceData.fromJson({
        'id': id,
        'name': body['name'] ?? 'x',
        'type_id': 1,
        'type_code': 'room',
        'type_title_fa': 'اتاق',
        'capacity': 1,
        'is_active': true,
        'notes': '',
        'attributes': {},
      });

  @override
  Future<void> deleteResource(
    int id, {
    required int centerId,
    required int regionId,
    bool confirm = false,
  }) async {}

  @override
  Future<ResourceImpactData> resourceImpact(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      const ResourceImpactData(
        blocked: false,
        message: '',
        futureSessions: [],
        services: [],
      );

  @override
  Future<ResourceTimelineData> resourceTimeline(
    int id, {
    required int centerId,
    required int regionId,
    String? startAt,
    String? endAt,
  }) async =>
      ResourceTimelineData(
        resourceId: id,
        startAt: startAt ?? '',
        endAt: endAt ?? '',
        blocks: const [],
      );

  @override
  Future<List<ResourceUnavailabilityData>> listUnavailability(
    int resourceId, {
    required int centerId,
    required int regionId,
  }) async =>
      const [];

  @override
  Future<ResourceUnavailabilityData> createUnavailability(
    int resourceId,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      ResourceUnavailabilityData.fromJson({
        ...body,
        'id': 1,
        'resource_id': resourceId,
      });

  @override
  Future<void> deleteUnavailability(
    int resourceId,
    int id, {
    required int centerId,
    required int regionId,
  }) async {}

  @override
  Future<UnavailabilityImpactData> unavailabilityImpact(
    int resourceId, {
    required int centerId,
    required int regionId,
    required String startAt,
    required String endAt,
  }) async =>
      const UnavailabilityImpactData(
        blocked: false,
        message: '',
        affectedSessions: [],
      );

  @override
  Future<List<ResourcePoolData>> listPools({
    required int centerId,
    required int regionId,
    int? branchId,
  }) async =>
      [
        ResourcePoolData.fromJson({
          'id': 5,
          'name': 'گروه منابع',
          'resource_ids': [10, 11],
          'capacity_override': null,
          'branch_id': 3,
          'concurrent_capacity': 3,
        }),
      ];

  @override
  Future<ResourcePoolData> createPool(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      ResourcePoolData.fromJson({...body, 'id': 6});

  @override
  Future<ResourcePoolData> patchPool(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    bool confirm = false,
  }) async =>
      ResourcePoolData.fromJson({
        'id': id,
        'name': body['name'] ?? 'p',
        'resource_ids': body['resource_ids'] ?? [],
        'capacity_override': null,
      });

  @override
  Future<void> deletePool(
    int id, {
    required int centerId,
    required int regionId,
    bool confirm = false,
  }) async {}

  @override
  Future<ResourceImpactData> poolImpact(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      const ResourceImpactData(
        blocked: false,
        message: '',
        futureSessions: [],
        services: [],
      );

  @override
  Future<FreeResourcesResult> listFreeResources({
    required int centerId,
    required int regionId,
    required String startAt,
    required String endAt,
    int? branchId,
    int? poolId,
    bool suggest = false,
  }) async =>
      FreeResourcesResult(
        free: await listResources(centerId: centerId, regionId: regionId),
        suggested: null,
        count: 1,
      );
}

void main() {
  test('fake repository returns resource and multi-member pool', () async {
    final repo = _FakeResourcesRepo();
    final types = await repo.listTypes(centerId: 1, regionId: 1);
    expect(types.single.code, 'room');
    final resources = await repo.listResources(centerId: 1, regionId: 1);
    expect(resources.length, 2);
    final pools = await repo.listPools(centerId: 1, regionId: 1);
    expect(pools.single.resourceIds, [10, 11]);
    expect(pools.single.branchId, 3);
    expect(pools.single.concurrentCapacity, 3);
  });

  test('pool fromJson parses multi resource_ids', () {
    final pool = ResourcePoolData.fromJson({
      'id': 1,
      'name': 'گروه',
      'resource_ids': [3, 7, 9],
      'capacity_override': 2,
      'concurrent_capacity': 2,
    });
    expect(pool.resourceIds, [3, 7, 9]);
    expect(pool.concurrentCapacity, 2);
  });

  test('corrupted name flag fromJson', () {
    final r = ResourceData.fromJson({
      'id': 2,
      'name': '???? ??? UI',
      'type_id': 1,
      'type_code': 'room',
      'type_title_fa': 'اتاق',
      'capacity': 1,
      'name_corrupted': true,
      'attributes': {},
      'is_active': true,
      'notes': '',
    });
    expect(r.name, '???? ??? UI');
    expect(r.nameCorrupted, isTrue);
  });

  test('action providers use actionChecker', () {
    final container = ProviderContainer(
      overrides: [
        actionCheckerProvider.overrideWithValue(
          _AllowChecker({ResourcesActions.view}),
        ),
      ],
    );
    addTearDown(container.dispose);
    expect(container.read(canViewResourcesProvider), isTrue);
    expect(container.read(canManageResourcesProvider), isFalse);
  });
}
