// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'clinical_decision_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ClinicalDecisionModel _$ClinicalDecisionModelFromJson(
  Map<String, dynamic> json,
) => ClinicalDecisionModel(
  id: (json['id'] as num).toInt(),
  caseId: (json['caseId'] as num).toInt(),
  decidedBy: json['decidedBy'] == null
      ? null
      : UserSimpleModel.fromJson(json['decidedBy'] as Map<String, dynamic>),
  decision: json['decision'] as String,
  decisionDisplay: json['decisionDisplay'] as String,
  note: json['note'] as String?,
  decidedAt: DateTime.parse(json['decidedAt'] as String),
);

Map<String, dynamic> _$ClinicalDecisionModelToJson(
  ClinicalDecisionModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'caseId': instance.caseId,
  'decidedBy': instance.decidedBy,
  'decision': instance.decision,
  'decisionDisplay': instance.decisionDisplay,
  'note': instance.note,
  'decidedAt': instance.decidedAt.toIso8601String(),
};
