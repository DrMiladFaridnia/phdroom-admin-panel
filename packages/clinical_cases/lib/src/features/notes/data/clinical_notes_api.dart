import "package:dio/dio.dart";

import "../domain/entities.dart";
import "../domain/repositories.dart";

class ClinicalNotesApiRepository implements ClinicalNotesRepository {
  ClinicalNotesApiRepository(this._dio);

  final Dio _dio;

  Map<String, dynamic> _scope(int centerId, int regionId, {String? reasonCode}) {
    final q = <String, dynamic>{
      "center_id": centerId,
      "region_id": regionId,
    };
    if (reasonCode != null && reasonCode.isNotEmpty) {
      q["reason_code"] = reasonCode;
    }
    return q;
  }

  List<dynamic> _list(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data["data"] is List) {
      return data["data"] as List;
    }
    return const [];
  }

  Map<String, dynamic> _data(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data["data"] is Map) {
      return Map<String, dynamic>.from(data["data"] as Map);
    }
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  @override
  Future<List<ClinicalNoteData>> listNotes(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final res = await _dio.get(
      "/api/v1/clinical-cases/$caseId/notes/",
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => ClinicalNoteData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<ClinicalNoteData> createDraft(
    int caseId, {
    required String body,
    String title = "",
    String noteType = "general",
    bool confidential = false,
    int? serviceSessionId,
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final payload = <String, dynamic>{
      "body": body,
      "title": title,
      "note_type": noteType,
      "confidential": confidential,
    };
    if (serviceSessionId != null && serviceSessionId > 0) {
      payload["service_session_id"] = serviceSessionId;
    }
    final res = await _dio.post(
      "/api/v1/clinical-cases/$caseId/notes/",
      data: payload,
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return ClinicalNoteData.fromJson(_data(res));
  }

  @override
  Future<ClinicalNoteData> updateDraft(
    int caseId,
    int noteId, {
    String? body,
    String? title,
    String? noteType,
    bool? confidential,
    int? serviceSessionId,
    bool setServiceSessionId = false,
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final payload = <String, dynamic>{};
    if (body != null) payload["body"] = body;
    if (title != null) payload["title"] = title;
    if (noteType != null) payload["note_type"] = noteType;
    if (confidential != null) payload["confidential"] = confidential;
    if (setServiceSessionId) {
      payload["service_session_id"] =
          (serviceSessionId != null && serviceSessionId > 0)
              ? serviceSessionId
              : null;
    }
    final res = await _dio.patch(
      "/api/v1/clinical-cases/$caseId/notes/$noteId/",
      data: payload,
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return ClinicalNoteData.fromJson(_data(res));
  }

  @override
  Future<ClinicalNoteData> finalizeNote(
    int caseId,
    int noteId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final res = await _dio.post(
      "/api/v1/clinical-cases/$caseId/notes/$noteId/finalize/",
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return ClinicalNoteData.fromJson(_data(res));
  }

  @override
  Future<ClinicalNoteData> addAddendum(
    int caseId,
    int noteId, {
    required String body,
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final res = await _dio.post(
      "/api/v1/clinical-cases/$caseId/notes/$noteId/addenda/",
      data: {"body": body},
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return ClinicalNoteData.fromJson(_data(res));
  }

  @override
  Future<List<ClinicalCaseDocumentData>> listDocuments(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final res = await _dio.get(
      "/api/v1/clinical-cases/$caseId/documents/",
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return _list(res)
        .whereType<Map>()
        .map(
          (e) => ClinicalCaseDocumentData.fromJson(Map<String, dynamic>.from(e)),
        )
        .toList();
  }

  @override
  Future<ClinicalCaseDocumentData> uploadDocument(
    int caseId, {
    required String title,
    required List<int> bytes,
    required String filename,
    String? contentType,
    String category = 'other',
    String description = '',
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    final form = FormData.fromMap({
      "title": title,
      "category": category,
      "description": description,
      "file": MultipartFile.fromBytes(bytes, filename: filename),
    });
    final res = await _dio.post(
      "/api/v1/clinical-cases/$caseId/documents/",
      data: form,
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
    return ClinicalCaseDocumentData.fromJson(_data(res));
  }

  @override
  Future<List<int>> downloadDocument(
    int caseId,
    int docId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
    bool preview = false,
  }) async {
    final q = _scope(centerId, regionId, reasonCode: reasonCode);
    if (preview) q["preview"] = "1";
    final res = await _dio.get<List<int>>(
      "/api/v1/clinical-cases/$caseId/documents/$docId/download/",
      queryParameters: q,
      options: Options(responseType: ResponseType.bytes),
    );
    final data = res.data;
    if (data is List<int>) return data;
    return const [];
  }

  @override
  Future<void> deleteDocument(
    int caseId,
    int docId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async {
    await _dio.post(
      "/api/v1/clinical-cases/$caseId/documents/$docId/delete/",
      queryParameters: _scope(centerId, regionId, reasonCode: reasonCode),
    );
  }
}
