abstract final class CarePlansStrings {
  static const String moduleTitle = "برنامه مشاوره و تکالیف";
  static const String planEditorTitle = "ویرایش برنامه مشاوره";
  static const String therapistHomeworkTitle = "فهرست تکالیف درمانگر";
  static const String myHomeworkTitle = "تکالیف من";

  static const String emptyPlans = "هنوز برنامه‌ای ثبت نشده است.";
  static const String emptyGoals = "هدفی ثبت نشده است.";
  static const String emptyHomework = "تکلیفی ثبت نشده است.";
  static const String selectCenterFirst = "ابتدا مرکز جاری را انتخاب کنید.";

  static const String createPlan = "ایجاد برنامه";
  static const String editPlan = "ویرایش برنامه";
  static const String closePlan = "بستن برنامه";
  static const String goalProgress = "ثبت پیشرفت هدف";
  static const String scheduleSessions = "چیدن جلسات";
  static const String addGoal = "افزودن هدف";
  static const String addHomework = "افزودن تکلیف";
  static const String markDone = "ثبت انجام تکلیف";
  static const String doneBadge = "انجام‌شده";
  static const String assignedBadge = "تعیین‌شده";
  static const String visibleToClient = "قابل مشاهده برای مراجع";
  static const String clinicalPrivate = "محرمانه بالینی";
  static const String goalsSection = "اهداف برنامه";
  static const String homeworkSection = "تکالیف";
  static const String refresh = "بروزرسانی";
  static const String save = "ذخیره";

  static const String fieldTitle = "عنوان برنامه";
  static const String fieldGoals = "اهداف";
  static const String fieldTechniques = "تکنیک‌ها";
  static const String fieldPlannedSessions = "تعداد جلسات برنامه‌ریزی‌شده";
  static const String fieldFrequency = "تناوب";
  static const String fieldStartDate = "تاریخ شروع";
  static const String fieldReviewDate = "تاریخ بازبینی";
  static const String fieldCounselor = "مشاور";
  static const String fieldService = "خدمت";
  static const String fieldProgress = "پیشرفت جلسات";

  static String planStatusLabel(String status) {
    switch (status) {
      case "draft":
        return "پیش‌نویس";
      case "active":
        return "فعال";
      case "paused":
        return "متوقف";
      case "completed":
        return "تکمیل‌شده";
      case "archived":
        return "بایگانی‌شده";
      default:
        return status;
    }
  }

  static String homeworkStatusLabel(String status) {
    switch (status) {
      case "done":
        return doneBadge;
      case "assigned":
      default:
        return assignedBadge;
    }
  }

  static String planningRequestStatusLabel(String status) {
    switch (status) {
      case "open":
        return "در انتظار برنامه‌ریزی";
      case "fulfilled":
        return "برنامه‌ریزی شد";
      case "cancelled":
        return "لغو شده";
      case "":
        return "بدون درخواست";
      default:
        return status;
    }
  }

  static String frequencyLabel(String raw) {
    switch (raw) {
      case "weekly":
        return "هفتگی";
      case "biweekly":
        return "دوهفته‌ای";
      case "monthly":
        return "ماهانه";
      default:
        return raw.isEmpty ? "—" : raw;
    }
  }
}
