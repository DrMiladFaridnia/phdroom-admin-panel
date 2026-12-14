// lib/app/services/services/commerce/discounts_admin_service.dart
// تخفیف‌ها — CRUD ادمین + غیرفعال‌سازی (حذف فیزیکی در بک‌اند مسدود است)،
// واژگان هدف (§10.12)، رشتهٔ صدور کوپن و بازگرداندن/کد جایگزین (§10.13).

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';

class DiscountsAdminService extends CommerceBaseService {
  static const _base = 'api/v1/discounts/admin/';

  Future<Paged<DiscountModel>> listDiscounts({
    int page = 1,
    String q = '',
    bool couponsOnly = false,
  }) async {
    try {
      final r = await dio.get(
        _base,
        queryParameters: {
          'page': page,
          if (q.isNotEmpty) 'q': q,
          if (couponsOnly) 'coupons_only': '1',
        },
      );
      return Paged.fromJson(r.data, DiscountModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  Future<DiscountModel> create(Map<String, dynamic> payload) async {
    try {
      final r = await dio.post(_base, data: payload);
      return DiscountModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<DiscountModel> update(int id, Map<String, dynamic> payload) async {
    try {
      final r = await dio.patch('$_base$id/', data: payload);
      return DiscountModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<DiscountModel> detail(int id) async {
    try {
      final r = await dio.get('$_base$id/');
      return DiscountModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<void> deactivate(int id) async {
    try {
      await dio.post('$_base$id/deactivate/');
    } catch (e) {
      fail(e);
    }
  }

  // ------------------------------------------------------------
  // هدف تخفیف (§10.12)
  // ------------------------------------------------------------
  Future<TargetKindsModel> targetKinds() async {
    try {
      final r = await dio.get('${_base}target-kinds/');
      return TargetKindsModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// گزینه‌های یک هدف برای جعبۀ جستجو (§10.12) — سرچ سمت سرور.
  Future<List<TaxonomyOption>> taxonomyOptions(
    String kind, {
    String q = '',
    int limit = 50,
  }) async {
    try {
      final r = await dio.get(
        '${_base}taxonomy-options/',
        queryParameters: {'kind': kind, 'q': q, 'limit': limit},
      );
      return _options(unwrap(r));
    } catch (e) {
      fail(e);
    }
  }

  /// فیلترهای مخاطب صدور کوپن؛ واژگان را بک‌اند اعلام می‌کند.
  Future<List<AudienceFilter>> audienceFilters() async {
    try {
      final r = await dio.get('${_base}audience-filters/');
      final rows = unwrap(r);
      return [
        for (final j in rows is List ? rows : const [])
          AudienceFilter.fromJson(j as Map<String, dynamic>),
      ];
    } catch (e) {
      fail(e);
    }
  }

  /// گزینه‌های یک فیلتر مخاطب (§10.13) — جستجوی متقاضی/مرکز/منطقه سمت سرور.
  Future<List<TaxonomyOption>> audienceOptions(
    String key, {
    String q = '',
    int limit = 50,
  }) async {
    try {
      final r = await dio.get(
        '${_base}audience-options/',
        queryParameters: {'key': key, 'q': q, 'limit': limit},
      );
      return _options(unwrap(r));
    } catch (e) {
      fail(e);
    }
  }

  static List<TaxonomyOption> _options(dynamic rows) => [
        for (final j in rows is List ? rows : const [])
          TaxonomyOption.fromJson(j as Map<String, dynamic>),
      ];

  // ------------------------------------------------------------
  // رشتهٔ صدور کوپن (§10.13)
  // ------------------------------------------------------------
  Future<Paged<CouponBatchModel>> listBatches({int page = 1, int? discountId}) async {
    try {
      final r = await dio.get(
        '${_base}batches/',
        queryParameters: {
          'page': page,
          if (discountId != null) 'discount': discountId,
        },
      );
      return Paged.fromJson(r.data, CouponBatchModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  Future<CouponBatchModel> createBatch(Map<String, dynamic> payload) async {
    try {
      final r = await dio.post('${_base}batches/', data: payload);
      return CouponBatchModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<CouponBatchModel> batch(int id) async {
    try {
      final r = await dio.get('${_base}batches/$id/');
      return CouponBatchModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<BatchPreviewModel> previewBatch(int id) async {
    try {
      final r = await dio.post('${_base}batches/$id/preview/');
      return BatchPreviewModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// کوپن‌های اختصاصی ساخته می‌شوند — نتیجه: {created, total}
  Future<Map<String, dynamic>> issueBatch(int id) => _postMap('${_base}batches/$id/issue/');

  Future<Map<String, dynamic>> deliverBatch(int id) =>
      _postMap('${_base}batches/$id/deliver/');

  Future<void> cancelBatch(int id) async {
    try {
      await dio.post('${_base}batches/$id/cancel/');
    } catch (e) {
      fail(e);
    }
  }

  Future<Paged<DiscountGrantModel>> batchGrants(int id, {int page = 1}) async {
    try {
      final r = await dio.get(
        '${_base}batches/$id/grants/',
        queryParameters: {'page': page},
      );
      return Paged.fromJson(r.data, DiscountGrantModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  /// کوپن‌های به‌نام یک نفر (§10.13) — با سرچ روی کد و صاحبش.
  Future<Paged<DiscountGrantModel>> listGrants({
    int page = 1,
    int? customerId,
    int? userId,
    int? discountId,
    int? batchId,
    String? status,
    String q = '',
  }) async {
    try {
      final r = await dio.get(
        '${_base}grants/',
        queryParameters: {
          'page': page,
          if (customerId != null) 'customer': customerId,
          if (userId != null) 'user': userId,
          if (discountId != null) 'discount': discountId,
          if (batchId != null) 'batch': batchId,
          if (status != null && status.isNotEmpty) 'status': status,
          if (q.isNotEmpty) 'q': q,
        },
      );
      return Paged.fromJson(r.data, DiscountGrantModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  Future<DiscountGrantModel> revokeGrant(int id) async {
    try {
      final r = await dio.post('${_base}grants/$id/revoke/');
      return DiscountGrantModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  // ------------------------------------------------------------
  // مصرف تخفیف: بازگرداندن و کد جایگزین (§10.13)
  // ------------------------------------------------------------
  Future<Paged<DiscountUsageModel>> listUsages({
    int page = 1,
    int? discountId,
    String? status,
  }) async {
    try {
      final r = await dio.get(
        '${_base}usages/',
        queryParameters: {
          'page': page,
          if (discountId != null) 'discount': discountId,
          if (status != null && status.isNotEmpty) 'status': status,
        },
      );
      return Paged.fromJson(r.data, DiscountUsageModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  Future<DiscountUsageModel> restoreUsage(int id, {String note = ''}) async {
    try {
      final r = await dio.post('${_base}usages/$id/restore/', data: {'note': note});
      return DiscountUsageModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<DiscountGrantModel> reissueUsage(int id, {String note = ''}) async {
    try {
      final r = await dio.post('${_base}usages/$id/reissue/', data: {'note': note});
      return DiscountGrantModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<Map<String, dynamic>> _postMap(String path) async {
    try {
      final r = await dio.post(path);
      final data = unwrap(r);
      return data is Map<String, dynamic> ? data : const {};
    } catch (e) {
      fail(e);
    }
  }
}
