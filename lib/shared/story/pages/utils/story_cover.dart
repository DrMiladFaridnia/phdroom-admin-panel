// کاور پیش‌فرض برای استوری‌های متنی (بدون تصویر).

import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';

class StoryCover {
  StoryCover._();

  static const fallbackPath = '/media/app_assets/stories/text_story_cover.jpg';

  /// اگر کاور خالی باشد، تصویر پیش‌فرض استیج/پروداکشن برمی‌گردد.
  static String resolve(String? coverUrl) {
    final resolved = MediaUrl.resolve(coverUrl);
    if (resolved != null && resolved.trim().isNotEmpty) return resolved;
    return MediaUrl.resolve(fallbackPath) ?? fallbackPath;
  }
}
