import 'package:clinical_cases/clinical_cases.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/timeline/timeline_tab.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:provider/provider.dart' as p;
import 'package:tenancy/tenancy.dart';

class _AllowAll implements ActionChecker {
  const _AllowAll();
  @override
  bool can(String code) => true;
}

class _FakeCases implements ClinicalCasesRepository {
  _FakeCases({this.page});

  final CaseTimelinePage? page;

  @override
  Future<CaseTimelinePage> listTimeline(
    int caseId, {
    required int centerId,
    required int regionId,
    String? reasonCode,
    int page = 1,
    int pageSize = 40,
    List<String>? types,
  }) async =>
      this.page ??
      const CaseTimelinePage(
        results: [],
        count: 0,
        totalPages: 1,
        currentPage: 1,
        hasNext: false,
        hasPrevious: false,
      );

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _wrap(Widget child, ClinicalCasesRepository repo) {
  final center = CenterProvider();
  center.setCenter(centerId: 3, regionId: 4);
  return ProviderScope(
    overrides: [
      actionCheckerProvider.overrideWithValue(const _AllowAll()),
      clinicalCasesRepositoryProvider.overrideWithValue(repo),
    ],
    child: p.MultiProvider(
      providers: [
        p.ChangeNotifierProvider.value(value: center),
      ],
      child: MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    ),
  );
}

void main() {
  testWidgets('TimelineTab shows Persian empty state', (tester) async {
    await tester.pumpWidget(_wrap(const TimelineTab(caseId: 1), _FakeCases()));
    await tester.pumpAndSettle();
    expect(find.text('هنوز رویدادی در خط زمانی نیست'), findsOneWidget);
    expect(find.textContaining('جلسات، یادداشت‌ها'), findsOneWidget);
  });

  testWidgets('TimelineTab groups events and opens dialog on tap', (tester) async {
    final page = CaseTimelinePage(
      results: [
        CaseTimelineEventData.fromJson({
          'id': 1,
          'event_type': 'session_held',
          'event_label': 'برگزاری جلسه',
          'created_at': '2026-03-01T10:00:00Z',
          'actor_name': 'مشاور',
          'payload': {'ref_type': 'session', 'ref_id': 9},
        }),
        CaseTimelineEventData.fromJson({
          'id': 2,
          'event_type': 'note_added',
          'event_label': 'یادداشت: پیشرفت',
          'created_at': '2026-03-01T09:00:00Z',
          'payload': {'ref_type': 'note', 'ref_id': 3, 'title': 'پیشرفت'},
        }),
      ],
      count: 2,
      totalPages: 1,
      currentPage: 1,
      hasNext: false,
      hasPrevious: false,
    );
    await tester.pumpWidget(
      _wrap(const TimelineTab(caseId: 1), _FakeCases(page: page)),
    );
    await tester.pumpAndSettle();

    expect(find.text('برگزاری جلسه'), findsOneWidget);
    expect(find.text('یادداشت: پیشرفت'), findsOneWidget);
    expect(find.text('همه'), findsOneWidget);
    expect(find.text('جلسات'), findsOneWidget);

    await tester.tap(find.text('برگزاری جلسه'));
    await tester.pumpAndSettle();
    expect(find.text('بستن'), findsOneWidget);
  });
}
