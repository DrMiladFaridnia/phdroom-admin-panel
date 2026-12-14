class GroupEventsStrings {
  static const listTitle = "کارگاه‌ها و جلسات گروهی";
  static const detailTitle = "جزئیات کارگاه";
  static const registerTitle = "ثبت‌نام";
  static const attendanceTitle = "حضور گروهی";
  static const createTitle = "ایجاد کارگاه / رویداد";
  static const participantsTitle = "مدیریت شرکت‌کنندگان";
  static const emptyList = "رویدادی ثبت نشده است";
  static const capacityFull = "ظرفیت تکمیل است";
  static const onlineNotConfigured = "پیکربندی جلسه آنلاین موجود نیست";
  static const reserved = "رزرو";
  static const paid = "پرداخت‌شده";
  static const cancelled = "لغوشده";
  static const present = "حاضر";
  static const absent = "غایب";
  static const unknownAttendance = "نامشخص";
  static const published = "منتشرشده";
  static const draft = "پیش‌نویس";

  static String statusLabel(String status) {
    switch (status) {
      case "reserved":
        return reserved;
      case "paid":
        return paid;
      case "cancelled":
        return cancelled;
      default:
        return status;
    }
  }

  static String attendanceLabel(String value) {
    switch (value) {
      case "present":
        return present;
      case "absent":
        return absent;
      case "":
        return unknownAttendance;
      default:
        return value;
    }
  }

  static String modeLabel(String mode) {
    switch (mode) {
      case "online":
        return "آنلاین";
      case "hybrid":
        return "ترکیبی";
      case "in_person":
      default:
        return "حضوری";
    }
  }
}
