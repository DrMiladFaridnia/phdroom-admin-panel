import 'entities.dart';

abstract class ResourceSharingRepository {
  Future<List<SharingAgreementData>> listAgreements({
    required int centerId,
    required int regionId,
    String asRole = 'host',
  });

  Future<SharingAgreementData> createAgreement({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<SharingAgreementData> activateAgreement(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<List<SharingUsageData>> listUsages({
    required int centerId,
    required int regionId,
    int? agreementId,
  });

  Future<SharingUsageData> recordUsage({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });
}
