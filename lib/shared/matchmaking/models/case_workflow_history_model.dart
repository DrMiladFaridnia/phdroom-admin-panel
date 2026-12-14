// lib/models/matchmaking/case_workflow_history_model.dart

import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_simple_model.dart';

part 'case_workflow_history_model.g.dart';

@JsonSerializable()
class CaseWorkflowHistoryModel extends Equatable {
  final int id;
  final int caseId;
  final String fromStep;
  final String fromStepLabel;
  final String toStep;
  final String toStepLabel;
  final UserSimpleModel? changedBy;
  final DateTime changedAt;
  final String? note;
  final Map<String, dynamic>? metadata;

  const CaseWorkflowHistoryModel({
    required this.id,
    required this.caseId,
    required this.fromStep,
    required this.fromStepLabel,
    required this.toStep,
    required this.toStepLabel,
    this.changedBy,
    required this.changedAt,
    this.note,
    this.metadata,
  });

  // ✅ حذف const
  factory CaseWorkflowHistoryModel.empty() {
    return CaseWorkflowHistoryModel(
      id: 0,
      caseId: 0,
      fromStep: '',
      fromStepLabel: '',
      toStep: '',
      toStepLabel: '',
      changedAt: DateTime.now(),
    );
  }

  factory CaseWorkflowHistoryModel.fromJson(Map<String, dynamic> json) {
    final changedBy = json['changedBy'] ?? json['changed_by'];
    final changedAt = json['changedAt'] ?? json['changed_at'];
    return CaseWorkflowHistoryModel(
      id: json['id'] as int? ?? 0,
      caseId: (json['caseId'] ?? json['case_id']) as int? ?? 0,
      fromStep: (json['fromStep'] ?? json['from_step']) as String? ?? '',
      fromStepLabel:
          (json['fromStepLabel'] ?? json['from_step_label']) as String? ?? '',
      toStep: (json['toStep'] ?? json['to_step']) as String? ?? '',
      toStepLabel:
          (json['toStepLabel'] ?? json['to_step_label']) as String? ?? '',
      changedBy: changedBy != null
          ? UserSimpleModel.fromJson(changedBy as Map<String, dynamic>)
          : null,
      changedAt: changedAt != null
          ? DateTime.parse(changedAt as String)
          : DateTime.now(),
      note: json['note'] as String?,
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() => _$CaseWorkflowHistoryModelToJson(this);

  @override
  List<Object?> get props => [id, caseId, fromStep, toStep];
}
