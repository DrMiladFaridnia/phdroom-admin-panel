class ClinicalNoteData {
  const ClinicalNoteData({
    required this.id,
    required this.clinicalCaseId,
    required this.authorId,
    required this.body,
    required this.noteType,
    required this.status,
    this.title = '',
    this.confidential = false,
    this.serviceSessionId,
    this.finalizedAt,
    this.parentNoteId,
    required this.centerId,
    required this.regionId,
    this.createdAt,
    this.authorName = '',
    this.noteTypeLabel = '',
    this.statusLabel = '',
  });

  final int id;
  final int clinicalCaseId;
  final int authorId;
  final String title;
  final String body;
  final String noteType;
  final String status;
  final bool confidential;
  final int? serviceSessionId;
  final String authorName;
  final String noteTypeLabel;
  final String statusLabel;
  final String? finalizedAt;
  final int? parentNoteId;
  final int centerId;
  final int regionId;
  final String? createdAt;

  bool get isDraft => status == "draft";
  bool get isFinalized => status == "finalized";
  bool get isAddendum => status == "addendum";
  bool get isLocked => isFinalized || isAddendum;

  factory ClinicalNoteData.fromJson(Map<String, dynamic> json) {
    return ClinicalNoteData(
      id: (json["id"] as num?)?.toInt() ?? 0,
      clinicalCaseId: (json["clinical_case"] as num?)?.toInt() ?? 0,
      authorId: (json["author"] as num?)?.toInt() ?? 0,
      title: (json["title"] as String?) ?? "",
      body: (json["body"] as String?) ?? "",
      noteType: (json["note_type"] as String?) ?? "general",
      status: (json["status"] as String?) ?? "draft",
      confidential: json["confidential"] == true,
      serviceSessionId: (json["service_session_id"] as num?)?.toInt(),
      finalizedAt: json["finalized_at"]?.toString(),
      parentNoteId: (json["parent_note"] as num?)?.toInt(),
      centerId: (json["center_id"] as num?)?.toInt() ?? -1,
      regionId: (json["region_id"] as num?)?.toInt() ?? -1,
      createdAt: json["created_at"]?.toString(),
      authorName: (json["author_name"] as String?) ?? "",
      noteTypeLabel: (json["note_type_label"] as String?) ?? "",
      statusLabel: (json["status_label"] as String?) ?? "",
    );
  }
}

class ClinicalCaseDocumentData {
  const ClinicalCaseDocumentData({
    required this.id,
    required this.clinicalCaseId,
    required this.title,
    required this.contentType,
    required this.sizeBytes,
    this.uploadedById,
    required this.centerId,
    required this.regionId,
    this.createdAt,
    this.uploadedByName = '',
    this.contentTypeLabel = '',
    this.category = 'other',
    this.categoryLabel = '',
    this.description = '',
  });

  final int id;
  final int clinicalCaseId;
  final String title;
  final String category;
  final String categoryLabel;
  final String description;
  final String contentType;
  final int sizeBytes;
  final int? uploadedById;
  final String uploadedByName;
  final String contentTypeLabel;
  final int centerId;
  final int regionId;
  final String? createdAt;

  factory ClinicalCaseDocumentData.fromJson(Map<String, dynamic> json) {
    return ClinicalCaseDocumentData(
      id: (json["id"] as num?)?.toInt() ?? 0,
      clinicalCaseId: (json["clinical_case"] as num?)?.toInt() ?? 0,
      title: (json["title"] as String?) ?? "",
      category: (json["category"] as String?) ?? "other",
      categoryLabel: (json["category_label"] as String?) ?? "",
      description: (json["description"] as String?) ?? "",
      contentType: (json["content_type"] as String?) ?? "",
      sizeBytes: (json["size_bytes"] as num?)?.toInt() ?? 0,
      uploadedById: (json["uploaded_by"] as num?)?.toInt(),
      uploadedByName: (json["uploaded_by_name"] as String?) ?? "",
      contentTypeLabel: (json["content_type_label"] as String?) ?? "",
      centerId: (json["center_id"] as num?)?.toInt() ?? -1,
      regionId: (json["region_id"] as num?)?.toInt() ?? -1,
      createdAt: json["created_at"]?.toString(),
    );
  }
}
