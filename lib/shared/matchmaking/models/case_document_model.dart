// lib/models/matchmaking/case_document_model.dart

import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:smart_admin_app/shared/matchmaking/models/constants.dart';

part 'case_document_model.g.dart';

@JsonSerializable()
class CaseDocumentModel extends Equatable {
  final int id;
  final int caseId;
  final String source;
  final String sourceDisplay;
  final String audience;
  final String audienceDisplay;
  final String documentType;
  final String documentTypeDisplay;
  final String file;

  @JsonKey(name: 'file_url')
  final String? fileUrl;

  final String title;
  final String? description;

  @JsonKey(name: 'created_at')
  final DateTime createdAt;

  const CaseDocumentModel({
    required this.id,
    required this.caseId,
    required this.source,
    required this.sourceDisplay,
    required this.audience,
    required this.audienceDisplay,
    required this.documentType,
    required this.documentTypeDisplay,
    required this.file,
    this.fileUrl,
    required this.title,
    this.description,
    required this.createdAt,
  });

  // ✅ حذف const
  factory CaseDocumentModel.empty() {
    return CaseDocumentModel(
      id: 0,
      caseId: 0,
      source: '',
      sourceDisplay: '',
      audience: '',
      audienceDisplay: '',
      documentType: '',
      documentTypeDisplay: '',
      file: '',
      title: '',
      createdAt: DateTime.now(),
    );
  }

  String get documentTypeLabel {
    return MatchmakingConstants.getDocumentTypeLabel(documentType);
  }

  factory CaseDocumentModel.fromJson(Map<String, dynamic> json) {
    return CaseDocumentModel(
      id: json['id'] as int? ?? 0,
      caseId: (json['caseId'] ?? json['case_id'] ?? json['case']) as int? ?? 0,
      source: json['source'] as String? ?? '',
      sourceDisplay:
          (json['sourceDisplay'] ?? json['source_display']) as String? ?? '',
      audience: json['audience'] as String? ?? '',
      audienceDisplay:
          (json['audienceDisplay'] ?? json['audience_display']) as String? ??
              '',
      documentType:
          (json['documentType'] ?? json['document_type']) as String? ?? '',
      documentTypeDisplay:
          (json['documentTypeDisplay'] ?? json['document_type_display'])
                  as String? ??
              '',
      file: json['file'] as String? ?? '',
      fileUrl: (json['fileUrl'] ?? json['file_url']) as String?,
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      createdAt: (json['createdAt'] ?? json['created_at']) != null
          ? DateTime.parse((json['createdAt'] ?? json['created_at']) as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => _$CaseDocumentModelToJson(this);

  @override
  List<Object?> get props => [id, caseId, title];

  bool get isImage {
    final ext = file.split('.').last.toLowerCase();
    return ['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext);
  }

  bool get isPdf {
    final ext = file.split('.').last.toLowerCase();
    return ext == 'pdf';
  }

  String get fileExtension {
    return file.split('.').last.toLowerCase();
  }
}
