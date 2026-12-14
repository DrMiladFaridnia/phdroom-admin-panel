class OnlineMeetingsStrings {
  static const joinTitle = "جلسات آنلاین";
  static const waitingTitle = "اتاق انتظار متخصص";
  static const statusTitle = "وضعیت جلسه آنلاین";
  static const notConfigured =
      "پیکربندی جلسه آنلاین موجود نیست. منتظر اطلاعات سرور.";
  static const createRoom = "ایجاد اتاق";
  static const issueToken = "دریافت لینک/توکن ورود";
  static const viewStatus = "مشاهده وضعیت";
  static const approve = "تأیید ورود";
  static const deny = "رد ورود";
  static const emptyWaiting = "کسی در اتاق انتظار نیست";
  static const emptySessions = "جلسه‌ آنلاین فعالی نیست";
  static const roomCreated = "اتاق ایجاد شد";
  static const tokenIssued = "لینک ورود آماده است";

  static String statusLabel(String status) {
    switch (status) {
      case "waiting":
        return "اتاق انتظار";
      case "live":
        return "زنده";
      case "ended":
        return "پایان‌یافته";
      default:
        return status;
    }
  }

  static String roleLabel(String role) {
    switch (role) {
      case "specialist":
        return "متخصص";
      case "client":
        return "مراجع";
      case "observer":
        return "ناظر";
      default:
        return role;
    }
  }

  static String waitingLabel(String status) {
    switch (status) {
      case "pending":
        return "در انتظار";
      case "approved":
        return "تأییدشده";
      case "denied":
        return "ردشده";
      default:
        return status;
    }
  }
}
