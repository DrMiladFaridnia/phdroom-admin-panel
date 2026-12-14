// lib/app/services/services/commerce/customer_campaign_service.dart
// سرویس مشتری کمپین/گردونه: لیست فعال‌ها، جزئیات گردونه و spin.
// نتیجه spin و جایزه ۱۰۰٪ از بک‌اند (§26-#29). باقی‌مانده سهمیه از spin.

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';

class CustomerCampaignService extends CommerceBaseService {
  static const _base = 'api/v1/';

  Future<List<CampaignModel>> activeCampaigns({int? centerId, int? regionId}) async {
    try {
      final r = await dio.get('${_base}campaigns/active/', queryParameters: {
        if (centerId != null) 'center_id': centerId,
        if (regionId != null) 'region_id': regionId,
      });
      final data = unwrap(r);
      if (data is! List) return const [];
      return data.whereType<Map<String, dynamic>>().map(CampaignModel.fromJson).toList();
    } catch (e) {
      fail(e);
    }
  }

  /// ویترین صفحهٔ کمپین‌ها: شمارنده‌ها + کارت‌ها + گردونه‌های فهرست.
  Future<CampaignShowcaseModel> showcase({int? centerId, int? regionId}) async {
    try {
      final r = await dio.get('${_base}campaigns/showcase/', queryParameters: {
        if (centerId != null) 'center_id': centerId,
        if (regionId != null) 'region_id': regionId,
      });
      return CampaignShowcaseModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// وضعیت زندهٔ چالش مأموریتی (مرحله‌ها از داده واقعی مشتری سنجیده می‌شوند).
  Future<ChallengeStateModel> challengeState(int campaignId) async {
    try {
      final r = await dio.get('${_base}campaigns/challenges/$campaignId/');
      return ChallengeStateModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// دریافت جایزهٔ مرحله — بدون order یعنی همهٔ مراحل قابل دریافت.
  Future<ChallengeStateModel> claimStage(int campaignId, {int? order}) async {
    try {
      final r = await dio.post('${_base}campaigns/challenges/$campaignId/claim/',
          data: {if (order != null) 'order': order});
      return ChallengeStateModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<ChallengeInviteModel> invite(int campaignId) async {
    try {
      final r = await dio.get('${_base}campaigns/challenges/$campaignId/invite/');
      return ChallengeInviteModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<Map<String, dynamic>> acceptInvite(String code) async {
    try {
      final r = await dio.post('${_base}campaigns/invites/$code/accept/');
      final data = unwrap(r);
      return data is Map<String, dynamic> ? data : const {};
    } catch (e) {
      fail(e);
    }
  }

  Future<List<WheelModel>> activeWheels() async {
    try {
      final r = await dio.get('${_base}lucky-wheels/active/');
      final data = unwrap(r);
      if (data is! List) return const [];
      return data.whereType<Map<String, dynamic>>().map(WheelModel.fromJson).toList();
    } catch (e) {
      fail(e);
    }
  }

  Future<WheelModel> wheelDetail(int id) async {
    try {
      final r = await dio.get('${_base}lucky-wheels/$id/');
      return WheelModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// spin — idempotency_key برای جلوگیری از double-submit الزامی است.
  Future<SpinResultModel> spin({
    required int wheelId,
    required String idempotencyKey,
    String? deviceIdentifier,
  }) async {
    try {
      final r = await dio.post('${_base}lucky-wheels/$wheelId/spin/', data: {
        'idempotency_key': idempotencyKey,
        if (deviceIdentifier?.isNotEmpty ?? false)
          'device_identifier': deviceIdentifier,
      });
      return SpinResultModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// باقی‌مانده سهمیه + شانس‌های کمپین، قبل از چرخش.
  Future<SpinRemainingModel> wheelRemaining(int wheelId) async {
    try {
      final r = await dio.get('${_base}lucky-wheels/$wheelId/remaining/');
      return SpinRemainingModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// جوایز کمپین من (شانس‌ها، کوپن‌ها، اعتبارات).
  Future<Paged<CampaignGrantModel>> myGrants({int? campaignId, int page = 1}) async {
    try {
      final r = await dio.get('${_base}campaigns/my/grants/', queryParameters: {
        'page': page,
        if (campaignId != null) 'campaign': campaignId,
      });
      return Paged.fromJson(r.data, CampaignGrantModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  /// تاریخقهٔ چرخش‌های من (صفحه‌بندی).
  Future<Paged<SpinModel>> mySpins({int? wheelId, int page = 1}) async {
    try {
      final r = await dio.get('${_base}lucky-wheels/spins/my/', queryParameters: {
        'page': page,
        if (wheelId != null) 'wheel': wheelId,
      });
      return Paged.fromJson(r.data, SpinModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }
}
