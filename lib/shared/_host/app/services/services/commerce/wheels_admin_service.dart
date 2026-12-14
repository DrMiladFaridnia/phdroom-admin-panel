// lib/app/services/services/commerce/wheels_admin_service.dart
// گردونه‌ها â€” ادمین: لیست/ساخت/ویرایش، بخش‌ها، چرخش‌ها، تلاش مجدد اهدا.

import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/response_helper.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';

class WheelsAdminService extends CommerceBaseService {
  static const _base = 'api/v1/wheels/admin/';

  Future<List<WheelModel>> listWheels() async {
    try {
      final r = await dio.get(_base);
      return ResponseHelper.getList<WheelModel>(
        r.data,
        fromJson: WheelModel.fromJson,
      );
    } catch (e) {
      fail(e);
    }
  }

  Future<WheelModel> wheelDetail(int id) async {
    try {
      final r = await dio.get('$_base$id/');
      return WheelModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// KPI + نمودار ۱۴ روزهٔ صفحهٔ مدیریت گردونه.
  Future<WheelStatsModel> wheelStats(int id) async {
    try {
      final r = await dio.get('$_base$id/stats/');
      return WheelStatsModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<WheelModel> create(Map<String, dynamic> payload) async {
    try {
      final r = await dio.post(_base, data: payload);
      return WheelModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<WheelModel> update(int id, Map<String, dynamic> payload) async {
    try {
      final r = await dio.patch('$_base$id/', data: payload);
      return WheelModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<SegmentModel> addSegment(int wheelId, Map<String, dynamic> payload) async {
    try {
      final r = await dio.post('$_base$wheelId/segments/', data: payload);
      return SegmentModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<SegmentModel> updateSegment(
    int wheelId,
    int segmentId,
    Map<String, dynamic> payload,
  ) async {
    try {
      final r = await dio.patch('$_base$wheelId/segments/$segmentId/', data: payload);
      return SegmentModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// حذف منطقی (غیرفعال‌سازی) â€” مطابق hard-delete policy بک‌اند.
  Future<void> deactivateSegment(int wheelId, int segmentId) async {
    try {
      await dio.delete('$_base$wheelId/segments/$segmentId/');
    } catch (e) {
      fail(e);
    }
  }

  Future<Paged<SpinModel>> listSpins(
    int wheelId, {
    int page = 1,
    String? status,
  }) async {
    try {
      final r = await dio.get('$_base$wheelId/spins/', queryParameters: {
        'page': page,
        if (status?.isNotEmpty ?? false) 'status': status,
      });
      return Paged.fromJson(r.data, SpinModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  /// لیست سراسری چرخش‌ها (صفحهٔ «نتایج گردونه»)
  Future<Paged<SpinModel>> listAllSpins({
    int page = 1,
    int? wheelId,
    String? status,
  }) async {
    try {
      final r = await dio.get('api/v1/wheels/admin/spins/', queryParameters: {
        'page': page,
        if (wheelId != null) 'wheel': wheelId,
        if (status != null && status.isNotEmpty) 'status': status,
      });
      return Paged.fromJson(r.data, SpinModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  Future<SpinModel> retryGrant(int spinId) async {
    try {
      final r = await dio.post('api/v1/wheels/spins/$spinId/grant-retry/');
      return SpinModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// ثبت وضعیت تحویل جایزه فیزیکی (PENDING/PREPARING/SHIPPED/DELIVERED).
  Future<SpinModel> setDelivery(int spinId, String status, {String? note}) async {
    try {
      final r = await dio.post('api/v1/wheels/spins/$spinId/delivery/', data: {
        'status': status,
        if (note?.isNotEmpty ?? false) 'note': note,
      });
      return SpinModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// بنر گردونه — آپلود چندبخشی؛ بدون بنر، بنر کمپین مادر مصرف می‌شود.
  Future<WheelModel> uploadBanner(
    int wheelId, {
    required List<int> bytes,
    required String filename,
  }) async {
    try {
      final r = await dio.post(
        '$_base$wheelId/banner/',
        data: FormData.fromMap({
          'banner_image': MultipartFile.fromBytes(bytes, filename: filename),
        }),
      );
      return WheelModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }
}
