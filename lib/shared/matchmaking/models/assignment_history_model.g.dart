// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'assignment_history_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AssignmentHistoryModel _$AssignmentHistoryModelFromJson(
  Map<String, dynamic> json,
) => AssignmentHistoryModel(
  id: (json['id'] as num).toInt(),
  caseId: (json['caseId'] as num).toInt(),
  assignmentType: json['assignmentType'] as String,
  assignmentTypeDisplay: json['assignmentTypeDisplay'] as String,
  oldUser: json['oldUser'] == null
      ? null
      : UserSimpleModel.fromJson(json['oldUser'] as Map<String, dynamic>),
  oldUserName: json['oldUserName'] as String?,
  newUser: json['newUser'] == null
      ? null
      : UserSimpleModel.fromJson(json['newUser'] as Map<String, dynamic>),
  newUserName: json['newUserName'] as String?,
  changedBy: json['changedBy'] == null
      ? null
      : UserSimpleModel.fromJson(json['changedBy'] as Map<String, dynamic>),
  changedByName: json['changedByName'] as String?,
  note: json['note'] as String?,
  createdAt: DateTime.parse(json['createdAt'] as String),
);

Map<String, dynamic> _$AssignmentHistoryModelToJson(
  AssignmentHistoryModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'caseId': instance.caseId,
  'assignmentType': instance.assignmentType,
  'assignmentTypeDisplay': instance.assignmentTypeDisplay,
  'oldUser': instance.oldUser,
  'oldUserName': instance.oldUserName,
  'newUser': instance.newUser,
  'newUserName': instance.newUserName,
  'changedBy': instance.changedBy,
  'changedByName': instance.changedByName,
  'note': instance.note,
  'createdAt': instance.createdAt.toIso8601String(),
};
