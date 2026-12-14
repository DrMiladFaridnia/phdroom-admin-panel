// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'counselor_assessment_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CounselorAssessmentModel _$CounselorAssessmentModelFromJson(
  Map<String, dynamic> json,
) => CounselorAssessmentModel(
  id: (json['id'] as num).toInt(),
  userId: (json['userId'] as num).toInt(),
  user: json['user'] == null
      ? null
      : CustomerProfileModel.fromJson(json['user'] as Map<String, dynamic>),
  caseId: (json['caseId'] as num?)?.toInt(),
  caseData: json['caseData'] == null
      ? null
      : MatchmakingCaseModel.fromJson(json['caseData'] as Map<String, dynamic>),
  specialistHistory: json['specialistHistory'] as String?,
  personalityDisorders: (json['personalityDisorders'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  anxietyDisorders: (json['anxietyDisorders'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  moodDisorders: (json['moodDisorders'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  psychosisDisorders: (json['psychosisDisorders'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  perfectionism: json['perfectionism'] as String?,
  identityFormation: json['identityFormation'] as String?,
  intellectualMaturity: json['intellectualMaturity'] as String?,
  socialMaturity: json['socialMaturity'] as String?,
  independentPersonality: json['independentPersonality'] as String?,
  angerIntensity: json['angerIntensity'] as String?,
  responsibility: json['responsibility'] as String?,
  sexualNeedLevel: json['sexualNeedLevel'] as String?,
  otherTraits: json['otherTraits'] as String?,
  otherTraitsDetail: json['otherTraitsDetail'] as String?,
  behavioralRisks: (json['behavioralRisks'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  attachmentStyle: json['attachmentStyle'] as String?,
  communicationSkill: json['communicationSkill'] as String?,
  conflictResolution: json['conflictResolution'] as String?,
  flexibility: json['flexibility'] as String?,
  emotionManagement: json['emotionManagement'] as String?,
  decisionMakingLevel: json['decisionMakingLevel'] as String?,
  futureChallenges: (json['futureChallenges'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  applicantStatus: json['applicantStatus'] as String?,
  requiredWorkshops: (json['requiredWorkshops'] as List<dynamic>?)
      ?.map((e) => Map<String, String>.from(e as Map))
      .toList(),
  counselorNotes: json['counselorNotes'] as String?,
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

Map<String, dynamic> _$CounselorAssessmentModelToJson(
  CounselorAssessmentModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'userId': instance.userId,
  'user': instance.user,
  'caseId': instance.caseId,
  'caseData': instance.caseData,
  'specialistHistory': instance.specialistHistory,
  'personalityDisorders': instance.personalityDisorders,
  'anxietyDisorders': instance.anxietyDisorders,
  'moodDisorders': instance.moodDisorders,
  'psychosisDisorders': instance.psychosisDisorders,
  'perfectionism': instance.perfectionism,
  'identityFormation': instance.identityFormation,
  'intellectualMaturity': instance.intellectualMaturity,
  'socialMaturity': instance.socialMaturity,
  'independentPersonality': instance.independentPersonality,
  'angerIntensity': instance.angerIntensity,
  'responsibility': instance.responsibility,
  'sexualNeedLevel': instance.sexualNeedLevel,
  'otherTraits': instance.otherTraits,
  'otherTraitsDetail': instance.otherTraitsDetail,
  'behavioralRisks': instance.behavioralRisks,
  'attachmentStyle': instance.attachmentStyle,
  'communicationSkill': instance.communicationSkill,
  'conflictResolution': instance.conflictResolution,
  'flexibility': instance.flexibility,
  'emotionManagement': instance.emotionManagement,
  'decisionMakingLevel': instance.decisionMakingLevel,
  'futureChallenges': instance.futureChallenges,
  'applicantStatus': instance.applicantStatus,
  'requiredWorkshops': instance.requiredWorkshops,
  'counselorNotes': instance.counselorNotes,
  'note': instance.note,
  'completedBy': instance.completedBy,
  'createdAt': instance.createdAt?.toIso8601String(),
  'updatedAt': instance.updatedAt?.toIso8601String(),
};
