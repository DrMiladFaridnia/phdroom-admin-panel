abstract class AppConfig {
  static const appName = 'PhdRoom';
  static const appIcon = 'assets/app_icons/phdroom_mark.png';
  static const organizationName = 'PhdRoom';

  /// هویت دامنهٔ سراسری سازمان PhdRoom (center=-1, region=0).
  static const globalInstituteName = 'PhdRoom';
  static const globalInstituteLogo = 'assets/app_icons/phdroom_logo.png';
  static const globalInstituteMark = 'assets/app_icons/phdroom_mark.png';

  /// کد لایسنس تمپلیت قدیمی — فقط با --dart-define تزریق شود؛ در باینری پیش‌فرض خالی است.
  static const purchaseCode = String.fromEnvironment(
    'PURCHASE_CODE',
    defaultValue: '',
  );

  /// آدرس API بک‌اند.
  ///
  /// پیش‌فرض محلی = Django روی 8000. سرور عملیاتی / LAN:
  /// `--dart-define=API_BASE_URL=http://192.168.1.203:8095`
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  /// پایهٔ تصاویر/اَسِت‌های سنگین — همیشه از سرور (نه داخل APK).
  ///
  /// جدا از [apiBaseUrl] است تا حتی اگر API را به LAN بدهید، تصاویر همچنان
  /// از سرور عملیاتی لود شوند و حجم اپ بالا نرود.
  ///
  /// override:
  /// `--dart-define=SERVER_ASSET_BASE=http://95.38.160.30/media/app_assets`
  static const serverAssetBase = String.fromEnvironment(
    'SERVER_ASSET_BASE',
    defaultValue: 'http://95.38.160.30/media/app_assets',
  );

  /// پایهٔ سایت HTML عمومی برای لینک اشتراک‌گذاری.
  /// همیشه دامنهٔ عمومی — نه IP سرور.
  /// `--dart-define=PUBLIC_SITE_BASE=https://jana.center`
  static const publicSiteBase = String.fromEnvironment(
    'PUBLIC_SITE_BASE',
    defaultValue: 'https://jana.center',
  );
}
