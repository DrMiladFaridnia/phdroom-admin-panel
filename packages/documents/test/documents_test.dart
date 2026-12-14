import 'package:documents/documents.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeRepo implements DocumentsRepository {
  @override
  Future<List<DocumentData>> listDocuments({
    required int centerId,
    required int regionId,
    String? entityType,
    String? entityId,
    String? dataClass,
  }) async =>
      [
        DocumentData.fromJson({
          'id': 1,
          'title': 'گزارش',
          'content_type': 'application/pdf',
          'size_bytes': 12,
          'checksum': 'abc',
          'data_class': 'admin',
          'entity_type': entityType,
          'entity_id': entityId,
          'current_version': 1,
          'center_id': centerId,
          'region_id': regionId,
        }),
      ];

  @override
  Future<DocumentData> getDocument(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      (await listDocuments(centerId: centerId, regionId: regionId)).single;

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
  }) async =>
      DocumentData.fromJson({
        'id': 2,
        'title': title,
        'content_type': contentType,
        'size_bytes': bytes.length,
        'checksum': 'x',
        'data_class': dataClass,
        'entity_type': entityType,
        'entity_id': entityId,
        'current_version': 1,
        'center_id': centerId,
        'region_id': regionId,
      });

  @override
  Future<DownloadGrantData> issueDownload(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      DownloadGrantData.fromJson({
        'url': '/api/v1/documents/serve/t/',
        'token': 't',
        'expires_at': '2099-01-01T00:00:00Z',
        'ttl_seconds': 120,
      });

  @override
  Future<List<DocumentVersionData>> listVersions(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      [
        DocumentVersionData.fromJson({
          'id': 1,
          'version_number': 1,
          'checksum': 'abc',
          'content_type': 'application/pdf',
          'size_bytes': 12,
          'created_at': '2026-01-01T00:00:00Z',
        }),
      ];

  @override
  Future<BankImportBatchData> dryRunBankImport({
    required int centerId,
    required int regionId,
    required String bankKind,
    required List<int> bytes,
    required String filename,
  }) async =>
      BankImportBatchData.fromJson({
        'id': 9,
        'bank_kind': bankKind,
        'status': 'validated',
        'row_count': 0,
        'error_count': 0,
        'applied_count': 0,
        'replaces_legacy_sync': true,
        'catalog_note': 'جایگزین اتصال سامانه قدیم',
        'row_errors': const [],
      });

  @override
  Future<BankImportBatchData> commitBankImport(
    int batchId, {
    required int centerId,
    required int regionId,
  }) async =>
      BankImportBatchData.fromJson({
        'id': batchId,
        'bank_kind': 'student',
        'status': 'committed',
        'row_count': 0,
        'error_count': 0,
        'applied_count': 0,
        'replaces_legacy_sync': true,
        'catalog_note': 'جایگزین اتصال سامانه قدیم',
        'row_errors': const [],
      });
}

void main() {
  test('fake repository lists documents for center', () async {
    final repo = _FakeRepo();
    final rows = await repo.listDocuments(centerId: 5, regionId: 1);
    expect(rows.single.title, 'گزارش');
    expect(rows.single.centerId, 5);
  });

  test('DocumentData.toJson keeps data_class', () {
    final d = DocumentData.fromJson({
      'id': 1,
      'title': 'a',
      'content_type': 'image/png',
      'size_bytes': 3,
      'checksum': 'c',
      'data_class': 'clinical',
      'current_version': 2,
      'center_id': 1,
      'region_id': 1,
    });
    expect(d.toJson()['data_class'], 'clinical');
    expect(d.toJson()['current_version'], 2);
  });

  test('issueDownload returns grant url', () async {
    final grant = await _FakeRepo().issueDownload(1, centerId: 1, regionId: 1);
    expect(grant.url, contains('/serve/'));
    expect(grant.ttlSeconds, 120);
  });
}
