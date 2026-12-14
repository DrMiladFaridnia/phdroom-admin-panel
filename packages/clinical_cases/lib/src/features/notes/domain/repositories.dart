import "entities.dart";

abstract class ClinicalNotesRepository {
  Future<List<ClinicalNoteData>> listNotes(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  });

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
  });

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
  });

  Future<ClinicalNoteData> finalizeNote(
    int caseId,
    int noteId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  });

  Future<ClinicalNoteData> addAddendum(
    int caseId,
    int noteId, {
    required String body,
    required int centerId,
    required int regionId,
    String? reasonCode,
  });

  Future<List<ClinicalCaseDocumentData>> listDocuments(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  });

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
  });

  Future<List<int>> downloadDocument(
    int caseId,
    int docId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
    bool preview = false,
  });

  Future<void> deleteDocument(
    int caseId,
    int docId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  });
}
