// مدل‌ها و منطق خالص ویزارد «رزرو دستی چند جلسه» — قابل تست بدون UI.

import 'package:scheduling/scheduling.dart';

import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_models.dart';

/// وضعیت هر خانهٔ شبکهٔ نیم‌ساعته.
enum PlanningCellKind {
  /// خارج از شیفت مشاور (اگر شیفت تعریف شده باشد).
  outsideShift,

  /// مرخصی / مسدودسازی.
  leave,

  /// جلسه یا کارگاه موجود.
  busy,

  /// آزاد بر اساس free-slots.
  free,

  /// خارج از بازهٔ free-slots ولی داخل شیفت (مثلاً بافر).
  occupied,
}

enum PlanningConflictKind {
  leave,
  buffer,
  room,
  existingSession,
}

/// برچسب فارسی نوع تداخل.
String planningConflictLabel(PlanningConflictKind kind) {
  return switch (kind) {
    PlanningConflictKind.leave => 'مرخصی / مسدودسازی',
    PlanningConflictKind.buffer => 'تداخل بافر بین جلسات',
    PlanningConflictKind.room => 'اتاق در این زمان اشغال است',
    PlanningConflictKind.existingSession => 'جلسهٔ موجود در این زمان',
  };
}

class PlanningTimeRange {
  const PlanningTimeRange({required this.start, required this.end});

  final DateTime start;
  final DateTime end;

  bool overlaps(
    DateTime otherStart,
    DateTime otherEnd, {
    int bufferMinutes = 0,
  }) {
    return studioRangesOverlap(
      start,
      end,
      otherStart,
      otherEnd,
      bufferMinutes: bufferMinutes,
    );
  }
}

class PlanningGridCell {
  const PlanningGridCell({
    required this.start,
    required this.end,
    required this.kind,
    this.selected = false,
  });

  final DateTime start;
  final DateTime end;
  final PlanningCellKind kind;
  final bool selected;

  bool get isSelectable => kind == PlanningCellKind.free;

  PlanningGridCell copyWith({
    PlanningCellKind? kind,
    bool? selected,
  }) {
    return PlanningGridCell(
      start: start,
      end: end,
      kind: kind ?? this.kind,
      selected: selected ?? this.selected,
    );
  }
}

class PlanningOccurrence {
  const PlanningOccurrence({
    required this.index,
    required this.start,
    required this.end,
    this.conflicts = const [],
    this.suggestedStart,
  });

  final int index;
  final DateTime start;
  final DateTime end;
  final List<PlanningConflictKind> conflicts;
  final DateTime? suggestedStart;

  bool get hasConflict => conflicts.isNotEmpty;

  PlanningOccurrence copyWith({
    DateTime? start,
    DateTime? end,
    List<PlanningConflictKind>? conflicts,
    DateTime? suggestedStart,
    bool clearSuggested = false,
  }) {
    return PlanningOccurrence(
      index: index,
      start: start ?? this.start,
      end: end ?? this.end,
      conflicts: conflicts ?? this.conflicts,
      suggestedStart:
          clearSuggested ? null : (suggestedStart ?? this.suggestedStart),
    );
  }
}

class PlanningCreateResult {
  const PlanningCreateResult({
    required this.index,
    required this.start,
    this.sessionId,
    this.error,
  });

  final int index;
  final DateTime start;
  final int? sessionId;
  final String? error;

  bool get ok => error == null && sessionId != null;
}

/// خانه‌های شبکهٔ هفتگی ۷:۰۰–۲۲:۰۰ با گام ۳۰ دقیقه.
List<DateTime> planningSlotStarts({
  required DateTime weekStart,
  int startHour = studioGridStartHour,
  int endHour = studioGridEndHour,
  int slotMinutes = studioSlotMinutes,
}) {
  final day0 = studioDateOnly(weekStart);
  final out = <DateTime>[];
  for (var d = 0; d < 7; d++) {
    final day = day0.add(Duration(days: d));
    for (var m = startHour * 60; m < endHour * 60; m += slotMinutes) {
      out.add(DateTime(day.year, day.month, day.day, m ~/ 60, m % 60));
    }
  }
  return out;
}

