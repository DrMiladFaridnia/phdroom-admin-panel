// lib/app/core/utils/media_url.dart
//
// ساخت URL کامل فایل‌های رسانه سرور.
// serializerهای DRF معمولاً مسیر نسبی "/media/..." برمی‌گردانند؛
// این helper آن را به دامنه سرور می‌چسباند و URLهای کامل را دست‌نخورده
// رد می‌کند.

import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';

class MediaUrl {
  MediaUrl._();

  /// دامنه سرور (برای resolve مسیرهای نسبی در HTML Contract)
  static String get base => AppConfig.apiBaseUrl;

  /// تبدیل مسیر نسبی رسانه (مثل "/media/blog/covers/x.jpg") به URL کامل.
  /// - null/خالی → null
  /// - شروع‌شده با http(s) → همان ورودی
  /// - شروع‌شده با "/" → "$apiBaseUrl$path"
  /// - غیر از آن → "$apiBaseUrl/$path"
  static String? resolve(String? path) {
    if (path == null) return null;
    var p = path.trim();
    if (p.isEmpty) return null;
    // URL مطلقِ هاست داخلی (مثلاً 127.0.0.1) را به مسیر /media/ برگردان
    // تا با دامنهٔ واقعی API باز شود.
    final mediaAt = p.indexOf('/media/');
    if (mediaAt > 0 &&
        (p.startsWith('http://') || p.startsWith('https://'))) {
      p = p.substring(mediaAt);
    }
    if (p.startsWith('http://') || p.startsWith('https://')) return p;
    // /media روی ریشهٔ هاست است، نه زیر /api/v1.
    var base = AppConfig.apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
    if (p.startsWith('/media/') || p.startsWith('media/')) {
      base = base.replaceFirst(RegExp(r'/api(?:/v\d+)?$'), '');
    }
    if (p.startsWith('/')) return '$base$p';
    return '$base/$p';
  }
}
