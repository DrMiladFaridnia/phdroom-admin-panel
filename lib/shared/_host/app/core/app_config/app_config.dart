abstract class AppConfig {
  static const appName = 'بهارنکو پلاس';
  static const appIcon = 'assets/app_icons/bahar_neko_plus_launcher.png';
  static const organizationName = 'پدیده فناوران هوش و داده';

  /// هویت دامنهٔ سراسری (center=-1, region=0): نام و لوگوی «موسسه بهار نکو».
  static const globalInstituteName = 'موسسه بهار نکو';
  static const globalInstituteLogo = 'assets/app_icons/bahar_neko.jpg';
  static const globalInstituteMark = 'assets/app_icons/bahar_neko_mark.jpg';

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
