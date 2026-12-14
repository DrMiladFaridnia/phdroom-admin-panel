// lib/app/models/matchmaking/mediator_assessment_model.dart

import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

import 'package:smart_admin_app/shared/_host/app/models/user_simple_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/customer_profile_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_case_model.dart';

part 'mediator_assessment_model.g.dart';

@JsonSerializable()
class MediatorAssessmentModel extends Equatable {
  final int id;
  final int userId;
  final CustomerProfileModel? user;
  final int? caseId;
  final MatchmakingCaseModel? caseData;

  // فیلدهای ارزیابی
  final String? idVerification;
  final String? personalInfoCheck;
  final List<String>? premarriageMaturities;
  final List<String>? needMoreChecks;
  final String? overallReport;
  final String? note;
  final UserSimpleModel? completedBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const MediatorAssessmentModel({
    required this.id,
    required this.userId,
    this.user,
    this.caseId,
    this.caseData,
    this.idVerification,
    this.personalInfoCheck,
    this.premarriageMaturities,
    this.needMoreChecks,
    this.overallReport,
    this.note,
    this.completedBy,
    this.createdAt,
    this.updatedAt,
  });

  factory MediatorAssessmentModel.empty() {
    return MediatorAssessmentModel(id: 0, userId: 0);
  }

  factory MediatorAssessmentModel.fromJson(Map<String, dynamic> json) {
    List<String>? parseStringList(dynamic value) {
      if (value == null) return null;
      if (value is List) return value.map((e) => e.toString()).toList();
      return null;
    }

    DateTime? parseDate(dynamic value) {
      if (value == null) return null;
      return DateTime.tryParse(value.toString());
    }

    final userValue = json['user'];
    CustomerProfileModel? user;
    if (userValue is Map<String, dynamic>) {
      user = CustomerProfileModel.fromJson(userValue);
    }

    final caseValue = json['caseData'] ?? json['case_data'];
    MatchmakingCaseModel? caseData;
    if (caseValue is Map<String, dynamic>) {
      caseData = MatchmakingCaseModel.fromJson(caseValue);
    }

    final completedByValue = json['completedBy'] ?? json['completed_by'];
    UserSimpleModel? completedBy;
    if (completedByValue is Map<String, dynamic>) {
      completedBy = UserSimpleModel.fromJson(completedByValue);
    }

    return MediatorAssessmentModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      userId: (json['userId'] as num?)?.toInt() ??
          (userValue is num ? userValue.toInt() : 0),
      user: user,
      caseId: (json['caseId'] as num?)?.toInt() ??
          (json['case'] is num ? (json['case'] as num).toInt() : null),
      caseData: caseData,
      idVerification: json['idVerification'] as String? ??
          json['id_verification'] as String?,
      personalInfoCheck: json['personalInfoCheck'] as String? ??
          json['personal_info_check'] as String?,
      premarriageMaturities: parseStringList(
        json['premarriageMaturities'] ?? json['premarriage_maturities'],
      ),
      needMoreChecks: parseStringList(
        json['needMoreChecks'] ?? json['need_more_checks'],
      ),
      overallReport: json['overallReport'] as String? ??
          json['overall_report'] as String?,
      note: json['note'] as String?,
      completedBy: completedBy,
      createdAt: parseDate(json['createdAt'] ?? json['created_at']),
      updatedAt: parseDate(json['updatedAt'] ?? json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() => _$MediatorAssessmentModelToJson(this);

  @override
  List<Object?> get props => [id, userId, caseId];

  bool get isComplete {
    return idVerification != null &&
        personalInfoCheck != null &&
        premarriageMaturities != null &&
        premarriageMaturities!.isNotEmpty &&
        overallReport != null &&
        overallReport!.isNotEmpty;
  }

  // ============================================================
  // 📌 Helper برای نمایش
  // ============================================================

  String get idVerificationLabel {
    switch (idVerification) {
      case 'yes':
        return 'بله';
      case 'no':
        return 'خیر';
      default:
        return '—';
    }
  }

  String get personalInfoCheckLabel {
    switch (personalInfoCheck) {
      case 'confirmed':
        return 'تأیید شد';
      case 'conflict':
        return 'تناقض دارد';
      default:
        return '—';
    }
  }

  List<String> get premarriageMaturityLabels {
    final map = {
      'physical_sexual': 'بلوغ جسمی و جنسی',
      'intellectual_cognitive': 'بلوغ عقلی و شناختی',
      'emotional': 'بلوغ عاطفی و هیجانی',
      'economic': 'بلوغ اقتصادی',
      'social': 'بلوغ اجتماعی',
      'behavioral': 'بلوغ رفتاری',
    };
    return (premarriageMaturities ?? []).map((e) => map[e] ?? e).toList();
  }

  List<String> get needMoreChecksLabels {
    final map = {
      'communicationProblems': 'مشکلات ارتباطی و ظاهری',
      'anxiety_problems': 'مشکلات اضطرابی',
      'lack_of_motivation': 'بی‌انگیزگی و بی‌هدفی',
      'depression_symptoms': 'علائم افسردگی',
      'anger_issues': 'مشکلات خشم و پرخاشگری',
      'low_self_esteem': 'اعتمادبه‌نفس پایین',
      'dependency_issues': 'وابستگی شدید به خانواده',
      'isolation': 'انزوای اجتماعی و گوشه‌گیری',
      'obsessive_thoughts': 'افکار وسواسی یا کمال‌گرایی افراطی',
      'emotionalInstability': 'بی‌ثباتی عاطفی و نوسانات خلقی',
      'trustIssues': 'مشکلات اعتماد به دیگران',
      'sexual_issues': 'مشکلات جنسی یا نگرش‌های نامناسب',
      'addiction_risks': 'ریسک اعتیاد یا مصرف مواد',
      'family_conflict': 'تعارضات شدید خانوادگی',
      'financial_stress': 'فشار مالی شدید یا بدهی‌های سنگین',
      'other': 'سایر',
    };
    return (needMoreChecks ?? []).map((e) => map[e] ?? e).toList();
  }
}
