import '../../records/domain/entities.dart';
import 'entities.dart';

abstract class ConsentRepository {
  Future<List<ConsentTemplateData>> listTemplates({
    required int centerId,
    required int regionId,
    String? code,
  });

  Future<ConsentTemplateData> createTemplate(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<ConsentTemplateData> publishNewVersion(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<List<ConsentRecordData>> listMine();

  Future<List<ConsentRecordData>> listClientRecords(
    int customerId, {
    required int centerId,
    required int regionId,
  });

  Future<SignRequestResult> requestSign(Map<String, dynamic> body);

  Future<ConsentRecordData> confirmSign(Map<String, dynamic> body);

  Future<ConsentRecordData> revoke(int recordId, {String reason = ''});

  Future<ConsentGateResult> check(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  });

  Future<ClientConsentListResult> listClientConsents(
    int customerId, {
    required int centerId,
    required int regionId,
  });

  Future<ClientConsentData> sendForSignature({
    required int customerId,
    required int templateId,
    int? clinicalCaseId,
    required int centerId,
    required int regionId,
  });

  Future<ClientConsentData> signInPerson({
    required int customerId,
    int? templateId,
    int? clientConsentId,
    int? clinicalCaseId,
    String notes = '',
    required int centerId,
    required int regionId,
  });

  Future<ClientConsentData> getClientConsent(
    int id, {
    required int centerId,
    required int regionId,
  });
}
