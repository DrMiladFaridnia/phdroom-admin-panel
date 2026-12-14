// lib/models/matchmaking/assignment_history_model.dart

import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

import 'package:smart_admin_app/shared/_host/app/models/user_simple_model.dart';

part 'assignment_history_model.g.dart';

@JsonSerializable()
class AssignmentHistoryModel extends Equatable {
  final int id;
  final int caseId;
  final String assignmentType;
  final String assignmentTypeDisplay;
  final UserSimpleModel? oldUser;
  final String? oldUserName;
  final UserSimpleModel? newUser;
  final String? newUserName;
  final UserSimpleModel? changedBy;
  final String? changedByName;
  final String? note;
  final DateTime createdAt;

  const AssignmentHistoryModel({
    required this.id,
    required this.caseId,
    required this.assignmentType,
    required this.assignmentTypeDisplay,
    this.oldUser,
    this.oldUserName,
    this.newUser,
    this.newUserName,
    this.changedBy,
    this.changedByName,
    this.note,
    required this.createdAt,
  });

  // ✅ حذف const
  factory AssignmentHistoryModel.empty() {
    return AssignmentHistoryModel(
      id: 0,
      caseId: 0,
      assignmentType: '',
      assignmentTypeDisplay: '',
      createdAt: DateTime.now(),
    );
  }

  factory AssignmentHistoryModel.fromJson(Map<String, dynamic> json) {
    final oldUser = json['oldUser'] ?? json['old_user'];
    final newUser = json['newUser'] ?? json['new_user'];
    final changedBy = json['changedBy'] ?? json['changed_by'];
    return AssignmentHistoryModel(
      id: json['id'] as int? ?? 0,
      caseId: (json['caseId'] ?? json['case_id']) as int? ?? 0,
      assignmentType:
          (json['assignmentType'] ?? json['assignment_type']) as String? ?? '',
      assignmentTypeDisplay:
          (json['assignmentTypeDisplay'] ?? json['assignment_type_display'])
                  as String? ??
              '',
      oldUser: oldUser != null
          ? UserSimpleModel.fromJson(oldUser as Map<String, dynamic>)
          : null,
      oldUserName: (json['oldUserName'] ?? json['old_user_name']) as String?,
      newUser: newUser != null
          ? UserSimpleModel.fromJson(newUser as Map<String, dynamic>)
          : null,
      newUserName: (json['newUserName'] ?? json['new_user_name']) as String?,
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

  Map<String, dynamic> toJson() => _$AssignmentHistoryModelToJson(this);

  @override
  List<Object?> get props => [id, caseId, assignmentType];
}
