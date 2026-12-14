import 'package:dio/dio.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';

class ProfilesApiRepository implements ProfilesRepository {
  ProfilesApiRepository(this._dio);

  final Dio _dio;

  Map<String, dynamic> _scope(int centerId, int regionId) => {
        'center_id': centerId,
        'region_id': regionId,
      };

  /// Host [ResponseInterceptor] unwraps `{success,data}` → payload.
  /// Accept both the raw envelope and the already-unwrapped body.
  Map<String, dynamic> _data(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is Map) {
      return Map<String, dynamic>.from(data['data'] as Map);
    }
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  List<dynamic> _results(Response<dynamic> res) {
    final data = res.data;
    if (data is List) return data;
    if (data is Map) {
      final inner = data['data'];
      if (inner is Map) {
        final nested = inner['results'];
        if (nested is List) return nested;
      }
      if (inner is List) return inner;
      final results = data['results'];
      if (results is List) return results;
    }
    return const [];
  }

  @override
  Future<List<ClientSummary>> listClients({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/profiles/clients/',
      queryParameters: _scope(centerId, regionId),
    );
    return _results(res)
        .whereType<Map>()
        .map((e) => ClientSummary.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Map<String, dynamic> _bankParams({
    required int centerId,
    required int regionId,
    String? q,
    String? status,
    String? dossierStatus,
    bool? hasDossier,
    String? export,
  }) {
    final params = <String, dynamic>{..._scope(centerId, regionId)};
    final query = q?.trim() ?? '';
    if (query.isNotEmpty) params['q'] = query;
    final st = status?.trim() ?? '';
    if (st.isNotEmpty && st != 'همه') params['status'] = st;
    final ds = dossierStatus?.trim() ?? '';
    if (ds.isNotEmpty && ds != 'همه') params['dossier_status'] = ds;
    if (hasDossier != null) params['has_dossier'] = hasDossier ? '1' : '0';
    if (export != null && export.isNotEmpty) params['export'] = export;
    return params;
  }

  @override
  Future<List<ClientSummary>> listStudentBank({
    required int centerId,
    required int regionId,
    String? q,
    String? status,
    String? dossierStatus,
    bool? hasDossier,
  }) async {
    final res = await _dio.get(
      '/api/v1/profiles/students/',
      queryParameters: _bankParams(
        centerId: centerId,
        regionId: regionId,
        q: q,
        status: status,
        dossierStatus: dossierStatus,
        hasDossier: hasDossier,
      ),
    );
    return _results(res)
        .whereType<Map>()
        .map((e) => ClientSummary.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<List<int>> exportStudentBank({
    required int centerId,
    required int regionId,
    String export = 'xlsx',
    String? q,
    String? status,
    String? dossierStatus,
    bool? hasDossier,
  }) async {
    final res = await _dio.get(
      '/api/v1/profiles/students/export/',
      queryParameters: _bankParams(
        centerId: centerId,
        regionId: regionId,
        q: q,
        status: status,
        dossierStatus: dossierStatus,
        hasDossier: hasDossier,
        export: export,
      ),
      options: Options(responseType: ResponseType.bytes),
    );
    final data = res.data;
    if (data is List<int>) return data;
    if (data is List) return List<int>.from(data);
    return const [];
  }

  @override
  Future<ClientSummary> createClient(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final payload = {
      ...body,
      ..._scope(centerId, regionId),
    };
    final res = await _dio.post('/api/v1/profiles/clients/', data: payload);
    return ClientSummary.fromJson(_data(res));
  }

  @override
  Future<Map<String, dynamic>> getClient(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/profiles/clients/$id/',
      queryParameters: _scope(centerId, regionId),
    );
    return _data(res);
  }

  @override
  Future<Map<String, dynamic>> updateClient(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final payload = {
      ...body,
      ..._scope(centerId, regionId),
    };
    final res = await _dio.patch(
      '/api/v1/profiles/clients/$id/',
      data: payload,
    );
    return _data(res);
  }

  @override
  Future<List<ProviderSummary>> listProviders({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/providers/',
      queryParameters: _scope(centerId, regionId),
    );
    return _results(res)
        .whereType<Map>()
        .map((e) => ProviderSummary.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<ProviderSummary> createProvider(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final payload = {
      ...body,
      ..._scope(centerId, regionId),
    };
    final res = await _dio.post('/api/v1/providers/', data: payload);
    return ProviderSummary.fromJson(_data(res));
  }

  @override
  Future<ProviderSummary> getProvider(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/providers/$id/',
      queryParameters: _scope(centerId, regionId),
    );
    return ProviderSummary.fromJson(_data(res));
  }

  @override
  Future<ProviderSummary> updateProvider(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final payload = {
      ...body,
      ..._scope(centerId, regionId),
    };
    final res = await _dio.patch('/api/v1/providers/$id/', data: payload);
    return ProviderSummary.fromJson(_data(res));
  }

  @override
  Future<ProviderSummary> verifyProvider(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/providers/$id/verify/',
      queryParameters: _scope(centerId, regionId),
    );
    return ProviderSummary.fromJson(_data(res));
  }

  @override
  Future<List<InvitationSummary>> listInvitations({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/profiles/invitations/',
      queryParameters: _scope(centerId, regionId),
    );
    return _results(res)
        .whereType<Map>()
        .map((e) => InvitationSummary.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<InvitationSummary> createInvitation(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final payload = {
      ...body,
      ..._scope(centerId, regionId),
    };
    final res = await _dio.post('/api/v1/profiles/invitations/', data: payload);
    return InvitationSummary.fromJson(_data(res));
  }

  @override
  Future<void> revokeInvitation(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    await _dio.post(
      '/api/v1/profiles/invitations/$id/revoke/',
      data: _scope(centerId, regionId),
    );
  }
}
