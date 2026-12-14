import 'package:dio/dio.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';

class CrmApiRepository implements CrmRepository {
  CrmApiRepository(this._dio);

  final Dio _dio;

  static const _tags = '/api/v1/messaging/crm/tags/';
  static const _lists = '/api/v1/messaging/crm/lists/';

  Map<String, dynamic> _scope(
    int centerId,
    int regionId, {
    String? query,
  }) {
    final params = <String, dynamic>{
      'center_id': centerId,
      'region_id': regionId,
    };
    if (query != null && query.isNotEmpty) params['q'] = query;
    return params;
  }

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
    if (data is Map && data['data'] is Map) {
      final inner = data['data'] as Map;
      final results = inner['results'];
      if (results is List) return results;
    }
    if (data is Map && data['data'] is List) {
      return data['data'] as List;
    }
    return const [];
  }

  @override
  Future<List<CrmTagData>> listTags({
    required int centerId,
    required int regionId,
    String? query,
  }) async {
    final res = await _dio.get(
      _tags,
      queryParameters: _scope(centerId, regionId, query: query),
    );
    return _results(res)
        .whereType<Map>()
        .map((e) => CrmTagData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<CrmTagData> createTag(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      _tags,
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return CrmTagData.fromJson(_data(res));
  }

  @override
  Future<CrmTagData> getTag(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '$_tags$id/',
      queryParameters: _scope(centerId, regionId),
    );
    return CrmTagData.fromJson(_data(res));
  }

  @override
  Future<CrmTagData> patchTag(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.patch(
      '$_tags$id/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return CrmTagData.fromJson(_data(res));
  }

  @override
  Future<void> deleteTag(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    await _dio.delete(
      '$_tags$id/',
      queryParameters: _scope(centerId, regionId),
    );
  }

  @override
  Future<List<CrmContactListData>> listLists({
    required int centerId,
    required int regionId,
    String? query,
  }) async {
    final res = await _dio.get(
      _lists,
      queryParameters: _scope(centerId, regionId, query: query),
    );
    return _results(res)
        .whereType<Map>()
        .map((e) => CrmContactListData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<CrmContactListData> createList(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      _lists,
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return CrmContactListData.fromJson(_data(res));
  }

  @override
  Future<CrmContactListData> getList(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '$_lists$id/',
      queryParameters: _scope(centerId, regionId),
    );
    return CrmContactListData.fromJson(_data(res));
  }

  @override
  Future<CrmContactListData> patchList(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.patch(
      '$_lists$id/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return CrmContactListData.fromJson(_data(res));
  }

  @override
  Future<void> deleteList(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    await _dio.delete(
      '$_lists$id/',
      queryParameters: _scope(centerId, regionId),
    );
  }
}
