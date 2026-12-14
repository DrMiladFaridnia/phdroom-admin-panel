import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/app/admin/features/resources/pages/resources_manage_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:provider/provider.dart' as legacy_provider;
import 'package:resources/resources.dart';
import 'package:tenancy/tenancy.dart';

class _AllowAll implements ActionChecker {
  @override
  bool can(String code) => true;
}

class _FakeRepo implements ResourcesRepository {
  @override
  Future<List<ResourceTypeData>> listTypes({
    required int centerId,
    required int regionId,
  }) async =>
      [
        ResourceTypeData.fromJson({
          'id': 1,
          'code': 'room',
          'title_fa': 'اتاق',
          'is_active': true,
        }),
      ];

  @override
  Future<List<ResourceData>> listResources({
    required int centerId,
    required int regionId,
    int? branchId,
  }) async =>
      [
        ResourceData.fromJson({
          'id': 10,
          'name': 'اتاق تست',
          'type_id': 1,
          'type_code': 'room',
          'type_title_fa': 'اتاق',
          'capacity': 2,
          'branch_id': null,
          'attributes': {},
          'is_active': true,
          'notes': '',
        }),
      ];

  @override
  Future<ResourceData> createResource(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      ResourceData.fromJson({
        ...body,
        'id': 11,
        'type_code': 'room',
        'type_title_fa': 'اتاق',
      });

  @override
  Future<ResourceData> patchResource(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    bool confirm = false,
  }) async =>
      ResourceData.fromJson({
        'id': id,
        'name': body['name'] ?? 'x',
        'type_id': 1,
        'type_code': 'room',
        'type_title_fa': 'اتاق',
        'capacity': 1,
        'is_active': true,
        'notes': '',
        'attributes': {},
      });

  @override
  Future<void> deleteResource(
    int id, {
    required int centerId,
    required int regionId,
    bool confirm = false,
  }) async {}

  @override
  Future<ResourceImpactData> resourceImpact(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      const ResourceImpactData(
        blocked: false,
        message: '',
        futureSessions: [],
        services: [],
      );

  @override
  Future<ResourceTimelineData> resourceTimeline(
    int id, {
    required int centerId,
    required int regionId,
    String? startAt,
    String? endAt,
  }) async =>
      ResourceTimelineData(
        resourceId: id,
        startAt: startAt ?? '',
        endAt: endAt ?? '',
        blocks: const [],
      );

  @override
  Future<List<ResourceUnavailabilityData>> listUnavailability(
    int resourceId, {
    required int centerId,
    required int regionId,
  }) async =>
      const [];

  @override
  Future<ResourceUnavailabilityData> createUnavailability(
    int resourceId,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      ResourceUnavailabilityData.fromJson({
        ...body,
        'id': 1,
        'resource_id': resourceId,
      });

  @override
  Future<void> deleteUnavailability(
    int resourceId,
    int id, {
    required int centerId,
    required int regionId,
  }) async {}

  @override
  Future<UnavailabilityImpactData> unavailabilityImpact(
    int resourceId, {
    required int centerId,
    required int regionId,
    required String startAt,
    required String endAt,
  }) async =>
      const UnavailabilityImpactData(
        blocked: false,
        message: '',
        affectedSessions: [],
      );

  @override
  Future<List<ResourcePoolData>> listPools({
    required int centerId,
    required int regionId,
    int? branchId,
  }) async =>
      [
        ResourcePoolData.fromJson({
          'id': 5,
          'name': 'گروه منابع تست',
          'resource_ids': [10],
          'capacity_override': null,
        }),
      ];

  @override
  Future<ResourcePoolData> createPool(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      ResourcePoolData.fromJson({...body, 'id': 6});

  @override
  Future<ResourcePoolData> patchPool(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    bool confirm = false,
  }) async =>
      ResourcePoolData.fromJson({
        'id': id,
        'name': body['name'] ?? 'p',
        'resource_ids': body['resource_ids'] ?? [],
        'capacity_override': null,
      });

  @override
  Future<void> deletePool(
    int id, {
    required int centerId,
    required int regionId,
    bool confirm = false,
  }) async {}

  @override
  Future<ResourceImpactData> poolImpact(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      const ResourceImpactData(
        blocked: false,
        message: '',
        futureSessions: [],
        services: [],
      );

  @override
  Future<FreeResourcesResult> listFreeResources({
    required int centerId,
    required int regionId,
    required String startAt,
    required String endAt,
    int? branchId,
    int? poolId,
    bool suggest = false,
  }) async =>
      const FreeResourcesResult(free: [], suggested: null, count: 0);
}

Widget _wrap({Size size = const Size(1200, 800)}) {
  final center = CenterProvider();
  center.setCenter(centerId: 1, regionId: 1);
  return ProviderScope(
    overrides: [
      actionCheckerProvider.overrideWithValue(_AllowAll()),
      resourcesRepositoryProvider.overrideWithValue(_FakeRepo()),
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
          child: const ResourcesManageView(),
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
  testWidgets('resources manage desktop shows tabs and resource', (tester) async {
    await tester.pumpWidget(_wrap());
    await _pumpFrames(tester);
    expect(find.text(ResourcesStrings.tabResources), findsWidgets);
    // Tab label matches the pools KPI label, so both are on screen.
    expect(find.text(ResourcesStrings.tabPools), findsWidgets);
    expect(find.text('اتاق تست'), findsOneWidget);
  });

  testWidgets('resources manage mobile shows tabs', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(_wrap(size: const Size(390, 844)));
    await _pumpFrames(tester);
    expect(find.text(ResourcesStrings.tabResources), findsWidgets);
    expect(find.text(ResourcesStrings.tabPools), findsOneWidget);
  });
}
