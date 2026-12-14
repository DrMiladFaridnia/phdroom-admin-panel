// lib/app/services/services/commerce/campaigns_admin_service.dart
// کمپین‌ها â€” CRUD ادمین + تغییر وضعیت (activate/pause/end).

import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/response_helper.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';

class CampaignsAdminService extends CommerceBaseService {
  static const _base = 'api/v1/campaigns/admin/';

  Future<List<CampaignModel>> listCampaigns({String? status}) async {
    try {
      final r = await dio.get(_base,
          queryParameters: {if (status != null && status.isNotEmpty) 'status': status});
      return ResponseHelper.getList<CampaignModel>(
        r.data,
        fromJson: CampaignModel.fromJson,
      );
    } catch (e) {
      fail(e);
    }
  }

  Future<CampaignModel> create(Map<String, dynamic> payload) async {
    try {
      final r = await dio.post(_base, data: payload);
      return CampaignModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<CampaignModel> update(int id, Map<String, dynamic> payload) async {
    try {
      final r = await dio.patch('$_base$id/', data: payload);
      return CampaignModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<CampaignModel> setStatus(int id, String action) async {
    try {
      final r = await dio.post('$_base$id/$action/');
      return CampaignModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// جوایز اهداشده موتور کمپین (شانس/کد/اعتبار) — صفحه‌بندی.
  Future<Paged<CampaignGrantModel>> listGrants(int campaignId,
      {String? status, int page = 1}) async {
    try {
      final r = await dio.get('$_base$campaignId/grants/', queryParameters: {
        'page': page,
        if (status != null && status.isNotEmpty) 'status': status,
      });
      return Paged.fromJson(r.data, CampaignGrantModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  Future<CampaignGrantModel> clawbackGrant(int grantId) async {
    try {
      final r = await dio.post('${_base}grants/$grantId/clawback/');
      return CampaignGrantModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  // ------------------------------------------------------------
  // چالش مأموریتی — مرحله‌ها
  // ------------------------------------------------------------
  Future<List<ChallengeStageModel>> listStages(int campaignId) async {
    try {
      final r = await dio.get('$_base$campaignId/stages/');
      return ResponseHelper.getList<ChallengeStageModel>(
        r.data,
        fromJson: ChallengeStageModel.fromJson,
      );
    } catch (e) {
      fail(e);
    }
  }

  Future<ChallengeStageModel> createStage(
    int campaignId,
    Map<String, dynamic> payload,
  ) async {
    try {
      final r = await dio.post('$_base$campaignId/stages/', data: payload);
      return ChallengeStageModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<ChallengeStageModel> updateStage(
    int campaignId,
    int stageId,
    Map<String, dynamic> payload,
  ) async {
    try {
      final r = await dio.patch(
        '$_base$campaignId/stages/$stageId/',
        data: payload,
      );
      return ChallengeStageModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<void> deleteStage(int campaignId, int stageId) async {
    try {
      await dio.delete('$_base$campaignId/stages/$stageId/');
    } catch (e) {
      fail(e);
    }
  }

  // ------------------------------------------------------------
  // بنر — آپلود چندبخشی (اعتبارسنجی سایز سمت سرور هم انجام می‌شود)
  // ------------------------------------------------------------
  Future<CampaignModel> uploadBanner(
    int campaignId, {
    required List<int> bytes,
    required String filename,
  }) async {
    try {
      final r = await dio.post(
        '$_base$campaignId/banner/',
        data: FormData.fromMap({
          'banner_image': MultipartFile.fromBytes(bytes, filename: filename),
        }),
      );
      return CampaignModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }
}
