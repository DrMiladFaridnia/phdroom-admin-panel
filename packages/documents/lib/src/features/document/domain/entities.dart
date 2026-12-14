class DocumentData {
  const DocumentData({
    required this.id,
    required this.title,
    required this.contentType,
    required this.sizeBytes,
    required this.checksum,
    required this.dataClass,
    required this.entityType,
    required this.entityId,
    required this.currentVersion,
    required this.centerId,
    required this.regionId,
  });

  final int id;
  final String title;
  final String contentType;
  final int sizeBytes;
  final String checksum;
  final String dataClass;
  final String? entityType;
  final String? entityId;
  final int currentVersion;
  final int centerId;
  final int regionId;

  factory DocumentData.fromJson(Map<String, dynamic> json) {
    return DocumentData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: (json['title'] as String?) ?? '',
      contentType: (json['content_type'] as String?) ?? '',
      sizeBytes: (json['size_bytes'] as num?)?.toInt() ?? 0,
      checksum: (json['checksum'] as String?) ?? '',
      dataClass: (json['data_class'] as String?) ?? 'admin',
      entityType: json['entity_type'] as String?,
      entityId: json['entity_id']?.toString(),
      currentVersion: (json['current_version'] as num?)?.toInt() ?? 1,
      centerId: (json['center_id'] as num?)?.toInt() ?? 0,
      regionId: (json['region_id'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content_type': contentType,
        'size_bytes': sizeBytes,
        'checksum': checksum,
        'data_class': dataClass,
        'entity_type': entityType,
        'entity_id': entityId,
        'current_version': currentVersion,
        'center_id': centerId,
        'region_id': regionId,
      };
}

class DownloadGrantData {
  const DownloadGrantData({
    required this.url,
    required this.token,
    required this.expiresAt,
    required this.ttlSeconds,
  });

  final String url;
  final String token;
  final String expiresAt;
  final int ttlSeconds;

  factory DownloadGrantData.fromJson(Map<String, dynamic> json) {
    return DownloadGrantData(
      url: (json['url'] as String?) ?? '',
      token: (json['token'] as String?) ?? '',
      expiresAt: (json['expires_at'] as String?) ?? '',
      ttlSeconds: (json['ttl_seconds'] as num?)?.toInt() ?? 0,
    );
  }
}

class DocumentVersionData {
  const DocumentVersionData({
    required this.id,
    required this.versionNumber,
    required this.checksum,
    required this.contentType,
    required this.sizeBytes,
    required this.createdAt,
  });

  final int id;
  final int versionNumber;
  final String checksum;
  final String contentType;
  final int sizeBytes;
  final String createdAt;

  factory DocumentVersionData.fromJson(Map<String, dynamic> json) {
    return DocumentVersionData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      versionNumber: (json['version_number'] as num?)?.toInt() ?? 0,
      checksum: (json['checksum'] as String?) ?? '',
      contentType: (json['content_type'] as String?) ?? '',
      sizeBytes: (json['size_bytes'] as num?)?.toInt() ?? 0,
      createdAt: (json['created_at'] as String?) ?? '',
    );
  }
}

/// GW3-03 · U-07 dry-run / commit result for excel bank import.
class BankImportBatchData {
  const BankImportBatchData({
    required this.id,
    required this.bankKind,
    required this.status,
    required this.rowCount,
    required this.errorCount,
    required this.appliedCount,
    required this.replacesLegacySync,
    required this.catalogNote,
    required this.rowErrors,
  });

  final int id;
  final String bankKind;
  final String status;
  final int rowCount;
  final int errorCount;
  final int appliedCount;
  final bool replacesLegacySync;
  final String catalogNote;
  final List<BankImportRowError> rowErrors;

  factory BankImportBatchData.fromJson(Map<String, dynamic> json) {
    final errors = <BankImportRowError>[];
    final raw = json['row_errors'];
    if (raw is List) {
      for (final e in raw) {
        if (e is Map) {
          errors.add(
            BankImportRowError.fromJson(Map<String, dynamic>.from(e)),
          );
        }
      }
    }
    return BankImportBatchData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      bankKind: (json['bank_kind'] as String?) ?? '',
      status: (json['status'] as String?) ?? '',
      rowCount: (json['row_count'] as num?)?.toInt() ?? 0,
      errorCount: (json['error_count'] as num?)?.toInt() ?? 0,
      appliedCount: (json['applied_count'] as num?)?.toInt() ?? 0,
      replacesLegacySync: json['replaces_legacy_sync'] == true,
      catalogNote: (json['catalog_note'] as String?) ?? '',
      rowErrors: errors,
    );
  }
}

class BankImportRowError {
  const BankImportRowError({
    required this.rowNumber,
    required this.errorMessage,
  });

  final int rowNumber;
  final String errorMessage;

  factory BankImportRowError.fromJson(Map<String, dynamic> json) {
    return BankImportRowError(
      rowNumber: (json['row_number'] as num?)?.toInt() ?? 0,
      errorMessage: (json['error_message'] as String?) ?? '',
    );
  }
}
