import 'package:assessments/assessments.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/app/admin/features/assessments/pages/assessments_instruments_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/assessments/pages/assessments_progress_responsive_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:provider/provider.dart' as p;
import 'package:tenancy/tenancy.dart';

class _AllowAll implements ActionChecker {
  const _AllowAll();
  @override
  bool can(String code) => true;
}

class _FakeRepo implements AssessmentsRepository {
  @override
  Future<List<AssessmentInstrumentData>> listInstruments({
    required int centerId,
    required int regionId,
  }) async =>
      [
        AssessmentInstrumentData.fromJson({
          'id': 1,
          'name': 'PHQ-demo',
          'version': 1,
          'scoring_schema': {
            'questions': {
              'q1': {
                'options': {'0': 0, '1': 1},
              },
            },
          },
          'data_class': 'clinical',
          'is_active': true,
          'center_id': centerId,
          'region_id': regionId,
        }),
      ];

  @override
  Future<AssessmentInstrumentData> createInstrument(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      (await listInstruments(centerId: centerId, regionId: regionId)).first;

  @override
  Future<AssessmentInstrumentData> updateInstrument(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      (await listInstruments(centerId: centerId, regionId: regionId)).first;

  @override
  Future<void> deleteInstrument(
    int id, {
    required int centerId,
    required int regionId,
  }) async {}

  @override
  Future<List<AssessmentResultData>> listResults({
    required int clinicalCaseId,
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      [
        AssessmentResultData.fromJson({
          'id': 3,
          'clinical_case': clinicalCaseId,
          'instrument': 1,
          'instrument_name': 'PHQ-demo',
          'instrument_version': 1,
          'answers': {'q1': '1'},
          'score': {'total': 1},
          'taken_at': '2026-01-01T00:00:00Z',
          'center_id': centerId,
          'region_id': regionId,
        }),
      ];

  @override
  Future<AssessmentResultData> administer(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
    String? reasonCode,
  }) async =>
      (await listResults(
        clinicalCaseId: body['clinical_case_id'] as int,
        centerId: centerId,
        regionId: regionId,
      )).first;
}

Widget _wrap(Widget child, {Size size = const Size(1024, 800)}) {
  return MediaQuery(
    data: MediaQueryData(size: size),
    child: ProviderScope(
      overrides: [
        actionCheckerProvider.overrideWithValue(const _AllowAll()),
        assessmentsRepositoryProvider.overrideWithValue(_FakeRepo()),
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
  testWidgets('instruments responsive desktop shows name', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AssessmentsInstrumentsResponsiveView(),
        size: const Size(1024, 800),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('PHQ-demo'), findsOneWidget);
  });

  testWidgets('instruments responsive mobile shows name', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AssessmentsInstrumentsResponsiveView(),
        size: const Size(390, 800),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('PHQ-demo'), findsOneWidget);
  });

  testWidgets('progress responsive mounts', (tester) async {
    await tester.pumpWidget(
      _wrap(const AssessmentsProgressResponsiveView()),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('پرونده'), findsWidgets);
  });
}
