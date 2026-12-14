class DeskTrendPoint {
  const DeskTrendPoint({
    required this.date,
    required this.appointments,
    required this.revenue,
  });

  final String date;
  final int appointments;
  final int revenue;

  factory DeskTrendPoint.fromJson(Map<String, dynamic> json) {
    return DeskTrendPoint(
      date: json["date"]?.toString() ?? "",
      appointments: (json["appointments"] as num?)?.toInt() ?? 0,
      revenue: (json["revenue"] as num?)?.toInt() ?? 0,
    );
  }
}

class DeskSessionStatusBreakdown {
  const DeskSessionStatusBreakdown({
    required this.confirmed,
    required this.completed,
    required this.canceled,
    required this.noShow,
  });

  final int confirmed;
  final int completed;
  final int canceled;
  final int noShow;

  int get total => confirmed + completed + canceled + noShow;

  factory DeskSessionStatusBreakdown.fromJson(Map<String, dynamic>? json) {
    final map = json ?? const <String, dynamic>{};
    return DeskSessionStatusBreakdown(
      confirmed: (map["confirmed"] as num?)?.toInt() ?? 0,
      completed: (map["completed"] as num?)?.toInt() ?? 0,
      canceled: (map["canceled"] as num?)?.toInt() ?? 0,
      noShow: (map["no_show"] as num?)?.toInt() ?? 0,
    );
  }
}

class DeskOccupancyBar {
  const DeskOccupancyBar({
    required this.id,
    required this.label,
    required this.bookedMinutes,
    required this.capacityMinutes,
    required this.pct,
  });

  final int id;
  final String label;
  final int bookedMinutes;
  final int capacityMinutes;
  final double pct;

  factory DeskOccupancyBar.fromJson(Map<String, dynamic> json) {
    return DeskOccupancyBar(
      id: (json["id"] as num?)?.toInt() ?? 0,
      label: json["label"]?.toString() ?? "",
      bookedMinutes: (json["booked_minutes"] as num?)?.toInt() ?? 0,
      capacityMinutes: (json["capacity_minutes"] as num?)?.toInt() ?? 0,
      pct: (json["pct"] as num?)?.toDouble() ?? 0,
    );
  }
}

class DeskAlerts {
  const DeskAlerts({
    required this.unpaidSessions,
    required this.unpaidBalance,
    required this.unsignedConsents,
    required this.openClinicalNotes,
  });

  final int unpaidSessions;
  final int unpaidBalance;
  final int unsignedConsents;
  final int openClinicalNotes;

  factory DeskAlerts.fromJson(Map<String, dynamic>? json) {
    final map = json ?? const <String, dynamic>{};
    return DeskAlerts(
      unpaidSessions: (map["unpaid_sessions"] as num?)?.toInt() ?? 0,
      unpaidBalance: (map["unpaid_balance"] as num?)?.toInt() ?? 0,
      unsignedConsents: (map["unsigned_consents"] as num?)?.toInt() ?? 0,
      openClinicalNotes: (map["open_clinical_notes"] as num?)?.toInt() ?? 0,
    );
  }
}

class DeskManagerPanel {
  const DeskManagerPanel({
    required this.revenue,
    required this.calendarOccupancy,
    required this.cancellationRate,
    required this.unpaidBalance,
  });

  final int revenue;
  final double calendarOccupancy;
  final double cancellationRate;
  final int unpaidBalance;

  factory DeskManagerPanel.fromJson(Map<String, dynamic>? json) {
    final map = json ?? const <String, dynamic>{};
    return DeskManagerPanel(
      revenue: (map["revenue"] as num?)?.toInt() ?? 0,
      calendarOccupancy: (map["calendar_occupancy"] as num?)?.toDouble() ?? 0,
      cancellationRate: (map["cancellation_rate"] as num?)?.toDouble() ?? 0,
      unpaidBalance: (map["unpaid_balance"] as num?)?.toInt() ?? 0,
    );
  }
}

