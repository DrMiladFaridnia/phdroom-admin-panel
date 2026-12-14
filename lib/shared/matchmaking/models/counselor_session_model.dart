// lib/models/matchmaking/counselor_session_model.dart

import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_simple_model.dart';

part 'counselor_session_model.g.dart';

@JsonSerializable()
class CounselorSessionModel extends Equatable {
  final int id;
  final int caseId;
  final UserSimpleModel? heldBy;
  final DateTime scheduledAt;
  final DateTime? heldAt;
  final String status;
  final String statusDisplay;
  final bool hasAssessment;
  final DateTime createdAt;
  final DateTime updatedAt;

  const CounselorSessionModel({
    required this.id,
    required this.caseId,
    this.heldBy,
    required this.scheduledAt,
    this.heldAt,
    required this.status,
    required this.statusDisplay,
    this.hasAssessment = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CounselorSessionModel.fromJson(Map<String, dynamic> json) {
    final heldBy = json['heldBy'] ?? json['held_by'];
    final scheduledAt = json['scheduledAt'] ?? json['scheduled_at'];
    final heldAt = json['heldAt'] ?? json['held_at'];
    final createdAt = json['createdAt'] ?? json['created_at'];
    final updatedAt = json['updatedAt'] ?? json['updated_at'];
    return CounselorSessionModel(
      id: json['id'] as int? ?? 0,
      caseId: (json['caseId'] ?? json['case_id'] ?? json['case']) as int? ?? 0,
      heldBy: heldBy != null
          ? UserSimpleModel.fromJson(heldBy as Map<String, dynamic>)
          : null,
      scheduledAt: scheduledAt != null
          ? DateTime.parse(scheduledAt as String)
          : DateTime.now(),
      heldAt: heldAt != null ? DateTime.parse(heldAt as String) : null,
      status: json['status'] as String? ?? '',
      statusDisplay:
          (json['statusDisplay'] ?? json['status_display']) as String? ?? '',
      hasAssessment:
          (json['hasAssessment'] ?? json['has_assessment']) as bool? ?? false,
      createdAt: createdAt != null
          ? DateTime.parse(createdAt as String)
          : DateTime.now(),
      updatedAt: updatedAt != null
          ? DateTime.parse(updatedAt as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => _$CounselorSessionModelToJson(this);

  @override
  List<Object?> get props => [id, caseId, status];

  bool get isScheduled => status == 'scheduled';
  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';
  bool get isActive => isScheduled || isCompleted;
}
