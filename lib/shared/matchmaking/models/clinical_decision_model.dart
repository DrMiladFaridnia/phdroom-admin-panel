// lib/models/matchmaking/clinical_decision_model.dart

import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_simple_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/constants.dart';

part 'clinical_decision_model.g.dart';

@JsonSerializable()
class ClinicalDecisionModel extends Equatable {
  final int id;
  final int caseId;
  final UserSimpleModel? decidedBy;
  final String decision;
  final String decisionDisplay;
  final String? note;
  final DateTime decidedAt;

  const ClinicalDecisionModel({
    required this.id,
    required this.caseId,
    this.decidedBy,
    required this.decision,
    required this.decisionDisplay,
    this.note,
    required this.decidedAt,
  });

  String get decisionLabel {
    return MatchmakingConstants.getDecisionLabel(decision);
  }

  factory ClinicalDecisionModel.fromJson(Map<String, dynamic> json) {
    final decidedBy = json['decidedBy'] ?? json['decided_by'];
    final decidedAt = json['decidedAt'] ?? json['decided_at'];
    return ClinicalDecisionModel(
      id: json['id'] as int? ?? 0,
      caseId: (json['caseId'] ?? json['case_id'] ?? json['case']) as int? ?? 0,
      decidedBy: decidedBy != null
          ? UserSimpleModel.fromJson(decidedBy as Map<String, dynamic>)
          : null,
      decision: json['decision'] as String? ?? '',
      decisionDisplay:
          (json['decisionDisplay'] ?? json['decision_display']) as String? ??
              '',
      note: json['note'] as String?,
      decidedAt: decidedAt != null
          ? DateTime.parse(decidedAt as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => _$ClinicalDecisionModelToJson(this);

  @override
  List<Object?> get props => [id, caseId, decision];

  bool get isApproved => decision == 'approved';
  bool get isRejected => decision == 'rejected';
}
