import 'package:flutter_test/flutter_test.dart';
import 'package:integrations/integrations.dart';

class _FakeIntegrationsRepository implements IntegrationsRepository {
  PartnerLinkData? _mine = const PartnerLinkData(
    id: 0,
    partnerCode: 'hatef',
    status: '',
    scopes: [],
    centerId: 1,
    regionId: 1,
    linked: false,
  );

  final List<PartnerLinkData> _center = [];

  @override
  Future<PartnerLinkData> getMyHatefLink({
    required int centerId,
    required int regionId,
  }) async {
    return _mine ??
        PartnerLinkData(
          id: 0,
          partnerCode: 'hatef',
          status: '',
          scopes: const [],
          centerId: centerId,
          regionId: regionId,
        );
  }

  @override
  Future<PartnerLinkData> startHatefLink({
    required int centerId,
    required int regionId,
    required bool consent,
    List<String>? scopes,
    String policyVersion = '',
  }) async {
    if (!consent) {
      throw StateError('consent required');
    }
    final link = PartnerLinkData(
      id: 1,
      partnerCode: 'hatef',
      status: 'active',
      scopes: scopes ?? const ['profile.basic'],
      centerId: centerId,
      regionId: regionId,
      linked: true,
      consentRecordIds: const ['hatef-share:v1:demo'],
    );
    _mine = link;
    _center
      ..clear()
      ..add(link.copyWith(customerRef: 'c-10'));
    return link;
  }

  @override
  Future<PartnerLinkData> revokeHatefLink({
    required int centerId,
    required int regionId,
  }) async {
    final revoked = PartnerLinkData(
      id: _mine?.id ?? 1,
      partnerCode: 'hatef',
      status: 'revoked',
      scopes: _mine?.scopes ?? const ['profile.basic'],
      centerId: centerId,
      regionId: regionId,
      linked: false,
      revokedAt: '2026-11-30T12:00:00Z',
    );
    _mine = revoked;
    return revoked;
  }

  @override
  Future<List<PartnerLinkData>> listCenterLinks({
    required int centerId,
    required int regionId,
  }) async {
    return List<PartnerLinkData>.from(_center);
  }

  @override
  Future<PartnerSyncData> syncHatef({
    required int centerId,
    required int regionId,
    required String idempotencyKey,
    int? customerId,
    int? linkId,
  }) async {
    if (_mine == null || !_mine!.isActive) {
      throw StateError('no active link');
    }
    return PartnerSyncData(
      id: 9,
      linkId: _mine!.id,
      idempotencyKey: idempotencyKey,
      isActive: true,
      scopesApplied: _mine!.scopes,
      centerId: centerId,
      regionId: regionId,
    );
  }
}

extension on PartnerLinkData {
  PartnerLinkData copyWith({String? customerRef}) {
    return PartnerLinkData(
      id: id,
      partnerCode: partnerCode,
      status: status,
      scopes: scopes,
      centerId: centerId,
      regionId: regionId,
      linked: linked,
      consentRecordIds: consentRecordIds,
      createdAt: createdAt,
      revokedAt: revokedAt,
      customerRef: customerRef ?? this.customerRef,
    );
  }
}

void main() {
  test('fake start then status is active', () async {
    final repo = _FakeIntegrationsRepository();
    final linked = await repo.startHatefLink(
      centerId: 1,
      regionId: 1,
      consent: true,
    );
    expect(linked.isActive, isTrue);
    final status = await repo.getMyHatefLink(centerId: 1, regionId: 1);
    expect(status.linked, isTrue);
  });

  test('fake revoke clears active state', () async {
    final repo = _FakeIntegrationsRepository();
    await repo.startHatefLink(centerId: 1, regionId: 1, consent: true);
    final revoked = await repo.revokeHatefLink(centerId: 1, regionId: 1);
    expect(revoked.isRevoked, isTrue);
  });

  test('fake sync requires active link', () async {
    final repo = _FakeIntegrationsRepository();
    expect(
      () => repo.syncHatef(
        centerId: 1,
        regionId: 1,
        idempotencyKey: 'k1',
        linkId: 1,
      ),
      throwsStateError,
    );
    await repo.startHatefLink(centerId: 1, regionId: 1, consent: true);
    final sync = await repo.syncHatef(
      centerId: 1,
      regionId: 1,
      idempotencyKey: 'k1',
      linkId: 1,
    );
    expect(sync.isActive, isTrue);
    expect(sync.idempotencyKey, 'k1');
  });
}
