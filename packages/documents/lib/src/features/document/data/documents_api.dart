import 'package:dio/dio.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';

class DocumentsApiRepository implements DocumentsRepository {
  DocumentsApiRepository(this._dio);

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
  Future<List<DocumentData>> listDocuments({
    required int centerId,
    required int regionId,
    String? entityType,
    String? entityId,
    String? dataClass,
  }) async {
    final q = <String, dynamic>{
      ..._scope(centerId, regionId),
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      if (dataClass != null) 'data_class': dataClass,
    };
    final res = await _dio.get('/api/v1/documents/', queryParameters: q);
    return _list(res)
        .whereType<Map>()
        .map((e) => DocumentData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<DocumentData> getDocument(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/documents/$id/',
      queryParameters: _scope(centerId, regionId),
    );
    return DocumentData.fromJson(_data(res));
  }

  @override
  Future<DocumentData> uploadDocument({
    required int centerId,
    required int regionId,
    required String title,
    required List<int> bytes,
    required String filename,
    required String contentType,
    String dataClass = 'admin',
    String? entityType,
    String? entityId,
  }) async {
    final form = FormData.fromMap({
      'title': title,
      'data_class': dataClass,
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      'file': MultipartFile.fromBytes(bytes, filename: filename),
    });
    final res = await _dio.post(
      '/api/v1/documents/',
      data: form,
      queryParameters: _scope(centerId, regionId),
    );
    return DocumentData.fromJson(_data(res));
  }

  @override
  Future<DownloadGrantData> issueDownload(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/documents/$id/download/',
      queryParameters: _scope(centerId, regionId),
    );
    return DownloadGrantData.fromJson(_data(res));
  }

  @override
  Future<List<DocumentVersionData>> listVersions(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/documents/$id/versions/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => DocumentVersionData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<BankImportBatchData> dryRunBankImport({
    required int centerId,
    required int regionId,
    required String bankKind,
    required List<int> bytes,
    required String filename,
  }) async {
    final form = FormData.fromMap({
      'bank_kind': bankKind,
      'file': MultipartFile.fromBytes(bytes, filename: filename),
    });
    final res = await _dio.post(
      '/api/v1/documents/bank-imports/',
      data: form,
      queryParameters: _scope(centerId, regionId),
    );
    return BankImportBatchData.fromJson(_data(res));
  }

  @override
  Future<BankImportBatchData> commitBankImport(
    int batchId, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/documents/bank-imports/$batchId/commit/',
      queryParameters: _scope(centerId, regionId),
    );
    return BankImportBatchData.fromJson(_data(res));
  }
}
