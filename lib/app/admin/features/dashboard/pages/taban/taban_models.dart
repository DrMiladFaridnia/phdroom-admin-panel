// مدل‌های شلِ داشبورد تابان — فیلد غایب یا null بلوک را خالی می‌گذارد.

import 'package:flutter/material.dart';

Map<String, dynamic>? jmap(dynamic raw) {
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) {
    return {for (final e in raw.entries) e.key.toString(): e.value};
  }
  return null;
}

int? jintN(dynamic raw) {
  if (raw == null) return null;
  if (raw is int) return raw;
  if (raw is num) return raw.round();
  if (raw is String) {
    return int.tryParse(raw.trim()) ?? double.tryParse(raw.trim())?.round();
  }
  return null;
}

int jint(dynamic raw, [int fallback = 0]) => jintN(raw) ?? fallback;

double? jdoubleN(dynamic raw) {
  if (raw == null) return null;
  if (raw is num) return raw.toDouble();
  if (raw is String) return double.tryParse(raw.trim());
  return null;
}

double jdouble(dynamic raw, [double fallback = 0]) => jdoubleN(raw) ?? fallback;

num? jnumN(dynamic raw) {
  if (raw == null) return null;
  if (raw is num) return raw;
  if (raw is String) return num.tryParse(raw.trim());
  return null;
}

num jnum(dynamic raw, [num fallback = 0]) => jnumN(raw) ?? fallback;

String jstr(dynamic raw, [String fallback = '']) {
  if (raw == null) return fallback;
  final text = raw.toString().trim();
  if (text.isEmpty || text.toLowerCase() == 'null') return fallback;
  return text;
}

String? jstrN(dynamic raw) {
  if (raw == null) return null;
  final text = raw.toString().trim();
  if (text.isEmpty || text.toLowerCase() == 'null') return null;
  return text;
}

bool jbool(dynamic raw) {
  if (raw is bool) return raw;
  if (raw is num) return raw != 0;
  if (raw is String) {
    final v = raw.trim().toLowerCase();
    return v == 'true' || v == '1' || v == 'yes';
  }
  return false;
}

List<num> jnums(dynamic raw) {
  if (raw is! List) return const [];
  return [for (final item in raw) ?jnumN(item)];
}

List<int> jints(dynamic raw) {
  if (raw is! List) return const [];
  return [for (final item in raw) ?jintN(item)];
}

Color jcolor(dynamic raw, Color fallback) {
  final text = jstrN(raw);
  if (text == null) return fallback;
  var hex = text.replaceAll('#', '').trim();
  if (hex.length == 6) hex = 'FF$hex';
  if (hex.length != 8) return fallback;
  final value = int.tryParse(hex, radix: 16);
  if (value == null) return fallback;
  return Color(value);
}

Map<String, dynamic> unwrapPayload(dynamic raw) {
  final map = jmap(raw);
  if (map == null) return const {};
  if (map['success'] == true && map['data'] != null) {
    return jmap(map['data']) ?? const {};
  }
  return map;
}

// ─── Operations ───────────────────────────────────────────────────────────

class TabanHero {
  const TabanHero({
    this.greeting = '',
    this.firstName = '',
    this.todayTotal = 0,
    this.done = 0,
    this.upcoming = 0,
    this.workshopsToday = 0,
    this.pendingActionsTotal = 0,
    this.satisfactionAvg,
    this.satisfactionDelta,
    this.avgWaitDays,
    this.avgWaitDelta,
    this.remainingToday = 0,
    this.lastShiftEnd,
    this.hourlyLoad = const [],
    this.pulseLabelHint,
  });

  final String greeting;
  final String firstName;
  final int todayTotal;
  final int done;
  final int upcoming;
  final int workshopsToday;
  final int pendingActionsTotal;
  final double? satisfactionAvg;
  final double? satisfactionDelta;
  final int? avgWaitDays;
  final int? avgWaitDelta;
  final int remainingToday;
  final String? lastShiftEnd;
  final List<num> hourlyLoad;
  final String? pulseLabelHint;

  static TabanHero? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanHero(
      greeting: jstr(map['greeting']),
      firstName: jstr(map['first_name']),
      todayTotal: jint(map['today_total']),
      done: jint(map['done']),
      upcoming: jint(map['upcoming']),
      workshopsToday: jint(map['workshops_today']),
      pendingActionsTotal: jint(map['pending_actions_total']),
      satisfactionAvg: jdoubleN(map['satisfaction_avg']),
      satisfactionDelta: jdoubleN(map['satisfaction_delta']),
      avgWaitDays: jintN(map['avg_wait_days']),
      avgWaitDelta: jintN(map['avg_wait_delta']),
      remainingToday: jint(map['remaining_today']),
      lastShiftEnd: jstrN(map['last_shift_end']),
      hourlyLoad: jnums(map['hourly_load']),
      pulseLabelHint: jstrN(map['pulse_label_hint']),
    );
  }
}

