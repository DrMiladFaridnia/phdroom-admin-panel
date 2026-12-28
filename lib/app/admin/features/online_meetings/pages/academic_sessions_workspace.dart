import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;
import 'package:access_actions/access_actions.dart';
import 'package:scheduling/scheduling.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/course_planning_tab.dart';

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
    return CoursePlanningTab(
      key: ValueKey((active.centerId, active.regionId, courseId)),
      courseId: courseId,
      dedicated: true,
    );
  }
}
