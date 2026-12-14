class AuditTrailStrings {
  static const dataAccessTitle = 'لاگ دسترسی به داده';
  static const securityEventsTitle = 'رویدادهای امنیتی';
  static const emptyDataAccess = 'لاگ دسترسی‌ای ثبت نشده است';
  static const emptySecurity = 'رویداد امنیتی ثبت نشده است';
  static const emptySubtitle = 'در بازه و فیلتر انتخاب‌شده موردی نیست';
  static const handle = 'ثبت رسیدگی';
  static const handled = 'رسیدگی‌شده';
  static const pending = 'در انتظار رسیدگی';
  static const noPermission = 'مجوز مشاهده این بخش را ندارید.';
  static const loadError = 'خطا در دریافت اطلاعات ممیزی';
  static const handleSuccess = 'رسیدگی ثبت شد';
  static const handleError = 'ثبت رسیدگی ناموفق بود';

  static String actorFa(String v) {
    switch (v) {
      case 'staff':
        return 'کارکنان';
      case 'customer':
        return 'مراجع';
      case 'system':
        return 'سامانه';
      default:
        return v.isEmpty ? '—' : v;
    }
  }

  static String accessFa(String v) {
    switch (v) {
      case 'view':
        return 'مشاهده';
      case 'export':
        return 'خروجی';
      case 'download':
        return 'دانلود';
      case 'print':
        return 'چاپ';
      default:
        return v.isEmpty ? '—' : v;
    }
  }

  static String dataClassFa(String v) {
    switch (v) {
      case 'admin':
        return 'اداری';
      case 'clinical':
        return 'بالینی';
      case 'sensitive':
        return 'حساس';
      case 'pii':
        return 'هویتی';
      case 'billing':
        return 'مالی';
      default:
        return v.isEmpty ? '—' : v;
    }
  }

  static String severityFa(String v) {
    switch (v) {
      case 'low':
        return 'کم';
      case 'medium':
        return 'متوسط';
      case 'high':
        return 'بالا';
      default:
        return v.isEmpty ? '—' : v;
    }
  }

  static String eventTypeFa(String v) {
    switch (v) {
      case 'auth_failure':
        return 'خطای احراز هویت';
      case 'permission_denied':
        return 'دسترسی رد شد';
      case 'crisis_alert':
        return 'هشدار بحران';
      case 'suspicious_access':
        return 'دسترسی مشکوک';
      case 'rate_limit':
        return 'محدودیت نرخ';
      case 'policy_violation':
        return 'نقض سیاست';
      default:
        if (v.isEmpty) return '—';
        return v.replaceAll('_', ' ');
    }
  }

  static String entityTypeFa(String v) {
    switch (v) {
      case 'ClientProfile':
      case 'client':
        return 'مراجع';
      case 'ProviderProfile':
      case 'provider':
        return 'متخصص';
      case 'ClinicalCase':
      case 'clinical_case':
        return 'پرونده بالینی';
      case 'ReportRun':
      case 'report':
        return 'گزارش';
      case 'Invoice':
        return 'فاکتور';
      default:
        return v.isEmpty ? 'موجودیت' : v;
    }
  }

  /// خلاصهٔ خوانا از جزئیات رویداد — بدون JSON خام.
  static String detailsSummary(Map<String, dynamic> details) {
    if (details.isEmpty) return 'بدون جزئیات اضافی';
    final parts = <String>[];
    void add(String key, String label) {
      final v = details[key];
      if (v == null) return;
      final s = v.toString().trim();
      if (s.isEmpty || s == 'null') return;
      // از نمایش شناسه‌های صرفاً عددی خودداری می‌کنیم.
      if (RegExp(r'^\d+$').hasMatch(s) &&
          (key.endsWith('_id') || key == 'id' || key == 'pk')) {
        return;
      }
      parts.add('$label: $s');
    }

    add('message', 'پیام');
    add('reason', 'علت');
    add('path', 'مسیر');
    add('action', 'اکشن');
    add('module', 'ماژول');
    add('ip', 'نشانی');
    if (parts.isEmpty) {
      final first = details.entries
          .where((e) => e.value != null && e.value.toString().trim().isNotEmpty)
          .where((e) => !RegExp(r'^\d+$').hasMatch(e.value.toString().trim()))
          .take(2)
          .map((e) => e.value.toString())
          .toList();
      if (first.isEmpty) return 'جزئیات سیستمی';
      return first.join(' · ');
    }
    return parts.take(3).join(' · ');
  }
}
