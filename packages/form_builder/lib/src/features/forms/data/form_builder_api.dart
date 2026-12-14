import 'package:dio/dio.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';

class FormBuilderApiRepository implements FormBuilderRepository {
  FormBuilderApiRepository(this._dio);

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
    if (data is List) return data;
    if (data is Map) {
      final inner = data['data'];
      if (inner is List) return inner;
      if (inner is Map) {
        final results = inner['results'];
        if (results is List) return results;
      }
      final results = data['results'];
      if (results is List) return results;
    }
    return const [];
  }

  @override
  Future<List<FormDefinitionData>> listForms({
    required int centerId,
    required int regionId,
    String? purpose,
    String? code,
  }) async {
    final qp = _scope(centerId, regionId);
    if (purpose != null) qp['purpose'] = purpose;
    if (code != null) qp['code'] = code;
    final res = await _dio.get(
      '/api/v1/form-builder/forms/',
      queryParameters: qp,
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => FormDefinitionData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<FormDefinitionData> createForm(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/form-builder/forms/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return FormDefinitionData.fromJson(_data(res));
  }

  @override
  Future<FormDefinitionData> patchForm(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.patch(
      '/api/v1/form-builder/forms/$id/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return FormDefinitionData.fromJson(_data(res));
  }

  @override
  Future<FormDefinitionData> publishForm(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/form-builder/forms/$id/publish/',
      queryParameters: _scope(centerId, regionId),
    );
    return FormDefinitionData.fromJson(_data(res));
  }

  @override
  Future<FormDefinitionData> archiveForm(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/form-builder/forms/$id/archive/',
      queryParameters: _scope(centerId, regionId),
    );
    return FormDefinitionData.fromJson(_data(res));
  }

  @override
  Future<void> deleteForm(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    await _dio.delete(
      '/api/v1/form-builder/forms/$id/',
      queryParameters: _scope(centerId, regionId),
    );
  }

  @override
  Future<List<FormResponseData>> listResponses({
    required int centerId,
    required int regionId,
    int? formId,
    String? status,
    String? subjectType,
    String? subjectId,
    String? purpose,
  }) async {
    final qp = _scope(centerId, regionId);
    if (formId != null) qp['form_id'] = formId;
    if (status != null) qp['status'] = status;
    if (subjectType != null && subjectType.trim().isNotEmpty) {
      qp['subject_type'] = subjectType.trim();
    }
    if (subjectId != null && subjectId.trim().isNotEmpty) {
      qp['subject_id'] = subjectId.trim();
    }
    if (purpose != null && purpose.trim().isNotEmpty) {
      qp['purpose'] = purpose.trim();
    }
    final res = await _dio.get(
      '/api/v1/form-builder/responses/',
      queryParameters: qp,
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => FormResponseData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<FormResponseData> createResponse(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/form-builder/responses/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return FormResponseData.fromJson(_data(res));
  }

  @override
  Future<FormResponseData> patchResponse(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.patch(
      '/api/v1/form-builder/responses/$id/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return FormResponseData.fromJson(_data(res));
  }

  @override
  Future<FormShareLink> shareForm(
    int id, {
    required int centerId,
    required int regionId,
    bool regenerate = false,
  }) async {
    final res = await _dio.post(
      '/api/v1/form-builder/forms/$id/share/',
      data: {'regenerate': regenerate},
      queryParameters: _scope(centerId, regionId),
    );
    return FormShareLink.fromJson(_data(res));
  }

  @override
  Future<PublicFormData> fetchPublicForm(String token) async {
    final safe = Uri.encodeComponent(token);
    final res = await _dio.get('/api/v1/form-builder/public/$safe/');
    return PublicFormData.fromJson(_data(res));
  }

  @override
  Future<void> submitPublicForm(
    String token,
    Map<String, dynamic> answers, {
    String subjectType = 'anonymous',
    String? subjectId,
  }) async {
    final safe = Uri.encodeComponent(token);
    await _dio.post(
      '/api/v1/form-builder/public/$safe/submit/',
      data: {
        'answers': answers,
        'subject_type': subjectType,
        if (subjectId != null && subjectId.trim().isNotEmpty)
          'subject_id': subjectId.trim(),
      },
    );
  }
}
