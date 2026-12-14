class IntegrationsStrings {
  static const linksTitle = 'وضعیت پیوند جانا';
  static const emptyTitle = 'پیوندی ثبت نشده';
  static const emptySubtitle = 'هنوز مشتری این مرکز به جانا متصل نشده است';
  static const statusActive = 'فعال';
  static const statusPending = 'در انتظار';
  static const statusRevoked = 'لغو شده';
  static const connect = 'اتصال به جانا';
  static const revoke = 'قطع اتصال';
  static const consentRequired = 'رضایت اشتراک داده لازم است';

  static String statusLabel(String status) {
    switch (status) {
      case 'active':
        return statusActive;
      case 'pending':
        return statusPending;
      case 'revoked':
        return statusRevoked;
      default:
        return status;
    }
  }
}
