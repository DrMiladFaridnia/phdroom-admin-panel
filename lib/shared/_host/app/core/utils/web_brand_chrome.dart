import 'package:smart_admin_app/shared/_host/app/core/utils/web_brand_chrome_stub.dart'
    if (dart.library.html) 'web_brand_chrome_web.dart' as impl;

/// عنوان تب و فاویکون وب را تنظیم می‌کند (روی موبایل/دسکتاپ بی‌اثر).
void applyWebBrandChrome({required String title, String? faviconUrl}) {
  impl.applyWebBrandChrome(title: title, faviconUrl: faviconUrl);
}

void resetWebBrandChrome() {
  impl.resetWebBrandChrome();
}
