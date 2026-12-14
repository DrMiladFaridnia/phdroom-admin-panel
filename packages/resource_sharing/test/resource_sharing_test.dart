import 'package:flutter_test/flutter_test.dart';
import 'package:resource_sharing/resource_sharing.dart';

class _FakeResourceSharingRepository implements ResourceSharingRepository {
  final List<SharingAgreementData> agreements = [
    SharingAgreementData(
      id: 1,
      hostCenterId: 10,
      hostRegionId: 1,
      guestCenterId: 20,
      guestRegionId: 1,
      resourceId: 7,
      capacityUnits: 5,
      remainingUnits: 5,
      validFrom: '2026-11-01',
      validTo: '2026-12-31',
      settlementRate: '100',
      status: 'active',
      title: 'room-A',
      centerId: 10,
      regionId: 1,
    ),
  ];

  @override
  Future<List<SharingAgreementData>> listAgreements({
    required int centerId,
    required int regionId,
    String asRole = 'host',
  }) async =>
      List<SharingAgreementData>.from(agreements);

  @override
  Future<SharingAgreementData> createAgreement({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async =>
      SharingAgreementData(
        id: 2,
        hostCenterId: centerId,
        hostRegionId: regionId,
        guestCenterId: (body['guest_center_id'] as num?)?.toInt() ?? 0,
        guestRegionId: (body['guest_region_id'] as num?)?.toInt() ?? 0,
        resourceId: (body['resource_id'] as num?)?.toInt(),
        capacityUnits: (body['capacity_units'] as num?)?.toInt() ?? 0,
        remainingUnits: (body['capacity_units'] as num?)?.toInt() ?? 0,
        validFrom: body['valid_from']?.toString() ?? '',
        validTo: body['valid_to']?.toString() ?? '',
        settlementRate: body['settlement_rate']?.toString() ?? '0',
        status: 'draft',
        centerId: centerId,
        regionId: regionId,
      );

  @override
  Future<SharingAgreementData> activateAgreement(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      SharingAgreementData(
        id: id,
        hostCenterId: centerId,
        hostRegionId: regionId,
        guestCenterId: 20,
        guestRegionId: 1,
        resourceId: 7,
        capacityUnits: 5,
        remainingUnits: 5,
        validFrom: '2026-11-01',
        validTo: '2026-12-31',
        settlementRate: '100',
        status: 'active',
        centerId: centerId,
        regionId: regionId,
      );

  @override
  Future<List<SharingUsageData>> listUsages({
    required int centerId,
    required int regionId,
    int? agreementId,
  }) async =>
      const [];

  @override
  Future<SharingUsageData> recordUsage({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async =>
      SharingUsageData(
        id: 1,
        agreementId: (body['agreement_id'] as num?)?.toInt() ?? 0,
        units: (body['units'] as num?)?.toInt() ?? 1,
        amount: '100',
        usedAt: '2026-11-30T10:00:00Z',
        journalEntryId: 9,
        centerId: centerId,
        regionId: regionId,
      );
}

void main() {
  test('fake list agreements exposes remaining capacity', () async {
    final repo = _FakeResourceSharingRepository();
    final rows = await repo.listAgreements(centerId: 10, regionId: 1);
    expect(rows.single.remainingUnits, 5);
    expect(rows.single.isActive, isTrue);
  });

  test('fake activate flips status', () async {
    final repo = _FakeResourceSharingRepository();
    final activated = await repo.activateAgreement(1, centerId: 10, regionId: 1);
    expect(activated.isActive, isTrue);
  });

  test('fake record usage returns journal link', () async {
    final repo = _FakeResourceSharingRepository();
    final usage = await repo.recordUsage(
      centerId: 10,
      regionId: 1,
      body: {'agreement_id': 1, 'units': 1},
    );
    expect(usage.journalEntryId, 9);
    expect(usage.amount, '100');
  });
}
