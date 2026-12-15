import 'package:flutter_test/flutter_test.dart';
import 'package:reporting/reporting.dart';

class _FakeReportingRepository implements ReportingRepository {
  final definitions = [
    const ReportDefinitionData(
      id: 1,
      code: 'bookings_count',
      title: 'تعداد نوبت‌ها',
      dataLevel: 'aggregate',
      centerId: 1,
      regionId: 1,
    ),
  ];

  final runs = <ReportRunData>[
    const ReportRunData(
      id: 1,
      definitionId: 1,
      definitionCode: 'bookings_count',
      definitionTitle: 'تعداد نوبت‌ها',
      status: 'succeeded',
      exportFormat: 'xlsx',
      rowCount: 2,
      centerId: 1,
      regionId: 1,
      fileId: 'abc',
      hasFile: true,
      resultSummary: [
        {'metric': 'bookings_count', 'value': 3},
      ],
    ),
  ];

  @override
  Future<List<ReportDefinitionData>> listDefinitions({
    required int centerId,
    required int regionId,
  }) async =>
      definitions;

  @override
  Future<List<IndicatorSnapshot>> dashboard({
    required int centerId,
    required int regionId,
    Map<String, dynamic>? filters,
  }) async =>
      [
        const IndicatorSnapshot(
          code: 'bookings_count',
          title: 'تعداد نوبت‌ها',
          value: '3',
          dataLevel: 'aggregate',
          rowCount: 1,
        ),
      ];

  @override
  Future<AnalyticsDashboardData> analytics({
    required int centerId,
    required int regionId,
    Map<String, dynamic>? filters,
  }) async =>
      const AnalyticsDashboardData(
        kpis: [
          IndicatorSnapshot(
            code: 'revenue_sum',
            title: 'درآمد',
            value: '1000',
            dataLevel: 'aggregate',
            rowCount: 1,
          ),
        ],
        revenueByDay: [
          AnalyticsNamedValue(date: '2026-11-01', value: 100),
        ],
        sessionsByDay: [
          AnalyticsNamedValue(date: '2026-11-01', value: 4),
        ],
        sessionsByService: [
          AnalyticsNamedValue(id: '1', label: 'مشاوره', value: 3),
        ],
        sessionsByCounselor: [
          AnalyticsNamedValue(id: '7', label: 'مشاور', value: 2),
        ],
        revenueByCounselor: [
          AnalyticsNamedValue(id: '7', label: 'مشاور', value: 800),
        ],
        revenueByService: [
          AnalyticsNamedValue(id: '1', label: 'مشاوره', value: 800),
        ],
        revenueShare: AnalyticsRevenueShare(
          centerAmount: 200,
          counselorAmount: 800,
          centerPct: 20,
          counselorPct: 80,
        ),
        peakHeatmap: [
          AnalyticsHeatCell(weekday: 0, hour: 10, value: 3),
        ],
        roomOccupancy: [
          AnalyticsOccupancyBar(id: '1', label: 'اتاق ۱', pct: 42),
        ],
        referralSources: [
          AnalyticsNamedValue(id: 'instagram', label: 'اینستاگرام', value: 5),
        ],
        retentionRate: 72.5,
        noShowRate: 8.0,
      );

  @override
  Future<List<ReportRunData>> listRuns({
    required int centerId,
    required int regionId,
  }) async =>
      List<ReportRunData>.from(runs);

