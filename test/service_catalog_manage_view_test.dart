import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/app/admin/features/service_catalog/pages/service_catalog_manage_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as legacy_provider;
import 'package:providers/providers.dart';
import 'package:service_catalog/service_catalog.dart';
import 'package:tenancy/tenancy.dart';

class _AllowAll implements ActionChecker {
  @override
  bool can(String code) => true;
}

class _FakeCatalog implements ServiceCatalogRepository {
  @override
  Future<List<ServiceData>> listServices({
    required int centerId,
    required int regionId,
  }) async =>
      [
        ServiceData.fromJson({
          'id': 1,
          'name': 'مشاوره فردی',
          'description': '',
          'duration_minutes': 45,
          'base_price': 100000,
          'currency': 'IRT',
          'delivery_modes': ['online'],
          'is_active': true,
          'sort_order': 0,
          'center_id': centerId,
          'region_id': regionId,
        }),
      ];

  @override
  Future<ServiceData> createService(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      ServiceData.fromJson({
        ...body,
        'id': 2,
        'center_id': centerId,
        'region_id': regionId,
      });

  @override
  Future<ServiceData> patchService(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      (await listServices(centerId: centerId, regionId: regionId)).first;

  @override
  Future<List<ServiceData>> listPublic({required int centerId}) async =>
      listServices(centerId: centerId, regionId: 1);
}

class _FakeProviderServices implements ProviderServicesRepository {
  @override
  Future<List<ProviderServiceLink>> listServices(
    int providerId, {
    required int centerId,
    required int regionId,
  }) async =>
      [
        ProviderServiceLink.fromJson({
          'id': 1,
          'service_id': 1,
          'center_id': centerId,
          'region_id': regionId,
          'is_active': true,
        }),
      ];

  @override
  Future<List<ProviderServiceLink>> putServices(
    int providerId,
    List<ProviderServiceLink> links, {
    required int centerId,
    required int regionId,
  }) async =>
      links;

  @override
  Future<List<ExpiringLicenseRow>> listExpiringLicenses({
    required int centerId,
    required int regionId,
    int withinDays = 30,
  }) async =>
      [
        ExpiringLicenseRow.fromJson({
          'id': 9,
          'full_name': 'سارا',
          'license_number': 'L-9',
          'license_expires_at': '2026-12-10',
          'license_expired': false,
          'license_expiring_soon': true,
        }),
      ];
}

class _FakeProfiles implements ProfilesRepository {
  @override
  Future<List<ClientSummary>> listClients({
    required int centerId,
    required int regionId,
  }) async =>
      const [];

  @override
  Future<List<ClientSummary>> listStudentBank({
    required int centerId,
    required int regionId,
    String? q,
    String? status,
    String? dossierStatus,
    bool? hasDossier,
  }) async =>
      const [];

  @override
  Future<List<int>> exportStudentBank({
    required int centerId,
    required int regionId,
    String export = 'xlsx',
    String? q,
    String? status,
    String? dossierStatus,
    bool? hasDossier,
  }) async =>
      const [];

  @override
  Future<ClientSummary> createClient(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      throw UnimplementedError();

  @override
  Future<Map<String, dynamic>> getClient(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      {};

  @override
  Future<Map<String, dynamic>> updateClient(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      {'id': id, ...body};

  @override
  Future<List<ProviderSummary>> listProviders({
    required int centerId,
    required int regionId,
  }) async =>
      [
        ProviderSummary.fromJson({
          'id': 3,
          'full_name': 'علی پزشک',
          'is_verified': true,
          'license_expiring_soon': false,
        }),
      ];

  @override
  Future<ProviderSummary> createProvider(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      (await listProviders(centerId: centerId, regionId: regionId)).first;

  @override
  Future<ProviderSummary> getProvider(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      (await listProviders(centerId: centerId, regionId: regionId)).first;

  @override
  Future<ProviderSummary> updateProvider(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      (await listProviders(centerId: centerId, regionId: regionId)).first;

  @override
  Future<ProviderSummary> verifyProvider(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      (await listProviders(centerId: centerId, regionId: regionId)).first;

  @override
  Future<List<InvitationSummary>> listInvitations({
    required int centerId,
    required int regionId,
  }) async =>
      const [];

  @override
  Future<InvitationSummary> createInvitation(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      InvitationSummary.fromJson({
        'id': 1,
        'target_type': 'client',
        'expires_at': '2026-12-01',
        'used_count': 0,
        'max_uses': 1,
      });

  @override
  Future<void> revokeInvitation(
    int id, {
    required int centerId,
    required int regionId,
  }) async {}
}

Widget _wrap({Size size = const Size(1200, 800)}) {
  final center = CenterProvider();
  center.setCenter(centerId: 1, regionId: 1);
  return ProviderScope(
    overrides: [
      actionCheckerProvider.overrideWithValue(_AllowAll()),
      serviceCatalogRepositoryProvider.overrideWithValue(_FakeCatalog()),
      providerServicesRepositoryProvider
          .overrideWithValue(_FakeProviderServices()),
      profilesRepositoryProvider.overrideWithValue(_FakeProfiles()),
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
          child: const Scaffold(
            body: ServiceCatalogManageView(embedded: true),
          ),
        ),
      ),
    ),
  );
}

Future<void> _pumpFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('service catalog manage desktop shows tabs and service',
      (tester) async {
    await tester.pumpWidget(_wrap());
    await _pumpFrames(tester);
    expect(find.text('خدمات'), findsWidgets);
    expect(find.text('تخصیص‌ها'), findsOneWidget);
    expect(find.text('پروانه‌ها'), findsOneWidget);
    expect(find.textContaining('مشاوره فردی'), findsWidgets);
  });

  testWidgets('service catalog manage mobile width shows tabs', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(_wrap(size: const Size(390, 844)));
    await _pumpFrames(tester);
    expect(find.text('تخصیص‌ها'), findsOneWidget);
    expect(find.text('پروانه‌ها'), findsOneWidget);
  });
}
