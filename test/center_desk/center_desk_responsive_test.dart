import 'package:center_desk/center_desk.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/center_desk_dashboard_mobile_view.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/center_desk_dashboard_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/center_desk_dashboard_view.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/reception_desk_responsive_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:tenancy/tenancy.dart';

class _AllowAll implements ActionChecker {
  const _AllowAll();
  @override
  bool can(String code) => true;
}

DeskDashboardSnapshot _snap({
  required int centerId,
  required int regionId,
}) {
  return DeskDashboardSnapshot(
    todayBookings: 2,
    expiringHolds: 1,
    openIntakeRequests: 0,
    licenseWarnings: 0,
    todayAppointments: 2,
    activeSessions: 0,
    waitlistCount: 1,
    todayRevenue: 0,
    completedToday: 0,
    uniqueClientsToday: 2,
    kpiDeltas: const DeskKpiDeltas(
      appointmentsPct: 0,
      revenuePct: 0,
      waitlistPct: 0,
      sessionsPct: 0,
    ),
    kpiSparklines: const DeskKpiSparklines(),
    trendDays: 7,
    trend: const [],
    sessionStatus: const DeskSessionStatusBreakdown(
      confirmed: 1,
      completed: 0,
      canceled: 0,
      noShow: 0,
    ),
    occupancyProviders: const [],
    occupancyResources: const [],
    actionInbox: const DeskActionInbox(
      total: 3,
      rows: [],
      linkLabel: '',
      linkPath: '/desk/reception?tab=today',
    ),
    todayPipeline: const DeskDistribution(total: 0, bars: []),
    caseRisk: const DeskDistribution(total: 0, bars: []),
    workDistribution: const DeskDistribution(total: 0, bars: []),
    counselorPerformance: const [],
    followups: const [],
    todaySchedule: const [],
    hourlyLoad: const [],
    period: const DeskPeriodExtras(
      completedSessions: 0,
      noShows: 0,
      uniqueClients: 2,
      newIntakes: 0,
      openCases: 0,
    ),
    insights: const [],
    manager: const DeskManagerPanel(
      revenue: 0,
      calendarOccupancy: 0,
      cancellationRate: 0,
      unpaidBalance: 0,
    ),
    receptionist: const DeskReceptionistPanel(
      todayAppointments: 2,
      unconfirmedBookings: 0,
      waitlistCount: 1,
      openSettlements: 0,
      openIntakeRequests: 0,
      expiringHolds: 1,
    ),
    counselor: const DeskCounselorPanel(
      providerId: null,
      sessionsToday: [],
      openSoapNotes: 0,
      onlineJoinPath: '/online-meetings/join',
    ),
    alerts: const DeskAlerts(
      unpaidSessions: 0,
      unpaidBalance: 0,
      unsignedConsents: 2,
      openClinicalNotes: 1,
    ),
    asOf: 'now',
    centerId: centerId,
    regionId: regionId,
  );
}

class _FakeDeskRepo implements DeskRepository {
  @override
  Future<DeskDashboardSnapshot> fetchDashboard({
    required int centerId,
    required int regionId,
    int days = 7,
    int? providerId,
  }) async =>
      _snap(centerId: centerId, regionId: regionId);
}

class _FakeReceptionRepo implements ReceptionRepository {
  @override
  Future<WalkInBookingResult> createWalkInBooking({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> holdBody,
    String? idempotencyKey,
  }) async =>
      const WalkInBookingResult(bookingId: 1, code: 'B', status: 'confirmed');

  @override
  Future<DeskPaymentResult> collectTestPayment({
    required int centerId,
    required int regionId,
    required int orderId,
  }) async =>
      DeskPaymentResult(orderId: orderId, paymentId: 1, status: 'pending');

  @override
  Future<DeskPaymentResult> collectWalletPayment({
    required int centerId,
    required int regionId,
    required int orderId,
  }) async =>
      DeskPaymentResult(orderId: orderId, paymentId: 2, status: 'succeeded');

