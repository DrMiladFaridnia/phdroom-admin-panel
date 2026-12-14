import 'package:dio/dio.dart';

import '../../records/domain/entities.dart';
import '../domain/entities.dart';
import '../domain/repositories.dart';

class ConsentApiRepository implements ConsentRepository {
  ConsentApiRepository(this._dio);

  final Dio _dio;

  Map<String, dynamic> _scope(int centerId, int regionId) => {
        'center_id': centerId,
        'region_id': regionId,
      };

  Map<String, dynamic> _data(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is Map) {
      return Map<String, dynamic>.from(data['data'] as Map);
    }
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  List<dynamic> _list(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is List) {
      return data['data'] as List;
    }
    return const [];
  }

  @override
  Future<List<ConsentTemplateData>> listTemplates({
    required int centerId,
    required int regionId,
    String? code,
  }) async {
    final q = _scope(centerId, regionId);
    if (code != null) q['code'] = code;
    final res = await _dio.get(
      '/api/v1/consent/templates/',
      queryParameters: q,
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => ConsentTemplateData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<ConsentTemplateData> createTemplate(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/consent/templates/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return ConsentTemplateData.fromJson(_data(res));
  }

  @override
  Future<ConsentTemplateData> publishNewVersion(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.patch(
      '/api/v1/consent/templates/$id/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return ConsentTemplateData.fromJson(_data(res));
  }

  @override
  Future<List<ConsentRecordData>> listMine() async {
    final res = await _dio.get('/api/v1/consent/me/');
    return _list(res)
        .whereType<Map>()
        .map((e) => ConsentRecordData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<List<ConsentRecordData>> listClientRecords(
    int customerId, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/consent/clients/$customerId/records/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => ConsentRecordData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<SignRequestResult> requestSign(Map<String, dynamic> body) async {
    final res = await _dio.post('/api/v1/consent/sign/request/', data: body);
    return SignRequestResult.fromJson(_data(res));
  }

  @override
  Future<ConsentRecordData> confirmSign(Map<String, dynamic> body) async {
    final res = await _dio.post('/api/v1/consent/sign/confirm/', data: body);
    return ConsentRecordData.fromJson(_data(res));
  }

  @override
  Future<ConsentRecordData> revoke(int recordId, {String reason = ''}) async {
    final res = await _dio.post(
      '/api/v1/consent/records/$recordId/revoke/',
      data: {'reason': reason},
    );
    return ConsentRecordData.fromJson(_data(res));
  }

  @override
  Future<ConsentGateResult> check(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/consent/check/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return ConsentGateResult.fromJson(_data(res));
  }

  @override
  Future<ClientConsentListResult> listClientConsents(
    int customerId, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/consent/clients/$customerId/consents/',
      queryParameters: _scope(centerId, regionId),
    );
    return ClientConsentListResult.fromJson(_data(res));
  }

  @override
  Future<ClientConsentData> sendForSignature({
    required int customerId,
    required int templateId,
    int? clinicalCaseId,
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/consent/clients/$customerId/consents/',
      data: {
        'template_id': templateId,
        if (clinicalCaseId != null) 'clinical_case_id': clinicalCaseId,
      },
      queryParameters: _scope(centerId, regionId),
    );
    return ClientConsentData.fromJson(_data(res));
  }

  @override
  Future<ClientConsentData> signInPerson({
    required int customerId,
    int? templateId,
    int? clientConsentId,
    int? clinicalCaseId,
    String notes = '',
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/consent/clients/$customerId/consents/in-person/',
      data: {
        if (templateId != null) 'template_id': templateId,
        if (clientConsentId != null) 'client_consent_id': clientConsentId,
        if (clinicalCaseId != null) 'clinical_case_id': clinicalCaseId,
        'notes': notes,
      },
      queryParameters: _scope(centerId, regionId),
    );
    return ClientConsentData.fromJson(_data(res));
  }

  @override
  Future<ClientConsentData> getClientConsent(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/consent/client-consents/$id/',
      queryParameters: _scope(centerId, regionId),
    );
    return ClientConsentData.fromJson(_data(res));
  }
}
