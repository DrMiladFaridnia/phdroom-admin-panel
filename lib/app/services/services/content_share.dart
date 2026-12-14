// lib/app/services/services/content_share.dart
//
// اشتراک‌گذاری محتوا (خبر / دوره) با شیت سیستمی اپ‌ها.
// لینک + تیتر؛ در صورت امکان عکس هم ضمیمه می‌شود.

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';

abstract final class ContentShare {
  /// دامنهٔ عمومی اشتراک — همیشه jana.center؛ هیچ‌وقت IP سرور/LAN.
  static const publicShareOrigin = 'https://jana.center';

  static String get siteBase => publicShareOrigin;

  static String get _siteBase => siteBase;

  /// لینک عمومی خبر روی سایت HTML: `/news/<id>`
  static String newsUrl(int postId) => '$_siteBase/news/$postId';

  /// لینک عمومی دوره روی سایت HTML: `/course/<id>`
  static String courseUrl(int courseId) => '$_siteBase/course/$courseId';

  /// هر URL اشتراکی را روی jana.center بازنویسی می‌کند (path/query حفظ می‌شود).
  static String ensurePublicShareUrl(String url) {
    final raw = url.trim();
    if (raw.isEmpty) return publicShareOrigin;
    final uri = Uri.tryParse(raw);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      final path = raw.startsWith('/') ? raw : '/$raw';
      return '$publicShareOrigin$path';
    }
    final path = uri.path.isEmpty ? '/' : uri.path;
    final q = uri.hasQuery ? '?${uri.query}' : '';
    final f = uri.hasFragment ? '#${uri.fragment}' : '';
    return '$publicShareOrigin$path$q$f';
  }

  /// باز کردن اپ‌های اشتراک با تیتر، لینک و (در صورت امکان) عکس.
  static Future<void> share({
    required String title,
    required String url,
    String? imageUrl,
  }) async {
    final cleanTitle = title.trim().isEmpty ? 'جانا' : title.trim();
    final publicUrl = ensurePublicShareUrl(url);
    final text = '$cleanTitle\n$publicUrl';
    final resolvedImage = MediaUrl.resolve(imageUrl);

    // وب: ضمیمهٔ فایل، شیت اشتراک را به دانلود jpg تبدیل می‌کند.
    // روی موبایل عکس همچنان کنار لینک می‌رود.
    if (!kIsWeb && resolvedImage != null && resolvedImage.isNotEmpty) {
      try {
        final bytes = await _fetchImageBytes(resolvedImage);
        if (bytes != null && bytes.isNotEmpty) {
          final name = _fileNameFromUrl(resolvedImage);
          await SharePlus.instance.share(
            ShareParams(
              text: text,
              subject: cleanTitle,
              title: cleanTitle,
              files: [
                XFile.fromData(
                  bytes,
                  mimeType: _mimeFromName(name),
                  name: name,
                ),
              ],
            ),
          );
          return;
        }
      } catch (_) {
        // بدون عکس ادامه می‌دهیم
      }
    }

    try {
      await SharePlus.instance.share(
        ShareParams(
          text: text,
          subject: cleanTitle,
          title: cleanTitle,
          uri: Uri.tryParse(publicUrl),
        ),
      );
    } catch (_) {
      ToastService().showErrorGlobal('امکان باز کردن اشتراک‌گذاری نیست');
    }
  }

  static Future<Uint8List?> _fetchImageBytes(String url) async {
    final response = await Dio().get<List<int>>(
      url,
      options: Options(
        responseType: ResponseType.bytes,
        followRedirects: true,
        validateStatus: (s) => s != null && s >= 200 && s < 400,
      ),
    );
    final data = response.data;
    if (data == null || data.isEmpty) return null;
    return Uint8List.fromList(data);
  }

  static String _fileNameFromUrl(String url) {
    final path = Uri.tryParse(url)?.path ?? '';
    final parts = path.split('/').where((p) => p.isNotEmpty).toList();
    final last = parts.isEmpty ? null : parts.last;
    if (last != null && last.contains('.')) return last;
    return 'share.jpg';
  }

  static String _mimeFromName(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    return 'image/jpeg';
  }
}