  @override
  Future<DeskPaymentResult> createOrderAndPayTest({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> orderBody,
  }) async =>
      const DeskPaymentResult(orderId: 3, paymentId: 3, status: 'pending');

  @override
  Future<DeskIntakeResult> createIntakeRequest({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async =>
      const DeskIntakeResult(id: 1, status: 'draft');

  @override
  Future<DeskSessionResult> checkIn({
    required int centerId,
    required int regionId,
    int? bookingId,
    int? sessionId,
    String mode = 'in_person',
  }) async =>
      const DeskSessionResult(
        id: 1,
        bookingId: 1,
        caseId: 1,
        status: 'in_progress',
      );

  @override
  Future<DeskSessionResult> oneClickIntake({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async =>
      const DeskSessionResult(
        id: 2,
        bookingId: 2,
        caseId: 2,
        status: 'scheduled',
      );

  @override
  Future<DeskQuickSettleResult> quickSettle({
    required int centerId,
    required int regionId,
    required String method,
    required int customerId,
    int? bookingId,
    String? amount,
    String? title,
  }) async =>
      DeskQuickSettleResult(
        method: method,
        status: 'succeeded',
        bookingId: bookingId,
        amount: amount ?? '0',
        trackingCode: 'T',
        receiptMethodLabel: method,
      );
}

class _FakeProfilesRepo implements ProfilesRepository {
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
      <String, dynamic>{};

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
      const [];

  @override
  Future<ProviderSummary> createProvider(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      throw UnimplementedError();

  @override
  Future<ProviderSummary> getProvider(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      throw UnimplementedError();

  @override
  Future<ProviderSummary> updateProvider(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      throw UnimplementedError();

  @override
  Future<ProviderSummary> verifyProvider(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      throw UnimplementedError();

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
      throw UnimplementedError();

  @override
  Future<void> revokeInvitation(
    int id, {
    required int centerId,
    required int regionId,
  }) async {}
}

Widget _wrap(Widget child) {
  final center = CenterProvider();
  final auth = AuthProvider();
  return ProviderScope(
    overrides: [
      actionCheckerProvider.overrideWithValue(const _AllowAll()),
      deskRepositoryProvider.overrideWithValue(_FakeDeskRepo()),
      receptionRepositoryProvider.overrideWithValue(_FakeReceptionRepo()),
      profilesRepositoryProvider.overrideWithValue(_FakeProfilesRepo()),
    ],
    child: p.MultiProvider(
      providers: [
        p.ChangeNotifierProvider<CenterProvider>.value(value: center),
        p.ChangeNotifierProvider<AuthProvider>.value(value: auth),
      ],
      child: MaterialApp(home: child),
    ),
  );
}

void main() {
  testWidgets('desk dashboard uses dedicated mobile view under 900',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(375, 812));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_wrap(const CenterDeskDashboardResponsiveView()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(CenterDeskDashboardMobileView), findsOneWidget);
    expect(find.byType(CenterDeskDashboardView), findsNothing);
  });

  testWidgets('desk dashboard uses desktop view at wide width', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_wrap(const CenterDeskDashboardResponsiveView()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(CenterDeskDashboardView), findsOneWidget);
    expect(find.byType(CenterDeskDashboardMobileView), findsNothing);
  });

  testWidgets('reception desk responsive at mobile and desktop', (tester) async {
    await tester.binding.setSurfaceSize(const Size(375, 812));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_wrap(const ReceptionDeskResponsiveView()));
    await tester.pumpAndSettle();
    expect(find.textContaining('رزرو حضوری'), findsWidgets);

    await tester.binding.setSurfaceSize(const Size(1024, 800));
    await tester.pumpWidget(_wrap(const ReceptionDeskResponsiveView()));
    await tester.pumpAndSettle();
    expect(find.textContaining(DeskStrings.oneClickIntake), findsWidgets);
  });
}
