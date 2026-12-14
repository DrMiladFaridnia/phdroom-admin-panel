// lib/app/models/matchmaking/matchmaking_case_model.dart

import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

import 'package:smart_admin_app/shared/_host/app/models/user_simple_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/customer_profile_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/constants.dart';

part 'matchmaking_case_model.g.dart';

@JsonSerializable()
class MatchmakingCaseModel extends Equatable {
  final int id;
  final String caseNumber;
  final String status;
  final String statusDisplay;
  final String currentStep;
  final String currentStepLabel;
  final DateTime currentStepChangedAt;
  final bool isActive;
  final DateTime startedAt;
  final DateTime? closedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final CustomerProfileModel? customer;
  final UserSimpleModel? assignedMediator;
  final UserSimpleModel? assignedCounselor;
  final UserSimpleModel? assignedClinical;

  /// دامنهٔ خودِ پرونده (مرکز/منطقه) — مبنای فیلتر کاندیداهای واسط/مشاور،
  /// نه دامنهٔ نشستِ کاربر جاری (که ممکن است «مدیریت کل» باشد).
  final int? centerId;
  final int? regionId;

  // ===== فیلدهای جدید لیست پرونده‌ها (شاخص سخت‌گیری، اولویت‌ها، آخرین فعالیت) =====
  final int? customerAge;
  final String? customerCity;
  final String? customerBirthPlace;
  final String? customerGender;
  final double? strictness;
  final Map<String, double> strictnessSections;
  final List<String> priorityCategories;
  final String? lastActivityLabel;
  final DateTime? lastActivityDate;

  /// اسلات‌های پرسنلِ گردش‌کار این پرونده: [{'key': 'mediator'|'counselor'|'clinical', 'label': ...}]
  /// بک‌اند فقط اسلات‌هایی را می‌فرستد که واقعاً در ورک‌فلو وجود دارند.
  final List<Map<String, String>> workflowStaff;

  const MatchmakingCaseModel({
    required this.id,
    required this.caseNumber,
    required this.status,
    required this.statusDisplay,
    required this.currentStep,
    required this.currentStepLabel,
    required this.currentStepChangedAt,
    required this.isActive,
    required this.startedAt,
    this.closedAt,
    required this.createdAt,
    required this.updatedAt,
    this.customer,
    this.assignedMediator,
    this.assignedCounselor,
    this.assignedClinical,
    this.centerId,
    this.regionId,
    this.customerAge,
    this.customerCity,
    this.customerBirthPlace,
    this.customerGender,
    this.strictness,
    this.strictnessSections = const {},
    this.priorityCategories = const [],
    this.lastActivityLabel,
    this.lastActivityDate,
    this.workflowStaff = const [],
  });