class DeskReceptionistPanel {
  const DeskReceptionistPanel({
    required this.todayAppointments,
    required this.unconfirmedBookings,
    required this.waitlistCount,
    required this.openSettlements,
    required this.openIntakeRequests,
    required this.expiringHolds,
  });

  final int todayAppointments;
  final int unconfirmedBookings;
  final int waitlistCount;
  final int openSettlements;
  final int openIntakeRequests;
  final int expiringHolds;

  factory DeskReceptionistPanel.fromJson(Map<String, dynamic>? json) {
    final map = json ?? const <String, dynamic>{};
    return DeskReceptionistPanel(
      todayAppointments: (map["today_appointments"] as num?)?.toInt() ?? 0,
      unconfirmedBookings: (map["unconfirmed_bookings"] as num?)?.toInt() ?? 0,
      waitlistCount: (map["waitlist_count"] as num?)?.toInt() ?? 0,
      openSettlements: (map["open_settlements"] as num?)?.toInt() ?? 0,
      openIntakeRequests: (map["open_intake_requests"] as num?)?.toInt() ?? 0,
      expiringHolds: (map["expiring_holds"] as num?)?.toInt() ?? 0,
    );
  }
}

class DeskCounselorSession {
  const DeskCounselorSession({
    required this.bookingId,
    required this.code,
    required this.startAt,
    required this.endAt,
    required this.status,
    required this.clientId,
    required this.onlineJoinPath,
  });

  final int bookingId;
  final String code;
  final String startAt;
  final String endAt;
  final String status;
  final int clientId;
  final String onlineJoinPath;

  factory DeskCounselorSession.fromJson(Map<String, dynamic> json) {
    return DeskCounselorSession(
      bookingId: (json["booking_id"] as num?)?.toInt() ?? 0,
      code: json["code"]?.toString() ?? "",
      startAt: json["start_at"]?.toString() ?? "",
      endAt: json["end_at"]?.toString() ?? "",
      status: json["status"]?.toString() ?? "",
      clientId: (json["client_id"] as num?)?.toInt() ?? 0,
      onlineJoinPath: json["online_join_path"]?.toString() ?? "/online-meetings/join",
    );
  }
}

class DeskCounselorPanel {
  const DeskCounselorPanel({
    required this.providerId,
    required this.sessionsToday,
    required this.openSoapNotes,
    required this.onlineJoinPath,
  });

  final int? providerId;
  final List<DeskCounselorSession> sessionsToday;
  final int openSoapNotes;
  final String onlineJoinPath;

  factory DeskCounselorPanel.fromJson(Map<String, dynamic>? json) {
    final map = json ?? const <String, dynamic>{};
    final sessions = (map["sessions_today"] as List? ?? const [])
        .whereType<Map>()
        .map((e) => DeskCounselorSession.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return DeskCounselorPanel(
      providerId: (map["provider_id"] as num?)?.toInt(),
      sessionsToday: sessions,
      openSoapNotes: (map["open_soap_notes"] as num?)?.toInt() ?? 0,
      onlineJoinPath:
          map["online_join_path"]?.toString() ?? "/online-meetings/join",
    );
  }
}

class DeskKpiDeltas {
  const DeskKpiDeltas({
    required this.appointmentsPct,
    required this.revenuePct,
    required this.waitlistPct,
    required this.sessionsPct,
    this.completedPct = 0,
    this.clientsPct = 0,
  });

  final double appointmentsPct;
  final double revenuePct;
  final double waitlistPct;
  final double sessionsPct;
  final double completedPct;
  final double clientsPct;

  factory DeskKpiDeltas.fromJson(Map<String, dynamic>? json) {
    final map = json ?? const <String, dynamic>{};
    return DeskKpiDeltas(
      appointmentsPct: (map["appointments_pct"] as num?)?.toDouble() ?? 0,
      revenuePct: (map["revenue_pct"] as num?)?.toDouble() ?? 0,
      waitlistPct: (map["waitlist_pct"] as num?)?.toDouble() ?? 0,
      sessionsPct: (map["sessions_pct"] as num?)?.toDouble() ?? 0,
      completedPct: (map["completed_pct"] as num?)?.toDouble() ?? 0,
      clientsPct: (map["clients_pct"] as num?)?.toDouble() ?? 0,
    );
  }
}

class DeskKpiSparklines {
  const DeskKpiSparklines({
    this.appointments = const [],
    this.revenue = const [],
    this.completed = const [],
    this.clients = const [],
  });

