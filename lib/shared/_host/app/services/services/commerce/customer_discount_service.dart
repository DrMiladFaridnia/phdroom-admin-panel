// lib/app/services/services/commerce/customer_discount_service.dart
// اعتبارسنجی کوپن سمت مشتری — Eligibility/مبلغ فقط از سرور (§21/#65).
// توجه: کوپن نامعتبر HTTP 200 با valid=false برمی‌گردد؛ روی status شرط نگذارید.

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_order_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';

class CustomerDiscountService extends CommerceBaseService {
  static const _base = 'api/v1/discounts/';

  /// کوپن‌های قابل‌استفاده برای مشتری فعلی (فعال، در بازه، مخاطب هماهنگ).
  /// با [includeAutomatic] تخفیف‌های خودکار (بدون کد) هم در همان پاسخ می‌آیند.
  Future<List<DiscountModel>> availableDiscounts({
    bool includeAutomatic = false,
  }) async {
    try {
      final r = await dio.get(
        '${_base}available/',
        queryParameters: {if (includeAutomatic) 'include_automatic': '1'},
      );
      return (unwrap(r) as List)
          .whereType<Map<String, dynamic>>()
          .map(DiscountModel.fromJson)
          .toList();
    } catch (e) {
      fail(e);
    }
  }

  Future<CouponValidationModel> validate({
    required String code,
    required List<OrderItemPayload> items,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final r = await dio.post('${_base}validate/', data: {
        'code': code,
        'items': items.map((e) => e.toJson()).toList(),
        if (centerId != null) 'center_id': centerId,
        if (regionId != null) 'region_id': regionId,
      });
      final data = unwrap(r);
      if (data is Map<String, dynamic>) {
        return CouponValidationModel.fromJson(data);
      }
      return const CouponValidationModel(message: 'پاسخ نامعتبر سرور');
    } catch (e) {
      fail(e);
    }
  }
}
