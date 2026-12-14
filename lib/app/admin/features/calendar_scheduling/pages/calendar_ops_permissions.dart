// تب‌ها و اکشن‌های فضای `/calendar-scheduling` — فقط از طریق helper مجوز.

import 'package:access_actions/access_actions.dart';
import 'package:booking/booking.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:group_events/group_events.dart';
import 'package:resources/resources.dart';
import 'package:scheduling/scheduling.dart';
import 'package:service_catalog/service_catalog.dart';

/// شناسهٔ پایدار تب‌های فضای عملیات (قبل از فیلتر مجوز).
enum CalendarOpsTabId {
  appointments,
  shifts,
  services,
  resources,
  workshops,
  suggestions,
  coursePlanning,
}

class CalendarOpsTabSpec {
  const CalendarOpsTabSpec({
    required this.id,
    required this.label,
    required this.shortLabel,
    required this.icon,
    required this.viewCodes,
    required this.manageCodes,
  });

  final CalendarOpsTabId id;
  final String label;
  final String shortLabel;
  final IconData icon;

  /// هر کدام برای نمایش تب کافی است (view یا manage).
  final List<String> viewCodes;

  /// اکشن‌های mutating همان تب.
  final List<String> manageCodes;
}

/// پنج تب دفتر زمان به‌ترتیب UI.
const calendarOpsTabSpecs = <CalendarOpsTabSpec>[
  CalendarOpsTabSpec(
    id: CalendarOpsTabId.appointments,
    label: 'تقویم نوبت‌ها',
    shortLabel: 'نوبت',
    icon: Icons.calendar_month_rounded,
    viewCodes: [BookingActions.view, BookingActions.manage],
    manageCodes: [BookingActions.manage],
  ),
  CalendarOpsTabSpec(
    id: CalendarOpsTabId.shifts,
    label: 'شیفت و مرخصی مشاوران',
    shortLabel: 'شیفت',
    icon: Icons.event_available_rounded,
    viewCodes: [SchedulingActions.view, SchedulingActions.manage],
    manageCodes: [SchedulingActions.manage],
  ),
  CalendarOpsTabSpec(
    id: CalendarOpsTabId.services,
    label: 'خدمات و تعرفه‌ها',
    shortLabel: 'خدمات',
    icon: Icons.miscellaneous_services_outlined,
    viewCodes: [ServiceCatalogActions.view, ServiceCatalogActions.manage],
    manageCodes: [ServiceCatalogActions.manage],
  ),
  CalendarOpsTabSpec(
    id: CalendarOpsTabId.resources,
    label: 'منابع فیزیکی',
    shortLabel: 'منابع',
    icon: Icons.meeting_room_outlined,
    viewCodes: [ResourcesActions.view, ResourcesActions.manage],
    manageCodes: [ResourcesActions.manage],
  ),
  CalendarOpsTabSpec(
    id: CalendarOpsTabId.workshops,
    label: 'کارگاه‌ها',
    shortLabel: 'کارگاه',
    icon: Icons.auto_stories_rounded,
    viewCodes: [GroupEventsActions.manage, GroupEventsActions.register],
    manageCodes: [GroupEventsActions.manage],
  ),
  CalendarOpsTabSpec(
    id: CalendarOpsTabId.suggestions,
    label: 'پیشنهادهای بهبود چینش',
    shortLabel: 'پیشنهاد',
    icon: Icons.lightbulb_outline_rounded,
    viewCodes: [SchedulingActions.planSuggest],
    manageCodes: [SchedulingActions.planSuggest],
  ),
  CalendarOpsTabSpec(
    id: CalendarOpsTabId.coursePlanning,
    label: 'برنامه‌ریزی درسی',
    shortLabel: 'درس',
    icon: Icons.school_outlined,
    viewCodes: [
      CoursePlanningActions.view,
      CoursePlanningActions.manage,
      CoursePlanningActions.suggest,
    ],
    manageCodes: [
      CoursePlanningActions.manage,
      CoursePlanningActions.suggest,
    ],
  ),
];

List<CalendarOpsTabSpec> visibleCalendarOpsTabs(WidgetRef ref) {
  return [
    for (final tab in calendarOpsTabSpecs)
      if (ref.canAnyAction(tab.viewCodes)) tab,
  ];
}

int calendarOpsTabIndexFor(
  List<CalendarOpsTabSpec> visible,
  int originalIndex,
) {
  if (visible.isEmpty) return 0;
  final clamped = originalIndex.clamp(0, calendarOpsTabSpecs.length - 1);
  final id = calendarOpsTabSpecs[clamped].id;
  final i = visible.indexWhere((t) => t.id == id);
  return i < 0 ? 0 : i;
}
