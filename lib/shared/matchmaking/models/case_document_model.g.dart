// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'case_document_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CaseDocumentModel _$CaseDocumentModelFromJson(Map<String, dynamic> json) =>
    CaseDocumentModel(
      id: (json['id'] as num).toInt(),
      caseId: (json['caseId'] as num).toInt(),
      source: json['source'] as String,
      sourceDisplay: json['sourceDisplay'] as String,
      audience: json['audience'] as String,
      audienceDisplay: json['audienceDisplay'] as String,
      documentType: json['documentType'] as String,
      documentTypeDisplay: json['documentTypeDisplay'] as String,
      file: json['file'] as String,
      fileUrl: json['file_url'] as String?,
      title: json['title'] as String,
      description: json['description'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );

Map<String, dynamic> _$CaseDocumentModelToJson(CaseDocumentModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'caseId': instance.caseId,
      'source': instance.source,
      'sourceDisplay': instance.sourceDisplay,
      'audience': instance.audience,
      'audienceDisplay': instance.audienceDisplay,
      'documentType': instance.documentType,
      'documentTypeDisplay': instance.documentTypeDisplay,
      'file': instance.file,
      'file_url': instance.fileUrl,
      'title': instance.title,
      'description': instance.description,
      'created_at': instance.createdAt.toIso8601String(),
    };
