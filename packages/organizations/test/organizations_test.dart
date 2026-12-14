import 'package:flutter_test/flutter_test.dart';
import 'package:organizations/organizations.dart';

class _FakeOrganizationsRepository implements OrganizationsRepository {
  final orgs = [
    const OrganizationData(
      id: 1,
      name: 'Acme',
      isActive: true,
      centerId: 1,
      regionId: 1,
    ),
  ];

  @override
  Future<List<OrganizationData>> listOrganizations({
    required int centerId,
    required int regionId,
  }) async =>
      List<OrganizationData>.from(orgs);

  @override
  Future<OrganizationData> createOrganization({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async =>
      OrganizationData(
        id: 2,
        name: body['name']?.toString() ?? '',
        nationalId: body['national_id']?.toString() ?? '',
        isActive: true,
        centerId: centerId,
        regionId: regionId,
      );

  @override
  Future<OrganizationData> updateOrganization(
    int id, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async =>
      OrganizationData(
        id: id,
        name: body['name']?.toString() ?? 'Acme',
        nationalId: body['national_id']?.toString() ?? '',
        isActive: body['is_active'] != false,
        orgCostPercent: (body['org_cost_percent'] as num?) ?? 70,
        employeeCostPercent: (body['employee_cost_percent'] as num?) ?? 30,
        employeeSessionCap: (body['employee_session_cap'] as num?)?.toInt() ?? 0,
        centerId: centerId,
        regionId: regionId,
      );

  @override
  Future<List<OrgContractData>> listContracts(
    int organizationId, {
    required int centerId,
    required int regionId,
  }) async =>
      [
        OrgContractData(
          id: 1,
          organizationId: organizationId,
          quotaUnits: 10,
          consumedUnits: 3,
          remainingUnits: 7,
          startsAt: '2026-11-01',
          endsAt: '2026-12-31',
          centerId: centerId,
          regionId: regionId,
        ),
      ];

  @override
  Future<OrgContractData> createContract(
    int organizationId, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async =>
      OrgContractData(
        id: 2,
        organizationId: organizationId,
        title: body['title']?.toString() ?? '',
        quotaUnits: (body['quota_units'] as num?)?.toInt() ?? 0,
        consumedUnits: 0,
        remainingUnits: (body['quota_units'] as num?)?.toInt() ?? 0,
        startsAt: body['starts_at']?.toString() ?? '',
        endsAt: body['ends_at']?.toString() ?? '',
        centerId: centerId,
        regionId: regionId,
      );

  @override
  Future<List<OrgMemberData>> listMembers(
    int organizationId, {
    required int centerId,
    required int regionId,
  }) async =>
      [
        OrgMemberData(
          id: 1,
          organizationId: organizationId,
          customerId: 9,
          customerDisplay: 'Ali',
          consentAt: '2026-11-30T10:00:00Z',
          centerId: centerId,
          regionId: regionId,
        ),
      ];

  @override
  Future<OrgMemberData> addMember(
    int organizationId, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async =>
      OrgMemberData(
        id: 2,
        organizationId: organizationId,
        customerId: (body['customer_id'] as num?)?.toInt() ?? 0,
        customerDisplay: '',
        consentAt: '',
        centerId: centerId,
        regionId: regionId,
      );

  @override
  Future<Map<String, dynamic>> importMembers(
    int organizationId, {
    required int centerId,
    required int regionId,
    required List<Map<String, dynamic>> rows,
  }) async =>
      {'created': rows.length, 'skipped': 0, 'errors': const []};

  @override
  Future<Map<String, dynamic>> createMonthlyInvoice(
    int organizationId, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async =>
      {
        'id': 9,
        'number': 'ORG-INV',
        'party_type': 'center',
        'party_id': organizationId,
        'amount': body['amount']?.toString() ?? '0',
        'status': 'draft',
      };

  @override
  Future<List<OrgAggregateReportData>> listReports(
    int organizationId, {
    required int centerId,
    required int regionId,
  }) async =>
      [
        OrgAggregateReportData(
          id: 1,
          organizationId: organizationId,
          periodStart: '2026-11-01',
          periodEnd: '2026-11-30',
          membersCount: 1,
          activeMembersCount: 1,
          contractsCount: 1,
          quotaUnits: 10,
          consumedUnits: 3,
          remainingUnits: 7,
          centerId: centerId,
          regionId: regionId,
        ),
      ];

  @override
  Future<OrgAggregateReportData> generateReport(
    int organizationId, {
    required int centerId,
    required int regionId,
  }) async =>
      OrgAggregateReportData(
        id: 2,
        organizationId: organizationId,
        periodStart: '2026-11-01',
        periodEnd: '2026-11-30',
        membersCount: 1,
        activeMembersCount: 1,
        contractsCount: 1,
        quotaUnits: 10,
        consumedUnits: 3,
        remainingUnits: 7,
        centerId: centerId,
        regionId: regionId,
      );

  @override
  Future<List<JobDefinitionData>> listJobDefinitions({
    required int centerId,
    required int regionId,
    int? definingOrgId,
  }) async =>
      const [];

  @override
  Future<JobDefinitionData> createJobDefinition({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async =>
      JobDefinitionData(
        id: 1,
        title: body['title']?.toString() ?? '',
        definingOrgId: (body['defining_org_id'] as num?)?.toInt() ?? 0,
        definingOrgName: '',
        status: body['status']?.toString() ?? 'draft',
        isPublic: body['is_public'] != false,
        centerId: centerId,
        regionId: regionId,
      );

  @override
  Future<JobDefinitionData> updateJobDefinition(
    int id, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async =>
      JobDefinitionData(
        id: id,
        title: body['title']?.toString() ?? '',
        definingOrgId: (body['defining_org_id'] as num?)?.toInt() ?? 0,
        definingOrgName: '',
        status: body['status']?.toString() ?? 'draft',
        isPublic: body['is_public'] != false,
        centerId: centerId,
        regionId: regionId,
      );

  @override
  Future<void> deleteJobDefinition(
    int id, {
    required int centerId,
    required int regionId,
  }) async {}

  @override
  Future<List<JobOpportunityData>> listJobOpportunities({
    required int centerId,
    required int regionId,
    int? organizationId,
    String? status,
  }) async =>
      const [];

  @override
  Future<JobOpportunityData> createJobOpportunity({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async =>
      JobOpportunityData(
        id: 1,
        title: body['title']?.toString() ?? '',
        organizationId: (body['organization_id'] as num?)?.toInt() ?? 0,
        organizationName: '',
        category: body['category']?.toString() ?? 'employment',
        status: 'draft',
        isPublic: true,
        centerId: centerId,
        regionId: regionId,
      );

  @override
  Future<JobOpportunityData> updateJobOpportunity(
    int id, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async =>
      JobOpportunityData(
        id: id,
        title: body['title']?.toString() ?? '',
        organizationId: (body['organization_id'] as num?)?.toInt() ?? 0,
        organizationName: '',
        category: body['category']?.toString() ?? 'employment',
        status: body['status']?.toString() ?? 'draft',
        isPublic: body['is_public'] != false,
        centerId: centerId,
        regionId: regionId,
      );

  @override
  Future<JobOpportunityData> transitionJobOpportunity(
    int id, {
    required int centerId,
    required int regionId,
    required String action,
  }) async =>
      JobOpportunityData(
        id: id,
        title: 't',
        organizationId: 1,
        organizationName: '',
        category: 'employment',
        status: action == 'publish' ? 'published' : action,
        isPublic: true,
        centerId: centerId,
        regionId: regionId,
      );

  @override
  Future<OrganizationData> employerMe({
    required int centerId,
    required int regionId,
    int? organizationId,
  }) async =>
      OrganizationData(
        id: organizationId ?? 1,
        name: 'Employer Org',
        nationalId: '1010101010',
        isActive: true,
        centerId: centerId,
        regionId: regionId,
      );

  @override
  Future<List<JobOpportunityData>> listEmployerOpportunities({
    required int centerId,
    required int regionId,
    int? organizationId,
    String? status,
  }) async =>
      const [];

  @override
  Future<List<EmployerApplicationData>> listEmployerApplications({
    required int centerId,
    required int regionId,
    int? organizationId,
    String? status,
  }) async =>
      const [];

  @override
  Future<EmployerApplicationData> inviteEmployerApplicant(
    String applicationId, {
    required int centerId,
    required int regionId,
    int? organizationId,
    Map<String, dynamic>? body,
  }) async =>
      EmployerApplicationData(
        id: applicationId,
        status: 'interview',
        opportunityId: '1',
        organizationId: organizationId ?? 1,
        centerId: centerId,
        regionId: regionId,
      );

  @override
  Future<List<EmployerCaseSummaryData>> listEmployerCaseSummaries({
    required int centerId,
    required int regionId,
    int? organizationId,
  }) async =>
      const [];

  @override
  Future<EmployerCaseSummaryData> createH04CaseSummary({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async =>
      EmployerCaseSummaryData(
        id: 1,
        organizationId: (body['organization_id'] as num?)?.toInt() ?? 0,
        customerId: (body['customer_id'] as num?)?.toInt() ?? 0,
        humanApproved: false,
        isEffective: false,
        draftBody: body['draft_body']?.toString() ?? '',
        centerId: centerId,
        regionId: regionId,
      );

  @override
  Future<EmployerCaseSummaryData> approveH04CaseSummary(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      EmployerCaseSummaryData(
        id: id,
        organizationId: 1,
        customerId: 1,
        humanApproved: true,
        isEffective: false,
        approvedById: 9,
        centerId: centerId,
        regionId: regionId,
      );

  @override
  Future<EmployerCaseSummaryData> applyH04CaseSummary(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      EmployerCaseSummaryData(
        id: id,
        organizationId: 1,
        customerId: 1,
        humanApproved: true,
        isEffective: true,
        approvedById: 9,
        appliedAt: '2026-01-01T00:00:00Z',
        centerId: centerId,
        regionId: regionId,
      );
}

void main() {
  test('fake list organizations', () async {
    final repo = _FakeOrganizationsRepository();
    final rows = await repo.listOrganizations(centerId: 1, regionId: 1);
    expect(rows.single.name, 'Acme');
  });

  test('fake contract remaining', () async {
    final repo = _FakeOrganizationsRepository();
    final rows = await repo.listContracts(1, centerId: 1, regionId: 1);
    expect(rows.single.remainingUnits, 7);
  });

  test('fake aggregate numbers only keys via entity', () async {
    final repo = _FakeOrganizationsRepository();
    final report = await repo.generateReport(1, centerId: 1, regionId: 1);
    expect(report.membersCount, 1);
    expect(report.quotaUnits, 10);
  });

  test('KariyabApplicantData parses O-06 flag', () {
    final row = KariyabApplicantData.fromJson({
      'id': 3,
      'status': 'education_redirect',
      'membership_status': 'unpaid',
      'applicant_degree': 'دیپلم',
      'o06_active': true,
      'jobs': [
        {'job_definition_id': 9, 'o06_active': true},
      ],
      'center_id': 1,
      'region_id': 2,
    });
    expect(row.o06Active, isTrue);
    expect(row.jobs, hasLength(1));
  });

  test('EmployerCaseSummaryData parses H-04 gate fields', () {
    final row = EmployerCaseSummaryData.fromJson({
      'id': 4,
      'organization_id': 2,
      'customer_id': 8,
      'application_id': 11,
      'draft_body': 'خلاصه',
      'human_approved': true,
      'approved_by_id': 3,
      'applied_at': '2026-12-14T00:00:00Z',
      'is_effective': true,
      'center_id': 1,
      'region_id': 2,
    });
    expect(row.humanApproved, isTrue);
    expect(row.approvedById, 3);
    expect(row.isEffective, isTrue);
  });
}
