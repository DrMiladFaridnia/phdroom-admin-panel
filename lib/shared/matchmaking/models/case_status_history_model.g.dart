// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'case_status_history_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CaseStatusHistoryModel _$CaseStatusHistoryModelFromJson(
  Map<String, dynamic> json,
) => CaseStatusHistoryModel(
  id: (json['id'] as num).toInt(),
  caseId: (json['caseId'] as num).toInt(),
  oldStatus: json['oldStatus'] as String,
  newStatus: json['newStatus'] as String,
  changedBy: json['changedBy'] == null
      ? null
      : UserSimpleModel.fromJson(json['changedBy'] as Map<String, dynamic>),
  changedByName: json['changedByName'] as String?,
  note: json['note'] as String?,
  createdAt: DateTime.parse(json['createdAt'] as String),
);

Map<String, dynamic> _$CaseStatusHistoryModelToJson(
  CaseStatusHistoryModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'caseId': instance.caseId,
  'oldStatus': instance.oldStatus,
  'newStatus': instance.newStatus,
  'changedBy': instance.changedBy,
  'changedByName': instance.changedByName,
  'note': instance.note,
  'createdAt': instance.createdAt.toIso8601String(),
};
