class AiGatewayStrings {
  static const configTitle = 'پیکربندی هوش مصنوعی';
  static const logsTitle = 'تاریخچه تماس‌ها';
  static const draftsTitle = 'صف تأیید پیش‌نویس';
  static const notConfigured =
      'پیکربندی ارائه‌دهنده موجود نیست. منتظر اطلاعات کاربر.';
  static const saveConfig = 'ذخیره تنظیمات';
  static const approve = 'تأیید انسانی';
  static const emptyLogs = 'لاگی ثبت نشده است';
  static const emptyDrafts = 'پیش‌نویسی در صف نیست';
  static const credentialsRefHint = 'مسیر فایل اعتبار (نه خود کلید)';
  static const waitingForOperator = 'منتظر اطلاعات کاربر';
  static const draftLabel = 'پیش‌نویس';
  static const smartDraftAction = 'پیش‌نویس هوشمند';
  static const draftWorking = 'در حال تولید پیش‌نویس…';
  static const draftNotSaved =
      'این متن فقط پیش‌نویس است و بدون تأیید ذخیره نمی‌شود.';
  static const bookingSuggestionHint = 'پیشنهاد بازه/ظرفیت (بدون رزرو خودکار)';
  static const sessionNoteDraftHint = 'پیش‌نویس یادداشت جلسه';
  static const reportNarrativeHint = 'پیش‌نویس متن تجمیعی گزارش';
  static const portalAssistantHint = 'پاسخ پیش‌نویس دستیار پرتال (منتشر نمی‌شود)';
  static const letterDraftHint = 'پیش‌نویس متن نامه (بدون اعمال خودکار)';
  static const apply = 'اعمال پس از تأیید';

  static String statusLabel(String status) {
    switch (status) {
      case 'ok':
        return 'موفق';
      case 'error':
        return 'خطا';
      case 'blocked':
        return 'مسدود';
      default:
        return 'نامشخص';
    }
  }

  static String targetTypeFa(String t) {
    switch (t) {
      case 'report':
      case 'report_narrative':
        return 'روایت گزارش';
      case 'session_note':
      case 'session_note_draft':
        return 'یادداشت جلسه';
      case 'booking':
      case 'booking_suggestion':
        return 'پیشنهاد نوبت';
      case 'portal_assistant':
        return 'دستیار پرتال';
      case 'letter_draft':
        return 'متن نامه';
      case 'message':
        return 'پیام';
      case 'clinical_case':
        return 'پرونده بالینی';
      case 'care_plan':
        return 'برنامه مراقبت';
      default:
        return 'سایر';
    }
  }

  static String templateFa(String code) {
    switch (code) {
      case 'case_summary':
        return 'خلاصه پرونده';
      case 'session_note_draft':
        return 'یادداشت جلسه';
      case 'report_narrative':
        return 'روایت گزارش';
      case 'booking_suggestion':
        return 'پیشنهاد نوبت';
      case 'portal_assistant':
        return 'دستیار پرتال';
      case 'letter_draft':
        return 'متن نامه';
      default:
        return code.trim().isEmpty ? '—' : 'الگو';
    }
  }
}
