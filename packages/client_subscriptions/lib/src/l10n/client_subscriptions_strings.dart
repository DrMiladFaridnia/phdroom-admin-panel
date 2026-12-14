class ClientSubscriptionsStrings {
  static const plansTitle = 'پلن‌های مراجع';
  static const subscribersTitle = 'مشترکین';
  static const corporateTitle = 'سازمان‌ها';
  static const newPlan = 'پلن جدید';
  static const sellSubscription = 'فروش به مراجع';
  static const emptyPlansTitle = 'پلنی ثبت نشده';
  static const emptyPlansSubtitle = 'با «پلن جدید» اولین پلن مراجع را بسازید';
  static const emptySubscribersTitle = 'اشتراکی یافت نشد';
  static const emptySubscribersSubtitle = 'با «فروش به مراجع» اولین اشتراک را ثبت کنید';
  static const noAccessTitle = 'دسترسی ندارید';
  static const noViewSubtitle = 'مجوز مشاهده پلن‌های مراجع فعال نیست';
  static const noCorporateSubtitle = 'مجوز مدیریت قرارداد سازمانی فعال نیست';
  static const operateText = 'تمدید، فریز، رفع فریز، تمدید دستی و تغییر پلن';

  static const planTypes = <(String, String)>[
    ('individual', 'عادی'),
    ('family', 'خانواده'),
    ('corporate', 'سازمانی'),
  ];

  static const planTypeHints = <(String, String)>[
    ('individual', 'یک مراجع، یک اشتراک'),
    ('family', 'چند نفر از یک اشتراک استفاده می‌کنند'),
    ('corporate', 'فروش با کد قرارداد سازمان'),
  ];

  static const planStatuses = <(String, String)>[
    ('draft', 'پیش‌نویس'),
    ('active', 'فعال'),
    ('archived', 'بایگانی'),
  ];

  static const visibilities = <(String, String)>[
    ('public_app', 'اپ مراجع'),
    ('reception_only', 'فقط پذیرش'),
    ('corporate_code', 'فقط با کد سازمانی'),
  ];

  static const benefitKinds = <(String, String)>[
    ('session', 'جلسه'),
    ('workshop_seat', 'کارگاه'),
    ('assessment', 'ارزیابی'),
  ];

  static const benefitModes = <(String, String)>[
    ('in_person', 'حضوری'),
    ('online', 'آنلاین'),
    ('both', 'هر دو'),
  ];

  static const benefitPeriods = <(String, String)>[
    ('whole_term', 'کل دوره'),
    ('per_month', 'در ماه'),
    ('per_week', 'در هفته'),
  ];

  static const subscriptionStatuses = <(String, String)>[
    ('pending_payment', 'در انتظار پرداخت'),
    ('trial', 'آزمایشی'),
    ('active', 'فعال'),
    ('frozen', 'فریز'),
    ('grace', 'مهلت'),
    ('suspended', 'معلق'),
    ('expired', 'منقضی'),
    ('canceled', 'لغو شده'),
  ];

  static const ledgerKinds = <(String, String)>[
    ('grant', 'اعطا'),
    ('consume', 'مصرف'),
    ('return', 'بازگشت'),
    ('expire', 'انقضا'),
    ('carry_over', 'انتقال دوره'),
  ];

  static String _label(List<(String, String)> rows, String code) {
    for (final row in rows) {
      if (row.$1 == code) return row.$2;
    }
    return code.isEmpty ? '—' : code;
  }

  static String planTypeLabel(String code) => _label(planTypes, code);
  static String planTypeHint(String code) => _label(planTypeHints, code);
  static String planStatusLabel(String code) => _label(planStatuses, code);
  static String visibilityLabel(String code) => _label(visibilities, code);
  static String benefitKindLabel(String code) => _label(benefitKinds, code);
  static String benefitModeLabel(String code) => _label(benefitModes, code);
  static String benefitPeriodLabel(String code) => _label(benefitPeriods, code);
  static String subscriptionStatusLabel(String code) =>
      _label(subscriptionStatuses, code);
  static String ledgerKindLabel(String code) => _label(ledgerKinds, code);
}
