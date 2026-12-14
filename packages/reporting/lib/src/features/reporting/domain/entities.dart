class ReportDefinitionData {
  const ReportDefinitionData({
    required this.id,
    required this.code,
    required this.title,
    required this.dataLevel,
    required this.centerId,
    required this.regionId,
    this.parameters = const {},
  });

  final int id;
  final String code;
  final String title;
  final String dataLevel;
  final int centerId;
  final int regionId;
  final Map<String, dynamic> parameters;

  bool get isAggregate => dataLevel == 'aggregate';

  factory ReportDefinitionData.fromJson(Map<String, dynamic> json) {
    final rawParams = json['parameters'];
    return ReportDefinitionData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['code']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      dataLevel: json['data_level']?.toString() ?? 'aggregate',
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
      parameters: rawParams is Map
          ? Map<String, dynamic>.from(rawParams)
          : const {},
    );
  }
}

class ReportRunData {
  const ReportRunData({
    required this.id,
    required this.definitionId,
    required this.definitionCode,
    required this.definitionTitle,
    required this.status,
    required this.exportFormat,
    required this.rowCount,
    required this.centerId,
    required this.regionId,
    this.fileId = '',
    this.hasFile = false,
    this.startedAt = '',
    this.finishedAt = '',
    this.resultSummary = const [],
    this.filters = const {},
    this.errorMessage = '',
  });

  final int id;
  final int definitionId;
  final String definitionCode;
  final String definitionTitle;
  final String status;
  final String exportFormat;
  final int rowCount;
  final String fileId;
  final bool hasFile;
  final String startedAt;
  final String finishedAt;
  final List<Map<String, dynamic>> resultSummary;
  final Map<String, dynamic> filters;
  final String errorMessage;
  final int centerId;
  final int regionId;

  bool get isSucceeded => status == 'succeeded';
  bool get isFailed => status == 'failed';

  factory ReportRunData.fromJson(Map<String, dynamic> json) {
    final rawSummary = json['result_summary'];
    final summary = rawSummary is List
        ? rawSummary
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];
    final rawFilters = json['filters'];
    return ReportRunData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      definitionId: (json['definition_id'] as num?)?.toInt() ?? 0,
      definitionCode: json['definition_code']?.toString() ?? '',
      definitionTitle: json['definition_title']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      exportFormat: json['export_format']?.toString() ?? '',
      rowCount: (json['row_count'] as num?)?.toInt() ?? 0,
      fileId: json['file_id']?.toString() ?? '',
      hasFile: json['has_file'] == true,
      startedAt: json['started_at']?.toString() ?? '',
      finishedAt: json['finished_at']?.toString() ?? '',
      resultSummary: summary,
      filters: rawFilters is Map
          ? Map<String, dynamic>.from(rawFilters)
          : const {},
      errorMessage: json['error_message']?.toString() ?? '',
      centerId: (json['center_id'] as num?)?.toInt() ?? -1,
      regionId: (json['region_id'] as num?)?.toInt() ?? -1,
    );
  }
}

class IndicatorSnapshot {
  const IndicatorSnapshot({
    required this.code,
    required this.title,
    required this.value,
    required this.dataLevel,
    this.rowCount = 0,
  });

  final String code;
  final String title;
  final String value;
  final String dataLevel;
  final int rowCount;