class TabanPulsePart {
  const TabanPulsePart({
    required this.key,
    required this.weight,
    required this.score,
    required this.label,
  });

  final String key;
  final double weight;
  final int score;
  final String label;

  static TabanPulsePart? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanPulsePart(
      key: jstr(map['key']),
      weight: jdouble(map['weight']),
      score: jint(map['score']),
      label: jstr(map['label']),
    );
  }
}

class TabanPulse {
  const TabanPulse({
    this.score = 0,
    this.label = '',
    this.components = const [],
  });

  final int score;
  final String label;
  final List<TabanPulsePart> components;

  static TabanPulse? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanPulse(
      score: jint(map['score']),
      label: jstr(map['label']),
      components: _list(map['components'], TabanPulsePart.tryParse),
    );
  }
}

class TabanKpi {
  const TabanKpi({
    required this.key,
    required this.value,
    this.delta,
    this.deltaLabel = '',
    this.spark = const [],
    this.better = 'up',
    this.inPerson,
    this.online,
    this.suspended,
    this.transferred,
    this.overWeek,
  });

  final String key;
  final num value;
  final num? delta;
  final String deltaLabel;
  final List<num> spark;
  final String better;
  final int? inPerson;
  final int? online;
  final int? suspended;
  final int? transferred;
  final int? overWeek;

  static TabanKpi? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanKpi(
      key: jstr(map['key']),
      value: jnum(map['value']),
      delta: jnumN(map['delta']),
      deltaLabel: jstr(map['delta_label']),
      spark: jnums(map['spark']),
      better: jstr(map['better'], 'up'),
      inPerson: jintN(map['in_person']),
      online: jintN(map['online']),
      suspended: jintN(map['suspended']),
      transferred: jintN(map['transferred']),
      overWeek: jintN(map['over_week']),
    );
  }
}

class TabanTimelineRow {
  const TabanTimelineRow({
    required this.id,
    required this.name,
    required this.role,
    required this.initials,
    required this.color,
  });

  final int id;
  final String name;
  final String role;
  final String initials;
  final Color color;

  static TabanTimelineRow? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanTimelineRow(
      id: jint(map['id']),
      name: jstr(map['name']),
      role: jstr(map['role']),
      initials: jstr(map['initials']),
      color: jcolor(map['color'], const Color(0xFF1F9D6B)),
    );
  }
}

class TabanTimelineItem {
  const TabanTimelineItem({
    required this.id,
    required this.rowId,
    required this.start,
    required this.end,
    required this.category,
    required this.clientName,
    required this.mode,
    required this.status,
  });

  final int id;
  final int rowId;
  final String start;
  final String end;
  final String category;
  final String clientName;
  final String mode;
  final String status;

  static TabanTimelineItem? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanTimelineItem(
      id: jint(map['id']),
      rowId: jint(map['row_id']),
      start: jstr(map['start']),
      end: jstr(map['end']),
      category: jstr(map['category']),
      clientName: jstr(map['client_name']),
      mode: jstr(map['mode']),
      status: jstr(map['status']),
    );
  }
}

class TabanOffShift {
  const TabanOffShift({
    required this.rowId,
    required this.start,
    required this.end,
  });

  final int rowId;
  final String start;
  final String end;

  static TabanOffShift? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanOffShift(
      rowId: jint(map['row_id']),
      start: jstr(map['start']),
      end: jstr(map['end']),
    );
  }
}

class TabanTimeline {
  const TabanTimeline({
    this.startHour = 8,
    this.endHour = 20,
    this.rows = const [],
    this.items = const [],
    this.offShift = const [],
    this.now,
    this.doneCount = 0,
    this.upcomingCount = 0,
  });

  final int startHour;
  final int endHour;
  final List<TabanTimelineRow> rows;
  final List<TabanTimelineItem> items;
  final List<TabanOffShift> offShift;
  final String? now;
  final int doneCount;
  final int upcomingCount;

  static TabanTimeline? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanTimeline(
      startHour: jint(map['start_hour'], 8),
      endHour: jint(map['end_hour'], 20),
      rows: _list(map['rows'], TabanTimelineRow.tryParse),
      items: _list(map['items'], TabanTimelineItem.tryParse),
      offShift: _list(map['off_shift'], TabanOffShift.tryParse),
      now: jstrN(map['now']),
      doneCount: jint(map['done_count']),
      upcomingCount: jint(map['upcoming_count']),
    );
  }
}

