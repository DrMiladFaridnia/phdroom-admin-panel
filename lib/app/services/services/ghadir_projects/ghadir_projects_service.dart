// GHX-04 · staff device/social projects API (C-07).
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/api_list_payload.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class GhadirProjectsService {
  GhadirProjectsService({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  final Dio _dio;
  static const _base = '/api/v1/organizations/';

  Future<List<Map<String, dynamic>>> listProjects({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '${_base}projects/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
    );
    return apiListPayload(res.data);
  }

  Future<Map<String, dynamic>> createProject({
    required int centerId,
    required int regionId,
    required int organizationId,
    required String title,
    String description = '',
    String needDefinition = '',
    String status = 'draft',
    bool isPublic = true,
  }) async {
    final res = await _dio.post(
      '${_base}projects/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
      data: {
        'organization_id': organizationId,
        'title': title,
        'description': description,
        'need_definition': needDefinition,
        'status': status,
        'is_public': isPublic,
      },
    );
    return apiMapPayload(res.data);
  }

  Future<Map<String, dynamic>> patchProject({
    required int id,
    required int centerId,
    required int regionId,
    required Map<String, dynamic> data,
  }) async {
    final res = await _dio.patch(
      '${_base}projects/$id/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
      data: data,
    );
    return apiMapPayload(res.data);
  }

  Future<List<Map<String, dynamic>>> listBids({
    required int projectId,
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '${_base}projects/$projectId/bids/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
    );
    return apiListPayload(res.data);
  }

  Future<Map<String, dynamic>> registerVolunteer({
    required int projectId,
    required int centerId,
    required int regionId,
    required int customerId,
    String note = '',
    String status = 'accepted',
  }) async {
    final res = await _dio.post(
      '${_base}projects/$projectId/bids/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
      data: {
        'customer_id': customerId,
        'note': note,
        'status': status,
      },
    );
    return apiMapPayload(res.data);
  }

  Future<Map<String, dynamic>> hoursReport({
    required int projectId,
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '${_base}projects/$projectId/hours/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
    );
    return apiMapPayload(res.data);
  }

  Future<Map<String, dynamic>> logHours({
    required int projectId,
    required int centerId,
    required int regionId,
    required int customerId,
    required num hours,
    String? workDate,
    String note = '',
  }) async {
    final res = await _dio.post(
      '${_base}projects/$projectId/hours/',
      queryParameters: {'center_id': centerId, 'region_id': regionId},
      data: {
        'customer_id': customerId,
        'hours': hours,
        if (workDate != null) 'work_date': workDate,
        'note': note,
      },
    );
    return apiMapPayload(res.data);
  }
}
