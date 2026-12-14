class CenterPlansStrings {
  static const plansTitle = 'پلن‌های نرم‌افزاری مرکز';
  static const currentSubscriptionTitle = 'اشتراک مرکز جاری';
  static const emptyPlansTitle = 'پلنی ثبت نشده';
  static const emptyPlansSubtitle = 'هنوز پلن نرم‌افزاری برای این دامنه تعریف نشده است';
  static const emptySubscriptionTitle = 'اشتراک فعالی نیست';
  static const emptySubscriptionSubtitle =
      'این مرکز اشتراک نرم‌افزاری فعال ندارد';
  static const createPlan = 'ایجاد پلن';
  static const assignSubscription = 'ثبت اشتراک';
  static const statusActive = 'فعال';
  static const statusInactive = 'غیرفعال';
  static const statusTrial = 'آزمایشی';
  static const statusExpired = 'منقضی';
  static const statusCancelled = 'لغو شده';
  static const statusSuspended = 'معلق';

  static String planStatusLabel(String status) {
    switch (status) {
      case 'active':
        return statusActive;
      case 'inactive':
        return statusInactive;
      default:
        return status;
    }
  }

  static String subscriptionStatusLabel(String status) {
    switch (status) {
      case 'active':
        return statusActive;
      case 'trial':
        return statusTrial;
      case 'expired':
        return statusExpired;
      case 'cancelled':
        return statusCancelled;
      case 'suspended':
        return statusSuspended;
      default:
        return status;
    }
  }
}
