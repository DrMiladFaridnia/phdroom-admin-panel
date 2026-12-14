import 'package:smart_admin_app/app/core/utils/strip_site_access_url_stub.dart'
    if (dart.library.html) 'strip_site_access_url_web.dart' as impl;

/// توکن handoff را از نوار آدرس پاک می‌کند (روی موبایل/دسکتاپ بی‌اثر).
void stripSiteAccessFromUrl() => impl.stripSiteAccessFromUrl();
