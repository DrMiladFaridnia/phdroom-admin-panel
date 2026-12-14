import "package:center_desk/center_desk.dart";
import "package:flutter_test/flutter_test.dart";

class _FakeDeskRepo implements DeskRepository {
  @override
  Future<DeskDashboardSnapshot> fetchDashboard({
    required int centerId,
    required int regionId,
    int days = 7,
    int? providerId,
  }) async =>
      DeskDashboardSnapshot(
        todayBookings: 3,
        expiringHolds: 1,
        openIntakeRequests: 2,
        licenseWarnings: 0,
        todayAppointments: 3,
        activeSessions: 1,
        waitlistCount: 4,
        todayRevenue: 250000,
        completedToday: 1,
        uniqueClientsToday: 3,
        kpiDeltas: const DeskKpiDeltas(
          appointmentsPct: 10,
          revenuePct: 5,
          waitlistPct: -20,
          sessionsPct: 0,
        ),
        kpiSparklines: const DeskKpiSparklines(
          appointments: [2, 3],
          revenue: [100000, 250000],
        ),
        trendDays: days,
        trend: const [
          DeskTrendPoint(date: "2026-11-29", appointments: 2, revenue: 100000),
        ],
        sessionStatus: const DeskSessionStatusBreakdown(
          confirmed: 2,
          completed: 1,
          canceled: 0,
          noShow: 0,
        ),
        occupancyProviders: const [],
        occupancyResources: const [],
        actionInbox: const DeskActionInbox(
          total: 0,
          rows: [],
          linkLabel: "",
          linkPath: "/desk/reception?tab=today",
        ),
        todayPipeline: const DeskDistribution(total: 0, bars: []),
        caseRisk: const DeskDistribution(total: 0, bars: []),
        workDistribution: const DeskDistribution(total: 0, bars: []),
        counselorPerformance: const [],
        followups: const [],
        todaySchedule: const [],
        hourlyLoad: const [],
        period: const DeskPeriodExtras(
          completedSessions: 1,
          noShows: 0,
          uniqueClients: 3,
          newIntakes: 2,
          openCases: 4,
        ),
        insights: const [],
        manager: const DeskManagerPanel(
          revenue: 250000,
          calendarOccupancy: 40,
          cancellationRate: 5,
          unpaidBalance: 0,
        ),
        receptionist: const DeskReceptionistPanel(
          todayAppointments: 3,
          unconfirmedBookings: 1,
          waitlistCount: 4,
          openSettlements: 0,
          openIntakeRequests: 2,
          expiringHolds: 1,
        ),
        counselor: DeskCounselorPanel(
          providerId: providerId,
          sessionsToday: const [],
          openSoapNotes: 0,
          onlineJoinPath: "/online-meetings/join",
        ),
        alerts: const DeskAlerts(
          unpaidSessions: 0,
          unpaidBalance: 0,
          unsignedConsents: 1,
          openClinicalNotes: 2,
        ),
        asOf: "2026-11-29T00:00:00Z",
        centerId: centerId,
        regionId: regionId,
      );
}

class _FakeReceptionRepo implements ReceptionRepository {
  @override
  Future<WalkInBookingResult> createWalkInBooking({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> holdBody,
    String? idempotencyKey,
  }) async =>
      const WalkInBookingResult(
        bookingId: 11,
        code: "B-11",
        status: "confirmed",
      );

  @override
  Future<DeskPaymentResult> collectTestPayment({
    required int centerId,
    required int regionId,
    required int orderId,
  }) async =>
      DeskPaymentResult(
        orderId: orderId,
        paymentId: 5,
        status: "pending",
        paymentUrl: "/pay/test",
      );

  @override
  Future<DeskPaymentResult> collectWalletPayment({
    required int centerId,
    required int regionId,
    required int orderId,
  }) async =>
      DeskPaymentResult(
        orderId: orderId,
        paymentId: 6,
        status: "succeeded",
      );

  @override
  Future<DeskPaymentResult> createOrderAndPayTest({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> orderBody,
  }) async =>
      const DeskPaymentResult(
        orderId: 9,
        paymentId: 7,
        status: "pending",
      );

  @override
  Future<DeskIntakeResult> createIntakeRequest({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async =>
      const DeskIntakeResult(id: 4, status: "draft");

  @override
  Future<DeskSessionResult> checkIn({
    required int centerId,
    required int regionId,
    int? bookingId,
    int? sessionId,
    String mode = 'in_person',
  }) async =>
      const DeskSessionResult(
        id: 8,
        bookingId: 11,
        caseId: 2,
        status: 'in_progress',
        clientName: 'مراجع',
      );

  @override
  Future<DeskSessionResult> oneClickIntake({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async =>
      const DeskSessionResult(
        id: 9,
        bookingId: 12,
        caseId: 3,
        status: 'scheduled',
        clientName: 'مراجع جدید',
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
        orderId: 1,
        paymentId: 2,
        amount: amount ?? '0',
        trackingCode: 'T-1',
        receiptMethodLabel: method,
      );
}

void main() {
  test("fake desk repository returns scoped snapshot", () async {
    final snap = await _FakeDeskRepo().fetchDashboard(centerId: 3, regionId: 4);
    expect(snap.centerId, 3);
    expect(snap.todayBookings, 3);
    expect(snap.expiringHolds, 1);
    expect(snap.waitlistCount, 4);
    expect(snap.todayRevenue, 250000);
  });

  test("DeskDashboardSnapshot.fromJson maps counters and charts", () {
    final snap = DeskDashboardSnapshot.fromJson({
      "today_bookings": 1,
      "expiring_holds": 2,
      "open_intake_requests": 3,
      "license_warnings": 4,
      "today_appointments": 1,
      "active_sessions": 5,
      "waitlist_count": 6,
      "today_revenue": 7000,
      "trend_days": 7,
      "trend": [
        {"date": "2026-12-01", "appointments": 2, "revenue": 1000},
      ],
      "session_status": {
        "confirmed": 1,
        "completed": 2,
        "canceled": 0,
        "no_show": 1,
      },
      "occupancy_providers": [
        {
          "id": 9,
          "label": "A",
          "booked_minutes": 60,
          "capacity_minutes": 480,
          "pct": 12.5,
        },
      ],
      "alerts": {
        "unpaid_sessions": 1,
        "unpaid_balance": 500,
        "unsigned_consents": 2,
        "open_clinical_notes": 3,
      },
      "as_of": "now",
      "center_id": 9,
      "region_id": 8,
    });
    expect(snap.openIntakeRequests, 3);
    expect(snap.licenseWarnings, 4);
    expect(snap.activeSessions, 5);
    expect(snap.sessionStatus.noShow, 1);
    expect(snap.occupancyProviders.single.pct, 12.5);
    expect(snap.alerts.openClinicalNotes, 3);
    expect(snap.trend.single.appointments, 2);
  });

  test("fake reception repository confirms walk-in and pays", () async {
    final repo = _FakeReceptionRepo();
    final booking = await repo.createWalkInBooking(
      centerId: 1,
      regionId: 1,
      holdBody: {"service_id": 1, "provider_id": 2, "client_id": 3},
    );
    expect(booking.status, "confirmed");
    final pay = await repo.collectTestPayment(
      centerId: 1,
      regionId: 1,
      orderId: 44,
    );
    expect(pay.orderId, 44);
    final intake = await repo.createIntakeRequest(
      centerId: 1,
      regionId: 1,
      body: {"client_id": 3, "form_response_id": 5},
    );
    expect(intake.id, 4);
  });
}
