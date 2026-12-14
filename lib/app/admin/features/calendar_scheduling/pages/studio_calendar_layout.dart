// ریاضیات چیدمان شبکهٔ تقویم — موقعیت، ارتفاع، و ستون‌بندی تداخل.
// خالص و قابل‌تست؛ بدون وابستگی به ویجت.

import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_models.dart';

/// پیکسل به‌ازای هر دقیقه روی محور عمودی شبکه.
double get studioPxPerMinute => studioHourHeight / 60.0;

/// حداقل ارتفاع کارت برای جلسات خیلی کوتاه.
const double studioEventMinHeight = 22.0;

/// حداکثر ستونِ همزمان قابل‌نمایش؛ بقیه با چیپ +N.
const int studioMaxVisibleLanes = 3;

/// پیش‌فرض چسبیدن کشیدن/تغییرمدت به شبکهٔ ۵ دقیقه‌ای.
const int studioDragSnapMinutes = 5;

/// گام‌های مجاز شبکه (خدمت اگر یکی از این‌ها باشد، همان استفاده می‌شود).
const Set<int> studioAllowedSnapSteps = {5, 10, 15, 20, 30};

/// گام چسبیدن: ۵ دقیقه، یا گام خدمت اگر کوچک و مجاز باشد.
int studioResolveSnapStep({int? serviceStepMinutes}) {
  final step = serviceStepMinutes ?? studioDragSnapMinutes;
  if (studioAllowedSnapSteps.contains(step)) return step;
  return studioDragSnapMinutes;
}

/// گرد کردن دقیقهٔ روز به نزدیک‌ترین گام.
int studioSnapMinuteOfDay(int minute, {int step = studioDragSnapMinutes}) {
  final s = step <= 0 ? studioDragSnapMinutes : step;
  if (minute <= 0) return 0;
  return ((minute + s ~/ 2) ~/ s) * s;
}

/// گرد کردن DateTime محلی به گام شبکه.
DateTime studioSnapDateTime(
  DateTime dt, {
  int step = studioDragSnapMinutes,
}) {
  final day = DateTime(dt.year, dt.month, dt.day);
  final snapped = studioSnapMinuteOfDay(studioMinuteOfDay(dt), step: step)
      .clamp(0, 24 * 60 - step);
  return day.add(Duration(minutes: snapped));
}

/// تبدیل جابه‌جایی پیکسلی به دلتای دقیقه‌ای چسبیده (برای resize).
int studioSnapDeltaMinutes(
  double deltaPx, {
  int step = studioDragSnapMinutes,
  double pxPerMinute = -1,
}) {
  final ppm = pxPerMinute > 0 ? pxPerMinute : studioPxPerMinute;
  final s = step <= 0 ? studioDragSnapMinutes : step;
  final raw = deltaPx / ppm;
  return (raw / s).round() * s;
}

/// زمان شروع از مختصات Y شبکه (نسبت به مبدأ ساعت شبکه).
DateTime studioTimeFromGridY(
  double y, {
  required DateTime day,
  int step = studioDragSnapMinutes,
  double pxPerMinute = -1,
}) {
  final ppm = pxPerMinute > 0 ? pxPerMinute : studioPxPerMinute;
  final origin = studioGridOriginMinutes;
  final until = studioGridEndMinutes;
  final raw = origin + (y / ppm).round();
  final snapped = studioSnapMinuteOfDay(raw, step: step)
      .clamp(origin, until - step);
  return DateTime(day.year, day.month, day.day, snapped ~/ 60, snapped % 60);
}

/// دقیقهٔ روز (۰‥۱۴۳۹) از DateTime محلی.
int studioMinuteOfDay(DateTime dt) => dt.hour * 60 + dt.minute;

/// مبدأ شبکه بر حسب دقیقهٔ روز.
int get studioGridOriginMinutes => studioGridStartHour * 60;

/// پایان شبکه بر حسب دقیقهٔ روز.
int get studioGridEndMinutes => studioGridEndHour * 60;

/// بازهٔ زمانی یک رویداد روی شبکه (شروع/پایان محلی تهران).
class StudioTimeSpan {
  const StudioTimeSpan({
    required this.start,
    required this.end,
    required this.id,
    this.meta,
  });

  final DateTime start;
  final DateTime end;

  /// شناسهٔ پایدار برای تست / کلید ویجت.
  final Object id;

  /// دادهٔ اختیاری (مثلاً خود آیتم تقویم).
  final Object? meta;

  int get startMinute => studioMinuteOfDay(start);
  int get endMinute {
    final raw = studioMinuteOfDay(end);
    // اگر فقط ثانیه اختلاف باشد یا end==start، حداقل ۱ دقیقه.
    if (raw <= startMinute) {
      final byDiff = end.difference(start).inMinutes;
      return startMinute + (byDiff <= 0 ? 1 : byDiff);
    }
    return raw;
  }

  int get durationMinutes => (endMinute - startMinute).clamp(1, 24 * 60);
}

/// نتیجهٔ جای‌گذاری یک رویداد روی محور Y.
class StudioEventPlacement {
  const StudioEventPlacement({
    required this.top,
    required this.height,
    required this.startMinute,
    required this.endMinute,
  });

  final double top;
  final double height;
  final int startMinute;
  final int endMinute;
}

/// جای‌گذاری افقی داخل خوشهٔ تداخل.
class StudioLanePlacement {
  const StudioLanePlacement({
    required this.span,
    required this.lane,
    required this.laneCount,
    required this.hidden,
  });

  final StudioTimeSpan span;
  final int lane;
  final int laneCount;

