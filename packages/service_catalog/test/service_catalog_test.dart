import 'package:flutter_test/flutter_test.dart';
import 'package:service_catalog/service_catalog.dart';

class _FakeRepo implements ServiceCatalogRepository {
  @override
  Future<List<ServiceData>> listServices({
    required int centerId,
    required int regionId,
  }) async =>
      [
        ServiceData.fromJson({
          'id': 1,
          'name': 'مشاوره',
          'description': '',
          'duration_minutes': 45,
          'base_price': 100000,
          'currency': 'IRT',
          'delivery_modes': ['online'],
          'is_active': true,
          'sort_order': 0,
          'center_id': centerId,
          'region_id': regionId,
        }),
      ];

  @override
  Future<ServiceData> createService(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      ServiceData.fromJson({
        ...body,
        'id': 2,
        'center_id': centerId,
        'region_id': regionId,
      });

  @override
  Future<ServiceData> patchService(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      ServiceData.fromJson({
        'id': id,
        'name': body['name'] ?? 'x',
        'description': '',
        'duration_minutes': 30,
        'base_price': 0,
        'currency': 'IRT',
        'delivery_modes': const [],
        'is_active': true,
        'sort_order': 0,
        'center_id': centerId,
        'region_id': regionId,
      });

  @override
  Future<List<ServiceData>> listPublic({required int centerId}) async =>
      listServices(centerId: centerId, regionId: 1);
}

void main() {
  test('fake repository lists services', () async {
    final repo = _FakeRepo();
    final rows = await repo.listServices(centerId: 5, regionId: 1);
    expect(rows.single.name, 'مشاوره');
    expect(rows.single.centerId, 5);
  });

  test('ServiceData.toJson keeps delivery modes', () {
    final s = ServiceData.fromJson({
      'id': 1,
      'name': 'a',
      'duration_minutes': 60,
      'base_price': 10,
      'delivery_modes': ['phone', 'online'],
      'is_active': true,
      'sort_order': 2,
      'center_id': 1,
      'region_id': 1,
    });
    expect(s.toJson()['delivery_modes'], ['phone', 'online']);
    expect(s.toJson()['sort_order'], 2);
  });

  test('ServiceData parses scheduler requirements and warnings', () {
    final s = ServiceData.fromJson({
      'id': 3,
      'name': 'حضوری',
      'duration_minutes': 50,
      'buffer_minutes': 10,
      'base_price': 1,
      'delivery_modes': ['in_person'],
      'is_active': true,
      'sort_order': 0,
      'center_id': 46,
      'region_id': 34,
      'eligible_provider_ids': [11, 12],
      'eligible_specialties': ['زوج‌درمانی'],
      'resource_requirements': [
        {'resource_group_id': 5, 'quantity': 2},
      ],
      'warnings': ['هیچ مشاور واجد شرایطی برای این خدمت تعریف نشده است.'],
    });
    expect(s.bufferMinutes, 10);
    expect(s.eligibleProviderIds, [11, 12]);
    expect(s.eligibleSpecialties.single, 'زوج‌درمانی');
    expect(s.resourceRequirements.single.resourceGroupId, 5);
    expect(s.resourceRequirements.single.quantity, 2);
    expect(s.warnings, isNotEmpty);
    expect(s.toJson()['buffer_minutes'], 10);
    expect(s.toJson()['resource_requirements'], isNotEmpty);
  });
}