  final List<int> appointments;
  final List<int> revenue;
  final List<int> completed;
  final List<int> clients;

  factory DeskKpiSparklines.fromJson(Map<String, dynamic>? json) {
    final map = json ?? const <String, dynamic>{};
    List<int> series(String key) {
      final raw = map[key];
      if (raw is! List) return const [];
      return raw.map((e) => (e as num?)?.toInt() ?? 0).toList();
    }

    return DeskKpiSparklines(
      appointments: series("appointments"),
      revenue: series("revenue"),
      completed: series("completed"),
      clients: series("clients"),
    );
  }
}

class DeskCounselorPerfRow {
  const DeskCounselorPerfRow({
    required this.providerId,
    required this.label,
    required this.sessions,
    required this.revenue,
    required this.occupancyPct,
  });

  final int providerId;
  final String label;
  final int sessions;
  final int revenue;
  final double occupancyPct;

  factory DeskCounselorPerfRow.fromJson(Map<String, dynamic> json) {
    return DeskCounselorPerfRow(
      providerId: (json["provider_id"] as num?)?.toInt() ?? 0,
      label: json["label"]?.toString() ?? "",
      sessions: (json["sessions"] as num?)?.toInt() ?? 0,
      revenue: (json["revenue"] as num?)?.toInt() ?? 0,
      occupancyPct: (json["occupancy_pct"] as num?)?.toDouble() ?? 0,
    );
  }
}

class DeskFollowupRow {
  const DeskFollowupRow({
    required this.id,
    required this.label,
    required this.kind,
    required this.ageDays,
    required this.priority,
    required this.path,
  });

  final int id;
  final String label;
  final String kind;
  final int ageDays;
  final String priority;
  final String path;

  factory DeskFollowupRow.fromJson(Map<String, dynamic> json) {
    return DeskFollowupRow(
      id: (json["id"] as num?)?.toInt() ?? 0,
      label: json["label"]?.toString() ?? "",
      kind: json["kind"]?.toString() ?? "",
      ageDays: (json["age_days"] as num?)?.toInt() ?? 0,
      priority: json["priority"]?.toString() ?? "عادی",
      path: json["path"]?.toString() ?? "/clinical-cases",
    );
  }
}

class DeskActionInboxRow {
  const DeskActionInboxRow({
    required this.action,
    required this.responsible,
    required this.count,
    required this.priority,
    required this.path,
  });

  final String action;
  final String responsible;
  final int count;
  final String priority;
  final String path;

  factory DeskActionInboxRow.fromJson(Map<String, dynamic> json) {
    return DeskActionInboxRow(
      action: json["action"]?.toString() ?? "",
      responsible: json["responsible"]?.toString() ?? "",
      count: (json["count"] as num?)?.toInt() ?? 0,
      priority: json["priority"]?.toString() ?? "عادی",
      path: json["path"]?.toString() ?? "",
    );
  }
}

class DeskActionInbox {
  const DeskActionInbox({
    required this.total,
    required this.rows,
    required this.linkLabel,
    required this.linkPath,
  });

  final int total;
  final List<DeskActionInboxRow> rows;
  final String linkLabel;
  final String linkPath;

  factory DeskActionInbox.fromJson(Map<String, dynamic>? json) {
    final map = json ?? const <String, dynamic>{};
    final rows = (map["rows"] as List? ?? const [])
        .whereType<Map>()
        .map((e) => DeskActionInboxRow.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return DeskActionInbox(
      total: (map["total"] as num?)?.toInt() ?? 0,
      rows: rows,
      linkLabel: map["link_label"]?.toString() ?? "",
      linkPath: map["link_path"]?.toString() ?? "/desk/reception?tab=today",
    );
  }
}

class DeskDistBar {
  const DeskDistBar({
    required this.label,
    required this.value,
    required this.key,
  });

