// تست ریاضیات چیدمان شبکهٔ تقویم نوبت‌ها (موقعیت، ارتفاع، ستون‌بندی تداخل).

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_calendar_layout.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final day = DateTime(2026, 12, 6); // یکشنبه ۱۵ آذر ۱۴۰۴ تقريبى
  const ppm = studioHourHeight / 60.0;

  group('studioPlaceEvent', () {
    test('10:30–11:15 sits exactly on the grid', () {
      final placed = studioPlaceEvent(
        start: DateTime(2026, 12, 6, 10, 30),
        end: DateTime(2026, 12, 6, 11, 15),
        day: day,
      );
      expect(placed, isNotNull);
      // (10:30 − 07:00) = 210 دقیقه
      expect(placed!.top, closeTo(210 * ppm, 0.001));
      // 45 دقیقه
      expect(placed.height, closeTo(45 * ppm, 0.001));
      expect(placed.startMinute, 10 * 60 + 30);
      expect(placed.endMinute, 11 * 60 + 15);
    });

    test('very short session gets min height', () {
      final placed = studioPlaceEvent(
        start: DateTime(2026, 12, 6, 9, 0),
        end: DateTime(2026, 12, 6, 9, 5),
        day: day,
        minHeight: studioEventMinHeight,
      );
      expect(placed, isNotNull);
      expect(placed!.height, studioEventMinHeight);
      expect(placed.top, closeTo((9 * 60 - 7 * 60) * ppm, 0.001));
    });

    test('rejects other day', () {
      final placed = studioPlaceEvent(
        start: DateTime(2026, 12, 5, 10, 30),
        end: DateTime(2026, 12, 5, 11, 15),
        day: day,
      );
      expect(placed, isNull);
    });

    test('clips to grid bounds', () {
      final placed = studioPlaceEvent(
        start: DateTime(2026, 12, 6, 6, 30),
        end: DateTime(2026, 12, 6, 8, 0),
        day: day,
      );
      expect(placed, isNotNull);
      expect(placed!.top, 0);
      // from 07:00 to 08:00
      expect(placed.height, closeTo(60 * ppm, 0.001));
    });
  });

  group('studioPackOverlapping lanes', () {
    StudioTimeSpan span(int id, int startH, int startM, int endH, int endM) {
      return StudioTimeSpan(
        id: id,
        start: DateTime(2026, 12, 6, startH, startM),
        end: DateTime(2026, 12, 6, endH, endM),
      );
    }

    test('1 event → 1 lane, full width', () {
      final clusters = studioPackOverlapping([
        span(1, 10, 0, 11, 0),
      ]);
      expect(clusters.length, 1);
      expect(clusters.first.laneCount, 1);
      expect(clusters.first.placements.single.lane, 0);
      expect(clusters.first.placements.single.widthFraction, 1);
      expect(clusters.first.overflowCount, 0);
    });

    test('2 overlapping → 2 side-by-side lanes', () {
      final clusters = studioPackOverlapping([
        span(1, 10, 0, 11, 0),
        span(2, 10, 30, 11, 30),
      ]);
      expect(clusters.length, 1);
      expect(clusters.first.laneCount, 2);
      final lanes = clusters.first.placements.map((p) => p.lane).toSet();
      expect(lanes, {0, 1});
      expect(clusters.first.placements.every((p) => p.widthFraction == 0.5), isTrue);
      expect(clusters.first.overflowCount, 0);
    });

    test('3 overlapping → 3 lanes', () {
      final clusters = studioPackOverlapping([
        span(1, 10, 0, 12, 0),
        span(2, 10, 15, 11, 0),
        span(3, 10, 30, 11, 30),
      ]);
      expect(clusters.single.laneCount, 3);
      expect(clusters.single.placements.every((p) => !p.hidden), isTrue);
      for (final p in clusters.single.placements) {
        expect(p.widthFraction, closeTo(1 / 3, 1e-9));
      }
      expect(clusters.single.overflowCount, 0);
    });

    test('5 overlapping → 3 visible + +2 overflow', () {
      final clusters = studioPackOverlapping([
        span(1, 10, 0, 12, 0),
        span(2, 10, 0, 12, 0),
        span(3, 10, 0, 12, 0),
        span(4, 10, 0, 12, 0),
        span(5, 10, 0, 12, 0),
      ]);
      expect(clusters.single.laneCount, 5);
      final visible =
          clusters.single.placements.where((p) => !p.hidden).toList();
      final hidden = clusters.single.placements.where((p) => p.hidden).toList();
      expect(visible.length, 3);
      expect(hidden.length, 2);
      expect(clusters.single.overflowCount, 2);
      for (final p in visible) {
        expect(p.widthFraction, closeTo(1 / 3, 1e-9));
      }
    });

    test('non-overlapping stay in separate clusters / reuse lane 0', () {
      final clusters = studioPackOverlapping([
        span(1, 9, 0, 10, 0),
        span(2, 11, 0, 12, 0),
      ]);
      expect(clusters.length, 2);
      expect(clusters.every((c) => c.laneCount == 1), isTrue);
    });
  });

  group('studioNowLineTop', () {
    test('returns offset on same day inside grid', () {
      final top = studioNowLineTop(
        now: DateTime(2026, 12, 6, 10, 30),
        day: day,
      );
      expect(top, closeTo(210 * ppm, 0.001));
    });

    test('null on other day', () {
      expect(
        studioNowLineTop(
          now: DateTime(2026, 12, 7, 10, 30),
          day: day,
        ),
        isNull,
      );
    });
  });

  group('studioSelectedDay', () {
    test('strips time', () {
      final d = studioSelectedDay(DateTime(2026, 12, 6, 15, 45));
      expect(d, DateTime(2026, 12, 6));
      expect(studioSameDay(d, DateTime(2026, 12, 6, 0, 1)), isTrue);
    });
  });

  group('drag snap math', () {
    test('default step is 5 minutes', () {
      expect(studioResolveSnapStep(), studioDragSnapMinutes);
      expect(studioResolveSnapStep(serviceStepMinutes: 50), 5);
      expect(studioResolveSnapStep(serviceStepMinutes: 15), 15);
      expect(studioResolveSnapStep(serviceStepMinutes: 10), 10);
    });

    test('studioSnapMinuteOfDay rounds to nearest step', () {
      expect(studioSnapMinuteOfDay(10 * 60 + 2, step: 5), 10 * 60);
      expect(studioSnapMinuteOfDay(10 * 60 + 3, step: 5), 10 * 60 + 5);
      expect(studioSnapMinuteOfDay(10 * 60 + 7, step: 5), 10 * 60 + 5);
      expect(studioSnapMinuteOfDay(10 * 60 + 8, step: 5), 10 * 60 + 10);
      expect(studioSnapMinuteOfDay(10 * 60 + 7, step: 15), 10 * 60);
      expect(studioSnapMinuteOfDay(10 * 60 + 8, step: 15), 10 * 60 + 15);
    });

    test('studioSnapDateTime keeps the day and snaps minutes', () {
      final raw = DateTime(2026, 12, 6, 10, 7);
      final snapped = studioSnapDateTime(raw, step: 5);
      expect(snapped, DateTime(2026, 12, 6, 10, 5));
    });

    test('studioSnapDeltaMinutes from resize pixel delta', () {
      // 5 minutes of height at default ppm
      final fivePx = 5 * ppm;
      expect(studioSnapDeltaMinutes(fivePx, step: 5), 5);
      expect(studioSnapDeltaMinutes(fivePx * 0.4, step: 5), 0);
      expect(studioSnapDeltaMinutes(fivePx * 1.6, step: 5), 10);
      expect(studioSnapDeltaMinutes(-fivePx * 2, step: 5), -10);
    });

    test('studioTimeFromGridY snaps within grid bounds', () {
      // 10:07 → ~190 min from 07:00 → y
      final y = (10 * 60 + 7 - 7 * 60) * ppm;
      final t = studioTimeFromGridY(y, day: day, step: 5);
      expect(t, DateTime(2026, 12, 6, 10, 5));
    });
  });
}
