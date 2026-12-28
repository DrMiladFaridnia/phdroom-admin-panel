import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;
import 'package:access_actions/access_actions.dart';
import 'package:scheduling/scheduling.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/course_planning_tab.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/institute_instructor_hours_tab.dart';

/// Academic workspace reuses the current CourseOffering/CourseMeeting services.
class AcademicSessionsWorkspace extends ConsumerWidget {
  const AcademicSessionsWorkspace({super.key, this.courseId});
  final int? courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = p.Provider.of<CenterProvider>(context);
    if (active.centerId <= 0 && active.regionId <= 0) {
      return const Center(child: Text('ابتدا مؤسسه یا مرکز آموزشی را انتخاب کنید.'));
    }
    if (!ref.canAnyAction([CoursePlanningActions.view, CoursePlanningActions.manage,
        CoursePlanningActions.suggest])) {
      return const Center(child: Text('مجوز برنامه‌ریزی درسی را ندارید'));
    }
    final sessions = CoursePlanningTab(
      key: ValueKey((active.centerId, active.regionId, courseId)),
      courseId: courseId,
      dedicated: true,
    );
    final showHours = active.centerId == -1 && active.regionId > 0 &&
        ref.canAnyAction([SchedulingActions.view, SchedulingActions.manage]);
    if (!showHours) return sessions;
    return DefaultTabController(
      key: ValueKey((active.centerId, active.regionId)),
      length: 2,
      child: Column(children: [
        const TabBar(tabs: [
          Tab(icon: Icon(Icons.school_outlined), text: 'کلاس‌ها و جلسات'),
          Tab(icon: Icon(Icons.schedule_outlined), text: 'ساعت کاری مدرس‌ها'),
        ]),
        Expanded(child: TabBarView(children: [
          sessions,
          InstituteInstructorHoursTab(key: ValueKey(active.regionId), regionId: active.regionId),
        ])),
      ]),
    );
  }
}