  final String label;
  final int value;
  final String key;

  factory DeskDistBar.fromJson(Map<String, dynamic> json) {
    return DeskDistBar(
      label: json["label"]?.toString() ?? "",
      value: (json["value"] as num?)?.toInt() ?? 0,
      key: json["key"]?.toString() ?? "",
    );
  }
}

class DeskDistribution {
  const DeskDistribution({
    required this.total,
    required this.bars,
  });

  final int total;
  final List<DeskDistBar> bars;

  factory DeskDistribution.fromJson(Map<String, dynamic>? json) {
    final map = json ?? const <String, dynamic>{};
    final bars = (map["bars"] as List? ?? const [])
        .whereType<Map>()
        .map((e) => DeskDistBar.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return DeskDistribution(
      total: (map["total"] as num?)?.toInt() ?? 0,
      bars: bars,
    );
  }
}

class DeskScheduleItem {
  const DeskScheduleItem({
    required this.bookingId,
    required this.code,
    required this.startAt,
    required this.endAt,
    required this.status,
    required this.clientId,
    required this.providerId,
    required this.providerLabel,
    required this.resourceId,
    required this.resourceLabel,
    required this.onlineJoinPath,
  });

  final int bookingId;
  final String code;
  final String startAt;
  final String endAt;
  final String status;
  final int clientId;
  final int providerId;
  final String providerLabel;
  final int resourceId;
  final String resourceLabel;
  final String onlineJoinPath;

  factory DeskScheduleItem.fromJson(Map<String, dynamic> json) {
    return DeskScheduleItem(
      bookingId: (json["booking_id"] as num?)?.toInt() ?? 0,
      code: json["code"]?.toString() ?? "",
      startAt: json["start_at"]?.toString() ?? "",
      endAt: json["end_at"]?.toString() ?? "",
      status: json["status"]?.toString() ?? "",
      clientId: (json["client_id"] as num?)?.toInt() ?? 0,
      providerId: (json["provider_id"] as num?)?.toInt() ?? 0,
      providerLabel: json["provider_label"]?.toString() ?? "",
      resourceId: (json["resource_id"] as num?)?.toInt() ?? 0,
      resourceLabel: json["resource_label"]?.toString() ?? "",
      onlineJoinPath:
          json["online_join_path"]?.toString() ?? "/online-meetings/join",
    );
  }
}

class DeskHourlyBucket {
  const DeskHourlyBucket({
    required this.hour,
    required this.count,
  });

  final int hour;
  final int count;

  factory DeskHourlyBucket.fromJson(Map<String, dynamic> json) {
    return DeskHourlyBucket(
      hour: (json["hour"] as num?)?.toInt() ?? 0,
      count: (json["count"] as num?)?.toInt() ?? 0,
    );
  }
}

class DeskPeriodExtras {
  const DeskPeriodExtras({
    required this.completedSessions,
    required this.noShows,
    required this.uniqueClients,
    required this.newIntakes,
    required this.openCases,
  });

  final int completedSessions;
  final int noShows;
  final int uniqueClients;
  final int newIntakes;
  final int openCases;

  factory DeskPeriodExtras.fromJson(Map<String, dynamic>? json) {
    final map = json ?? const <String, dynamic>{};
    return DeskPeriodExtras(
      completedSessions: (map["completed_sessions"] as num?)?.toInt() ?? 0,
      noShows: (map["no_shows"] as num?)?.toInt() ?? 0,
      uniqueClients: (map["unique_clients"] as num?)?.toInt() ?? 0,
      newIntakes: (map["new_intakes"] as num?)?.toInt() ?? 0,
      openCases: (map["open_cases"] as num?)?.toInt() ?? 0,
    );
  }
}

class DeskInsight {
  const DeskInsight({
    required this.key,
    required this.label,
    required this.value,
    required this.hint,
  });

  final String key;
  final String label;
  final String value;
  final String hint;

