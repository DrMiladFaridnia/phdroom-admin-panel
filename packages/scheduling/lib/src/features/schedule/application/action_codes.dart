abstract class SchedulingActions {
  static const view = 'scheduling.view';
  static const manage = 'scheduling.manage';
  static const planRun = 'scheduling.plan.run';
  static const planPublish = 'scheduling.plan.publish';
  static const planSuggest = 'scheduling.plan.suggest';
}

/// GW3-06 · L-06 / O-12 — برگ برنامه‌ریزی درسی روی /calendar-scheduling
abstract class CoursePlanningActions {
  static const view = 'course_planning.view';
  static const manage = 'course_planning.manage';
  static const suggest = 'course_planning.suggest';
}