class TabanAction {
  const TabanAction({
    required this.key,
    required this.count,
    required this.previewText,
    required this.targetType,
    this.targetIds = const [],
  });

  final String key;
  final int count;
  final String previewText;
  final String targetType;
  final List<int> targetIds;

  static TabanAction? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanAction(
      key: jstr(map['key']),
      count: jint(map['count']),
      previewText: jstr(map['preview_text']),
      targetType: jstr(map['target_type']),
      targetIds: jints(map['target_ids']),
    );
  }
}

class TabanRoomSlot {
  const TabanRoomSlot({
    this.service = '',
    this.counselor = '',
    this.client = '',
    this.start = '',
    this.end = '',
    this.progress = 0,
  });

  final String service;
  final String counselor;
  final String client;
  final String start;
  final String end;
  final double progress;

  static TabanRoomSlot? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanRoomSlot(
      service: jstr(map['service']),
      counselor: jstr(map['counselor']),
      client: jstr(map['client']),
      start: jstr(map['start']),
      end: jstr(map['end']),
      progress: jdouble(map['progress']),
    );
  }
}

class TabanRoomNext {
  const TabanRoomNext({this.start = '', this.service = ''});

  final String start;
  final String service;

  static TabanRoomNext? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanRoomNext(
      start: jstr(map['start']),
      service: jstr(map['service']),
    );
  }
}

class TabanRoom {
  const TabanRoom({
    required this.id,
    required this.name,
    required this.group,
    required this.status,
    this.current,
    this.next,
  });

  final int id;
  final String name;
  final String group;
  final String status;
  final TabanRoomSlot? current;
  final TabanRoomNext? next;

  static TabanRoom? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanRoom(
      id: jint(map['id']),
      name: jstr(map['name']),
      group: jstr(map['group']),
      status: jstr(map['status']),
      current: TabanRoomSlot.tryParse(map['current']),
      next: TabanRoomNext.tryParse(map['next']),
    );
  }
}

class TabanHeatCell {
  const TabanHeatCell({required this.hour, required this.pct});

  final int hour;
  final int pct;

  static TabanHeatCell? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanHeatCell(hour: jint(map['hour']), pct: jint(map['pct']));
  }
}

class TabanHeatRow {
  const TabanHeatRow({
    required this.day,
    required this.isToday,
    this.cells = const [],
  });

  final String day;
  final bool isToday;
  final List<TabanHeatCell> cells;

  static TabanHeatRow? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanHeatRow(
      day: jstr(map['day']),
      isToday: jbool(map['is_today']),
      cells: _list(map['cells'], TabanHeatCell.tryParse),
    );
  }
}

class TabanHeatmap {
  const TabanHeatmap({
    this.rows = const [],
    this.hours = const [],
    this.peakDay,
    this.peakHour,
    this.peakPct,
  });

  final List<TabanHeatRow> rows;
  final List<int> hours;
  final String? peakDay;
  final int? peakHour;
  final int? peakPct;

  static TabanHeatmap? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    final peak = jmap(map['peak']);
    return TabanHeatmap(
      rows: _list(map['rows'], TabanHeatRow.tryParse),
      hours: jints(map['hours']),
      peakDay: jstrN(peak?['day']),
      peakHour: jintN(peak?['hour']),
      peakPct: jintN(peak?['pct']),
    );
  }
}

class TabanHourLoad {
  const TabanHourLoad({
    required this.hour,
    this.inPerson = 0,
    this.online = 0,
    this.workshop = 0,
  });

  final int hour;
  final int inPerson;
  final int online;
  final int workshop;

  int get total => inPerson + online + workshop;

  static TabanHourLoad? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanHourLoad(
      hour: jint(map['hour']),
      inPerson: jint(map['in_person']),
      online: jint(map['online']),
      workshop: jint(map['workshop']),
    );
  }
}

class TabanQuality {
  const TabanQuality({
    this.roomOccupancyPct = 0,
    this.roomOccupancyTarget = 0,
    this.onTimeAttendancePct = 0,
    this.onTimeAttendanceTarget = 0,
    this.documentationPct = 0,
    this.documentationTarget = 0,
  });

  final int roomOccupancyPct;
  final int roomOccupancyTarget;
  final int onTimeAttendancePct;
  final int onTimeAttendanceTarget;
  final int documentationPct;
  final int documentationTarget;