  factory DeskInsight.fromJson(Map<String, dynamic> json) {
    return DeskInsight(
      key: json["key"]?.toString() ?? "",
      label: json["label"]?.toString() ?? "",
      value: json["value"]?.toString() ?? "",
      hint: json["hint"]?.toString() ?? "",
    );
  }
}

class DeskDashboardSnapshot {
  const DeskDashboardSnapshot({
    required this.todayBookings,
    required this.expiringHolds,
    required this.openIntakeRequests,
    required this.licenseWarnings,
    required this.todayAppointments,
    required this.activeSessions,
    required this.waitlistCount,
    required this.todayRevenue,
    required this.completedToday,
    required this.uniqueClientsToday,
    required this.kpiDeltas,
    required this.kpiSparklines,
    required this.trendDays,
    required this.trend,
    required this.sessionStatus,
    required this.occupancyProviders,
    required this.occupancyResources,
    required this.actionInbox,
    required this.todayPipeline,
    required this.caseRisk,
    required this.workDistribution,
    required this.counselorPerformance,
    required this.followups,
    required this.todaySchedule,
    required this.hourlyLoad,
    required this.period,
    required this.insights,
    required this.manager,
    required this.receptionist,
    required this.counselor,
    required this.alerts,
    required this.asOf,
    required this.centerId,
    required this.regionId,
  });

  final int todayBookings;
  final int expiringHolds;
  final int openIntakeRequests;
  final int licenseWarnings;
  final int todayAppointments;
  final int activeSessions;
  final int waitlistCount;
  final int todayRevenue;
  final int completedToday;
  final int uniqueClientsToday;
  final DeskKpiDeltas kpiDeltas;
  final DeskKpiSparklines kpiSparklines;
  final int trendDays;
  final List<DeskTrendPoint> trend;
  final DeskSessionStatusBreakdown sessionStatus;
  final List<DeskOccupancyBar> occupancyProviders;
  final List<DeskOccupancyBar> occupancyResources;
  final DeskActionInbox actionInbox;
  final DeskDistribution todayPipeline;
  final DeskDistribution caseRisk;
  final DeskDistribution workDistribution;
  final List<DeskCounselorPerfRow> counselorPerformance;
  final List<DeskFollowupRow> followups;
  final List<DeskScheduleItem> todaySchedule;
  final List<DeskHourlyBucket> hourlyLoad;
  final DeskPeriodExtras period;
  final List<DeskInsight> insights;
  final DeskManagerPanel manager;
  final DeskReceptionistPanel receptionist;
  final DeskCounselorPanel counselor;
  final DeskAlerts alerts;
  final String asOf;
  final int centerId;
  final int regionId;

