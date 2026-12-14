import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/app/admin/features/profiles/pages/clients_admin_view.dart';
import 'package:smart_admin_app/app/admin/features/profiles/pages/invitations_admin_view.dart';
import 'package:smart_admin_app/app/admin/features/profiles/pages/providers_admin_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as legacy_provider;
import 'package:tenancy/tenancy.dart';

class _AllowAll implements ActionChecker {
  @override
  bool can(String code) => true;
}

class _FakeRepo implements ProfilesRepository {
  @override
  Future<ClientSummary> createClient(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      const ClientSummary(
        id: 99,
        clientId: 99,
        fullName: 'مراجع جدید',
        status: 'active',
      );

  @override
  Future<InvitationSummary> createInvitation(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      InvitationSummary(
        id: 1,
        targetType: 'client',
        expiresAt: '2099-01-01',
        usedCount: 0,
        maxUses: 1,
        rawCode: 'ABCD1234',
      );

  @override
  Future<ProviderSummary> createProvider(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      const ProviderSummary(
        id: 1,
        fullName: 'Test',
        isVerified: false,
        licenseExpiringSoon: false,
      );

  @override
  Future<ProviderSummary> getProvider(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      const ProviderSummary(
        id: 1,
        fullName: 'دکتر تست',
        isVerified: true,
        licenseExpiringSoon: false,
        specialties: ['اضطراب'],
        sessionFee: 500000,
      );

  @override
  Future<ProviderSummary> updateProvider(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      ProviderSummary(
        id: id,
        fullName: 'دکتر تست',
        isVerified: true,
        licenseExpiringSoon: false,
        specialties: (body['specialties'] as List?)
                ?.map((e) => '$e')
                .toList() ??
            const [],
        sessionFee: body['session_fee'] as num?,
        commissionPercent: body['commission_percent'] as num?,
      );

  @override
  Future<ProviderSummary> verifyProvider(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      const ProviderSummary(
        id: 1,
        fullName: 'دکتر تست',
        isVerified: true,
        licenseExpiringSoon: false,
      );

  @override
  Future<Map<String, dynamic>> getClient(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      {'id': id, 'full_name': 'Ali', 'customer_id': 9};

  @override
  Future<Map<String, dynamic>> updateClient(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      {'id': id, 'full_name': body['full_name'] ?? 'Ali', 'customer_id': 9};

  @override
  Future<List<ClientSummary>> listClients({
    required int centerId,
    required int regionId,
  }) async =>
      [
        const ClientSummary(
          id: 1,
          clientId: 10,
          fullName: 'علی تست',
          status: 'active',
        ),
      ];

  @override
  Future<List<ClientSummary>> listStudentBank({
    required int centerId,
    required int regionId,
    String? q,
    String? status,
    String? dossierStatus,
    bool? hasDossier,
  }) =>
      listClients(centerId: centerId, regionId: regionId);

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
  Future<List<InvitationSummary>> listInvitations({
    required int centerId,
    required int regionId,
  }) async =>
      [
        const InvitationSummary(
          id: 1,
          targetType: 'client',
          expiresAt: '2099-01-01T00:00:00Z',
          usedCount: 0,
          maxUses: 1,
        ),
      ];

  @override
  Future<List<ProviderSummary>> listProviders({
    required int centerId,
    required int regionId,
  }) async =>
      [
        const ProviderSummary(
          id: 1,
          fullName: 'دکتر تست',
          isVerified: true,
          licenseExpiringSoon: false,
        ),
      ];

  @override
  Future<void> revokeInvitation(
    int id, {
    required int centerId,
    required int regionId,
  }) async {}
}

Widget _wrap(Widget child, {Size size = const Size(1200, 800)}) {
  final center = CenterProvider();
  center.setCenter(centerId: 1, regionId: 1);
  return ProviderScope(
    overrides: [
      actionCheckerProvider.overrideWithValue(_AllowAll()),
      profilesRepositoryProvider.overrideWithValue(_FakeRepo()),
    ],
    child: legacy_provider.MultiProvider(
      providers: [
        legacy_provider.ChangeNotifierProvider(create: (_) => DynamicThemeProvider()),
        legacy_provider.ChangeNotifierProvider.value(value: center),
      ],
      child: MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: size),
          child: child,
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
  testWidgets('clients list desktop shows name', (tester) async {
    await tester.pumpWidget(_wrap(const ClientsAdminView()));
    await _pumpFrames(tester);
    expect(find.text('علی تست'), findsWidgets);
  });

  testWidgets('clients list mobile width', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      _wrap(const ClientsAdminView(), size: const Size(390, 844)),
    );
    await _pumpFrames(tester);
    expect(find.textContaining('علی'), findsWidgets);
  });

  testWidgets('providers list shows doctor', (tester) async {
    await tester.pumpWidget(_wrap(const ProvidersAdminView()));
    await _pumpFrames(tester);
    expect(find.text('دکتر تست'), findsWidgets);
  });

  testWidgets('invitations list shows type', (tester) async {
    await tester.pumpWidget(_wrap(const InvitationsAdminView()));
    await _pumpFrames(tester);
    expect(find.text('مراجع'), findsWidgets);
  });
}
