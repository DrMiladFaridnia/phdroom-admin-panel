// GW5-04 · staff API HR (G-01/G-02) — کسورات/مرخصی/کارانه.
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/api_list_payload.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class GhadirHrService {
  static const _base = 'api/v1/ghadir-hr/';
  final Dio _dio = ApiClient().dio;

  Future<List<Map<String, dynamic>>> _list(
    String path, {
    required int centerId,
    required int regionId,
    Map<String, dynamic>? extra,
  }) async {
    final res = await _dio.get(
      '$_base$path',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
        ...?extra,
      },
    );
    return apiListPayload(res.data);
  }

  Future<Map<String, dynamic>> _post(
    String path, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '$_base$path',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
      data: body,
    );
    final data = res.data;
    if (data is Map && data['data'] is Map) {
      return Map<String, dynamic>.from(data['data'] as Map);
    }
    throw DioException(
      requestOptions: res.requestOptions,
      message: (data is Map ? data['message'] : null)?.toString() ?? 'پاسخ نامعتبر',
    );
  }

  Future<Map<String, dynamic>> _patch(
    String path, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.patch(
      '$_base$path',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
      data: body,
    );
    final data = res.data;
    if (data is Map && data['data'] is Map) {
      return Map<String, dynamic>.from(data['data'] as Map);
    }
    throw DioException(
      requestOptions: res.requestOptions,
      message: (data is Map ? data['message'] : null)?.toString() ?? 'پاسخ نامعتبر',
    );
  }

  Future<List<Map<String, dynamic>>> listEmployees({
    required int centerId,
    required int regionId,
  }) =>
      _list('employees/', centerId: centerId, regionId: regionId);

  Future<Map<String, dynamic>> createEmployee({
    required int centerId,
    required int regionId,
    required String employeeCode,
    required String fullName,
    String jobTitle = '',
    String? hireDate,
  }) =>
      _post(
        'employees/',
        centerId: centerId,
        regionId: regionId,
        body: {
          'employee_code': employeeCode,
          'full_name': fullName,
          if (jobTitle.isNotEmpty) 'job_title': jobTitle,
          if (hireDate != null && hireDate.isNotEmpty) 'hire_date': hireDate,
        },
      );

  Future<Map<String, dynamic>> leaveBalance({
    required int employeeId,
    required int centerId,
    required int regionId,
    int? year,
  }) async {
    final res = await _dio.get(
      '${_base}employees/$employeeId/leave-balance/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
        if (year != null) 'year': year,
      },
    );
    final data = res.data;
    if (data is Map && data['data'] is Map) {
      return Map<String, dynamic>.from(data['data'] as Map);
    }
    throw DioException(
      requestOptions: res.requestOptions,
      message: 'پاسخ نامعتبر',
    );
  }

  Future<Map<String, dynamic>> createLeave({
    required int centerId,
    required int regionId,
    required int employeeId,
    required String startDate,
    required String endDate,
    String leaveType = 'annual',
    num hours = 0,
    String certificateUrl = '',
    String reason = '',
  }) =>
      _post(
        'leave-requests/',
        centerId: centerId,
        regionId: regionId,
        body: {
          'employee_id': employeeId,
          'start_date': startDate,
          'end_date': endDate,
          'leave_type': leaveType,
          'hours': hours,
          if (certificateUrl.isNotEmpty) 'certificate_url': certificateUrl,
          if (reason.isNotEmpty) 'reason': reason,
          'status': 'submitted',
        },
      );

  Future<List<Map<String, dynamic>>> listLeaves({
    required int centerId,
    required int regionId,
    int? employeeId,
  }) =>
      _list(
        'leave-requests/',
        centerId: centerId,
        regionId: regionId,
        extra: {
          if (employeeId != null) 'employee_id': employeeId,
        },
      );

  Future<List<Map<String, dynamic>>> listBonuses({
    required int centerId,
    required int regionId,
  }) =>
      _list('bonuses/', centerId: centerId, regionId: regionId);

  Future<Map<String, dynamic>> createBonus({
    required int centerId,
    required int regionId,
    required int employeeId,
    required String periodLabel,
    required num baseAmount,
    required num performanceScore,
    required num periodCoefficient,
  }) =>
      _post(
        'bonuses/',
        centerId: centerId,
        regionId: regionId,
        body: {
          'employee_id': employeeId,
          'period_label': periodLabel,
          'base_amount': baseAmount,
          'performance_score': performanceScore,
          'period_coefficient': periodCoefficient,
        },
      );

  Future<Map<String, dynamic>> setBonusStatus({
    required int id,
    required int centerId,
    required int regionId,
    required String status,
  }) =>
      _patch(
        'bonuses/$id/',
        centerId: centerId,
        regionId: regionId,
        body: {'status': status},
      );

  Future<List<Map<String, dynamic>>> listPayrollSettings({
    required int centerId,
    required int regionId,
  }) =>
      _list('payroll-settings/', centerId: centerId, regionId: regionId);

  Future<Map<String, dynamic>> addTaxBracket({
    required int year,
    required int centerId,
    required int regionId,
    required num fromAmount,
    num? toAmount,
    required num ratePercent,
  }) =>
      _post(
        'payroll-settings/$year/brackets/',
        centerId: centerId,
        regionId: regionId,
        body: {
          'from_amount': fromAmount,
          'to_amount': toAmount,
          'rate_percent': ratePercent,
        },
      );

  Future<Map<String, dynamic>> previewDeductions({
    required int centerId,
    required int regionId,
    required num gross,
    required int year,
  }) =>
      _post(
        'deductions/preview/',
        centerId: centerId,
        regionId: regionId,
        body: {'gross': gross, 'year': year},
      );
}