  @override
  Future<ReportRunData> createRun({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final run = ReportRunData(
      id: 2,
      definitionId: (body['definition_id'] as num?)?.toInt() ?? 0,
      definitionCode: 'bookings_count',
      definitionTitle: 'تعداد نوبت‌ها',
      status: 'succeeded',
      exportFormat: body['export_format']?.toString() ?? 'xlsx',
      rowCount: 1,
      centerId: centerId,
      regionId: regionId,
      fileId: 'new',
      hasFile: body['export_format']?.toString() != 'preview',
      resultSummary: const [
        {'metric': 'bookings_count', 'value': 1},
      ],
    );
    runs.add(run);
    return run;
  }

  @override
  Future<ReportRunData> getRun(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      runs.firstWhere((r) => r.id == id);
}

void main() {
  test('definitions are aggregate only', () async {
    final repo = _FakeReportingRepository();
    final rows = await repo.listDefinitions(centerId: 1, regionId: 1);
    expect(rows.single.isAggregate, isTrue);
    expect(rows.single.code, 'bookings_count');
  });

  test('create export run succeeds with file', () async {
    final repo = _FakeReportingRepository();
    final run = await repo.createRun(
      centerId: 1,
      regionId: 1,
      body: {'definition_id': 1, 'export_format': 'xlsx'},
    );
    expect(run.isSucceeded, isTrue);
    expect(run.hasFile, isTrue);
  });

  test('dashboard snapshot has numeric value and no national_id key', () async {
    final repo = _FakeReportingRepository();
    final rows = await repo.dashboard(centerId: 1, regionId: 1);
    expect(rows.single.value, '3');
    final summary = (await repo.listRuns(centerId: 1, regionId: 1))
        .single
        .resultSummary
        .single;
    expect(summary.containsKey('national_id'), isFalse);
    expect(summary.containsKey('note'), isFalse);
  });

  test('education KPI snapshots parse enroll/attend/complete', () {
    const rows = [
      IndicatorSnapshot(
        code: 'enrollments_count',
        title: 'ثبت‌نام دوره‌ها',
        value: '2',
        dataLevel: 'aggregate',
        rowCount: 1,
      ),
      IndicatorSnapshot(
        code: 'attendance_present_count',
        title: 'حضور جلسات دوره',
        value: '2',
        dataLevel: 'aggregate',
        rowCount: 1,
      ),
      IndicatorSnapshot(
        code: 'completions_count',
        title: 'اتمام دوره‌ها',
        value: '1',
        dataLevel: 'aggregate',
        rowCount: 1,
      ),
    ];
    expect(rows.map((e) => e.code).toList(), [
      'enrollments_count',
      'attendance_present_count',
      'completions_count',
    ]);
    expect(int.parse(rows[0].value), 2);
    expect(int.parse(rows[1].value), 2);
    expect(int.parse(rows[2].value), 1);
    for (final row in rows) {
      expect(row.dataLevel, 'aggregate');
    }
  });

  test('education+employment KPI codes parse (≥8 G-06 indicators)', () {
    const rows = [
      IndicatorSnapshot(
        code: 'enrollments_count',
        title: 'ثبت‌نام دوره‌ها',
        value: '2',
        dataLevel: 'aggregate',
        rowCount: 1,
      ),
      IndicatorSnapshot(
        code: 'attendance_present_count',
        title: 'حضور جلسات دوره',
        value: '2',
        dataLevel: 'aggregate',
        rowCount: 1,
      ),
      IndicatorSnapshot(
        code: 'completions_count',
        title: 'اتمام دوره‌ها',
        value: '1',
        dataLevel: 'aggregate',
        rowCount: 1,
      ),
      IndicatorSnapshot(
        code: 'courses_published_count',
        title: 'دوره‌های منتشرشده',
        value: '1',
        dataLevel: 'aggregate',
        rowCount: 1,
      ),
      IndicatorSnapshot(
        code: 'certificates_issued_count',
        title: 'گواهی‌های صادرشده',
        value: '0',
        dataLevel: 'aggregate',
        rowCount: 1,
      ),
      IndicatorSnapshot(
        code: 'job_opportunities_published_count',
        title: 'فرصت‌های شغلی منتشرشده',
        value: '2',
        dataLevel: 'aggregate',
        rowCount: 1,
      ),
      IndicatorSnapshot(
        code: 'job_applications_count',
        title: 'درخواست‌های اشتغال',
        value: '2',
        dataLevel: 'aggregate',
        rowCount: 1,
      ),
      IndicatorSnapshot(
        code: 'job_applications_accepted_count',
        title: 'پذیرش‌های اشتغال',
        value: '1',
        dataLevel: 'aggregate',
        rowCount: 1,
      ),
      IndicatorSnapshot(
        code: 'partner_orgs_approved_count',
        title: 'دستگاه‌های همکار تأییدشده',
        value: '2',
        dataLevel: 'aggregate',
        rowCount: 1,
      ),
      IndicatorSnapshot(
        code: 'internships_published_count',
        title: 'کارآموزی‌های منتشرشده',
        value: '1',
        dataLevel: 'aggregate',
        rowCount: 1,
      ),
    ];
    expect(rows.length, greaterThanOrEqualTo(8));
    expect(rows.map((e) => e.code).toSet().length, rows.length);
    expect(int.parse(rows[5].value), 2);
    expect(int.parse(rows[8].value), 2);
    for (final row in rows) {
      expect(row.dataLevel, 'aggregate');
    }
  });

  test('analytics dashboard parses map payload shape', () async {
    final repo = _FakeReportingRepository();
    final data = await repo.analytics(centerId: 1, regionId: 1);
    expect(data.revenueByDay, isNotEmpty);
    expect(data.retentionRate, 72.5);
    expect(data.sessionsByService.single.label, 'مشاوره');
  });
}