  /// true یعنی به‌خاطر سقف ۳ ستون مخفی است و باید در +N بیاید.
  final bool hidden;

  double get widthFraction => 1.0 / laneCount;
  double get leftFraction => lane * widthFraction;
}

/// خوشهٔ رویدادهای هم‌پوشان با ستون‌بندی.
class StudioOverlapCluster {
  const StudioOverlapCluster({
    required this.placements,
    required this.overflow,
    required this.laneCount,
  });

  final List<StudioLanePlacement> placements;
  final List<StudioTimeSpan> overflow;
  final int laneCount;

  int get overflowCount => overflow.length;
}

/// top = (start − gridStart) × pxPerMinute
/// height = duration × pxPerMinute (با کف حداقل)
StudioEventPlacement? studioPlaceEvent({
  required DateTime start,
  required DateTime end,
  required DateTime day,
  double pxPerMinute = -1,
  double minHeight = studioEventMinHeight,
  int gridStartMinute = -1,
  int gridEndMinute = -1,
}) {
  if (!studioSameDay(start, day)) return null;
  final ppm = pxPerMinute > 0 ? pxPerMinute : studioPxPerMinute;
  final origin = gridStartMinute >= 0 ? gridStartMinute : studioGridOriginMinutes;
  final until = gridEndMinute >= 0 ? gridEndMinute : studioGridEndMinutes;

  final span = StudioTimeSpan(start: start, end: end, id: 0);
  var startMin = span.startMinute;
  var endMin = span.endMinute;

  if (endMin <= origin || startMin >= until) return null;

  final clippedStart = startMin < origin ? origin : startMin;
  final clippedEnd = endMin > until ? until : endMin;
  final top = (clippedStart - origin) * ppm;
  final height = ((clippedEnd - clippedStart) * ppm).clamp(minHeight, double.infinity);

  return StudioEventPlacement(
    top: top,
    height: height,
    startMinute: startMin,
    endMinute: endMin,
  );
}

bool studioSpansOverlap(StudioTimeSpan a, StudioTimeSpan b) =>
    a.startMinute < b.endMinute && b.startMinute < a.endMinute;

/// الگوریتم استاندارد: خوشه‌بندی هم‌پوشانی‌های متعدی، سپس تخصیص lane حریصانه.
List<StudioOverlapCluster> studioPackOverlapping(
  List<StudioTimeSpan> events, {
  int maxVisibleLanes = studioMaxVisibleLanes,
}) {
  if (events.isEmpty) return const [];

  final sorted = [...events]..sort((a, b) {
      final byStart = a.startMinute.compareTo(b.startMinute);
      if (byStart != 0) return byStart;
      final byEnd = b.endMinute.compareTo(a.endMinute); // طولانی‌تر اول
      if (byEnd != 0) return byEnd;
      return a.id.toString().compareTo(b.id.toString());
    });

  final clusters = <List<StudioTimeSpan>>[];
  var current = <StudioTimeSpan>[sorted.first];
  var clusterEnd = sorted.first.endMinute;

  for (var i = 1; i < sorted.length; i++) {
    final e = sorted[i];
    if (e.startMinute < clusterEnd) {
      current.add(e);
      if (e.endMinute > clusterEnd) clusterEnd = e.endMinute;
    } else {
      clusters.add(current);
      current = [e];
      clusterEnd = e.endMinute;
    }
  }
  clusters.add(current);

  return [
    for (final group in clusters) _assignLanes(group, maxVisibleLanes),
  ];
}

StudioOverlapCluster _assignLanes(List<StudioTimeSpan> group, int maxVisible) {
  final laneEnds = <int>[]; // minute when lane frees
  final raw = <(StudioTimeSpan, int)>[];

  for (final e in group) {
    var lane = -1;
    for (var i = 0; i < laneEnds.length; i++) {
      if (laneEnds[i] <= e.startMinute) {
        lane = i;
        laneEnds[i] = e.endMinute;
        break;
      }
    }
    if (lane < 0) {
      lane = laneEnds.length;
      laneEnds.add(e.endMinute);
    }
    raw.add((e, lane));
  }

  final laneCount = laneEnds.isEmpty ? 1 : laneEnds.length;
  final visibleCount =
      laneCount > maxVisible ? maxVisible : laneCount;

  final placements = <StudioLanePlacement>[];
  final overflow = <StudioTimeSpan>[];

  for (final (span, lane) in raw) {
    if (lane >= maxVisible) {
      overflow.add(span);
      placements.add(
        StudioLanePlacement(
          span: span,
          lane: lane,
          laneCount: visibleCount,
          hidden: true,
        ),
      );
    } else {
      placements.add(
        StudioLanePlacement(
          span: span,
          lane: lane,
          laneCount: visibleCount,
          hidden: false,
        ),
      );
    }
  }

  return StudioOverlapCluster(
    placements: placements,
    overflow: overflow,
    laneCount: laneCount,
  );
}

/// خط «الان» نسبت به مبدأ شبکه؛ null اگر خارج از بازه یا روز دیگر.
double? studioNowLineTop({
  required DateTime now,
  required DateTime day,
  double pxPerMinute = -1,
  int gridStartMinute = -1,
  int gridEndMinute = -1,
}) {
  if (!studioSameDay(now, day)) return null;
  final ppm = pxPerMinute > 0 ? pxPerMinute : studioPxPerMinute;
  final origin = gridStartMinute >= 0 ? gridStartMinute : studioGridOriginMinutes;
  final until = gridEndMinute >= 0 ? gridEndMinute : studioGridEndMinutes;
  final minute = studioMinuteOfDay(now);
  if (minute < origin || minute > until) return null;
  return (minute - origin) * ppm;
}
