// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mediator_assessment_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MediatorAssessmentModel _$MediatorAssessmentModelFromJson(
  Map<String, dynamic> json,
) => MediatorAssessmentModel(
  id: (json['id'] as num).toInt(),
  userId: (json['userId'] as num).toInt(),
  user: json['user'] == null
      ? null
      : CustomerProfileModel.fromJson(json['user'] as Map<String, dynamic>),
  caseId: (json['caseId'] as num?)?.toInt(),
  caseData: json['caseData'] == null
      ? null
      : MatchmakingCaseModel.fromJson(json['caseData'] as Map<String, dynamic>),
  idVerification: json['idVerification'] as String?,
  personalInfoCheck: json['personalInfoCheck'] as String?,
  premarriageMaturities: (json['premarriageMaturities'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  needMoreChecks: (json['needMoreChecks'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  overallReport: json['overallReport'] as String?,
  note: json['note'] as String?,
  completedBy: json['completedBy'] == null
      ? null
      : UserSimpleModel.fromJson(json['completedBy'] as Map<String, dynamic>),
  createdAt: json['createdAt'] == null
      ? null
      : DateTime.parse(json['createdAt'] as String),
  updatedAt: json['updatedAt'] == null
      ? null
      : DateTime.parse(json['updatedAt'] as String),
);

Map<String, dynamic> _$MediatorAssessmentModelToJson(
  MediatorAssessmentModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'userId': instance.userId,
  'user': instance.user,
  'caseId': instance.caseId,
  'caseData': instance.caseData,
  'idVerification': instance.idVerification,
  'personalInfoCheck': instance.personalInfoCheck,
  'premarriageMaturities': instance.premarriageMaturities,
  'needMoreChecks': instance.needMoreChecks,
  'overallReport': instance.overallReport,
  'note': instance.note,
  'completedBy': instance.completedBy,
  'createdAt': instance.createdAt?.toIso8601String(),
  'updatedAt': instance.updatedAt?.toIso8601String(),
};
