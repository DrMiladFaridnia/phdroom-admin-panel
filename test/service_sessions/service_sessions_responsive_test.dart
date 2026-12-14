import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/app/admin/features/service_sessions/pages/service_session_detail_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/service_sessions/pages/service_session_lock_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/service_sessions/pages/service_sessions_today_responsive_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:provider/provider.dart' as p;
import 'package:service_sessions/service_sessions.dart';
import 'package:tenancy/tenancy.dart';

class _AllowAll implements ActionChecker {
  const _AllowAll();
  @override
  bool can(String code) => true;
}

ServiceSessionData _row(int id, {String status = 'in_progress', bool note = false}) =>
    ServiceSessionData.fromJson({
      'id': id,
      'booking_id': 4,
      'case_id': 9,
      'provider_id': 7,
      'start_at': '2026-01-01T10:00:00Z',
      'end_at': '2026-01-01T11:00:00Z',
      'mode': 'online',
      'attendance': 'present',
      'status': status,
      'data_class': 'clinical',
      'center_id': 1,
      'region_id': 1,
      if (note) 'note': {'id': 1, 'session': id, 'body': 'x'},
    });

class _FakeRepo implements ServiceSessionsRepository {
  @override
  Future<List<ServiceSessionData>> listSessions({
    required int centerId,
    required int regionId,
    String? date,
    String? dateFrom,
    String? dateTo,
    int? providerId,
    int? caseId,
  }) async =>
      [_row(1, status: 'scheduled')];

  @override
  Future<ServiceSessionData> getSession(
    int id, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      _row(id, note: true);

  @override
  Future<ServiceSessionData> createFromBooking({
    required int bookingId,
    int? caseId,
    String mode = 'in_person',
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      _row(2, status: 'scheduled');

  @override
  Future<ServiceSessionData> createDirect({
    required int clientId,
    required int providerId,
    required int serviceId,
    required String startAtIso,
    String mode = 'in_person',
    int? caseId,
    int? resourceId,
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      _row(3, status: 'scheduled');

  @override
  Future<ServiceSessionData> reschedule(
    int id, {
    String? startAtIso,
    String? endAtIso,
    int? providerId,
    int? resourceId,
    String? mode,
    String? status,
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      _row(id, status: 'scheduled');

  @override
  Future<ServiceSessionData> setAttendance(
    int id,
    String attendance, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      _row(id);

  @override
  Future<ServiceSessionData> saveNote(
    int id,
    String body, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      _row(id, status: 'documented', note: true);

  @override
  Future<ServiceSessionData> lock(
    int id, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      _row(id, status: 'locked', note: true);
}

Widget _wrap(Widget child, {Size size = const Size(1024, 800)}) {
  return MediaQuery(
    data: MediaQueryData(size: size),
    child: ProviderScope(
      overrides: [
        actionCheckerProvider.overrideWithValue(const _AllowAll()),
        serviceSessionsRepositoryProvider.overrideWithValue(_FakeRepo()),
      ],
      child: p.MultiProvider(
        providers: [
          p.ChangeNotifierProvider(create: (_) => CenterProvider()),
        ],
        child: MaterialApp(home: child),
      ),
    ),
  );
}

void main() {
  testWidgets('today desk desktop and mobile list the session', (tester) async {
    await tester.pumpWidget(_wrap(const ServiceSessionsTodayResponsiveView()));
    await tester.pumpAndSettle();
    expect(find.textContaining('زمان‌بندی‌شده'), findsWidgets);

    await tester.pumpWidget(
      _wrap(
        const ServiceSessionsTodayResponsiveView(),
        size: const Size(390, 800),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('زمان‌بندی‌شده'), findsWidgets);
  });

  testWidgets('detail responsive mounts on both widths', (tester) async {
    await tester.pumpWidget(
      _wrap(const ServiceSessionDetailResponsiveView(sessionId: 1)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('یادداشت جلسه'), findsWidgets);

    await tester.pumpWidget(
      _wrap(
        const ServiceSessionDetailResponsiveView(sessionId: 1),
        size: const Size(390, 800),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('یادداشت جلسه'), findsWidgets);
  });

  testWidgets('lock responsive shows lock action when note exists', (tester) async {
    await tester.pumpWidget(
      _wrap(const ServiceSessionLockResponsiveView(sessionId: 1)),
    );
    await tester.pumpAndSettle();
    // KPI title and lock button both use the same label.
    expect(find.text('قفل جلسه'), findsWidgets);
  });
}
