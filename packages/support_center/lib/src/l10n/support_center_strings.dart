abstract final class SupportCenterStrings {
  static const String moduleTitle = "پشتیبانی مرکز";
  static const String inboxTitle = "صندوق تیکت مرکز";
  static const String detailTitle = "جزئیات تیکت";

  static const String emptyTickets = "تیکتی در صف مرکز نیست.";
  static const String emptyMessages = "پیامی ثبت نشده است.";
  static const String selectCenterFirst = "ابتدا مرکز جاری را انتخاب کنید.";
  static const String noPermission = "مجوز مدیریت صف تیکت مرکز را ندارید.";

  static const String createTicket = "+ تیکت جدید";
  static const String sendReply = "ارسال پاسخ";
  static const String refresh = "بروزرسانی";
  static const String subjectLabel = "عنوان";
  static const String descriptionLabel = "شرح";
  static const String queueLabel = "صف";
  static const String statusLabel = "وضعیت";
  static const String categoryLabel = "دسته";
  static const String replyLabel = "پاسخ";
  static const String internalNote = "یادداشت داخلی";

  static String queueLabelOf(String queue) {
    switch (queue) {
      case "general":
        return "عمومی";
      case "billing":
        return "مالی";
      case "technical":
        return "فنی";
      case "clinical_admin":
        return "اداری بالینی";
      default:
        return queue;
    }
  }

  static String statusLabelOf(String status) {
    switch (status) {
      case "open":
        return "باز";
      case "pending":
        return "در انتظار";
      case "resolved":
        return "حل‌شده";
      case "closed":
        return "بسته";
      default:
        return status;
    }
  }
}
