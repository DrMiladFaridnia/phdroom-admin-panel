class ServiceSessionsStrings {
  static const todayTitle = "میزکار جلسه امروز";
  static const detailTitle = "جزئیات و مستندسازی جلسه";
  static const lockTitle = "قفل جلسه";
  static const attendanceSaved = "حضور ثبت شد";
  static const noteSaved = "یادداشت جلسه ثبت شد";
  static const sessionLocked = "جلسه قفل شد";
  static const lockedLabel = "قفل‌شده";

  static const statusScheduled = "زمان‌بندی‌شده";
  static const statusInProgress = "در جریان";
  static const statusDocumented = "تکمیل‌شده";
  static const statusLocked = "قفل‌شده";
  static const statusCancelled = "لغوشده";

  static String statusLabel(String status) {
    switch (status) {
      case "scheduled":
        return statusScheduled;
      case "in_progress":
        return statusInProgress;
      case "documented":
      case "completed":
        return statusDocumented;
      case "locked":
        return statusLocked;
      case "cancelled":
        return statusCancelled;
      case "no_show":
        return "عدم حضور";
      case "confirmed":
        return "تأییدشده";
      case "held":
        return "رزرو موقت";
      case "pending_payment":
        return "در انتظار پرداخت";
      case "rescheduled":
        return "جابه‌جاشده";
      case "expired":
        return "منقضی";
      default:
        return status;
    }
  }

  static String modeLabel(String mode) {
    switch (mode) {
      case "in_person":
        return "حضوری";
      case "online":
        return "آنلاین";
      case "phone":
        return "تلفنی";
      default:
        return mode;
    }
  }

  static String attendanceLabel(String attendance) {
    switch (attendance) {
      case "present":
        return "حاضر";
      case "absent":
        return "غایب";
      case "late":
        return "تأخیر";
      case "partial":
        return "ناقص";
      default:
        return "نامشخص";
    }
  }
}
