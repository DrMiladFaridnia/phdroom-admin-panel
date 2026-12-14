// مدل‌ها و کمک‌تابع‌های استودیوی تقویم شعبه — بدون شناسهٔ خام در برچسب‌ها.

import 'package:centers/centers.dart';
import 'package:flutter/material.dart';
import 'package:profiles/profiles.dart';
import 'package:resources/resources.dart';
import 'package:scheduling/scheduling.dart';
import 'package:service_catalog/service_catalog.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:waitlist/waitlist.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';

enum StudioViewMode { day, week, month }

enum StudioAxis { counselor, resource }

/// Sentinel شعبه: «همه شعب / آنلاین». به API به‌صورت branchId=null می‌رود.
const int studioAllBranches = -1;

const double studioHourHeight = 52;
const int studioGridStartHour = 7;
const int studioGridEndHour = 22;
const int studioSlotMinutes = 30;

const studioJalaliMonths = <String>[
  'فروردین',
  'اردیبهشت',
  'خرداد',
  'تیر',
  'مرداد',
  'شهریور',
  'مهر',
  'آبان',
  'آذر',
  'دی',
  'بهمن',
  'اسفند',
];

const studioWeekdayLabels = <(int, String)>[
  (0, 'دوشنبه'),
  (1, 'سه‌شنبه'),
  (2, 'چهارشنبه'),
  (3, 'پنجشنبه'),
  (4, 'جمعه'),
  (5, 'شنبه'),
  (6, 'یکشنبه'),
];

class StudioColumn {
  const StudioColumn({
    required this.id,
    required this.label,
    required this.kind,
    this.day,
  });

  /// صفر = بدون تخصیص.
  final int id;
  final String label;

  /// provider | resource | day
  final String kind;
  final DateTime? day;

  bool get isUnassigned => id == 0 && kind != 'day';
}

class StudioSelection {
  const StudioSelection({
    required this.kind,
    required this.id,
    required this.startAt,
  });

  /// appointment | workshop | block
  final String kind;
  final int id;
  final String startAt;

  bool same(String kind, int id, String startAt) =>
      this.kind == kind && this.id == id && this.startAt == startAt;
}

class StudioDragData {
  const StudioDragData.card({
    this.appointment,
    this.workshop,
    this.block,
  }) : waitlist = null;

  const StudioDragData.waitlist(this.waitlist)
      : appointment = null,
        workshop = null,
        block = null;

  final CalendarAppointmentItem? appointment;
  final CalendarWorkshopItem? workshop;
  final CalendarBlockItem? block;
  final WaitlistEntryData? waitlist;

  bool get isWaitlist => waitlist != null;
  bool get isAppointment => appointment != null;
}

String studioIsoDate(DateTime d) {
  final mm = d.month.toString().padLeft(2, '0');
  final dd = d.day.toString().padLeft(2, '0');
  return '${d.year}-$mm-$dd';
}

String studioHm(DateTime d) {
  final hh = d.hour.toString().padLeft(2, '0');
  final mm = d.minute.toString().padLeft(2, '0');
  return '$hh:$mm';
}

DateTime studioDateOnly(DateTime d) {
  final local = d.isUtc ? d.toLocal() : d;
  return DateTime(local.year, local.month, local.day);
}

/// لنگر انتخاب‌شدهٔ تقویم — همیشه نیمه‌شب محلی، بدون جابه‌جایی UTC.
DateTime studioSelectedDay([DateTime? raw]) =>
    studioDateOnly(raw ?? DateTime.now());

DateTime? studioParseLocal(String? iso) {
  final dt = DateHelper.parseApi(iso);
  return dt?.toLocal();
}

int studioPythonWeekday(DateTime day) => day.weekday - 1;

DateTime studioWeekStart(DateTime anchor) {
  final day = studioDateOnly(anchor);
  final daysFromSat = (day.weekday + 1) % 7;
  return day.subtract(Duration(days: daysFromSat));
}

(DateTime, DateTime) studioJalaliMonthRange(DateTime anchor) {
  final j = Jalali.fromDateTime(anchor);
  final first = Jalali(j.year, j.month, 1).toDateTime();
  final last = Jalali(j.year, j.month, j.monthLength).toDateTime();
  return (studioDateOnly(first), studioDateOnly(last));
}

(DateTime, DateTime) studioFeedRange(DateTime anchor) {
  final month = studioJalaliMonthRange(anchor);
  final weekStart = studioWeekStart(anchor);
  final weekEnd = weekStart.add(const Duration(days: 6));
  final from = month.$1.isBefore(weekStart) ? month.$1 : weekStart;
  final to = month.$2.isAfter(weekEnd) ? month.$2 : weekEnd;
  return (from, to);
}

String studioFaNum(num value) => NumberHelper.toPersian(value);

String studioClock(String raw) {
  final parts = raw.split(':');
  if (parts.length < 2) return raw.isEmpty ? '—' : NumberHelper.toPersian(raw);
  return NumberHelper.toPersian('${parts[0]}:${parts[1]}');
}

