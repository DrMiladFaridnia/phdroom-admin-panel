// lib/app/services/services/commerce/customer_subscription_service.dart
// سرویس مشتری اشتراک: پلن‌ها، اشتراک من، usage/features، خرید، تمدید، ارتقا.
// Endpointها از routes واقعی بک‌اند (subscriptions/api/urls.py) — حدس نیست.
// هیچ مبلغی اینجا محاسبه نمی‌شود؛ Preview/Quote فقط از سرور (§55).

import 'package:flutter/foundation.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_order_service.dart';

class CustomerSubscriptionService extends CommerceBaseService {
  static const _plans = 'api/v1/subscriptions/plans/';
  static const _base = 'api/v1/subscriptions/';

  /// انتخاب درگاه از فهرست روش‌های فعال سرور (§30/#33) — همان مسیر کیف‌پول.
  final CustomerOrderService _orders = CustomerOrderService();

  // ---------------- Plans (AllowAny) ----------------
  static Map<String, dynamic> _scope({int? centerId, int? regionId}) => {
        if (centerId != null && centerId > 0) 'center_id': centerId,
        if (regionId != null && regionId > 0) 'region_id': regionId,
      };

  Future<Paged<PlanModel>> listPlans({
    int page = 1,
    int pageSize = 20,
    String? planType,
    String? audience,
    int? centerId,
    int? regionId,
  }) async {
    print('Fetching plans with params: page=$page, pageSize=$pageSize, planType=$planType, audience=$audience, centerId=$centerId, regionId=$regionId');
    try {
      final r = await dio.get(_plans, queryParameters: {
        'page': page,
        'page_size': pageSize,
        if (planType?.isNotEmpty ?? false) 'plan_type': planType,
        if (audience?.isNotEmpty ?? false) 'audience': audience,
        ..._scope(centerId: centerId, regionId: regionId),
      });
      print('Raw response from /api/v1/subscriptions/plans/: ${r.data}');
      return Paged.fromJson(r.data, PlanModel.fromJson);
    } catch (e) {
      print('listPlans ERROR: $e');
      rethrow; // مهم!
    }
  }

  Future<Paged<PlanModel>> listAddonPlans({int page = 1}) =>
      listPlans(page: page, planType: 'ADDON');

  Future<PlanModel> planDetail(int id) async {
    try {
      final r = await dio.get('$_plans$id/');
      return PlanModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  // ---------------- My Subscriptions ----------------
  Future<List<SubscriptionModel>> mySubscriptions() async {
    try {
      final r = await dio.get('${_base}my/');
      return (unwrap(r) as List)
          .whereType<Map<String, dynamic>>()
          .map(SubscriptionModel.fromJson)
          .toList();
    } catch (e) {
      fail(e);
    }
  }

  Future<List<FeatureCatalogItem>> myFeatures() async {
    try {
      final r = await dio.get('${_base}my/features/');
      return (unwrap(r) as List)
          .whereType<Map<String, dynamic>>()
          .map(FeatureCatalogItem.fromJson)
          .toList();
    } catch (e) {
      fail(e);
    }
  }

  Future<List<SubscriptionUsageGroupModel>> myUsage() async {
    try {
      final r = await dio.get('${_base}my/usage/');
      return (unwrap(r) as List)
          .whereType<Map<String, dynamic>>()
          .map(SubscriptionUsageGroupModel.fromJson)
          .toList();
    } catch (e) {
      fail(e);
    }
  }

  // ---------------- Purchase / Renew / Cancel ----------------
  /// خرید پلن — قیمت/تخفیف/پرداخت از سرور. پاسخ شامل payment_url در صورت نیاز.
  ///
  /// `gateway`/`returnUrl` همان چیزی است که خرید دوره هم می‌فرستد: درگاه از
  /// فهرست روش‌های فعال سرور (§30/#33) و نشانی بازگشت مرورگر از درگاه (§74).
  Future<OrderPaymentResult> purchase({
    required int planId,
    bool useWallet = false,
    String? coupon,
    int? centerId,
    String? gateway,
    String? returnUrl,
  }) async {
    final body = <String, dynamic>{
      'plan_id': planId,
      'use_wallet': useWallet,
      if (coupon?.isNotEmpty ?? false) 'coupon': coupon,
      'center_id': ?centerId,
      if (returnUrl?.isNotEmpty ?? false) 'return_url': returnUrl,
    };
    final gw = gateway ?? await _orders.defaultGatewayCode();
    if (gw?.isNotEmpty ?? false) body['gateway'] = gw;
    try {
      final r = await dio.post('${_base}purchase/', data: body);
      return OrderPaymentResult.fromJson(
          unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<SubscriptionModel> renew(int subscriptionId) async {
    try {
      final r = await dio.post('${_base}$subscriptionId/renew/');
      return SubscriptionModel.fromJson(
          unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<SubscriptionModel> cancel(int subscriptionId,
      {bool immediate = true, String? reason}) async {
    try {
      final r = await dio.post('${_base}$subscriptionId/cancel/',
          data: {'immediate': immediate, if (reason != null) 'reason': reason});
      return SubscriptionModel.fromJson(
          unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// فعال/غیرفعال کردن تمدید خودکار اشتراک.
  Future<SubscriptionModel> toggleAutoRenew(
      int subscriptionId, bool enabled) async {
    try {
      final r = await dio.post('${_base}$subscriptionId/auto-renew/',
          data: {'auto_renew': enabled});
      return SubscriptionModel.fromJson(
          unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  // ---------------- Upgrade ----------------
  Future<UpgradePreviewModel> upgradePreview(
      int subscriptionId, int targetPlanId) async {
    try {
      final r = await dio.post(
        '${_base}$subscriptionId/upgrade/preview/',
        data: {'target_plan_id': targetPlanId},
      );
      return UpgradePreviewModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// ارتقا — اگر پرداخت لازم باشد OrderPaymentResult (order/payable/payment_url)
  /// و اگر نه، وضعیت اشتراک ارتقایافته در `subscription` برمی‌گردد.
  Future<UpgradeConfirmResult> upgrade(
    int subscriptionId,
    int targetPlanId, {
    String? gateway,
    String? returnUrl,
  }) async {
    final body = <String, dynamic>{
      'target_plan_id': targetPlanId,
      if (returnUrl?.isNotEmpty ?? false) 'return_url': returnUrl,
    };
    final gw = gateway ?? await _orders.defaultGatewayCode();
    if (gw?.isNotEmpty ?? false) body['gateway'] = gw;
    try {
      final r = await dio.post(
        '${_base}$subscriptionId/upgrade/',
        data: body,
      );
      final data = unwrap(r);
      if (data is Map<String, dynamic>) {
        if (data.containsKey('order_id') || data.containsKey('payable_amount')) {
          return UpgradeConfirmResult(
            order: OrderPaymentResult.fromJson(data),
          );
        }
        return UpgradeConfirmResult(
          subscription: SubscriptionModel.fromJson(data),
        );
      }
      return const UpgradeConfirmResult();
    } catch (e) {
      fail(e);
    }
  }
}

class UpgradeConfirmResult {
  final OrderPaymentResult? order;
  final SubscriptionModel? subscription;

  const UpgradeConfirmResult({this.order, this.subscription});

  bool get needsPayment =>
      order != null && (order!.paymentRequired || order!.payableAmount > 0);
}
