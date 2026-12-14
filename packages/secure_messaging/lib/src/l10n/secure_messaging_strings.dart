abstract final class SecureMessagingStrings {
  static const String moduleTitle = "پیام‌رسانی امن";
  static const String inboxTitle = "صندوق گفتگو";
  static const String threadTitle = "رشته پیام";
  static const String attachTitle = "ارسال پیوست";

  static const String emptyThreads = "هنوز گفتگویی ثبت نشده است.";
  static const String emptyMessages = "پیامی در این گفتگو نیست.";
  static const String selectCenterFirst = "ابتدا مرکز جاری را انتخاب کنید.";
  static const String noPermission = "مجوز پیام‌رسانی ندارید.";

  static const String newThread = "گفتگوی جدید";
  static const String sendMessage = "ارسال";
  static const String attachFile = "پیوست فایل";
  static const String refresh = "بروزرسانی";
  static const String subjectHint = "موضوع (اختیاری)";
  static const String messageHint = "متن پیام";
  static const String caseIdHint = "پرونده";

  static String threadStatusLabel(String status) {
    switch (status) {
      case "closed":
        return "بسته";
      case "open":
      default:
        return "باز";
    }
  }
}
