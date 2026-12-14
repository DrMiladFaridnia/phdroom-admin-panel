class ReferralsStrings {
  static const trackTitle = 'ثبت و پیگیری ارجاع';
  static const inboxTitle = 'کارتابل ارجاع ورودی';
  static const emptyTitle = 'ارجاعی نیست';
  static const emptySubtitle = 'هنوز ارجاعی در این مرکز ثبت نشده است';
  static const send = 'ارسال';
  static const accept = 'پذیرش';
  static const reject = 'رد';
  static const create = 'ثبت ارجاع';
  static const recordOutcome = 'ثبت نتیجه';
  static const incoming = 'ورودی';
  static const outgoing = 'خروجی';
  static const statusDraft = 'پیش‌نویس';
  static const statusSent = 'ارسال‌شده';
  static const statusAccepted = 'پذیرفته';
  static const statusRejected = 'ردشده';
  static const statusCancelled = 'لغوشده';
  static const statusCompleted = 'نتیجه‌شده';

  static String statusLabel(String status) {
    switch (status) {
      case 'draft':
        return statusDraft;
      case 'sent':
        return statusSent;
      case 'accepted':
        return statusAccepted;
      case 'rejected':
        return statusRejected;
      case 'cancelled':
        return statusCancelled;
      case 'completed':
        return statusCompleted;
      default:
        return status;
    }
  }
}
