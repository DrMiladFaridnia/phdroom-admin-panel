import 'package:smart_admin_app/shared/_host/app/core/utils/web_brand_chrome_stub.dart'
    if (dart.library.html) 'web_brand_chrome_web.dart' as impl;

const _phdRoomAdminHost = 'admin.phdroom.ir';
const _phdRoomAdminTitle = 'PhDRoom';

/// Keeps the dedicated PhDRoom admin tab independent from tenant branding.
String resolveBrowserTabTitle({
  required String host,
  required String brandName,
}) {
  final normalizedHost =
      host.trim().toLowerCase().replaceFirst(RegExp(r'\.$'), '');
  if (normalizedHost == _phdRoomAdminHost) return _phdRoomAdminTitle;
  final normalizedBrand = brandName.trim();
  return normalizedBrand.isEmpty ? 'PhdRoom' : normalizedBrand;
}

/// عنوان تب و فاویکون وب را تنظیم می‌کند (روی موبایل/دسکتاپ بی‌اثر).
void applyWebBrandChrome({required String title, String? faviconUrl}) {
  impl.applyWebBrandChrome(title: title, faviconUrl: faviconUrl);
}

void resetWebBrandChrome() {
  impl.resetWebBrandChrome();
}
