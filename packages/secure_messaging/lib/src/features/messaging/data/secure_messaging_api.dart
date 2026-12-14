import "package:dio/dio.dart";

import "../domain/entities.dart";
import "../domain/repositories.dart";

class SecureMessagingApiRepository implements SecureMessagingRepository {
  SecureMessagingApiRepository(this._dio);

  final Dio _dio;

  static const _base = "/api/v1/secure-messaging/";

  Map<String, dynamic> _scope(
    int centerId,
    int regionId, [
    Map<String, dynamic>? extra,
  ]) =>
      {
        "center_id": centerId,
        "region_id": regionId,
        if (extra != null) ...extra,
      };

  dynamic _unwrap(dynamic raw) {
    if (raw is Map<String, dynamic> && raw.containsKey("data")) {
      return raw["data"];
    }
    return raw;
  }

  @override
  Future<List<SecureThread>> listThreads({
    required int centerId,
    required int regionId,
    int? caseId,
    String? status,
  }) async {
    final res = await _dio.get<dynamic>(
      "${_base}threads/",
      queryParameters: _scope(centerId, regionId, {
        if (caseId != null) "case_id": caseId,
        if (status != null && status.isNotEmpty) "status": status,
      }),
    );
    final list = _unwrap(res.data) as List<dynamic>? ?? const [];
    return list
        .map(
          (e) => SecureThread.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  @override
  Future<SecureThread> getThread({
    required int centerId,
    required int regionId,
    required int threadId,
  }) async {
    final res = await _dio.get<dynamic>(
      "${_base}threads/$threadId/",
      queryParameters: _scope(centerId, regionId),
    );
    return SecureThread.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }

  @override
  Future<SecureThread> createThread({
    required int centerId,
    required int regionId,
    required int caseId,
    String subject = "",
    int? clientId,
  }) async {
    final res = await _dio.post<dynamic>(
      "${_base}threads/",
      queryParameters: _scope(centerId, regionId),
      data: {
        "case_id": caseId,
        "subject": subject,
        if (clientId != null) "client_id": clientId,
      },
    );
    return SecureThread.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }

  @override
  Future<List<SecureMessage>> listMessages({
    required int centerId,
    required int regionId,
    required int threadId,
    String? query,
  }) async {
    final res = await _dio.get<dynamic>(
      "${_base}threads/$threadId/messages/",
      queryParameters: _scope(centerId, regionId, {
        if (query != null && query.isNotEmpty) "q": query,
      }),
    );
    final list = _unwrap(res.data) as List<dynamic>? ?? const [];
    return list
        .map(
          (e) => SecureMessage.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  @override
  Future<SecureMessage> sendMessage({
    required int centerId,
    required int regionId,
    required int threadId,
    String body = "",
    int? documentId,
  }) async {
    final res = await _dio.post<dynamic>(
      "${_base}threads/$threadId/messages/",
      queryParameters: _scope(centerId, regionId),
      data: {
        "body": body,
        if (documentId != null) "document_id": documentId,
      },
    );
    return SecureMessage.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }

  @override
  Future<SecureDocument> uploadDocument({
    required int centerId,
    required int regionId,
    required int threadId,
    required String title,
    required List<int> bytes,
    required String filename,
    String contentType = "application/octet-stream",
  }) async {
    final form = FormData.fromMap({
      "title": title,
      "file": MultipartFile.fromBytes(bytes, filename: filename),
    });
    final res = await _dio.post<dynamic>(
      "${_base}threads/$threadId/documents/",
      queryParameters: _scope(centerId, regionId),
      data: form,
    );
    return SecureDocument.fromJson(
      Map<String, dynamic>.from(_unwrap(res.data) as Map),
    );
  }
}
