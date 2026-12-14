// lib/models/matchmaking/psychiatric_referral_model.dart

import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_simple_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/constants.dart';

part 'psychiatric_referral_model.g.dart';

@JsonSerializable()
class PsychiatricReferralModel extends Equatable {
  final int id;
  final int caseId;
  final UserSimpleModel? referredBy;
  final String psychiatristName;
  final String? psychiatristCenter;
  final String status;
  final String statusDisplay;
  final String? externalResultNote;
  final UserSimpleModel? resultRegisteredBy;
  final DateTime? resultRegisteredAt;
  final DateTime createdAt;

  const PsychiatricReferralModel({
    required this.id,
    required this.caseId,
    this.referredBy,
    required this.psychiatristName,
    this.psychiatristCenter,
    required this.status,
    required this.statusDisplay,
    this.externalResultNote,
    this.resultRegisteredBy,
    this.resultRegisteredAt,
    required this.createdAt,
  });

  String get psychiatricStatusLabel {
    return MatchmakingConstants.getPsychiatricStatusLabel(status);
  }

  factory PsychiatricReferralModel.fromJson(Map<String, dynamic> json) {
    final referredBy = json['referredBy'] ?? json['referred_by'];
    final resultRegisteredBy =
        json['resultRegisteredBy'] ?? json['result_registered_by'];
    final resultRegisteredAt =
        json['resultRegisteredAt'] ?? json['result_registered_at'];
    final createdAt = json['createdAt'] ?? json['created_at'];
    return PsychiatricReferralModel(
      id: json['id'] as int? ?? 0,
      caseId: (json['caseId'] ?? json['case_id'] ?? json['case']) as int? ?? 0,
      referredBy: referredBy != null
          ? UserSimpleModel.fromJson(referredBy as Map<String, dynamic>)
          : null,
      psychiatristName:
          (json['psychiatristName'] ?? json['psychiatrist_name']) as String? ??
              '',
      psychiatristCenter:
          (json['psychiatristCenter'] ?? json['psychiatrist_center'])
                  as String? ??
              null,
      status: json['status'] as String? ?? '',
      statusDisplay:
          (json['statusDisplay'] ?? json['status_display']) as String? ?? '',
      externalResultNote:
          (json['externalResultNote'] ?? json['external_result_note'])
              as String?,
      resultRegisteredBy: resultRegisteredBy != null
          ? UserSimpleModel.fromJson(
              resultRegisteredBy as Map<String, dynamic>,
            )
          : null,
      resultRegisteredAt: resultRegisteredAt != null
          ? DateTime.parse(resultRegisteredAt as String)
          : null,
      createdAt: createdAt != null
          ? DateTime.parse(createdAt as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => _$PsychiatricReferralModelToJson(this);

  @override
  List<Object?> get props => [id, caseId, status];

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';
  bool get isCompleted => isApproved || isRejected;

  bool get canRegisterResult {
    // فقط ارجاع‌دهنده یا مدیر می‌تواند نتیجه را ثبت کند
    return isPending;
  }
}
