import 'entities.dart';

abstract class OrganizationsRepository {
  Future<List<OrganizationData>> listOrganizations({
    required int centerId,
    required int regionId,
  });

  Future<OrganizationData> createOrganization({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<OrganizationData> updateOrganization(
    int id, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<List<OrgContractData>> listContracts(
    int organizationId, {
    required int centerId,
    required int regionId,
  });

  Future<OrgContractData> createContract(
    int organizationId, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<List<OrgMemberData>> listMembers(
    int organizationId, {
    required int centerId,
    required int regionId,
  });

  Future<OrgMemberData> addMember(
    int organizationId, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<Map<String, dynamic>> importMembers(
    int organizationId, {
    required int centerId,
    required int regionId,
    required List<Map<String, dynamic>> rows,
  });

  Future<Map<String, dynamic>> createMonthlyInvoice(
    int organizationId, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<List<OrgAggregateReportData>> listReports(
    int organizationId, {
    required int centerId,
    required int regionId,
  });

  Future<OrgAggregateReportData> generateReport(
    int organizationId, {
    required int centerId,
    required int regionId,
  });

  Future<List<JobDefinitionData>> listJobDefinitions({
    required int centerId,
    required int regionId,
    int? definingOrgId,
  });

  Future<JobDefinitionData> createJobDefinition({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<JobDefinitionData> updateJobDefinition(
    int id, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<void> deleteJobDefinition(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<List<JobOpportunityData>> listJobOpportunities({
    required int centerId,
    required int regionId,
    int? organizationId,
    String? status,
  });

  Future<JobOpportunityData> createJobOpportunity({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<JobOpportunityData> updateJobOpportunity(
    int id, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<JobOpportunityData> transitionJobOpportunity(
    int id, {
    required int centerId,
    required int regionId,
    required String action,
  });

  /// GW4-04 · هویت حقوقی نماینده کارفرما روی Organization.
  Future<OrganizationData> employerMe({
    required int centerId,
    required int regionId,
    int? organizationId,
  });

  Future<List<JobOpportunityData>> listEmployerOpportunities({
    required int centerId,
    required int regionId,
    int? organizationId,
    String? status,
  });

  Future<List<EmployerApplicationData>> listEmployerApplications({
    required int centerId,
    required int regionId,
    int? organizationId,
    String? status,
  });

  Future<EmployerApplicationData> inviteEmployerApplicant(
    String applicationId, {
    required int centerId,
    required int regionId,
    int? organizationId,
    Map<String, dynamic>? body,
  });

  Future<List<EmployerCaseSummaryData>> listEmployerCaseSummaries({
    required int centerId,
    required int regionId,
    int? organizationId,
  });

  Future<EmployerCaseSummaryData> createH04CaseSummary({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<EmployerCaseSummaryData> approveH04CaseSummary(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<EmployerCaseSummaryData> applyH04CaseSummary(
    int id, {
    required int centerId,
    required int regionId,
  });
}
