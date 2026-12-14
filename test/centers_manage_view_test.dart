import 'package:centers/centers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/app/admin/features/centers/pages/centers_manage_responsive_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:provider/provider.dart' as legacy_provider;
import 'package:service_catalog/service_catalog.dart';
import 'package:tenancy/tenancy.dart';

class _AllowAll implements ActionChecker {
  @override
  bool can(String code) => true;
}

class _FakeRepo implements CentersRepository {
  @override
  Future<CenterMyContextData> getMyContext(int centerId) async =>
      CenterMyContextData.fromJson({
        'account_mode': 'staff',
        'is_customer': false,
        'is_counselor': false,
        'is_staff': true,
        'roles': const [],
        'default_branch_id': 1,
        'center_id': centerId,
        'region_id': 1,
        'profile_complete': true,
      });

  @override
  Future<CenterProfileData> getMe({
    required int centerId,
    required int regionId,
  }) async =>
      CenterProfileData.fromJson({
        'id': 1,
        'cloud_center_id': centerId,
        'cloud_center_name': 'مرکز تست',
        'license_number': '',
        'technical_lead_name': 'علی',
        'public_address': 'تهران',
        'public_phone': '',
        'public_email': '',
        'primary_color': '#112233',
        'secondary_color': '',
        'logo': '',
        'custom_domain': '',
        'center_code': 'demo',
        'is_public': false,
        'accepted_methods': [],
        'working_hours': {},
        'capacity': null,
      });

  @override
  Future<CenterProfileData> patchMe(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) =>
      getMe(centerId: centerId, regionId: regionId);

  @override
  Future<List<BranchData>> listBranches({
    required int centerId,
    required int regionId,
  }) async =>
      const [];

  @override
  Future<BranchData> createBranch(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      BranchData.fromJson({
        'id': 1,
        'name': body['name'],
        'address': body['address'] ?? '',
        'is_active': true,
        'sort_order': 0,
      });

  @override
  Future<BranchData> patchBranch(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      BranchData.fromJson({
        'id': id,
        'name': 'x',
        'address': '',
        'is_active': true,
        'sort_order': 0,
      });

  @override
  Future<List<CenterModuleRow>> listModules({
    required int centerId,
    required int regionId,
  }) async =>
      [
        CenterModuleRow.fromJson({
          'module_name': 'centers',
          'is_active': true,
          'is_available': true,
          'is_core': false,
        }),
      ];

  @override
  Future<List<CenterModuleRow>> putModules(
    List<CenterModuleRow> rows, {
    required int centerId,
    required int regionId,
  }) async =>
      rows;

  @override
  Future<List<CenterRoleMappingRow>> listRoleMappings({
    required int centerId,
    required int regionId,
  }) async =>
      const [];

  @override
  Future<List<CenterRoleMappingRow>> putRoleMappings(
    List<CenterRoleMappingRow> rows, {
    required int centerId,
    required int regionId,
  }) async =>
      rows;
}

class _FakeCatalog implements ServiceCatalogRepository {
  @override
  Future<List<ServiceData>> listServices({
    required int centerId,
    required int regionId,
  }) async =>
      const [];

  @override
  Future<ServiceData> createService(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      ServiceData.fromJson({'id': 1, ...body});

  @override
  Future<ServiceData> patchService(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      ServiceData.fromJson({'id': id, ...body});

  @override
  Future<List<ServiceData>> listPublic({required int centerId}) async =>
      const [];
}

Widget _wrap({Size size = const Size(1200, 800)}) {
  final center = CenterProvider();
  center.setCenter(centerId: 1, regionId: 1);
  return ProviderScope(
    overrides: [
      actionCheckerProvider.overrideWithValue(_AllowAll()),
      centersRepositoryProvider.overrideWithValue(_FakeRepo()),
      serviceCatalogRepositoryProvider.overrideWithValue(_FakeCatalog()),
    ],
    child: legacy_provider.MultiProvider(
      providers: [
        legacy_provider.ChangeNotifierProvider(
          create: (_) => DynamicThemeProvider(),
        ),
        legacy_provider.ChangeNotifierProvider.value(value: center),
      ],
      child: MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: size),
          child: const CentersManageResponsiveView(),
        ),
      ),
    ),
  );
}

Future<void> _pumpFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 200));
}

void main() {
  testWidgets('centers manage desktop shows hub cards', (tester) async {
    await tester.pumpWidget(_wrap());
    await _pumpFrames(tester);
    expect(find.text(CentersStrings.cardProfile), findsOneWidget);
    expect(find.text(CentersStrings.cardBranches), findsOneWidget);
    expect(find.text(CentersStrings.cardCatalog), findsOneWidget);
    expect(find.text(CentersStrings.cardPolicies), findsOneWidget);
    expect(find.text(CentersStrings.cardHatef), findsOneWidget);
    expect(find.text(CentersStrings.cardSharing), findsOneWidget);
    expect(find.text(CentersStrings.cardAiModules), findsOneWidget);
    expect(find.textContaining('مرکز تست'), findsWidgets);
  });

  testWidgets('centers manage mobile width shows app hub cards', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(_wrap(size: const Size(390, 844)));
    await _pumpFrames(tester);
    expect(find.text(CentersStrings.manageTitle), findsOneWidget);
    expect(find.text('هویت و ساختار'), findsOneWidget);
    expect(find.text(CentersStrings.cardAiModules), findsOneWidget);
    expect(find.text(CentersStrings.cardBranches), findsOneWidget);
    expect(find.text(CentersStrings.cardCatalog), findsOneWidget);
  });
}
