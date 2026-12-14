// lib/app/services/matchmaking/case_service.dart

import 'package:dio/dio.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/response_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_case_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/clinical_decision_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/psychiatric_referral_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/case_document_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/case_detail_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/mediator_assessment_model.dart';
import 'package:smart_admin_app/shared/matchmaking/models/counselor_assessment_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/customer_profile_model.dart';

class CaseService {
  final ApiClient _apiClient = ApiClient();

  // ============================================================
  // 📌 جستجوی مشتری
  // ============================================================

  Future<Map<String, dynamic>> searchCustomers({
    required String query,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/customer-search/',
        queryParameters: {
          'q': query,
          'center_id': centerId,
          'region_id': regionId,
        },
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final customers = ResponseHelper.getList<CustomerProfileModel>(
          data,
          fromJson: (json) => CustomerProfileModel.fromJson(json),
        );
        return {'success': true, 'data': customers};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 ایجاد پرونده جدید
  // ============================================================

  Future<Map<String, dynamic>> createCase({
    required int customerId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/cases/',
        data: {'customer_id': customerId},
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }

      final errors = ResponseHelper.getErrors(data);
      var message = ResponseHelper.getMessage(data);
      if (errors is Map && errors['customer_id'] != null) {
        message = (errors['customer_id'] as List).join('، ');
      }

      return {'success': false, 'error': message};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 لیست پرونده‌ها
  // ============================================================

  Future<Map<String, dynamic>> getCases({
    required int page,
    required int centerId,
    required int regionId,
    String? status,
    List<String>? step,
    List<String>? gender,
    List<String>? state,
    String? search,
    int pageSize = 20,
    bool lite = false,
    CancelToken? cancelToken,
    Duration? receiveTimeout,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/cases/',
        queryParameters: {
          'page': page,
          'page_size': pageSize,
          'center_id': centerId,
          'region_id': regionId,
          if (lite) 'lite': '1',
          if (state == null || state.isEmpty) 'is_active': 'true',
          if (state != null && state.isNotEmpty) 'state': state,
          if (status != null && status.isNotEmpty) 'status': status,
          if (step != null && step.isNotEmpty) 'step': step,
          if (gender != null && gender.isNotEmpty) 'gender': gender,
          if (search != null && search.isNotEmpty) 'search': search,
        },
        cancelToken: cancelToken,
        options: Options(
          // دریافت سریع‌تر پاسخ لیست؛ در صورت کندی سرور به‌جای انتظار طولانی خطا بده
          // omnibar/lite باید فوری‌تر fail شود تا UI گیر نکند
          receiveTimeout: receiveTimeout ?? Duration(seconds: lite ? 8 : 20),
        ),
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final List<MatchmakingCaseModel> cases =
            ResponseHelper.getList<MatchmakingCaseModel>(
              data,
              fromJson: (json) => MatchmakingCaseModel.fromJson(json),
            );

        return {
          'success': true,
          'results': cases,
          'count': ResponseHelper.getCount(data) ?? 0,
          'totalPages': ResponseHelper.getTotalPages(data) ?? 1,
          'currentPage': data['current_page'] ?? page,
          'hasNext': data['has_next'] ?? false,
          'hasPrevious': data['has_previous'] ?? false,
        };
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {'success': false, 'error': e.friendlyMessage};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 جزئیات پرونده
  // ============================================================

  Future<Map<String, dynamic>> getCaseDetail({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/cases/$caseId/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final caseDetail = ResponseHelper.getData<CaseDetailModel>(
          data,
          fromJson: (json) => CaseDetailModel.fromJson(json),
        );

        return {'success': true, 'data': caseDetail};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 فرم ارزیابی واسط
  // ============================================================

  Future<Map<String, dynamic>> getMediatorAssessment({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/cases/$caseId/mediator-assessment/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        if (data is Map<String, dynamic> && data.containsKey('id')) {
          return {
            'success': true,
            'data': MediatorAssessmentModel.fromJson(data),
          };
        }
        return {'success': true, 'data': null};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> saveMediatorAssessment({
    required int caseId,
    required String idVerification,
    required String personalInfoCheck,
    required List<String> premarriageMaturities,
    required List<String> needMoreChecks,
    required String overallReport,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.put(
        '/matchmaking/cases/$caseId/mediator-assessment/',
        data: {
          'id_verification': idVerification,
          'personal_info_check': personalInfoCheck,
          'premarriage_maturities': premarriageMaturities,
          'need_more_checks': needMoreChecks,
          'overall_report': overallReport,
          if (note != null && note.isNotEmpty) 'note': note,
          'submit': true,
        },
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        MediatorAssessmentModel? assessment;
        if (data is Map<String, dynamic> && data.containsKey('id')) {
          assessment = MediatorAssessmentModel.fromJson(data);
        } else {
          assessment = ResponseHelper.getData<MediatorAssessmentModel>(
            data,
            fromJson: (json) => MediatorAssessmentModel.fromJson(json),
          );
        }

        return {'success': true, 'data': assessment};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 فرم ارزیابی مشاور
  // ============================================================

  Future<Map<String, dynamic>> getCounselorAssessment({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/cases/$caseId/counselor-assessment/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        if (data is Map<String, dynamic> && data.containsKey('id')) {
          return {
            'success': true,
            'data': CounselorAssessmentModel.fromJson(data),
          };
        }
        return {'success': true, 'data': null};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> saveCounselorAssessment({
    required int caseId,
    required String specialistHistory,
    required List<String> personalityDisorders,
    required List<String> anxietyDisorders,
    required List<String> moodDisorders,
    required List<String> psychosisDisorders,
    String? perfectionism,
    String? identityFormation,
    String? intellectualMaturity,
    String? socialMaturity,
    String? independentPersonality,
    String? angerIntensity,
    String? responsibility,
    String? sexualNeedLevel,
    String? otherTraits,
    String? otherTraitsDetail,
    required List<String> behavioralRisks,
    required String attachmentStyle,
    required String communicationSkill,
    String? conflictResolution,
    String? flexibility,
    String? emotionManagement,
    String? decisionMakingLevel,
    required List<String> futureChallenges,
    required String applicantStatus,
    List<Map<String, String>>? requiredWorkshops,
    String? counselorNotes,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.put(
        '/matchmaking/cases/$caseId/counselor-assessment/',
        data: {
          'specialist_history': specialistHistory,
          'personality_disorders': personalityDisorders,
          'anxiety_disorders': anxietyDisorders,
          'mood_disorders': moodDisorders,
          'psychosis_disorders': psychosisDisorders,
          if (perfectionism != null && perfectionism.isNotEmpty)
            'perfectionism': perfectionism,
          if (identityFormation != null && identityFormation.isNotEmpty)
            'identity_formation': identityFormation,
          if (intellectualMaturity != null && intellectualMaturity.isNotEmpty)
            'intellectual_maturity': intellectualMaturity,
          if (socialMaturity != null && socialMaturity.isNotEmpty)
            'social_maturity': socialMaturity,
          if (independentPersonality != null &&
              independentPersonality.isNotEmpty)
            'independent_personality': independentPersonality,
          if (angerIntensity != null && angerIntensity.isNotEmpty)
            'anger_intensity': angerIntensity,
          if (responsibility != null && responsibility.isNotEmpty)
            'responsibility': responsibility,
          if (sexualNeedLevel != null && sexualNeedLevel.isNotEmpty)
            'sexual_need_level': sexualNeedLevel,
          if (otherTraits != null && otherTraits.isNotEmpty)
            'other_traits': otherTraits,
          if (otherTraitsDetail != null && otherTraitsDetail.isNotEmpty)
            'other_traits_detail': otherTraitsDetail,
          'behavioral_risks': behavioralRisks,
          'attachment_style': attachmentStyle,
          'communication_skill': communicationSkill,
          if (conflictResolution != null && conflictResolution.isNotEmpty)
            'conflict_resolution': conflictResolution,
          if (flexibility != null && flexibility.isNotEmpty)
            'flexibility': flexibility,
          if (emotionManagement != null && emotionManagement.isNotEmpty)
            'emotion_management': emotionManagement,
          if (decisionMakingLevel != null && decisionMakingLevel.isNotEmpty)
            'decision_making_level': decisionMakingLevel,
          'future_challenges': futureChallenges,
          'applicant_status': applicantStatus,
          if (requiredWorkshops != null && requiredWorkshops.isNotEmpty)
            'required_workshops': requiredWorkshops,
          if (counselorNotes != null && counselorNotes.isNotEmpty)
            'counselor_notes': counselorNotes,
          if (note != null && note.isNotEmpty) 'note': note,
          'submit': true,
        },
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        CounselorAssessmentModel? assessment;
        final rawData = ResponseHelper.getRawData(data);
        if (data is Map<String, dynamic> && data.containsKey('id')) {
          assessment = CounselorAssessmentModel.fromJson(data);
        } else {
          assessment = ResponseHelper.getData<CounselorAssessmentModel>(
            data,
            fromJson: (json) => CounselorAssessmentModel.fromJson(json),
          );
        }

        // ✅ پرچم «نیاز به تخصیص بالینی» کنار دادهٔ فرم از سرور می‌آید
        final needsClinical =
            (rawData is Map<String, dynamic>) &&
            rawData['needs_clinical_assignment'] == true;

        return {
          'success': true,
          'data': assessment,
          'needs_clinical_assignment': needsClinical,
        };
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 تصمیم بالینی
  // ============================================================

  Future<Map<String, dynamic>> getClinicalDecision({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/cases/$caseId/clinical-decision/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final decision = ResponseHelper.getData<ClinicalDecisionModel>(
          data,
          fromJson: (json) => ClinicalDecisionModel.fromJson(json),
        );

        return {'success': true, 'data': decision};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> createClinicalDecision({
    required int caseId,
    required String decision,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/cases/$caseId/clinical-decision/',
        data: {
          'decision': decision,
          if (note != null && note.isNotEmpty) 'note': note,
        },
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final newDecision = ResponseHelper.getData<ClinicalDecisionModel>(
          data,
          fromJson: (json) => ClinicalDecisionModel.fromJson(json),
        );

        return {'success': true, 'data': newDecision};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 ارجاع روانپزشکی
  // ============================================================

  Future<Map<String, dynamic>> getPsychiatricReferrals({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/cases/$caseId/psychiatric-referrals/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final referrals = ResponseHelper.getList<PsychiatricReferralModel>(
          data,
          fromJson: (json) => PsychiatricReferralModel.fromJson(json),
        );

        return {'success': true, 'data': referrals};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> createPsychiatricReferral({
    required int caseId,
    required String psychiatristName,
    String? psychiatristCenter,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/cases/$caseId/psychiatric-referrals/create/',
        data: {
          'psychiatrist_name': psychiatristName,
          if (psychiatristCenter != null && psychiatristCenter.isNotEmpty)
            'psychiatrist_center': psychiatristCenter,
        },
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final referral = ResponseHelper.getData<PsychiatricReferralModel>(
          data,
          fromJson: (json) => PsychiatricReferralModel.fromJson(json),
        );

        return {'success': true, 'data': referral};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> approvePsychiatricReferral({
    required int referralId,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/psychiatric-referrals/$referralId/approve/',
        data: {if (note != null && note.isNotEmpty) 'note': note},
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final referral = ResponseHelper.getData<PsychiatricReferralModel>(
          data,
          fromJson: (json) => PsychiatricReferralModel.fromJson(json),
        );

        return {'success': true, 'data': referral};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> rejectPsychiatricReferral({
    required int referralId,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/psychiatric-referrals/$referralId/reject/',
        data: {if (note != null && note.isNotEmpty) 'note': note},
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final referral = ResponseHelper.getData<PsychiatricReferralModel>(
          data,
          fromJson: (json) => PsychiatricReferralModel.fromJson(json),
        );

        return {'success': true, 'data': referral};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 ارسال به مشاور/بالینی
  // ============================================================

  Future<Map<String, dynamic>> sendToCounselor({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/cases/$caseId/send-to-counselor/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> sendToClinical({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/cases/$caseId/send-to-clinical/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> changeAssignee({
    required int caseId,
    required String role,
    int? userId,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final Map<String, String> endpoints = {
        'mediator': '/matchmaking/cases/$caseId/change-mediator/',
        'counselor': '/matchmaking/cases/$caseId/change-counselor/',
        'clinical': '/matchmaking/cases/$caseId/change-clinical/',
      };

      final endpoint = endpoints[role];
      if (endpoint == null) {
        return {'success': false, 'error': 'نقش نامعتبر است'};
      }

      final data = <String, dynamic>{};
      if (userId != null) {
        data['user_id'] = userId;
      }
      if (note != null && note.isNotEmpty) {
        data['note'] = note;
      }

      final response = await _apiClient.dio.post(
        endpoint,
        data: data,
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final responseData = response.data;

      if (ResponseHelper.isSuccess(responseData)) {
        return {
          'success': true,
          'data': ResponseHelper.getRawData(responseData),
        };
      }

      return {
        'success': false,
        'error': ResponseHelper.getMessage(responseData),
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 ست کردن جلسه اول توسط منشی
  // ============================================================

  Future<Map<String, dynamic>> secretarySetup({
    required int caseId,
    required int mediatorId,
    required int counselorId,
    required DateTime mediatorScheduledAt,
    required DateTime counselorScheduledAt,
    required String mediatorLocation,
    required String counselorLocation,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final data = <String, dynamic>{
        'mediator_id': mediatorId,
        'counselor_id': counselorId,
        'mediator_scheduled_at': mediatorScheduledAt.toIso8601String(),
        'counselor_scheduled_at': counselorScheduledAt.toIso8601String(),
        'mediator_location': mediatorLocation,
        'counselor_location': counselorLocation,
      };
      if (note != null && note.isNotEmpty) {
        data['note'] = note;
      }

      final response = await _apiClient.dio.post(
        '/matchmaking/cases/$caseId/secretary-setup/',
        data: data,
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final responseData = response.data;

      if (ResponseHelper.isSuccess(responseData)) {
        return {
          'success': true,
          'data': ResponseHelper.getRawData(responseData),
        };
      }

      return {
        'success': false,
        'error': ResponseHelper.getMessage(responseData),
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 بستن/لغو پرونده
  // ============================================================

  Future<Map<String, dynamic>> closeCase({
    required int caseId,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/cases/$caseId/close/',
        data: {if (note != null && note.isNotEmpty) 'note': note},
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> cancelCase({
    required int caseId,
    String? note,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/cases/$caseId/cancel/',
        data: {if (note != null && note.isNotEmpty) 'note': note},
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 مستندات
  // ============================================================

  Future<Map<String, dynamic>> getDocuments({
    required int caseId,
    required int centerId,
    required int regionId,
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/cases/$caseId/documents/',
        queryParameters: {
          'page': page,
          'page_size': pageSize,
          'center_id': centerId,
          'region_id': regionId,
        },
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final documents = ResponseHelper.getList<CaseDocumentModel>(
          data,
          fromJson: (json) => CaseDocumentModel.fromJson(json),
        );

        return {
          'success': true,
          'results': documents,
          'count': ResponseHelper.getCount(data) ?? 0,
        };
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> uploadDocument({
    required int caseId,
    required String title,
    required String documentType,
    required dynamic file,
    String? description,
    String? audience,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final formData = FormData.fromMap({
        'title': title,
        'document_type': documentType,
        'file': file is String
            ? await MultipartFile.fromFile(file)
            : MultipartFile.fromBytes(
                file as List<int>,
                filename:
                    'document_${DateTime.now().millisecondsSinceEpoch}.jpg',
              ),
        if (description != null && description.isNotEmpty)
          'description': description,
        if (audience != null && audience.isNotEmpty) 'audience': audience,
      });

      final response = await _apiClient.dio.post(
        '/matchmaking/cases/$caseId/documents/create/',
        data: formData,
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        final document = ResponseHelper.getData<CaseDocumentModel>(
          data,
          fromJson: (json) => CaseDocumentModel.fromJson(json),
        );

        return {'success': true, 'data': document};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteDocument({
    required int documentId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.delete(
        '/matchmaking/documents/$documentId/delete/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        return {'success': true};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 دانلود مستند (برای پیش‌نمایش)
  // ============================================================

  Future<Map<String, dynamic>> downloadDocument(String url) async {
    try {
      final response = await _apiClient.dio.get(
        url,
        options: Options(
          responseType: ResponseType.bytes,
          headers: {'Accept': 'application/octet-stream'},
        ),
      );

      final bytes = response.data;
      if (bytes is! List<int>) {
        return {'success': false, 'error': 'فرمت فایل نامعتبر است'};
      }

      return {'success': true, 'bytes': bytes};
    } on DioException catch (e) {
      return {
        'success': false,
        'error':
            e.response?.data?['message'] ??
            e.response?.data?['detail'] ??
            'خطا در دانلود فایل',
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 انتقال مرحله (Workflow)
  // ============================================================

  Future<Map<String, dynamic>> transitionCase({
    required int caseId,
    required String toStep,
    String? note,
    bool force = false,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/cases/$caseId/transition/',
        data: {
          'to_step': toStep,
          if (note != null && note.isNotEmpty) 'note': note,
          'force': force,
        },
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> getAvailableTransitions({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/cases/$caseId/available-transitions/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 تایم‌لاین پرونده
  // ============================================================

  Future<Map<String, dynamic>> getCaseTimeline({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/cases/$caseId/timeline/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      final data = response.data;

      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }

      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================
  // 📌 تخصیص دوره/آزمون (شرط جستجوی هوشمند)
  // ============================================================

  /// جستجوی دوره‌ها برای تخصیص (فقط با عبارت جستجو — لیست کامل لود نمی‌شود).
  Future<Map<String, dynamic>> searchCoursesForAssignment({
    required int caseId,
    required String query,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/cases/$caseId/course-exam/search-courses/',
        queryParameters: {
          'q': query,
          'center_id': centerId,
          'region_id': regionId,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// لیست همهٔ آزمون‌ها (تبِ آزمون در دیالوگ تخصیص).
  Future<Map<String, dynamic>> listExamsForAssignment({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/cases/$caseId/course-exam/exams/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// تخصیص دوره/آزمون به متقاضی پرونده.
  Future<Map<String, dynamic>> assignCourseExam({
    required int caseId,
    required List<Map<String, dynamic>> items,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/cases/$caseId/course-exam/assign/',
        data: {'items': items},
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// لیست دوره/آزمون‌های تخصیصی + وضعیت و پیشرفت (تبِ دوره و آزمون).
  Future<Map<String, dynamic>> listCourseExamAssignments({
    required int caseId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/cases/$caseId/course-exam/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// لیست دوره/آزمون‌های تخصیصی پروندهٔ خود متقاضی (توکن مشتری — فقط مشاهده).
  ///
  /// پایانهٔ کارکنانی `cases/{id}/course-exam/` با توکن مشتری ۴۰۱ می‌دهد؛
  /// این مسیر my-case* مخصوص کاستومر‌داشبورد است.
  Future<Map<String, dynamic>> listMyCourseExamAssignments() async {
    try {
      final response = await _apiClient.dio.get(
        '/matchmaking/my-case/course-exam/',
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// تغییر دستی وضعیت یک تخصیص (برای آزمون‌ها).
  Future<Map<String, dynamic>> updateCourseExamStatus({
    required int assignmentId,
    required String status,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/matchmaking/course-exam/$assignmentId/status/',
        data: {'status': status},
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// حذف یک تخصیص دوره/آزمون.
  Future<Map<String, dynamic>> unassignCourseExam({
    required int assignmentId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _apiClient.dio.delete(
        '/matchmaking/course-exam/$assignmentId/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': e.friendlyMessage,
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }
}