  static TabanQuality? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanQuality(
      roomOccupancyPct: jint(map['room_occupancy_pct']),
      roomOccupancyTarget: jint(map['room_occupancy_target']),
      onTimeAttendancePct: jint(map['on_time_attendance_pct']),
      onTimeAttendanceTarget: jint(map['on_time_attendance_target']),
      documentationPct: jint(map['documentation_pct']),
      documentationTarget: jint(map['documentation_target']),
    );
  }
}

class TabanOperations {
  const TabanOperations({
    this.hero,
    this.pulse,
    this.kpis,
    this.timeline,
    this.actions,
    this.roomsLive,
    this.onlineNowCount,
    this.occupancyHeatmap,
    this.hourlyLoad,
    this.concurrentCapacity,
    this.quality,
  });

  final TabanHero? hero;
  final TabanPulse? pulse;
  final List<TabanKpi>? kpis;
  final TabanTimeline? timeline;
  final List<TabanAction?>? actions;
  final List<TabanRoom>? roomsLive;
  final int? onlineNowCount;
  final TabanHeatmap? occupancyHeatmap;
  final List<TabanHourLoad>? hourlyLoad;
  final int? concurrentCapacity;
  final TabanQuality? quality;

  factory TabanOperations.fromJson(dynamic raw) {
    final map = unwrapPayload(raw);
    if (map.isEmpty) return const TabanOperations();
    return TabanOperations(
      hero: TabanHero.tryParse(map['hero']),
      pulse: TabanPulse.tryParse(map['pulse']),
      kpis: _nullableList(map, 'kpis', TabanKpi.tryParse),
      timeline: TabanTimeline.tryParse(map['timeline']),
      actions: _actionList(map['actions']),
      roomsLive: _nullableList(map, 'rooms_live', TabanRoom.tryParse),
      onlineNowCount: map.containsKey('online_now_count')
          ? jintN(map['online_now_count'])
          : null,
      occupancyHeatmap: TabanHeatmap.tryParse(map['occupancy_heatmap']),
      hourlyLoad: _nullableList(map, 'hourly_load', TabanHourLoad.tryParse),
      concurrentCapacity: map.containsKey('concurrent_capacity')
          ? jintN(map['concurrent_capacity'])
          : null,
      quality: TabanQuality.tryParse(map['quality']),
    );
  }
}

// ─── Clinical ─────────────────────────────────────────────────────────────

class TabanFunnelStage {
  const TabanFunnelStage({required this.key, required this.count});

  final String key;
  final int count;

  static TabanFunnelStage? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanFunnelStage(key: jstr(map['key']), count: jint(map['count']));
  }
}

class TabanFunnelDrop {
  const TabanFunnelDrop({this.from = '', this.to = '', this.pct = 0});

  final String from;
  final String to;
  final num pct;

  static TabanFunnelDrop? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanFunnelDrop(
      from: jstr(map['from']),
      to: jstr(map['to']),
      pct: jnum(map['pct']),
    );
  }
}

class TabanFunnel {
  const TabanFunnel({
    this.stages = const [],
    this.stepConversion = const [],
    this.totalConversion,
    this.biggestDrop,
    this.avgDaysToDischarge,
  });

  final List<TabanFunnelStage> stages;
  final List<int> stepConversion;
  final num? totalConversion;
  final TabanFunnelDrop? biggestDrop;
  final int? avgDaysToDischarge;

  static TabanFunnel? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanFunnel(
      stages: _list(map['stages'], TabanFunnelStage.tryParse),
      stepConversion: jints(map['step_conversion']),
      totalConversion: jnumN(map['total_conversion']),
      biggestDrop: TabanFunnelDrop.tryParse(map['biggest_drop']),
      avgDaysToDischarge: jintN(map['avg_days_to_discharge']),
    );
  }
}

class TabanMonthClients {
  const TabanMonthClients({
    required this.month,
    this.newClients = 0,
    this.openedCase = 0,
  });

  final String month;
  final int newClients;
  final int openedCase;

  static TabanMonthClients? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanMonthClients(
      month: jstr(map['month']),
      newClients: jint(map['new_clients']),
      openedCase: jint(map['opened_case']),
    );
  }
}

class TabanCaseStatus {
  const TabanCaseStatus({
    this.open = 0,
    this.suspended = 0,
    this.transferred = 0,
    this.closed = 0,
    this.total = 0,
  });

  final int open;
  final int suspended;
  final int transferred;
  final int closed;
  final int total;

  static TabanCaseStatus? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanCaseStatus(
      open: jint(map['open']),
      suspended: jint(map['suspended']),
      transferred: jint(map['transferred']),
      closed: jint(map['closed']),
      total: jint(map['total']),
    );
  }
}

class TabanInstrument {
  const TabanInstrument({
    required this.name,
    this.completed = 0,
    this.assigned = 0,
  });

