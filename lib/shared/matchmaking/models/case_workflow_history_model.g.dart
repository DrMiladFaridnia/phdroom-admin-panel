// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'case_workflow_history_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CaseWorkflowHistoryModel _$CaseWorkflowHistoryModelFromJson(
  Map<String, dynamic> json,
) => CaseWorkflowHistoryModel(
  id: (json['id'] as num).toInt(),
  caseId: (json['caseId'] as num).toInt(),
  fromStep: json['fromStep'] as String,
  fromStepLabel: json['fromStepLabel'] as String,
  toStep: json['toStep'] as String,
  toStepLabel: json['toStepLabel'] as String,
  changedBy: json['changedBy'] == null
      ? null
      : UserSimpleModel.fromJson(json['changedBy'] as Map<String, dynamic>),
  changedAt: DateTime.parse(json['changedAt'] as String),
  note: json['note'] as String?,
  metadata: json['metadata'] as Map<String, dynamic>?,
);

Map<String, dynamic> _$CaseWorkflowHistoryModelToJson(
  CaseWorkflowHistoryModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'caseId': instance.caseId,
  'fromStep': instance.fromStep,
  'fromStepLabel': instance.fromStepLabel,
  'toStep': instance.toStep,
  'toStepLabel': instance.toStepLabel,
  'changedBy': instance.changedBy,
  'changedAt': instance.changedAt.toIso8601String(),
  'note': instance.note,
  'metadata': instance.metadata,
};
