// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'counselor_session_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CounselorSessionModel _$CounselorSessionModelFromJson(
  Map<String, dynamic> json,
) => CounselorSessionModel(
  id: (json['id'] as num).toInt(),
  caseId: (json['caseId'] as num).toInt(),
  heldBy: json['heldBy'] == null
      ? null
      : UserSimpleModel.fromJson(json['heldBy'] as Map<String, dynamic>),
  scheduledAt: DateTime.parse(json['scheduledAt'] as String),
  heldAt: json['heldAt'] == null
      ? null
      : DateTime.parse(json['heldAt'] as String),
  status: json['status'] as String,
  statusDisplay: json['statusDisplay'] as String,
  hasAssessment: json['hasAssessment'] as bool? ?? false,
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
);

Map<String, dynamic> _$CounselorSessionModelToJson(
  CounselorSessionModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'caseId': instance.caseId,
  'heldBy': instance.heldBy,
  'scheduledAt': instance.scheduledAt.toIso8601String(),
  'heldAt': instance.heldAt?.toIso8601String(),
  'status': instance.status,
  'statusDisplay': instance.statusDisplay,
  'hasAssessment': instance.hasAssessment,
  'createdAt': instance.createdAt.toIso8601String(),
  'updatedAt': instance.updatedAt.toIso8601String(),
};