  // ✅ اضافه کردن متد empty
  factory MatchmakingCaseModel.empty() {
    return MatchmakingCaseModel(
      id: 0,
      caseNumber: '',
      status: '',
      statusDisplay: '',
      currentStep: '',
      currentStepLabel: '',
      currentStepChangedAt: DateTime.now(),
      isActive: false,
      startedAt: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  /// برچسب مرحله: همان چیزی که بک‌اند برای **این** پرونده فرستاده است.
  /// جدول `MatchmakingConstants` فقط برای پاسخ‌های قدیمیِ بدون برچسب می‌ماند.
  String get stepLabel =>
      currentStepLabel.isNotEmpty
      ? currentStepLabel
      : MatchmakingConstants.getStepLabel(currentStep);

  factory MatchmakingCaseModel.fromJson(Map<String, dynamic> json) {
    return MatchmakingCaseModel(
      id: json['id'] as int? ?? 0,
      caseNumber:
          json['caseNumber'] as String? ?? json['case_number'] as String? ?? '',
      status: json['status'] as String? ?? '',
      statusDisplay:
          json['statusDisplay'] as String? ??
          json['status_display'] as String? ??
          '',
      currentStep:
          json['currentStep'] as String? ??
          json['current_step'] as String? ??
          '',
      currentStepLabel:
          json['currentStepLabel'] as String? ??
          json['current_step_label'] as String? ??
          '',
      currentStepChangedAt: json['currentStepChangedAt'] != null
          ? DateTime.parse(json['currentStepChangedAt'] as String)
          : (json['current_step_changed_at'] != null
                ? DateTime.parse(json['current_step_changed_at'] as String)
                : DateTime.now()),
      isActive:
          json['isActive'] as bool? ?? json['is_active'] as bool? ?? false,
      startedAt: json['startedAt'] != null
          ? DateTime.parse(json['startedAt'] as String)
          : (json['started_at'] != null
                ? DateTime.parse(json['started_at'] as String)
                : DateTime.now()),
      closedAt: json['closedAt'] != null
          ? DateTime.parse(json['closedAt'] as String)
          : (json['closed_at'] != null
                ? DateTime.parse(json['closed_at'] as String)
                : null),
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : (json['created_at'] != null
                ? DateTime.parse(json['created_at'] as String)
                : DateTime.now()),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : (json['updated_at'] != null
                ? DateTime.parse(json['updated_at'] as String)
                : DateTime.now()),
      customer: json['customer'] != null
          ? CustomerProfileModel.fromJson(
              json['customer'] as Map<String, dynamic>,
            )
          : null,
      assignedMediator: json['assignedMediator'] != null
          ? UserSimpleModel.fromJson(
              json['assignedMediator'] as Map<String, dynamic>,
            )
          : (json['assigned_mediator'] != null
                ? UserSimpleModel.fromJson(
                    json['assigned_mediator'] as Map<String, dynamic>,
                  )
                : null),
      assignedCounselor: json['assignedCounselor'] != null
          ? UserSimpleModel.fromJson(
              json['assignedCounselor'] as Map<String, dynamic>,
            )
          : (json['assigned_counselor'] != null
                ? UserSimpleModel.fromJson(
                    json['assigned_counselor'] as Map<String, dynamic>,
                  )
                : null),
      assignedClinical: json['assignedClinical'] != null
          ? UserSimpleModel.fromJson(
              json['assignedClinical'] as Map<String, dynamic>,
            )
          : (json['assigned_clinical'] != null
                ? UserSimpleModel.fromJson(
                    json['assigned_clinical'] as Map<String, dynamic>,
                  )
                : null),
      centerId: _parseInt(json['center'] ?? json['center_id']),
      regionId: _parseInt(json['region'] ?? json['region_id']),
      customerAge: (json['customerProfile'] as Map<String, dynamic>?)?['age']
              is num
          ? ((json['customerProfile'] as Map<String, dynamic>?)?['age'] as num)
              .toInt()
          : (json['customer_profile'] as Map<String, dynamic>?)?['age'] is num
              ? ((json['customer_profile'] as Map<String, dynamic>?)?['age']
                      as num)
                  .toInt()
              : null,
      customerCity:
          (json['customerProfile'] as Map<String, dynamic>?)?['city'] as String? ??
              (json['customer_profile'] as Map<String, dynamic>?)?['city']
                  as String?,
      customerBirthPlace:
          (json['customerProfile'] as Map<String, dynamic>?)?['birth_place']
              as String? ??
              (json['customer_profile'] as Map<String, dynamic>?)?['birth_place']
                  as String?,
      customerGender:
          (json['customerProfile'] as Map<String, dynamic>?)?['gender']
              as String? ??
              (json['customer_profile'] as Map<String, dynamic>?)?['gender']
                  as String?,
      strictness: (json['strictness'] as num?)?.toDouble(),
      strictnessSections: _parseDoubleMap(json['strictness_sections']),
      priorityCategories: (json['priority_categories'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      lastActivityLabel:
          (json['last_activity'] as Map<String, dynamic>?)?['label'] as String?,
      lastActivityDate: _parseDate(
        (json['last_activity'] as Map<String, dynamic>?)?['date'],
      ),
      workflowStaff: _parseStaffSlots(
        json['workflow_staff'] ?? json['workflowStaff'],
      ),
    );
  }

  /// پارس اسلات‌های پرسنلِ ورک‌فلو؛ هر چیزی جز لیستِ Map خالی برگردانده نمی‌شود.
  static List<Map<String, String>> _parseStaffSlots(dynamic value) {
    if (value is! List) return const [];
    final result = <Map<String, String>>[];
    for (final item in value) {
      if (item is Map) {
        final key = item['key']?.toString();
        final label = item['label']?.toString();
        if (key != null && key.isNotEmpty) {
          result.add({'key': key, 'label': label ?? key});
        }
      }
    }
    return result;
  }

  static Map<String, double> _parseDoubleMap(dynamic value) {
    if (value is! Map) return const {};
    final result = <String, double>{};
    value.forEach((key, v) {
      if (v is num) result[key.toString()] = v.toDouble();
    });
    return result;
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    try {
      return DateTime.parse(value.toString());
    } catch (_) {
      return null;
    }
  }

  static int? _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  Map<String, dynamic> toJson() => _$MatchmakingCaseModelToJson(this);

  @override
  List<Object?> get props => [id, caseNumber, status, currentStep, isActive];

  bool get isClosed =>
      status == 'CLOSED' ||
      status == 'CANCELLED' ||
      currentStep == 'CLOSED' ||
      currentStep == 'CANCELLED';
  bool get isFinal =>
      currentStep == 'MARRIED' ||
      currentStep == 'CLOSED' ||
      currentStep == 'CANCELLED';

  String get assigneeName {
    if (assignedMediator != null) return assignedMediator!.fullName;
    if (assignedCounselor != null) return assignedCounselor!.fullName;
    if (assignedClinical != null) return assignedClinical!.fullName;
    return 'تعیین نشده';
  }

  String get assigneeRole {
    if (assignedMediator != null) return 'واسط';
    if (assignedCounselor != null) return 'مشاور';
    if (assignedClinical != null) return 'بالینی';
    return '—';
  }

  String get customerFullName => customer?.displayName ?? 'بدون مشتری';
  String get customerCode => customer?.code ?? '—';
  String get customerPhone => customer?.phone ?? '—';
  String get customerNationalId => customer?.nationalId ?? '—';
}
