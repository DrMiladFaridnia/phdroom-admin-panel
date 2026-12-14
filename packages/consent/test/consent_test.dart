import 'package:consent/consent.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeRepo implements ConsentRepository {
  @override
  Future<List<ConsentTemplateData>> listTemplates({
    required int centerId,
    required int regionId,
    String? code,
  }) async =>
      [
        ConsentTemplateData.fromJson({
          'id': 1,
          'code': 'referral',
          'title_fa': 'ارجاع',
          'body': 'متن v1',
          'version': 1,
          'is_active': true,
          'center_id': centerId,
          'region_id': regionId,
        }),
      ];

  @override
  Future<ConsentTemplateData> createTemplate(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      ConsentTemplateData.fromJson({
        ...body,
        'id': 2,
        'version': 1,
        'is_active': true,
        'center_id': centerId,
        'region_id': regionId,
      });

  @override
  Future<ConsentTemplateData> publishNewVersion(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      ConsentTemplateData.fromJson({
        'id': id + 1,
        'code': 'referral',
        'title_fa': body['title_fa'] ?? 'x',
        'body': body['body'] ?? 'v2',
        'version': 2,
        'is_active': true,
        'center_id': centerId,
        'region_id': regionId,
      });

  @override
  Future<List<ConsentRecordData>> listMine() async =>
      [
        ConsentRecordData.fromJson({
          'id': 10,
          'template': 1,
          'template_code': 'referral',
          'template_title_fa': 'ارجاع',
          'template_version': 1,
          'signed_body': 'متن v1',
          'subject_type': 'customer',
          'subject_id': 5,
          'signer_customer': 5,
          'signed_at': '2026-01-01T00:00:00Z',
          'otp_verified': true,
        }),
      ];

  @override
  Future<List<ConsentRecordData>> listClientRecords(
    int customerId, {
    required int centerId,
    required int regionId,
  }) async =>
      listMine();

  @override
  Future<SignRequestResult> requestSign(Map<String, dynamic> body) async =>
      SignRequestResult.fromJson({
        'sign_token': 'abc',
        'phone_tail': '1234',
        'expires_in': 600,
      });

  @override
  Future<ConsentRecordData> confirmSign(Map<String, dynamic> body) async =>
      (await listMine()).first;

  @override
  Future<ConsentRecordData> revoke(int recordId, {String reason = ''}) async {
    final r = (await listMine()).first;
    return ConsentRecordData.fromJson({
      'id': r.id,
      'template': r.templateId,
      'template_code': r.templateCode,
      'template_title_fa': r.templateTitleFa,
      'template_version': r.templateVersion,
      'signed_body': r.signedBody,
      'subject_type': r.subjectType,
      'subject_id': r.subjectId,
      'signer_customer': r.signerCustomerId,
      'signed_at': r.signedAt,
      'otp_verified': true,
      'revoked_at': '2026-01-02T00:00:00Z',
    });
  }

  @override
  Future<ConsentGateResult> check(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      const ConsentGateResult(allowed: false, reason: 'consent_required');

  @override
  Future<ClientConsentListResult> listClientConsents(
    int customerId, {
    required int centerId,
    required int regionId,
  }) async =>
      ClientConsentListResult(
        items: [
          ClientConsentData.fromJson({
            'id': 1,
            'template': 1,
            'template_code': 'referral',
            'template_title_fa': 'ارجاع',
            'template_body': 'متن v1',
            'template_version': 1,
            'customer': customerId,
            'status': 'pending',
            'method': 'app',
            'center_id': centerId,
            'region_id': regionId,
          }),
        ],
        pendingRequiredCount: 1,
      );

  @override
  Future<ClientConsentData> sendForSignature({
    required int customerId,
    required int templateId,
    int? clinicalCaseId,
    required int centerId,
    required int regionId,
  }) async =>
      (await listClientConsents(
        customerId,
        centerId: centerId,
        regionId: regionId,
      )).items.first;

  @override
  Future<ClientConsentData> signInPerson({
    required int customerId,
    int? templateId,
    int? clientConsentId,
    int? clinicalCaseId,
    String notes = '',
    required int centerId,
    required int regionId,
  }) async =>
      ClientConsentData.fromJson({
        'id': clientConsentId ?? 2,
        'template': templateId ?? 1,
        'template_code': 'referral',
        'template_title_fa': 'ارجاع',
        'template_body': 'متن v1',
        'template_version': 1,
        'customer': customerId,
        'status': 'signed',
        'method': 'in_person',
        'signed_at': '2026-01-01T00:00:00Z',
        'signed_by_name': 'staff',
        'notes': notes,
        'center_id': centerId,
        'region_id': regionId,
      });

  @override
  Future<ClientConsentData> getClientConsent(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      (await listClientConsents(
        5,
        centerId: centerId,
        regionId: regionId,
      )).items.first;
}

void main() {
  test('fake repository lists templates', () async {
    final repo = _FakeRepo();
    final rows = await repo.listTemplates(centerId: 3, regionId: 1);
    expect(rows.single.code, 'referral');
    expect(rows.single.version, 1);
  });

  test('record exposes frozen signed version not latest', () async {
    final repo = _FakeRepo();
    final rec = (await repo.listMine()).single;
    expect(rec.templateVersion, 1);
    expect(rec.signedBody, 'متن v1');
    final v2 = await repo.publishNewVersion(
      1,
      {'body': 'متن v2'},
      centerId: 3,
      regionId: 1,
    );
    expect(v2.version, 2);
    expect(rec.templateVersion, isNot(v2.version));
  });

  test('revoke marks record revoked', () async {
    final repo = _FakeRepo();
    final revoked = await repo.revoke(10, reason: 'test');
    expect(revoked.isRevoked, isTrue);
  });

  test('client consents expose pending status', () async {
    final repo = _FakeRepo();
    final list = await repo.listClientConsents(5, centerId: 3, regionId: 1);
    expect(list.pendingRequiredCount, 1);
    expect(list.items.single.isPending, isTrue);
    final signed = await repo.signInPerson(
      customerId: 5,
      templateId: 1,
      centerId: 3,
      regionId: 1,
    );
    expect(signed.isSigned, isTrue);
    expect(signed.method, 'in_person');
  });
}
