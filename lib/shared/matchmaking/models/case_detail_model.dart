// lib/models/matchmaking/case_detail_model.dart

import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_case_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/mediator_session_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/counselor_session_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/clinical_decision_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/psychiatric_referral_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/case_document_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/case_status_history_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/assignment_history_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/case_workflow_history_model.dart';

part 'case_detail_model.g.dart';

@JsonSerializable()
class CaseDetailModel extends Equatable {
  final MatchmakingCaseModel caseData;
  final List<CaseStatusHistoryModel>? statusHistory;
  final List<AssignmentHistoryModel>? assignmentHistory;
  final List<CaseWorkflowHistoryModel>? workflowHistory;
  final MediatorSessionModel? mediatorSession;
  final CounselorSessionModel? counselorSession;
  final ClinicalDecisionModel? clinicalDecision;
  final List<PsychiatricReferralModel>? psychiatricReferrals;
  final List<CaseDocumentModel>? documents;

  const CaseDetailModel({
    required this.caseData,
    this.statusHistory,
    this.assignmentHistory,
    this.workflowHistory,
    this.mediatorSession,
    this.counselorSession,
    this.clinicalDecision,
    this.psychiatricReferrals,
    this.documents,
  });

  factory CaseDetailModel.empty() {
    return CaseDetailModel(caseData: MatchmakingCaseModel.empty());
  }

  factory CaseDetailModel.fromJson(Map<String, dynamic> json) {
    // ✅ پاسخ دیتیل بک‌اند تخت است (فیلدهای پرونده مستقیماً در json).
    //   از caseData/case_data فقط برای سازگاری با پاسخ‌های قدیمی استفاده می‌کنیم.
    final caseMap = (json['caseData'] ?? json['case_data'] ?? json)
        as Map<String, dynamic>;

    final statusHistoryRaw =
        json['status_history'] ?? json['statusHistory'] as List?;
    final assignmentHistoryRaw =
        json['assignment_history'] ?? json['assignmentHistory'] as List?;
    final workflowHistoryRaw =
        json['workflow_history'] ?? json['workflowHistory'] as List?;
    final mediatorSessionRaw = json['mediator_session'] ??
        json['mediatorSession'] as Map<String, dynamic>?;
    final counselorSessionRaw = json['counselor_session'] ??
        json['counselorSession'] as Map<String, dynamic>?;
    final clinicalDecisionRaw = json['clinical_decision'] ??
        json['clinicalDecision'] as Map<String, dynamic>?;
    final psychiatricReferralsRaw =
        json['psychiatric_referrals'] ?? json['psychiatricReferrals'] as List?;
    final documentsRaw = json['documents'] as List?;

    return CaseDetailModel(
      caseData: MatchmakingCaseModel.fromJson(caseMap),
      statusHistory: statusHistoryRaw != null
          ? (statusHistoryRaw as List)
                .map(
                  (e) => CaseStatusHistoryModel.fromJson(
                    e as Map<String, dynamic>,
                  ),
                )
                .toList()
          : null,
      assignmentHistory: assignmentHistoryRaw != null
          ? (assignmentHistoryRaw as List)
                .map(
                  (e) => AssignmentHistoryModel.fromJson(
                    e as Map<String, dynamic>,
                  ),
                )
                .toList()
          : null,
      workflowHistory: workflowHistoryRaw != null
          ? (workflowHistoryRaw as List)
                .map(
                  (e) => CaseWorkflowHistoryModel.fromJson(
                    e as Map<String, dynamic>,
                  ),
                )
                .toList()
          : null,
      mediatorSession: mediatorSessionRaw != null
          ? MediatorSessionModel.fromJson(
              mediatorSessionRaw as Map<String, dynamic>,
            )
          : null,
      counselorSession: counselorSessionRaw != null
          ? CounselorSessionModel.fromJson(
              counselorSessionRaw as Map<String, dynamic>,
            )
          : null,
      clinicalDecision: clinicalDecisionRaw != null
          ? ClinicalDecisionModel.fromJson(
              clinicalDecisionRaw as Map<String, dynamic>,
            )
          : null,
      psychiatricReferrals: psychiatricReferralsRaw != null
          ? (psychiatricReferralsRaw as List)
                .map(
                  (e) => PsychiatricReferralModel.fromJson(
                    e as Map<String, dynamic>,
                  ),
                )
                .toList()
          : null,
      documents: documentsRaw != null
          ? (documentsRaw as List)
                .map(
                  (e) => CaseDocumentModel.fromJson(e as Map<String, dynamic>),
                )
                .toList()
          : null,
    );
  }

  Map<String, dynamic> toJson() => _$CaseDetailModelToJson(this);

  @override
  List<Object?> get props => [caseData];
}
