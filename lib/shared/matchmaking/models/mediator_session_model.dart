// lib/app/models/matchmaking/mediator_session_model.dart

import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_simple_model.dart';

part 'mediator_session_model.g.dart'; // ✅ این باید وجود داشته باشد

@JsonSerializable()
class MediatorSessionModel extends Equatable {
  final int id;

  @JsonKey(name: 'case')
  final int caseId;

  @JsonKey(name: 'held_by')
  final UserSimpleModel? heldBy;

  @JsonKey(name: 'scheduled_at')
  final DateTime scheduledAt;

  @JsonKey(name: 'held_at')
  final DateTime? heldAt;

  final String status;

  @JsonKey(name: 'status_display')
  final String statusDisplay;

  @JsonKey(name: 'has_assessment')
  final bool hasAssessment;

  @JsonKey(name: 'created_at')
  final DateTime createdAt;

  @JsonKey(name: 'updated_at')
  final DateTime updatedAt;

  const MediatorSessionModel({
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

  factory MediatorSessionModel.empty() {
    return MediatorSessionModel(
      id: 0,
      caseId: 0,
      scheduledAt: DateTime.now(),
      status: '',
      statusDisplay: '',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  factory MediatorSessionModel.fromJson(Map<String, dynamic> json) =>
      _$MediatorSessionModelFromJson(json);

  Map<String, dynamic> toJson() => _$MediatorSessionModelToJson(this);

  @override
  List<Object?> get props => [id, caseId, status];

  bool get isScheduled => status == 'scheduled';
  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';
  bool get isActive => isScheduled || isCompleted;
}
