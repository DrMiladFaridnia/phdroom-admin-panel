import 'entities.dart';

abstract class IntegrationsRepository {
  Future<PartnerLinkData> getMyHatefLink({
    required int centerId,
    required int regionId,
  });

  Future<PartnerLinkData> startHatefLink({
    required int centerId,
    required int regionId,
    required bool consent,
    List<String>? scopes,
    String policyVersion,
  });

  Future<PartnerLinkData> revokeHatefLink({
    required int centerId,
    required int regionId,
  });

  Future<List<PartnerLinkData>> listCenterLinks({
    required int centerId,
    required int regionId,
  });

  Future<PartnerSyncData> syncHatef({
    required int centerId,
    required int regionId,
    required String idempotencyKey,
    int? customerId,
    int? linkId,
  });
}
