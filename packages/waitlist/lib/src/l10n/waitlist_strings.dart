class WaitlistStrings {
  static const centerQueueTitle = 'صف انتظار مرکز';
  static const myQueueTitle = 'صف من';
  static const emptyTitle = 'ردیفی در صف نیست';
  static const emptySubtitle = 'هنوز کسی در صف این مرکز ثبت نشده است';
  static const join = 'افزودن به لیست انتظار';
  static const leave = 'خروج از صف';
  static const acceptOffer = 'تبدیل به نوبت';
  static const convertToBooking = 'تبدیل به نوبت';
  static const followUpNoteHint = 'یادداشت تماس پیگیری…';
  static const followUpNoteSaved = 'یادداشت پیگیری ذخیره شد';
  static const candidatesAfterCancel = 'نامزدهای جایگزین پس از لغو';
  static const statusWaiting = 'در انتظار';
  static const statusOffered = 'پیشنهاد شده';
  static const statusBooked = 'رزرو شده';
  static const statusExpired = 'منقضی';
  static const statusCancelled = 'لغو شده';
  static const priorityNormal = 'عادی';
  static const priorityMedium = 'متوسط';
  static const priorityHigh = 'بالا';

  static String statusLabel(String status) {
    switch (status) {
      case 'waiting':
        return statusWaiting;
      case 'offered':
        return statusOffered;
      case 'booked':
        return statusBooked;
      case 'expired':
        return statusExpired;
      case 'cancelled':
        return statusCancelled;
      default:
        return status;
    }
  }

  static String priorityLabel(int priority) {
    if (priority >= 5) return priorityHigh;
    if (priority >= 1) return priorityMedium;
    return priorityNormal;
  }
}