  final String name;
  final int completed;
  final int assigned;

  static TabanInstrument? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanInstrument(
      name: jstr(map['name']),
      completed: jint(map['completed']),
      assigned: jint(map['assigned']),
    );
  }
}

class TabanAssessments {
  const TabanAssessments({
    this.avgScore,
    this.deltaWeeks,
    this.trend = const [],
    this.instruments = const [],
  });

  final num? avgScore;
  final num? deltaWeeks;
  final List<num> trend;
  final List<TabanInstrument> instruments;

  static TabanAssessments? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanAssessments(
      avgScore: jnumN(map['avg_score']),
      deltaWeeks: jnumN(map['delta_weeks']),
      trend: jnums(map['trend']),
      instruments: _list(map['instruments'], TabanInstrument.tryParse),
    );
  }
}

class TabanCounselorGoals {
  const TabanCounselorGoals({
    required this.name,
    this.achieved = 0,
    this.inProgress = 0,
    this.stopped = 0,
  });

  final String name;
  final int achieved;
  final int inProgress;
  final int stopped;

  int get total => achieved + inProgress + stopped;

  static TabanCounselorGoals? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanCounselorGoals(
      name: jstr(map['name']),
      achieved: jint(map['achieved']),
      inProgress: jint(map['in_progress']),
      stopped: jint(map['stopped']),
    );
  }
}

class TabanCarePlans {
  const TabanCarePlans({
    this.activePlans = 0,
    this.goalsAchievedPct,
    this.avgProgressPct,
    this.overdueGoals = 0,
    this.totalGoals = 0,
    this.perCounselor = const [],
  });

  final int activePlans;
  final num? goalsAchievedPct;
  final num? avgProgressPct;
  final int overdueGoals;
  final int totalGoals;
  final List<TabanCounselorGoals> perCounselor;

  static TabanCarePlans? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanCarePlans(
      activePlans: jint(map['active_plans']),
      goalsAchievedPct: jnumN(map['goals_achieved_pct']),
      avgProgressPct: jnumN(map['avg_progress_pct']),
      overdueGoals: jint(map['overdue_goals']),
      totalGoals: jint(map['total_goals']),
      perCounselor: _list(map['per_counselor'], TabanCounselorGoals.tryParse),
    );
  }
}

class TabanNamedCount {
  const TabanNamedCount({required this.name, this.count = 0});

  final String name;
  final int count;

  static TabanNamedCount? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanNamedCount(name: jstr(map['name']), count: jint(map['count']));
  }
}

class TabanReferrals {
  const TabanReferrals({
    this.incoming = 0,
    this.outgoing = 0,
    this.sources = const [],
    this.destinations = const [],
  });

  final int incoming;
  final int outgoing;
  final List<TabanNamedCount> sources;
  final List<TabanNamedCount> destinations;

  static TabanReferrals? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanReferrals(
      incoming: jint(map['incoming']),
      outgoing: jint(map['outgoing']),
      sources: _list(map['sources'], TabanNamedCount.tryParse),
      destinations: _list(map['destinations'], TabanNamedCount.tryParse),
    );
  }
}

class TabanServiceMix {
  const TabanServiceMix({required this.category, this.pct = 0});

  final String category;
  final num pct;

  static TabanServiceMix? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanServiceMix(
      category: jstr(map['category']),
      pct: jnum(map['pct']),
    );
  }
}

class TabanAttention {
  const TabanAttention({
    required this.clientId,
    required this.name,
    required this.initials,
    required this.reason,
    required this.level,
  });

  final int clientId;
  final String name;
  final String initials;
  final String reason;
  final String level;

  static TabanAttention? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanAttention(
      clientId: jint(map['client_id']),
      name: jstr(map['name']),
      initials: jstr(map['initials']),
      reason: jstr(map['reason']),
      level: jstr(map['level']),
    );
  }
}

class TabanWorkshop {
  const TabanWorkshop({
    required this.id,
    required this.title,
    this.start = '',
    this.instructor = '',
    this.capacity = 0,
    this.filled = 0,
    this.fillPct = 0,
  });

  final int id;
  final String title;
  final String start;
  final String instructor;
  final int capacity;
  final int filled;
  final num fillPct;

  static TabanWorkshop? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanWorkshop(
      id: jint(map['id']),
      title: jstr(map['title']),
      start: jstr(map['start']),
      instructor: jstr(map['instructor']),
      capacity: jint(map['capacity']),
      filled: jint(map['filled']),
      fillPct: jnum(map['fill_pct']),
    );
  }
}

class TabanWeekSessions {
  const TabanWeekSessions({required this.weekNo, this.byCategory = const {}});

