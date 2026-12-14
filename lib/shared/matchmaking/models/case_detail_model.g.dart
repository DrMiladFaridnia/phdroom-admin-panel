// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'case_detail_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CaseDetailModel _$CaseDetailModelFromJson(
  Map<String, dynamic> json,
) => CaseDetailModel(
  caseData: MatchmakingCaseModel.fromJson(
    json['caseData'] as Map<String, dynamic>,
  ),
  statusHistory: (json['statusHistory'] as List<dynamic>?)
      ?.map((e) => CaseStatusHistoryModel.fromJson(e as Map<String, dynamic>))
      .toList(),
  assignmentHistory: (json['assignmentHistory'] as List<dynamic>?)
      ?.map((e) => AssignmentHistoryModel.fromJson(e as Map<String, dynamic>))
      .toList(),
  workflowHistory: (json['workflowHistory'] as List<dynamic>?)
      ?.map((e) => CaseWorkflowHistoryModel.fromJson(e as Map<String, dynamic>))
      .toList(),
  mediatorSession: json['mediatorSession'] == null
      ? null
      : MediatorSessionModel.fromJson(
          json['mediatorSession'] as Map<String, dynamic>,
        ),
  counselorSession: json['counselorSession'] == null
      ? null
      : CounselorSessionModel.fromJson(
          json['counselorSession'] as Map<String, dynamic>,
        ),
  clinicalDecision: json['clinicalDecision'] == null
      ? null
      : ClinicalDecisionModel.fromJson(
          json['clinicalDecision'] as Map<String, dynamic>,
        ),
  psychiatricReferrals: (json['psychiatricReferrals'] as List<dynamic>?)
      ?.map((e) => PsychiatricReferralModel.fromJson(e as Map<String, dynamic>))
      .toList(),
  documents: (json['documents'] as List<dynamic>?)
      ?.map((e) => CaseDocumentModel.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$CaseDetailModelToJson(CaseDetailModel instance) =>
    <String, dynamic>{
      'caseData': instance.caseData,
      'statusHistory': instance.statusHistory,
      'assignmentHistory': instance.assignmentHistory,
      'workflowHistory': instance.workflowHistory,
      'mediatorSession': instance.mediatorSession,
      'counselorSession': instance.counselorSession,
      'clinicalDecision': instance.clinicalDecision,
      'psychiatricReferrals': instance.psychiatricReferrals,
      'documents': instance.documents,
    };
