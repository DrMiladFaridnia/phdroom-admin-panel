import 'entities.dart';

abstract class DocumentsRepository {
  Future<List<DocumentData>> listDocuments({
    required int centerId,
    required int regionId,
    String? entityType,
    String? entityId,
    String? dataClass,
  });

  Future<DocumentData> getDocument(
    int id, {
    required int centerId,
    required int regionId,
  });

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
  });

  Future<DownloadGrantData> issueDownload(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<List<DocumentVersionData>> listVersions(
    int id, {
    required int centerId,
    required int regionId,
  });

  /// GW3-03 · U-07 dry-run upload (no domain bank writes).
  Future<BankImportBatchData> dryRunBankImport({
    required int centerId,
    required int regionId,
    required String bankKind,
    required List<int> bytes,
    required String filename,
  });

  /// GW3-03 · U-07 atomic commit after successful dry-run.
  Future<BankImportBatchData> commitBankImport(
    int batchId, {
    required int centerId,
    required int regionId,
  });
}
