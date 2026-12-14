// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'matchmaking_case_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MatchmakingCaseModel _$MatchmakingCaseModelFromJson(
  Map<String, dynamic> json,
) => MatchmakingCaseModel(
  id: (json['id'] as num).toInt(),
  caseNumber: json['caseNumber'] as String,
  status: json['status'] as String,
  statusDisplay: json['statusDisplay'] as String,
  currentStep: json['currentStep'] as String,
  currentStepLabel: json['currentStepLabel'] as String,
  currentStepChangedAt: DateTime.parse(json['currentStepChangedAt'] as String),
  isActive: json['isActive'] as bool,
  startedAt: DateTime.parse(json['startedAt'] as String),
  closedAt: json['closedAt'] == null
      ? null
      : DateTime.parse(json['closedAt'] as String),
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
  customer: json['customer'] == null
      ? null
      : CustomerProfileModel.fromJson(json['customer'] as Map<String, dynamic>),
  assignedMediator: json['assignedMediator'] == null
      ? null
      : UserSimpleModel.fromJson(
          json['assignedMediator'] as Map<String, dynamic>,
        ),
  assignedCounselor: json['assignedCounselor'] == null
      ? null
      : UserSimpleModel.fromJson(
          json['assignedCounselor'] as Map<String, dynamic>,
        ),
  assignedClinical: json['assignedClinical'] == null
      ? null
      : UserSimpleModel.fromJson(
          json['assignedClinical'] as Map<String, dynamic>,
        ),
);

Map<String, dynamic> _$MatchmakingCaseModelToJson(
  MatchmakingCaseModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'caseNumber': instance.caseNumber,
  'status': instance.status,
  'statusDisplay': instance.statusDisplay,
  'currentStep': instance.currentStep,
  'currentStepLabel': instance.currentStepLabel,
  'currentStepChangedAt': instance.currentStepChangedAt.toIso8601String(),
  'isActive': instance.isActive,
  'startedAt': instance.startedAt.toIso8601String(),
  'closedAt': instance.closedAt?.toIso8601String(),
  'createdAt': instance.createdAt.toIso8601String(),
  'updatedAt': instance.updatedAt.toIso8601String(),
  'customer': instance.customer,
  'assignedMediator': instance.assignedMediator,
  'assignedCounselor': instance.assignedCounselor,
  'assignedClinical': instance.assignedClinical,
};