  final int weekNo;
  final Map<String, int> byCategory;

  static TabanWeekSessions? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    final cats = jmap(map['by_category']) ?? const {};
    return TabanWeekSessions(
      weekNo: jint(map['week_no']),
      byCategory: {for (final e in cats.entries) e.key: jint(e.value)},
    );
  }
}

class TabanWaitService {
  const TabanWaitService({
    required this.category,
    this.avgDays = 0,
    this.targetDays = 0,
  });

  final String category;
  final num avgDays;
  final num targetDays;

  static TabanWaitService? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanWaitService(
      category: jstr(map['category']),
      avgDays: jnum(map['avg_days']),
      targetDays: jnum(map['target_days']),
    );
  }
}

class TabanClinical {
  const TabanClinical({
    this.funnel,
    this.newClients12m,
    this.newClientsDelta,
    this.caseStatus,
    this.assessments,
    this.carePlans,
    this.referrals,
    this.serviceMix,
    this.ageBuckets,
    this.inPersonCount,
    this.onlineCount,
    this.attentionList,
    this.attentionTotal,
    this.workshopsUpcoming,
    this.workshopsAvgFillPct,
    this.weeklySessions,
    this.weeklyGrowthPct,
    this.waitByService,
  });

  final TabanFunnel? funnel;
  final List<TabanMonthClients>? newClients12m;
  final num? newClientsDelta;
  final TabanCaseStatus? caseStatus;
  final TabanAssessments? assessments;
  final TabanCarePlans? carePlans;
  final TabanReferrals? referrals;
  final List<TabanServiceMix>? serviceMix;
  final Map<String, int>? ageBuckets;
  final int? inPersonCount;
  final int? onlineCount;
  final List<TabanAttention>? attentionList;
  final int? attentionTotal;
  final List<TabanWorkshop>? workshopsUpcoming;
  final num? workshopsAvgFillPct;
  final List<TabanWeekSessions>? weeklySessions;
  final num? weeklyGrowthPct;
  final List<TabanWaitService>? waitByService;

  factory TabanClinical.fromJson(dynamic raw) {
    final map = unwrapPayload(raw);
    if (map.isEmpty) return const TabanClinical();
    final ages = jmap(map['age_buckets']);
    return TabanClinical(
      funnel: TabanFunnel.tryParse(map['funnel']),
      newClients12m: _nullableList(
        map,
        'new_clients_12m',
        TabanMonthClients.tryParse,
      ),
      newClientsDelta: map.containsKey('new_clients_delta')
          ? jnumN(map['new_clients_delta'])
          : null,
      caseStatus: TabanCaseStatus.tryParse(map['case_status']),
      assessments: TabanAssessments.tryParse(map['assessments']),
      carePlans: TabanCarePlans.tryParse(map['care_plans']),
      referrals: TabanReferrals.tryParse(map['referrals']),
      serviceMix: _nullableList(map, 'service_mix', TabanServiceMix.tryParse),
      ageBuckets: ages == null
          ? (map.containsKey('age_buckets') ? const {} : null)
          : {for (final e in ages.entries) e.key: jint(e.value)},
      inPersonCount: map.containsKey('in_person_count')
          ? jintN(map['in_person_count'])
          : null,
      onlineCount: map.containsKey('online_count')
          ? jintN(map['online_count'])
          : null,
      attentionList: _nullableList(
        map,
        'attention_list',
        TabanAttention.tryParse,
      ),
      attentionTotal: map.containsKey('attention_total')
          ? jintN(map['attention_total'])
          : null,
      workshopsUpcoming: _nullableList(
        map,
        'workshops_upcoming',
        TabanWorkshop.tryParse,
      ),
      workshopsAvgFillPct: map.containsKey('workshops_avg_fill_pct')
          ? jnumN(map['workshops_avg_fill_pct'])
          : null,
      weeklySessions: _nullableList(
        map,
        'weekly_sessions',
        TabanWeekSessions.tryParse,
      ),
      weeklyGrowthPct: map.containsKey('weekly_growth_pct')
          ? jnumN(map['weekly_growth_pct'])
          : null,
      waitByService: _nullableList(
        map,
        'wait_by_service',
        TabanWaitService.tryParse,
      ),
    );
  }
}

// ─── Finance ──────────────────────────────────────────────────────────────

class TabanDayPoint {
  const TabanDayPoint({required this.day, required this.cumulative});

  final int day;
  final num cumulative;

  static TabanDayPoint? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanDayPoint(
      day: jint(map['day']),
      cumulative: jnum(map['cumulative'] ?? map['value']),
    );
  }
}