int? studioMinutes(String raw) {
  final parts = raw.split(':');
  if (parts.length < 2) return null;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null) return null;
  return h * 60 + m;
}

bool studioSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime? _parseDateOnly(String? raw) {
  if (raw == null || raw.length < 10) return null;
  return DateTime.tryParse(raw.substring(0, 10));
}

bool studioShiftCoversDay(CalendarShiftItem shift, DateTime day) {
  final target = studioDateOnly(day);
  if (shift.weekday != null && shift.weekday != studioPythonWeekday(day)) {
    return false;
  }
  final start = _parseDateOnly(shift.startDate);
  final end = _parseDateOnly(shift.endDate);
  if (start != null && target.isBefore(start)) return false;
  if (end != null && target.isAfter(end)) return false;
  if (shift.weekday == null && start == null) return false;
  return true;
}

bool studioOwnerHasShifts(List<CalendarShiftItem> shifts, String ownerType, int ownerId) {
  for (final shift in shifts) {
    if (shift.ownerType == ownerType && shift.ownerId == ownerId) return true;
  }
  return false;
}

bool studioMinuteInShift({
  required List<CalendarShiftItem> shifts,
  required String ownerType,
  required int ownerId,
  required DateTime day,
  required int minuteOfDay,
}) {
  var any = false;
  for (final shift in shifts) {
    if (shift.ownerType != ownerType || shift.ownerId != ownerId) continue;
    any = true;
    if (!studioShiftCoversDay(shift, day)) continue;
    final start = studioMinutes(shift.startTime) ?? 0;
    final end = studioMinutes(shift.endTime) ?? (24 * 60);
    if (minuteOfDay >= start && minuteOfDay < end) return true;
  }
  if (!any) return true;
  return false;
}

bool studioOnShiftDay({
  required List<CalendarShiftItem> shifts,
  required List<CalendarBlockItem> blocks,
  required int providerId,
  required DateTime day,
}) {
  final covered = shifts.where(
    (s) =>
        s.ownerType == 'provider' &&
        s.ownerId == providerId &&
        studioShiftCoversDay(s, day),
  );
  if (covered.isEmpty) return false;
  for (final block in blocks) {
    if (block.ownerType != 'provider' || block.ownerId != providerId) continue;
    final start = studioParseLocal(block.startAt);
    final end = studioParseLocal(block.endAt);
    if (start == null || end == null || !studioSameDay(start, day)) continue;
    final span = end.difference(start).inMinutes;
    if (span >= 8 * 60) return false;
  }
  return true;
}

bool studioRangesOverlap(
  DateTime aStart,
  DateTime aEnd,
  DateTime bStart,
  DateTime bEnd, {
  int bufferMinutes = 0,
}) {
  final buf = Duration(minutes: bufferMinutes);
  final left = aStart.subtract(buf);
  final right = aEnd.add(buf);
  return left.isBefore(bEnd) && right.isAfter(bStart);
}

String studioProviderName(List<ProviderSummary> providers, int? id) {
  if (id == null || id <= 0) return 'بدون مشاور';
  for (final row in providers) {
    if (row.id == id) {
      final name = row.fullName.trim();
      return name.isEmpty ? 'مشاور' : name;
    }
  }
  return 'مشاور';
}

String studioClientName(List<ClientSummary> clients, int? id, {String fallback = ''}) {
  final known = fallback.trim();
  if (known.isNotEmpty) return known;
  if (id == null || id <= 0) return 'مراجع';
  for (final row in clients) {
    if (row.clientId == id || row.id == id) {
      final name = row.fullName.trim();
      return name.isEmpty ? 'مراجع' : name;
    }
  }
  return 'مراجع';
}

String studioServiceName(List<ServiceData> services, int? id) {
  if (id == null || id <= 0) return 'خدمت';
  for (final row in services) {
    if (row.id == id) {
      final name = row.name.trim();
      return name.isEmpty ? 'خدمت' : name;
    }
  }
  return 'خدمت';
}

String studioResourceName(List<ResourceData> resources, int? id) {
  if (id == null || id <= 0) return '';
  for (final row in resources) {
    if (row.id == id) {
      final name = row.name.trim();
      if (row.nameCorrupted || name.isEmpty) return 'اتاق';
      // Hide classic UTF-8 mojibake remnants from labels.
      var q = 0;
      for (final cu in name.codeUnits) {
        if (cu == 0x3F || cu == 0xFFFD) q++;
      }
      if (q >= 3 && q * 2 >= name.length) return 'اتاق';
      return name;
    }
  }
  return 'اتاق';
}

String studioBranchName(List<BranchData> branches, int? id) {
  if (id == null || id == studioAllBranches) return 'همه شعب / آنلاین';
  for (final row in branches) {
    if (row.id == id) {
      final name = row.name.trim();
      return name.isEmpty ? 'شعبه' : name;
    }
  }
  return 'شعبه';
}

