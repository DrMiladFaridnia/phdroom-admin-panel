// lib/app/services/services/matchmaking/applicant_browse_service.dart
//
// سرویس مرورگر متقاضیان برای خودِ متقاضی (توکن مشتری):
//   GET /customers/applicants/schema/ → رجیستری فیلترها (جنسیت‌آگاه)
//   GET /customers/applicants/        → لیست صفحه‌بندی‌شدهٔ جنس مخالف
// هیچ اطلاعات هویتی از بک‌اند نمی‌آید؛ صفحه فقط نمایش می‌دهد.

import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/response_helper.dart';

class ApplicantBrowseService {
  final ApiClient _apiClient = ApiClient();

  Future<Map<String, dynamic>> schema() async {
    try {
      final response = await _apiClient.dio.get('/customers/applicants/schema/');
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': ResponseHelper.extractError(e.response?.data),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> list({
    Map<String, String> query = const {},
    int page = 1,
    int pageSize = 12,
  }) async {
    try {
      final params = <String, String>{
        ...query,
        'page': '$page',
        'page_size': '$pageSize',
      };
      final response = await _apiClient.dio.get(
        '/customers/applicants/',
        queryParameters: params,
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': ResponseHelper.getRawData(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return {
        'success': false,
        'error': ResponseHelper.extractError(e.response?.data),
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }
}
