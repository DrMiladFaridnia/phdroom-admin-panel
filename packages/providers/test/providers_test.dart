import 'package:flutter_test/flutter_test.dart';
import 'package:providers/providers.dart';

class _FakeRepo implements ProviderServicesRepository {
  @override
  Future<List<ProviderServiceLink>> listServices(
    int providerId, {
    required int centerId,
    required int regionId,
  }) async =>
      [
        ProviderServiceLink.fromJson({
          'id': 1,
          'service_id': 9,
          'center_id': centerId,
          'region_id': regionId,
          'is_active': true,
        }),
      ];

  @override
  Future<List<ProviderServiceLink>> putServices(
    int providerId,
    List<ProviderServiceLink> links, {
    required int centerId,
    required int regionId,
  }) async =>
      links;

  @override
  Future<List<ExpiringLicenseRow>> listExpiringLicenses({
    required int centerId,
    required int regionId,
    int withinDays = 30,
  }) async =>
      [
        ExpiringLicenseRow.fromJson({
          'id': 3,
          'full_name': 'علی',
          'license_number': 'L-1',
          'license_expires_at': '2026-12-01',
          'license_expired': false,
          'license_expiring_soon': true,
        }),
      ];
}

void main() {
  test('fake lists provider service links by service_id', () async {
    final repo = _FakeRepo();
    final rows = await repo.listServices(1, centerId: 5, regionId: 1);
    expect(rows.single.serviceId, 9);
  });

  test('expiring license flags parse', () async {
    final repo = _FakeRepo();
    final rows = await repo.listExpiringLicenses(centerId: 1, regionId: 1);
    expect(rows.single.licenseExpiringSoon, isTrue);
    expect(rows.single.fullName, 'علی');
  });
}