class TabanRevenueVsTarget {
  const TabanRevenueVsTarget({
    this.daily = const [],
    this.projection = const [],
    this.target,
    this.progressPct,
    this.daysPassed,
    this.daysTotal,
    this.toDate,
    this.forecastEnd,
  });

  final List<TabanDayPoint> daily;
  final List<TabanDayPoint> projection;
  final num? target;
  final num? progressPct;
  final int? daysPassed;
  final int? daysTotal;
  final num? toDate;
  final num? forecastEnd;

  static TabanRevenueVsTarget? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanRevenueVsTarget(
      daily: _list(map['daily'], TabanDayPoint.tryParse),
      projection: _list(map['projection'], TabanDayPoint.tryParse),
      target: jnumN(map['target']),
      progressPct: jnumN(map['progress_pct']),
      daysPassed: jintN(map['days_passed']),
      daysTotal: jintN(map['days_total']),
      toDate: jnumN(map['to_date']),
      forecastEnd: jnumN(map['forecast_end']),
    );
  }
}

class TabanWaterfallItem {
  const TabanWaterfallItem({
    required this.key,
    required this.value,
    required this.kind,
  });

  final String key;
  final num value;
  final String kind;

  static TabanWaterfallItem? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanWaterfallItem(
      key: jstr(map['key']),
      value: jnum(map['value']),
      kind: jstr(map['kind'], 'positive'),
    );
  }
}

class TabanPlanCard {
  const TabanPlanCard({
    required this.id,
    required this.name,
    this.type = '',
    this.price = 0,
    this.soldThisMonth = 0,
    this.activeSubscribers = 0,
    this.spark = const [],
  });

  final int id;
  final String name;
  final String type;
  final num price;
  final int soldThisMonth;
  final int activeSubscribers;
  final List<num> spark;

  static TabanPlanCard? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanPlanCard(
      id: jint(map['id']),
      name: jstr(map['name']),
      type: jstr(map['type']),
      price: jnum(map['price']),
      soldThisMonth: jint(map['sold_this_month']),
      activeSubscribers: jint(map['active_subscribers']),
      spark: jnums(map['spark']),
    );
  }
}

class TabanLeader {
  const TabanLeader({
    this.rank = 0,
    required this.name,
    this.role = '',
    this.rating = 0,
    this.sessions = 0,
    this.utilizationPct = 0,
    this.revenue = 0,
  });

  final int rank;
  final String name;
  final String role;
  final num rating;
  final int sessions;
  final num utilizationPct;
  final num revenue;

  static TabanLeader? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanLeader(
      rank: jint(map['rank']),
      name: jstr(map['name']),
      role: jstr(map['role']),
      rating: jnum(map['rating']),
      sessions: jint(map['sessions']),
      utilizationPct: jnum(map['utilization_pct']),
      revenue: jnum(map['revenue']),
    );
  }
}

class TabanDiscountCode {
  const TabanDiscountCode({
    required this.code,
    this.description = '',
    this.used = 0,
    this.limit,
  });

  final String code;
  final String description;
  final int used;
  final int? limit;

  static TabanDiscountCode? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanDiscountCode(
      code: jstr(map['code']),
      description: jstr(map['description']),
      used: jint(map['used']),
      limit: jintN(map['limit']),
    );
  }
}

class TabanPlanSessions {
  const TabanPlanSessions({required this.plan, this.sessions = 0});

  final String plan;
  final int sessions;

  static TabanPlanSessions? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanPlanSessions(
      plan: jstr(map['plan']),
      sessions: jint(map['sessions']),
    );
  }
}

class TabanInvoice {
  const TabanInvoice({
    required this.id,
    required this.number,
    this.party = '',
    this.item = '',
    this.amount = 0,
    this.dueDate = '',
    this.status = '',
  });

  final int id;
  final String number;
  final String party;
  final String item;
  final num amount;
  final String dueDate;
  final String status;

  static TabanInvoice? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanInvoice(
      id: jint(map['id']),
      number: jstr(map['number']),
      party: jstr(map['party']),
      item: jstr(map['item']),
      amount: jnum(map['amount']),
      dueDate: jstr(map['due_date']),
      status: jstr(map['status']),
    );
  }
}

class TabanPayMethod {
  const TabanPayMethod({required this.name, this.pct = 0});

  final String name;
  final num pct;

  static TabanPayMethod? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanPayMethod(name: jstr(map['name']), pct: jnum(map['pct']));
  }
}

class TabanPayments {
  const TabanPayments({
    this.collectionRate,
    this.collected,
    this.pending,
    this.methods = const [],
    this.avgInvoice,
    this.refundRate,
  });

