// lib/models/matchmaking/case_status_history_model.dart

import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_simple_model.dart';

part 'case_status_history_model.g.dart';

@JsonSerializable()
class CaseStatusHistoryModel extends Equatable {
  final int id;
  final int caseId;
  final String oldStatus;
  final String newStatus;
  final UserSimpleModel? changedBy;
  final String? changedByName;
  final String? note;
  final DateTime createdAt;

  const CaseStatusHistoryModel({
    required this.id,
    required this.caseId,
    required this.oldStatus,
    required this.newStatus,
    this.changedBy,
    this.changedByName,
    this.note,
    required this.createdAt,
  });

  // ✅ حذف const
  factory CaseStatusHistoryModel.empty() {
    return CaseStatusHistoryModel(
      id: 0,
      caseId: 0,
      oldStatus: '',
      newStatus: '',
      createdAt: DateTime.now(),
    );
  }

  factory CaseStatusHistoryModel.fromJson(Map<String, dynamic> json) {
    final changedBy = json['changedBy'] ?? json['changed_by'];
    return CaseStatusHistoryModel(
      id: json['id'] as int? ?? 0,
      caseId: (json['caseId'] ?? json['case_id']) as int? ?? 0,
      oldStatus: (json['oldStatus'] ?? json['old_status']) as String? ?? '',
      newStatus: (json['newStatus'] ?? json['new_status']) as String? ?? '',
      changedBy: changedBy != null
          ? UserSimpleModel.fromJson(changedBy as Map<String, dynamic>)
          : null,
      changedByName:
          (json['changedByName'] ?? json['changed_by_name']) as String?,
      note: json['note'] as String?,
      createdAt: (json['createdAt'] ?? json['created_at']) != null
          ? DateTime.parse((json['createdAt'] ?? json['created_at']) as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => _$CaseStatusHistoryModelToJson(this);

  @override
  List<Object?> get props => [id, caseId, oldStatus, newStatus];
}
