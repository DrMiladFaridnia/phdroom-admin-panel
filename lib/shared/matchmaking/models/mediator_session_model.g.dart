// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mediator_session_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MediatorSessionModel _$MediatorSessionModelFromJson(
  Map<String, dynamic> json,
) => MediatorSessionModel(
  id: (json['id'] as num).toInt(),
  caseId: (json['case'] as num).toInt(),
  heldBy: json['held_by'] == null
      ? null
      : UserSimpleModel.fromJson(json['held_by'] as Map<String, dynamic>),
  scheduledAt: DateTime.parse(json['scheduled_at'] as String),
  heldAt: json['held_at'] == null
      ? null
      : DateTime.parse(json['held_at'] as String),
  status: json['status'] as String,
  statusDisplay: json['status_display'] as String,
  hasAssessment: json['has_assessment'] as bool? ?? false,
  createdAt: DateTime.parse(json['created_at'] as String),
  updatedAt: DateTime.parse(json['updated_at'] as String),
);

Map<String, dynamic> _$MediatorSessionModelToJson(
  MediatorSessionModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'case': instance.caseId,
  'held_by': instance.heldBy,
  'scheduled_at': instance.scheduledAt.toIso8601String(),
  'held_at': instance.heldAt?.toIso8601String(),
  'status': instance.status,
  'status_display': instance.statusDisplay,
  'has_assessment': instance.hasAssessment,
  'created_at': instance.createdAt.toIso8601String(),
  'updated_at': instance.updatedAt.toIso8601String(),
};