  final num? collectionRate;
  final num? collected;
  final num? pending;
  final List<TabanPayMethod> methods;
  final num? avgInvoice;
  final num? refundRate;

  static TabanPayments? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanPayments(
      collectionRate: jnumN(map['collection_rate']),
      collected: jnumN(map['collected']),
      pending: jnumN(map['pending']),
      methods: _list(map['methods'], TabanPayMethod.tryParse),
      avgInvoice: jnumN(map['avg_invoice']),
      refundRate: jnumN(map['refund_rate']),
    );
  }
}

class TabanForecast {
  const TabanForecast({
    this.projectedEnd,
    this.target,
    this.pct,
    this.gap,
    this.daysLeft,
    this.neededUnits,
    this.bestPlanName,
    this.bestPlanPrice,
  });

  final num? projectedEnd;
  final num? target;
  final num? pct;
  final num? gap;
  final int? daysLeft;
  final int? neededUnits;
  final String? bestPlanName;
  final num? bestPlanPrice;

  static TabanForecast? tryParse(dynamic raw) {
    final map = jmap(raw);
    if (map == null) return null;
    return TabanForecast(
      projectedEnd: jnumN(map['projected_end']),
      target: jnumN(map['target']),
      pct: jnumN(map['pct']),
      gap: jnumN(map['gap']),
      daysLeft: jintN(map['days_left']),
      neededUnits: jintN(map['needed_units']),
      bestPlanName: jstrN(map['best_plan_name']),
      bestPlanPrice: jnumN(map['best_plan_price']),
    );
  }
}

class TabanFinance {
  const TabanFinance({
    this.revenueVsTarget,
    this.waterfall,
    this.plans,
    this.activeSubscriptionsTotal,
    this.unusedSessionsTotal,
    this.leaderboard,
    this.discountCodes,
    this.unusedSessionsByPlan,
    this.invoices,
    this.invoicesTotalAmount,
    this.payments,
    this.forecast,
  });

  final TabanRevenueVsTarget? revenueVsTarget;
  final List<TabanWaterfallItem>? waterfall;
  final List<TabanPlanCard>? plans;
  final int? activeSubscriptionsTotal;
  final int? unusedSessionsTotal;
  final List<TabanLeader>? leaderboard;
  final List<TabanDiscountCode>? discountCodes;
  final List<TabanPlanSessions>? unusedSessionsByPlan;
  final List<TabanInvoice>? invoices;
  final num? invoicesTotalAmount;
  final TabanPayments? payments;
  final TabanForecast? forecast;

  factory TabanFinance.fromJson(dynamic raw) {
    final map = unwrapPayload(raw);
    if (map.isEmpty) return const TabanFinance();
    return TabanFinance(
      revenueVsTarget: TabanRevenueVsTarget.tryParse(map['revenue_vs_target']),
      waterfall: _nullableList(map, 'waterfall', TabanWaterfallItem.tryParse),
      plans: _nullableList(map, 'plans', TabanPlanCard.tryParse),
      activeSubscriptionsTotal: map.containsKey('active_subscriptions_total')
          ? jintN(map['active_subscriptions_total'])
          : null,
      unusedSessionsTotal: map.containsKey('unused_sessions_total')
          ? jintN(map['unused_sessions_total'])
          : null,
      leaderboard: _nullableList(map, 'leaderboard', TabanLeader.tryParse),
      discountCodes: _nullableList(
        map,
        'discount_codes',
        TabanDiscountCode.tryParse,
      ),
      unusedSessionsByPlan: _nullableList(
        map,
        'unused_sessions_by_plan',
        TabanPlanSessions.tryParse,
      ),
      invoices: _nullableList(map, 'invoices', TabanInvoice.tryParse),
      invoicesTotalAmount: map.containsKey('invoices_total_amount')
          ? jnumN(map['invoices_total_amount'])
          : null,
      payments: TabanPayments.tryParse(map['payments']),
      forecast: TabanForecast.tryParse(map['forecast']),
    );
  }
}

List<T> _list<T>(dynamic raw, T? Function(dynamic) parse) {
  if (raw is! List) return const [];
  final out = <T>[];
  for (final item in raw) {
    final parsed = parse(item);
    if (parsed != null) out.add(parsed);
  }
  return out;
}

List<T>? _nullableList<T>(
  Map<String, dynamic> map,
  String key,
  T? Function(dynamic) parse,
) {
  if (!map.containsKey(key) || map[key] == null) return null;
  if (map[key] is! List) return null;
  return _list(map[key], parse);
}

List<TabanAction?>? _actionList(dynamic raw) {
  if (raw == null) return null;
  if (raw is! List) return null;
  return [for (final item in raw) TabanAction.tryParse(item)];
}