bool studioRoomLike(ResourceData resource) {
  final code = resource.typeCode.toLowerCase();
  final title = resource.typeTitleFa;
  return code.contains('room') ||
      code.contains('class') ||
      code.contains('space') ||
      code.contains('hall') ||
      title.contains('اتاق') ||
      title.contains('کلاس');
}

String studioPaymentLabel(String raw) {
  switch (raw.trim().toLowerCase()) {
    case 'paid':
    case 'succeeded':
    case 'success':
      return 'پرداخت‌شده';
    case 'pending':
    case 'pending_payment':
    case 'held':
      return 'در انتظار پرداخت';
    case 'unpaid':
    case 'failed':
      return 'پرداخت‌نشده';
    case 'refunded':
      return 'مسترد';
    case 'confirmed':
      return 'تأییدشده';
    case '':
      return '';
    default:
      return 'وضعیت پرداخت';
  }
}

String studioModeLabel(String mode) {
  switch (mode) {
    case 'online':
      return 'آنلاین';
    case 'hybrid':
      return 'ترکیبی';
    case 'phone':
      return 'تلفنی';
    default:
      return 'حضوری';
  }
}

String studioStatusLabel(String status) {
  switch (status) {
    case 'scheduled':
      return 'زمان‌بندی‌شده';
    case 'in_progress':
      return 'در جریان';
    case 'documented':
    case 'completed':
      return 'تکمیل‌شده';
    case 'locked':
      return 'قفل‌شده';
    case 'cancelled':
      return 'لغوشده';
    case 'held':
      return 'رزرو موقت';
    case 'pending_payment':
      return 'در انتظار پرداخت';
    case 'confirmed':
      return 'تأییدشده';
    case 'rescheduled':
      return 'جابه‌جاشده';
    case 'no_show':
      return 'عدم حضور';
    case 'expired':
      return 'منقضی';
    case 'present':
      return 'حاضر';
    case 'absent':
      return 'غایب';
    default:
      return status.trim().isEmpty ? '—' : 'وضعیت جلسه';
  }
}

/// وضعیت‌های پایانی که دیگر اجازهٔ کنسل / تکمیل / ثبت حضور ندارند.
bool studioStatusIsTerminal(String status) {
  switch (status) {
    case 'documented':
    case 'completed':
    case 'locked':
    case 'cancelled':
    case 'no_show':
    case 'expired':
    case 'rescheduled':
      return true;
    default:
      return false;
  }
}

bool studioCanCancelStatus(String status) =>
    !studioStatusIsTerminal(status) &&
    (status == 'scheduled' ||
        status == 'in_progress' ||
        status == 'confirmed' ||
        status == 'held' ||
        status == 'pending_payment' ||
        status.isEmpty);

bool studioCanCompleteStatus(String status) =>
    status == 'scheduled' || status == 'in_progress' || status.isEmpty;

bool studioCanSetAttendanceStatus(String status) =>
    status == 'scheduled' || status == 'in_progress' || status.isEmpty;

/// Replace raw English status tokens in API error text with Persian labels.
String studioLocalizeStatusCodes(String message) {
  var out = message;
  const codes = <String>[
    'documented',
    'completed',
    'cancelled',
    'scheduled',
    'in_progress',
    'locked',
    'no_show',
    'confirmed',
    'held',
    'pending_payment',
    'rescheduled',
    'expired',
  ];
  for (final code in codes) {
    if (!out.contains(code)) continue;
    out = out.replaceAll(code, studioStatusLabel(code));
  }
  return out;
}

String studioMonthTitle(DateTime anchor) {
  final j = Jalali.fromDateTime(anchor);
  final name = studioJalaliMonths[j.month - 1];
  return '$name ${studioFaNum(j.year)}';
}

String studioDayTitle(DateTime anchor) =>
    DateHelper.toPersianDateFull(studioSelectedDay(anchor));

/// رنگ وضعیت نوبت روی کارت شبکه.
Color studioAppointmentStatusColor(String status, {String attendance = ''}) {
  final att = attendance.trim().toLowerCase();
  if (att == 'present') return const Color(0xFF0E9F94);
  if (att == 'absent' || att == 'no_show') return const Color(0xFFE11D48);
  switch (status.trim().toLowerCase()) {
    case 'cancelled':
    case 'expired':
      return const Color(0xFFE11D48);
    case 'completed':
    case 'documented':
    case 'locked':
      return const Color(0xFF18A879);
    case 'held':
    case 'pending_payment':
    case 'rescheduled':
      return const Color(0xFFF5A623);
    case 'in_progress':
      return const Color(0xFF4338CA);
    case 'confirmed':
    case 'scheduled':
    default:
      return const Color(0xFF1DA5D2);
  }
}

String studioWeekTitle(DateTime anchor) {
  final start = studioWeekStart(anchor);
  final end = start.add(const Duration(days: 6));
  return '${DateHelper.toPersianDateShort(start)} – ${DateHelper.toPersianDateShort(end)}';
}
