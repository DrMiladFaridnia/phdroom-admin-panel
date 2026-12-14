// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'psychiatric_referral_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PsychiatricReferralModel _$PsychiatricReferralModelFromJson(
  Map<String, dynamic> json,
) => PsychiatricReferralModel(
  id: (json['id'] as num).toInt(),
  caseId: (json['caseId'] as num).toInt(),
  referredBy: json['referredBy'] == null
      ? null
      : UserSimpleModel.fromJson(json['referredBy'] as Map<String, dynamic>),
  psychiatristName: json['psychiatristName'] as String,
  psychiatristCenter: json['psychiatristCenter'] as String?,
  status: json['status'] as String,
  statusDisplay: json['statusDisplay'] as String,
  externalResultNote: json['externalResultNote'] as String?,
  resultRegisteredBy: json['resultRegisteredBy'] == null
      ? null
      : UserSimpleModel.fromJson(
          json['resultRegisteredBy'] as Map<String, dynamic>,
        ),
  resultRegisteredAt: json['resultRegisteredAt'] == null
      ? null
      : DateTime.parse(json['resultRegisteredAt'] as String),
  createdAt: DateTime.parse(json['createdAt'] as String),
);

Map<String, dynamic> _$PsychiatricReferralModelToJson(
  PsychiatricReferralModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'caseId': instance.caseId,
  'referredBy': instance.referredBy,
  'psychiatristName': instance.psychiatristName,
  'psychiatristCenter': instance.psychiatristCenter,
  'status': instance.status,
  'statusDisplay': instance.statusDisplay,
  'externalResultNote': instance.externalResultNote,
  'resultRegisteredBy': instance.resultRegisteredBy,
  'resultRegisteredAt': instance.resultRegisteredAt?.toIso8601String(),
  'createdAt': instance.createdAt.toIso8601String(),
};