  factory DeskDashboardSnapshot.fromJson(Map<String, dynamic> json) {
    final todayBookings = (json["today_bookings"] as num?)?.toInt() ?? 0;
    List<DeskTrendPoint> trend = const [];
    final rawTrend = json["trend"];
    if (rawTrend is List) {
      trend = rawTrend
          .whereType<Map>()
          .map((e) => DeskTrendPoint.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    List<DeskOccupancyBar> parseBars(dynamic raw) {
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((e) => DeskOccupancyBar.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    List<DeskScheduleItem> schedule = const [];
    final rawSchedule = json["today_schedule"];
    if (rawSchedule is List) {
      schedule = rawSchedule
          .whereType<Map>()
          .map((e) => DeskScheduleItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    List<DeskHourlyBucket> hourly = const [];
    final rawHourly = json["hourly_load"];
    if (rawHourly is List) {
      hourly = rawHourly
          .whereType<Map>()
          .map((e) => DeskHourlyBucket.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    List<DeskInsight> insights = const [];
    final rawInsights = json["insights"];
    if (rawInsights is List) {
      insights = rawInsights
          .whereType<Map>()
          .map((e) => DeskInsight.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    List<DeskCounselorPerfRow> counselorPerf = const [];
    final rawPerf = json["counselor_performance"];
    if (rawPerf is List) {
      counselorPerf = rawPerf
          .whereType<Map>()
          .map((e) =>
              DeskCounselorPerfRow.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    List<DeskFollowupRow> followups = const [];
    final rawFollowups = json["followups"];
    if (rawFollowups is List) {
      followups = rawFollowups
          .whereType<Map>()
          .map((e) => DeskFollowupRow.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    return DeskDashboardSnapshot(
      todayBookings: todayBookings,
      expiringHolds: (json["expiring_holds"] as num?)?.toInt() ?? 0,
      openIntakeRequests: (json["open_intake_requests"] as num?)?.toInt() ?? 0,
      licenseWarnings: (json["license_warnings"] as num?)?.toInt() ?? 0,
      todayAppointments:
          (json["today_appointments"] as num?)?.toInt() ?? todayBookings,
      activeSessions: (json["active_sessions"] as num?)?.toInt() ?? 0,
      waitlistCount: (json["waitlist_count"] as num?)?.toInt() ?? 0,
      todayRevenue: (json["today_revenue"] as num?)?.toInt() ?? 0,
      completedToday: (json["completed_today"] as num?)?.toInt() ?? 0,
      uniqueClientsToday: (json["unique_clients_today"] as num?)?.toInt() ?? 0,
      kpiDeltas: DeskKpiDeltas.fromJson(
        json["kpi_deltas"] is Map
            ? Map<String, dynamic>.from(json["kpi_deltas"] as Map)
            : null,
      ),
      kpiSparklines: DeskKpiSparklines.fromJson(
        json["kpi_sparklines"] is Map
            ? Map<String, dynamic>.from(json["kpi_sparklines"] as Map)
            : null,
      ),
      trendDays: (json["trend_days"] as num?)?.toInt() ?? 7,
      trend: trend,
      sessionStatus: DeskSessionStatusBreakdown.fromJson(
        json["session_status"] is Map
            ? Map<String, dynamic>.from(json["session_status"] as Map)
            : null,
      ),
      occupancyProviders: parseBars(json["occupancy_providers"]),
      occupancyResources: parseBars(json["occupancy_resources"]),
      actionInbox: DeskActionInbox.fromJson(
        json["action_inbox"] is Map
            ? Map<String, dynamic>.from(json["action_inbox"] as Map)
            : null,
      ),
      todayPipeline: DeskDistribution.fromJson(
        json["today_pipeline"] is Map
            ? Map<String, dynamic>.from(json["today_pipeline"] as Map)
            : null,
      ),
      caseRisk: DeskDistribution.fromJson(
        json["case_risk"] is Map
            ? Map<String, dynamic>.from(json["case_risk"] as Map)
            : null,
      ),
      workDistribution: DeskDistribution.fromJson(
        json["work_distribution"] is Map
            ? Map<String, dynamic>.from(json["work_distribution"] as Map)
            : null,
      ),
      counselorPerformance: counselorPerf,
      followups: followups,
      todaySchedule: schedule,
      hourlyLoad: hourly,
      period: DeskPeriodExtras.fromJson(
        json["period"] is Map
            ? Map<String, dynamic>.from(json["period"] as Map)
            : null,
      ),
      insights: insights,
      manager: DeskManagerPanel.fromJson(
        json["manager"] is Map
            ? Map<String, dynamic>.from(json["manager"] as Map)
            : null,
      ),
      receptionist: DeskReceptionistPanel.fromJson(
        json["receptionist"] is Map
            ? Map<String, dynamic>.from(json["receptionist"] as Map)
            : null,
      ),
      counselor: DeskCounselorPanel.fromJson(
        json["counselor"] is Map
            ? Map<String, dynamic>.from(json["counselor"] as Map)
            : null,
      ),
      alerts: DeskAlerts.fromJson(
        json["alerts"] is Map
            ? Map<String, dynamic>.from(json["alerts"] as Map)
            : null,
      ),
      asOf: json["as_of"]?.toString() ?? "",
      centerId: (json["center_id"] as num?)?.toInt() ?? -1,
      regionId: (json["region_id"] as num?)?.toInt() ?? -1,
    );
  }
}