  factory IndicatorSnapshot.fromJson(Map<String, dynamic> json) {
    return IndicatorSnapshot(
      code: json['code']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      value: json['value']?.toString() ?? '0',
      dataLevel: json['data_level']?.toString() ?? 'aggregate',
      rowCount: (json['row_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class AnalyticsNamedValue {
  const AnalyticsNamedValue({
    required this.value,
    this.id = '',
    this.label = '',
    this.date = '',
  });

  final String id;
  final String label;
  final String date;
  final num value;

  factory AnalyticsNamedValue.fromJson(Map<String, dynamic> json) {
    return AnalyticsNamedValue(
      id: json['id']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      value: _asNum(json['value']),
    );
  }
}

class AnalyticsRevenueShare {
  const AnalyticsRevenueShare({
    this.centerAmount = 0,
    this.counselorAmount = 0,
    this.centerPct = 100,
    this.counselorPct = 0,
  });

  final num centerAmount;
  final num counselorAmount;
  final num centerPct;
  final num counselorPct;

  factory AnalyticsRevenueShare.fromJson(Map<String, dynamic>? json) {
    final map = json ?? const <String, dynamic>{};
    return AnalyticsRevenueShare(
      centerAmount: _asNum(map['center_amount']),
      counselorAmount: _asNum(map['counselor_amount']),
      centerPct: _asNum(map['center_pct']),
      counselorPct: _asNum(map['counselor_pct']),
    );
  }
}

class AnalyticsHeatCell {
  const AnalyticsHeatCell({
    required this.weekday,
    required this.hour,
    required this.value,
  });

  final int weekday;
  final int hour;
  final num value;

  factory AnalyticsHeatCell.fromJson(Map<String, dynamic> json) {
    return AnalyticsHeatCell(
      weekday: (json['weekday'] as num?)?.toInt() ?? 0,
      hour: (json['hour'] as num?)?.toInt() ?? 0,
      value: _asNum(json['value']),
    );
  }
}

class AnalyticsOccupancyBar {
  const AnalyticsOccupancyBar({
    required this.id,
    required this.label,
    required this.pct,
    this.bookedMinutes = 0,
    this.capacityMinutes = 0,
    this.value = 0,
  });

  final String id;
  final String label;
  final num pct;
  final num bookedMinutes;
  final num capacityMinutes;
  final num value;

  factory AnalyticsOccupancyBar.fromJson(Map<String, dynamic> json) {
    return AnalyticsOccupancyBar(
      id: json['id']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      pct: _asNum(json['pct']),
      bookedMinutes: _asNum(json['booked_minutes']),
      capacityMinutes: _asNum(json['capacity_minutes']),
      value: _asNum(json['value']),
    );
  }
}

class AnalyticsDashboardData {
  const AnalyticsDashboardData({
    this.kpis = const [],
    this.revenueByDay = const [],
    this.sessionsByDay = const [],
    this.sessionsByService = const [],
    this.sessionsByCounselor = const [],
    this.revenueByCounselor = const [],
    this.revenueByService = const [],
    this.revenueShare = const AnalyticsRevenueShare(),
    this.peakHeatmap = const [],
    this.roomOccupancy = const [],
    this.referralSources = const [],
    this.retentionRate = 0,
    this.noShowRate = 0,
  });

  final List<IndicatorSnapshot> kpis;
  final List<AnalyticsNamedValue> revenueByDay;
  final List<AnalyticsNamedValue> sessionsByDay;
  final List<AnalyticsNamedValue> sessionsByService;
  final List<AnalyticsNamedValue> sessionsByCounselor;
  final List<AnalyticsNamedValue> revenueByCounselor;
  final List<AnalyticsNamedValue> revenueByService;
  final AnalyticsRevenueShare revenueShare;
  final List<AnalyticsHeatCell> peakHeatmap;
  final List<AnalyticsOccupancyBar> roomOccupancy;
  final List<AnalyticsNamedValue> referralSources;
  final num retentionRate;
  final num noShowRate;

  factory AnalyticsDashboardData.fromJson(Map<String, dynamic> json) {
    List<AnalyticsNamedValue> series(String key) {
      final raw = json[key];
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((e) => AnalyticsNamedValue.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    final rawKpis = json['kpis'];
    final kpis = rawKpis is List
        ? rawKpis
            .whereType<Map>()
            .map((e) => IndicatorSnapshot.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <IndicatorSnapshot>[];

    final rawHeat = json['peak_heatmap'];
    final heat = rawHeat is List
        ? rawHeat
            .whereType<Map>()
            .map((e) => AnalyticsHeatCell.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <AnalyticsHeatCell>[];

    final rawRooms = json['room_occupancy'];
    final rooms = rawRooms is List
        ? rawRooms
            .whereType<Map>()
            .map(
              (e) =>
                  AnalyticsOccupancyBar.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList()
        : <AnalyticsOccupancyBar>[];

    final rawShare = json['revenue_share'];

    return AnalyticsDashboardData(
      kpis: kpis,
      revenueByDay: series('revenue_by_day'),
      sessionsByDay: series('sessions_by_day'),
      sessionsByService: series('sessions_by_service'),
      sessionsByCounselor: series('sessions_by_counselor'),
      revenueByCounselor: series('revenue_by_counselor'),
      revenueByService: series('revenue_by_service'),
      revenueShare: AnalyticsRevenueShare.fromJson(
        rawShare is Map ? Map<String, dynamic>.from(rawShare) : null,
      ),
      peakHeatmap: heat,
      roomOccupancy: rooms,
      referralSources: series('referral_sources'),
      retentionRate: _asNum(json['retention_rate']),
      noShowRate: _asNum(json['no_show_rate']),
    );
  }
}

num _asNum(dynamic value) {
  if (value is num) return value;
  if (value is String) {
    return num.tryParse(value.replaceAll(',', '').trim()) ?? 0;
  }
  return 0;
}
