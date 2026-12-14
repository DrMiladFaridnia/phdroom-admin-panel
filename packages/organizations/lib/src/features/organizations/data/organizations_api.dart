import 'package:dio/dio.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';

class OrganizationsApiRepository implements OrganizationsRepository {
  OrganizationsApiRepository(this._dio);

  final Dio _dio;

  Map<String, dynamic> _scope(int centerId, int regionId) => {
        'center_id': centerId,
        'region_id': regionId,
      };

  List<dynamic> _list(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is List) {
      return data['data'] as List;
    }
    return const [];
  }

  Map<String, dynamic> _item(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is Map) {
      return Map<String, dynamic>.from(data['data'] as Map);
    }
    return <String, dynamic>{};
  }

  @override
  Future<List<OrganizationData>> listOrganizations({
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/organizations/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => OrganizationData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<OrganizationData> createOrganization({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '/api/v1/organizations/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return OrganizationData.fromJson(_item(res));
  }

  @override
  Future<OrganizationData> updateOrganization(
    int id, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.patch(
      '/api/v1/organizations/$id/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return OrganizationData.fromJson(_item(res));
  }

  @override
  Future<List<OrgContractData>> listContracts(
    int organizationId, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/organizations/$organizationId/contracts/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => OrgContractData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<OrgContractData> createContract(
    int organizationId, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '/api/v1/organizations/$organizationId/contracts/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return OrgContractData.fromJson(_item(res));
  }

  @override
  Future<List<OrgMemberData>> listMembers(
    int organizationId, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/organizations/$organizationId/members/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => OrgMemberData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<OrgMemberData> addMember(
    int organizationId, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '/api/v1/organizations/$organizationId/members/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return OrgMemberData.fromJson(_item(res));
  }

  @override
  Future<Map<String, dynamic>> importMembers(
    int organizationId, {
    required int centerId,
    required int regionId,
    required List<Map<String, dynamic>> rows,
  }) async {
    final res = await _dio.post(
      '/api/v1/organizations/$organizationId/members/import/',
      data: {'rows': rows},
      queryParameters: _scope(centerId, regionId),
    );
    return _item(res);
  }

  @override
  Future<Map<String, dynamic>> createMonthlyInvoice(
    int organizationId, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '/api/v1/organizations/$organizationId/monthly-invoice/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return _item(res);
  }

  @override
  Future<List<OrgAggregateReportData>> listReports(
    int organizationId, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/organizations/$organizationId/reports/',
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => OrgAggregateReportData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<OrgAggregateReportData> generateReport(
    int organizationId, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/organizations/$organizationId/reports/',
      data: const {},
      queryParameters: _scope(centerId, regionId),
    );
    return OrgAggregateReportData.fromJson(_item(res));
  }

  @override
  Future<List<JobDefinitionData>> listJobDefinitions({
    required int centerId,
    required int regionId,
    int? definingOrgId,
  }) async {
    final qp = _scope(centerId, regionId);
    if (definingOrgId != null) {
      qp['defining_org_id'] = definingOrgId;
    }
    final res = await _dio.get(
      '/api/v1/organizations/job-definitions/',
      queryParameters: qp,
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => JobDefinitionData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<JobDefinitionData> createJobDefinition({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '/api/v1/organizations/job-definitions/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return JobDefinitionData.fromJson(_item(res));
  }

  @override
  Future<JobDefinitionData> updateJobDefinition(
    int id, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.patch(
      '/api/v1/organizations/job-definitions/$id/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return JobDefinitionData.fromJson(_item(res));
  }

  @override
  Future<void> deleteJobDefinition(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    await _dio.delete(
      '/api/v1/organizations/job-definitions/$id/',
      queryParameters: _scope(centerId, regionId),
    );
  }

  @override
  Future<List<JobOpportunityData>> listJobOpportunities({
    required int centerId,
    required int regionId,
    int? organizationId,
    String? status,
  }) async {
    final qp = _scope(centerId, regionId);
    if (organizationId != null) qp['organization_id'] = organizationId;
    if (status != null && status.isNotEmpty) qp['status'] = status;
    final res = await _dio.get(
      '/api/v1/organizations/opportunities/',
      queryParameters: qp,
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => JobOpportunityData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<JobOpportunityData> createJobOpportunity({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '/api/v1/organizations/opportunities/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return JobOpportunityData.fromJson(_item(res));
  }

  @override
  Future<JobOpportunityData> updateJobOpportunity(
    int id, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.patch(
      '/api/v1/organizations/opportunities/$id/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return JobOpportunityData.fromJson(_item(res));
  }

  @override
  Future<JobOpportunityData> transitionJobOpportunity(
    int id, {
    required int centerId,
    required int regionId,
    required String action,
  }) async {
    final res = await _dio.post(
      '/api/v1/organizations/opportunities/$id/$action/',
      data: const {},
      queryParameters: _scope(centerId, regionId),
    );
    return JobOpportunityData.fromJson(_item(res));
  }

  Map<String, dynamic> _employerScope(
    int centerId,
    int regionId, {
    int? organizationId,
  }) {
    final qp = _scope(centerId, regionId);
    if (organizationId != null) qp['organization_id'] = organizationId;
    return qp;
  }

  @override
  Future<OrganizationData> employerMe({
    required int centerId,
    required int regionId,
    int? organizationId,
  }) async {
    final res = await _dio.get(
      '/api/v1/organizations/employer/me/',
      queryParameters: _employerScope(
        centerId,
        regionId,
        organizationId: organizationId,
      ),
    );
    return OrganizationData.fromJson(_item(res));
  }

  @override
  Future<List<JobOpportunityData>> listEmployerOpportunities({
    required int centerId,
    required int regionId,
    int? organizationId,
    String? status,
  }) async {
    final qp = _employerScope(
      centerId,
      regionId,
      organizationId: organizationId,
    );
    if (status != null && status.isNotEmpty) qp['status'] = status;
    final res = await _dio.get(
      '/api/v1/organizations/employer/opportunities/',
      queryParameters: qp,
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => JobOpportunityData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<List<EmployerApplicationData>> listEmployerApplications({
    required int centerId,
    required int regionId,
    int? organizationId,
    String? status,
  }) async {
    final qp = _employerScope(
      centerId,
      regionId,
      organizationId: organizationId,
    );
    if (status != null && status.isNotEmpty) qp['status'] = status;
    final res = await _dio.get(
      '/api/v1/organizations/employer/applications/',
      queryParameters: qp,
    );
    return _list(res)
        .whereType<Map>()
        .map(
          (e) => EmployerApplicationData.fromJson(Map<String, dynamic>.from(e)),
        )
        .toList();
  }

  @override
  Future<EmployerApplicationData> inviteEmployerApplicant(
    String applicationId, {
    required int centerId,
    required int regionId,
    int? organizationId,
    Map<String, dynamic>? body,
  }) async {
    final res = await _dio.post(
      '/api/v1/organizations/employer/applications/$applicationId/invite/',
      data: body ?? const {},
      queryParameters: _employerScope(
        centerId,
        regionId,
        organizationId: organizationId,
      ),
    );
    return EmployerApplicationData.fromJson(_item(res));
  }

  @override
  Future<List<EmployerCaseSummaryData>> listEmployerCaseSummaries({
    required int centerId,
    required int regionId,
    int? organizationId,
  }) async {
    final res = await _dio.get(
      '/api/v1/organizations/employer/case-summaries/',
      queryParameters: _employerScope(
        centerId,
        regionId,
        organizationId: organizationId,
      ),
    );
    return _list(res)
        .whereType<Map>()
        .map(
          (e) =>
              EmployerCaseSummaryData.fromJson(Map<String, dynamic>.from(e)),
        )
        .toList();
  }

  @override
  Future<EmployerCaseSummaryData> createH04CaseSummary({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '/api/v1/organizations/h04/case-summaries/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return EmployerCaseSummaryData.fromJson(_item(res));
  }

  @override
  Future<EmployerCaseSummaryData> approveH04CaseSummary(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/organizations/h04/case-summaries/$id/approve/',
      data: const {},
      queryParameters: _scope(centerId, regionId),
    );
    return EmployerCaseSummaryData.fromJson(_item(res));
  }

  @override
  Future<EmployerCaseSummaryData> applyH04CaseSummary(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.post(
      '/api/v1/organizations/h04/case-summaries/$id/apply/',
      data: const {},
      queryParameters: _scope(centerId, regionId),
    );
    return EmployerCaseSummaryData.fromJson(_item(res));
  }
}