Set<String> planningFreeSlotKeys(
  Iterable<({DateTime start, DateTime end})> freeSlots,
) {
  return {
    for (final s in freeSlots) _key(s.start),
  };
}

String _key(DateTime dt) =>
    '${dt.year.toString().padLeft(4, '0')}-'
    '${dt.month.toString().padLeft(2, '0')}-'
    '${dt.day.toString().padLeft(2, '0')}T'
    '${dt.hour.toString().padLeft(2, '0')}:'
    '${dt.minute.toString().padLeft(2, '0')}';

/// ساخت شبکه با علامت‌گذاری busy / leave / shift / free.
List<PlanningGridCell> planningBuildGrid({
  required DateTime weekStart,
  required Set<String> freeKeys,
  required List<PlanningTimeRange> busyRanges,
  required List<PlanningTimeRange> leaveRanges,
  required List<CalendarShiftItem> shifts,
  required int providerId,
  required Set<String> selectedKeys,
  int durationMinutes = 50,
  int startHour = studioGridStartHour,
  int endHour = studioGridEndHour,
  int slotMinutes = studioSlotMinutes,
}) {
  final starts = planningSlotStarts(
    weekStart: weekStart,
    startHour: startHour,
    endHour: endHour,
    slotMinutes: slotMinutes,
  );
  final hasShifts = shifts.any(
    (s) => s.ownerType == 'provider' && s.ownerId == providerId,
  );

  return [
    for (final start in starts)
      () {
        final end = start.add(Duration(minutes: durationMinutes));
        final key = _key(start);
        PlanningCellKind kind;
        if (hasShifts &&
            !studioMinuteInShift(
              shifts: shifts,
              ownerType: 'provider',
              ownerId: providerId,
              day: start,
              minuteOfDay: start.hour * 60 + start.minute,
            )) {
          kind = PlanningCellKind.outsideShift;
        } else if (_hitsAny(leaveRanges, start, end, bufferMinutes: 0)) {
          kind = PlanningCellKind.leave;
        } else if (_hitsAny(busyRanges, start, end, bufferMinutes: 0)) {
          kind = PlanningCellKind.busy;
        } else if (freeKeys.contains(key)) {
          kind = PlanningCellKind.free;
        } else {
          kind = PlanningCellKind.occupied;
        }
        return PlanningGridCell(
          start: start,
          end: end,
          kind: kind,
          selected: selectedKeys.contains(key),
        );
      }(),
  ];
}

bool _hitsAny(
  List<PlanningTimeRange> ranges,
  DateTime start,
  DateTime end, {
  required int bufferMinutes,
}) {
  for (final r in ranges) {
    if (r.overlaps(start, end, bufferMinutes: bufferMinutes)) return true;
  }
  return false;
}

/// انتخاب/لغو انتخاب خانهٔ آزاد؛ فقط free قابل انتخاب است.
Set<String> planningToggleSlot({
  required Set<String> selected,
  required PlanningGridCell cell,
}) {
  if (!cell.isSelectable && !cell.selected) return selected;
  final next = Set<String>.from(selected);
  final key = _key(cell.start);
  if (next.contains(key)) {
    next.remove(key);
  } else if (cell.isSelectable) {
    next.add(key);
  }
  return next;
}

