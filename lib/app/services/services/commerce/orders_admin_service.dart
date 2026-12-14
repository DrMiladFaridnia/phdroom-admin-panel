// lib/app/services/services/commerce/orders_admin_service.dart
// سرویس ادمین سفارش â€” لیست، جزئیات، لغو، Retry fulfillment (#23).

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/response_helper.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';

class OrdersAdminService extends CommerceBaseService {
  static const _adminList = 'api/v1/orders/admin/';

  Future<Paged<OrderModel>> listOrders({int page = 1}) async {
    try {
      final r = await dio.get(_adminList, queryParameters: {'page': page});
      return Paged.fromJson(r.data, OrderModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  /// جزئیات کامل ادمین: خریدار + پرداخت‌ها + بازپرداخت‌ها + تایم‌لاین.
  Future<OrderDetailModel> orderDetail(int id) async {
    try {
      final r = await dio.get('$_adminList$id/');
      return OrderDetailModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<OrderDetailModel> cancel(int id, {String? reason}) async {
    try {
      final r = await dio.post('$_adminList$id/cancel/',
          data: {if (reason != null) 'reason': reason});
      return OrderDetailModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// Retry fulfillment â€” idempotent سمت بک‌اند؛ فقط برای failure.
  Future<Map<String, dynamic>> retryFulfillment(int orderId) async {
    try {
      final r = await dio.post('api/v1/orders/$orderId/fulfillment/retry/');
      return Map<String, dynamic>.from(unwrap(r) as Map);
    } catch (e) {
      fail(e);
    }
  }

  Future<List<OrderModel>> fulfillmentFailures() async {
    try {
      final r = await dio.get('api/v1/ops/fulfillment-failures/');
      return ResponseHelper.getList<OrderModel>(
        r.data,
        fromJson: OrderModel.fromJson,
      );
    } catch (e) {
      fail(e);
    }
  }
}
