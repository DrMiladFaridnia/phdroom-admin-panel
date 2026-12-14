import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_dashboard_api.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_models.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_providers.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/section_clinical.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/section_finance.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/section_ops.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_dashboard_view.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/empty_hint.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/error_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/section_header.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:provider/provider.dart' as p;
import 'package:tenancy/tenancy.dart';

class _AllowAll implements ActionChecker {
  const _AllowAll();
  @override
  bool can(String code) => true;
}

class _NoFinance implements ActionChecker {
  const _NoFinance();
  @override
  bool can(String code) =>
      code != TabanActions.finance && code != TabanActions.targetEdit;
}

class _FakeApi extends TabanDashboardApi {
  _FakeApi({this.ops, this.clinical, this.finance}) : super(Dio());

  final TabanOperations? ops;
  final TabanClinical? clinical;
  final TabanFinance? finance;

  @override
  Future<TabanOperations> fetchOperations(TabanScope scope) async {
    return ops ?? TabanOperations.fromJson(const {});
  }

  @override
  Future<TabanClinical> fetchClinical(TabanScope scope) async {
    return clinical ?? TabanClinical.fromJson(const {});
  }

  @override
  Future<TabanFinance> fetchFinance(TabanScope scope) async {
    return finance ?? TabanFinance.fromJson(const {});
  }
}

class _Center extends CenterProvider {
  _Center() {
    setCenter(centerId: 46, regionId: 34);
  }
}

const _scope = TabanScope(centerId: 46, regionId: 34, period: '2026-12-06');
const _month = TabanScope(centerId: 46, regionId: 34, period: '2026-12');

Widget _wrap(
  Widget child, {
  ActionChecker checker = const _AllowAll(),
  TabanDashboardApi? api,
}) {
  return p.ChangeNotifierProvider<CenterProvider>.value(
    value: _Center(),
    child: ProviderScope(
      overrides: [
        actionCheckerProvider.overrideWithValue(checker),
        tabanDashboardApiProvider.overrideWithValue(
          api ??
              _FakeApi(
                ops: TabanOperations.fromJson({
                  'hero': {
                    'greeting': 'صبح بخیر',
                    'first_name': 'میلاد',
                    'today_total': 28,
                    'done': 11,
                    'upcoming': 17,
                    'workshops_today': 0,
                    'pending_actions_total': 0,
                  },
                  'pulse': {'score': 86, 'label': 'عالی', 'components': []},
                  'kpis': [
                    for (final k in [
                      'today_appointments',
                      'active_clients',
                      'open_cases',
                      'waitlist',
                      'revenue_month_toman',
                      'no_show_rate',
                    ])
                      {
                        'key': k,
                        'value': 1,
                        'delta': 0,
                        'spark': <num>[],
                        'better': 'up',
                      },
                  ],
                  'timeline': {
                    'start_hour': 9,
                    'end_hour': 18,
                    'rows': [],
                    'items': [],
                    'off_shift': [],
                    'now': '11:29',
                    'done_count': 0,
                    'upcoming_count': 0,
                  },
                  'actions': [null, null, null, null],
                  'rooms_live': [],
                  'online_now_count': 0,
                  'occupancy_heatmap': {
                    'rows': [],
                    'hours': [],
                    'peak': null,
                  },
                  'hourly_load': [],
                  'concurrent_capacity': 0,
                  'quality': {},
                }),
                clinical: TabanClinical.fromJson(const {}),
                finance: TabanFinance.fromJson({
                  'revenue_vs_target': {'target': null},
                  'waterfall': [],
                  'plans': [],
                  'forecast': null,
                }),
              ),
        ),
      ],
      child: MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: SingleChildScrollView(child: child),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('section header renders title and live pill', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const SectionHeader(
          index: '01',
          title: 'امروز و عملیات',
          subtitle: 'وضعیت لحظه‌ای',
          tone: TabanSectionTone.live,
        ),
      ),
    );
    expect(find.text('امروز و عملیات'), findsOneWidget);
    expect(find.text('زنده'), findsOneWidget);
  });

  testWidgets('ops section with sample JSON', (tester) async {
    await tester.pumpWidget(
      _wrap(const SectionOps(scope: _scope, canBook: false)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(SectionOps), findsOneWidget);
    expect(find.textContaining('صبح بخیر'), findsWidgets);
  });

  testWidgets('clinical empty JSON does not crash', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const SectionClinical(scope: _month),
        api: _FakeApi(clinical: TabanClinical.fromJson(const {})),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(SectionClinical), findsOneWidget);
  });

  testWidgets('finance without target builds', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const SectionFinance(scope: _month, canEditTarget: false),
        api: _FakeApi(
          finance: TabanFinance.fromJson({
            'revenue_vs_target': {'target': null},
            'forecast': null,
          }),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(SectionFinance), findsOneWidget);
  });

  testWidgets('error card shows retry', (tester) async {
    await tester.pumpWidget(
      _wrap(ErrorCard(message: 'خطا', onRetry: () {})),
    );
    expect(find.text('تلاش دوباره'), findsOneWidget);
  });

  testWidgets('empty hint copy', (tester) async {
    await tester.pumpWidget(_wrap(const EmptyHint()));
    expect(find.text('داده‌ای ثبت نشده'), findsOneWidget);
  });

  testWidgets('no finance permission hides finance section', (tester) async {
    await tester.pumpWidget(
      p.ChangeNotifierProvider<CenterProvider>.value(
        value: _Center(),
        child: ProviderScope(
          overrides: [
            actionCheckerProvider.overrideWithValue(const _NoFinance()),
            tabanDashboardApiProvider.overrideWithValue(
              _FakeApi(
                ops: TabanOperations.fromJson({
                  'hero': {'greeting': 'صبح بخیر', 'first_name': 'میلاد'},
                  'pulse': {'score': 80, 'label': 'عالی', 'components': []},
                  'kpis': [
                    for (final k in [
                      'today_appointments',
                      'active_clients',
                      'open_cases',
                      'waitlist',
                      'revenue_month_toman',
                      'no_show_rate',
                    ])
                      {
                        'key': k,
                        'value': 1,
                        'delta': 0,
                        'spark': <num>[],
                        'better': 'up',
                      },
                  ],
                  'timeline': {
                    'start_hour': 9,
                    'end_hour': 18,
                    'rows': [],
                    'items': [],
                    'off_shift': [],
                    'now': '11:00',
                    'done_count': 0,
                    'upcoming_count': 0,
                  },
                  'actions': [null, null, null, null],
                  'rooms_live': [],
                  'online_now_count': 0,
                  'occupancy_heatmap': {
                    'rows': [],
                    'hours': [],
                    'peak': null,
                  },
                  'hourly_load': [],
                  'quality': {},
                }),
              ),
            ),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(body: TabanDashboardView(embedded: true)),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(SectionFinance), findsNothing);
    expect(find.byType(SectionOps), findsOneWidget);
  });
}
