import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';

/// جایگزین `AssetSource`: صداها داخل APK/وب نیستند و از سرور
/// (`${SERVER_ASSET_BASE}/sounds/...`) می‌آیند.
///
/// روی موبایل بار اول دانلود و در کش دیسک نگه داشته می‌شود تا پخش‌های بعدی
/// بدون تأخیر و آفلاین باشند؛ روی وب مستقیم `UrlSource`.
class SmartAudio {
  SmartAudio._();

  /// [path] همان مسیر قبلی AssetSource است، مثل `sounds/games/slot/win.wav`.
  static String toUrl(String path) {
    final rel = path.startsWith('assets/') ? path.substring(7) : path;
    final base = AppConfig.serverAssetBase.endsWith('/')
        ? AppConfig.serverAssetBase
            .substring(0, AppConfig.serverAssetBase.length - 1)
        : AppConfig.serverAssetBase;
    return '$base/$rel';
  }

  static Future<Source> source(String path) async {
    final url = toUrl(path);
    if (kIsWeb) return UrlSource(url);
    try {
      final file = await DefaultCacheManager().getSingleFile(url);
      return DeviceFileSource(file.path);
    } catch (_) {
      return UrlSource(url);
    }
  }

  /// پیش‌دانلود (گرم‌کردن کش) بدون پخش.
  static Future<void> warm(Iterable<String> paths) async {
    if (kIsWeb) return;
    for (final p in paths) {
      try {
        await DefaultCacheManager().getSingleFile(toUrl(p));
      } catch (_) {}
    }
  }
}