/// گسترش انتخاب‌های هفتهٔ پایه به N جلسهٔ هفتگی.
List<PlanningOccurrence> planningExpandWeekly({
  required List<DateTime> baseStarts,
  required int durationMinutes,
  required int sessionCount,
}) {
  if (sessionCount < 1) return const [];
  final sorted = [...baseStarts]..sort();
  final out = <PlanningOccurrence>[];
  var index = 0;
  for (final base in sorted) {
    for (var w = 0; w < sessionCount; w++) {
      final start = base.add(Duration(days: 7 * w));
      out.add(
        PlanningOccurrence(
          index: index++,
          start: start,
          end: start.add(Duration(minutes: durationMinutes)),
        ),
      );
    }
  }
  return out;
}

/// تشخیص تداخل برای هر رخداد و پیشنهاد نزدیک‌ترین اسلات آزاد بعدی.
List<PlanningOccurrence> planningAnnotateConflicts({
  required List<PlanningOccurrence> rows,
  required List<PlanningTimeRange> leaveRanges,
  required List<PlanningTimeRange> busyRanges,
  required List<PlanningTimeRange> roomBusyRanges,
  required List<DateTime> freeSlotStarts,
  required int bufferMinutes,
  bool checkRoom = false,
}) {
  final freeSorted = [...freeSlotStarts]..sort();
  return [
    for (final row in rows)
      () {
        final conflicts = <PlanningConflictKind>[];
        if (_hitsAny(leaveRanges, row.start, row.end, bufferMinutes: 0)) {
          conflicts.add(PlanningConflictKind.leave);
        }
        if (_hitsAny(busyRanges, row.start, row.end, bufferMinutes: 0)) {
          conflicts.add(PlanningConflictKind.existingSession);
        } else if (_hitsAny(
          busyRanges,
          row.start,
          row.end,
          bufferMinutes: bufferMinutes,
        )) {
          conflicts.add(PlanningConflictKind.buffer);
        }
        if (checkRoom &&
            _hitsAny(roomBusyRanges, row.start, row.end, bufferMinutes: 0)) {
          conflicts.add(PlanningConflictKind.room);
        }
        DateTime? suggested;
        if (conflicts.isNotEmpty) {
          suggested = planningSuggestNextFree(
            after: row.start,
            durationMinutes: row.end.difference(row.start).inMinutes,
            freeSlotStarts: freeSorted,
            leaveRanges: leaveRanges,
            busyRanges: busyRanges,
            roomBusyRanges: roomBusyRanges,
            bufferMinutes: bufferMinutes,
            checkRoom: checkRoom,
          );
        }
        return row.copyWith(
          conflicts: conflicts,
          suggestedStart: suggested,
          clearSuggested: suggested == null,
        );
      }(),
  ];
}

DateTime? planningSuggestNextFree({
  required DateTime after,
  required int durationMinutes,
  required List<DateTime> freeSlotStarts,
  required List<PlanningTimeRange> leaveRanges,
  required List<PlanningTimeRange> busyRanges,
  required List<PlanningTimeRange> roomBusyRanges,
  required int bufferMinutes,
  bool checkRoom = false,
}) {
  for (final start in freeSlotStarts) {
    if (!start.isAfter(after)) continue;
    final end = start.add(Duration(minutes: durationMinutes));
    if (_hitsAny(leaveRanges, start, end, bufferMinutes: 0)) continue;
    if (_hitsAny(busyRanges, start, end, bufferMinutes: bufferMinutes)) {
      continue;
    }
    if (checkRoom &&
        _hitsAny(roomBusyRanges, start, end, bufferMinutes: 0)) {
      continue;
    }
    return start;
  }
  return null;
}

/// کلید پایدار برای خانهٔ شبکه (تست و UI).
String planningSlotKey(DateTime start) => _key(start);

String planningCellKindLabel(PlanningCellKind kind) {
  return switch (kind) {
    PlanningCellKind.outsideShift => 'خارج از شیفت',
    PlanningCellKind.leave => 'مرخصی',
    PlanningCellKind.busy => 'اشغال',
    PlanningCellKind.free => 'آزاد',
    PlanningCellKind.occupied => 'غیرقابل انتخاب',
  };
}
