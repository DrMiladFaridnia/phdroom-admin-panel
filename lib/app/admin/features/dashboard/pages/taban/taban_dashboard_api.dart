// کلاینت داشبورد تابان. پاسخ {success,data} را اینترسپتور هم باز می‌کند.

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_models.dart';

@immutable
class TabanScope {
  const TabanScope({
    required this.centerId,
    required this.regionId,
    required this.period,
    this.branchId,
  });

  final int centerId;
  final int regionId;
  final int? branchId;
  final String period;

  Map<String, dynamic> query({bool asDate = false, bool asMonth = false}) {
    return {
      'center_id': centerId,
      'region_id': regionId,
      if (branchId != null && branchId! > 0) 'branch_id': branchId,
      if (asDate) 'date': period,
      if (asMonth) 'month': period,
    };
  }

  @override
  bool operator ==(Object other) =>
      other is TabanScope &&
      other.centerId == centerId &&
      other.regionId == regionId &&
      other.branchId == branchId &&
      other.period == period;

  @override
  int get hashCode => Object.hash(centerId, regionId, branchId, period);
}

class TabanDashboardApi {
  TabanDashboardApi([Dio? dio]) : _dio = dio ?? ApiClient().dio;

  final Dio _dio;

  static const _ops = '/api/v1/dashboard/taban/operations/';
  static const _clinical = '/api/v1/dashboard/taban/clinical/';
  static const _finance = '/api/v1/dashboard/taban/finance/';
  static const _target = '/api/v1/dashboard/taban/revenue-target/';

  Future<TabanOperations> fetchOperations(TabanScope scope) async {
    final res = await _dio.get(
      _ops,
      queryParameters: scope.query(asDate: true),
    );
    return TabanOperations.fromJson(res.data);
  }

  Future<TabanClinical> fetchClinical(TabanScope scope) async {
    final res = await _dio.get(
      _clinical,
      queryParameters: scope.query(asMonth: true),
    );
    return TabanClinical.fromJson(res.data);
  }

  Future<TabanFinance> fetchFinance(TabanScope scope) async {
    final res = await _dio.get(
      _finance,
      queryParameters: scope.query(asMonth: true),
    );
    return TabanFinance.fromJson(res.data);
  }

  Future<void> putRevenueTarget({
    required TabanScope scope,
    required int jalaliYear,
    required int jalaliMonth,
    required int amountToman,
  }) async {
    await _dio.put(
      _target,
      queryParameters: scope.query(),
      data: {
        'jalali_year': jalaliYear,
        'jalali_month': jalaliMonth,
        'amount_toman': amountToman,
        'branch_id': scope.branchId,
      },
    );
  }
}

String tabanErrorText(Object error) {
  if (error is DioException) {
    final inner = error.error;
    if (inner is ApiError && inner.message.trim().isNotEmpty) {
      return inner.message.trim();
    }
  }
  return 'دریافت اطلاعات ناموفق بود';
}
