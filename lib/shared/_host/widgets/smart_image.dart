import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';

/// جای‌گزین هوشمند `Image.asset` که بر اساس پیشوند مسیر تصمیم می‌گیرد
/// تصویر از فایل‌های bundle اپ خوانده شود یا از سرور (با کش محلی).
///
/// - اگر مسیر در لیست `_movedPrefixes` باشد → `CachedNetworkImage` با URL سرور
/// - در غیر این صورت → `Image.asset` معمولی
///
/// طرز استفاده: همه‌ی `Image.asset('assets/images/...')` را به
/// `SmartImage.asset('assets/images/...')` تغییر دهید. باقی پارامترهای
/// نام‌دار (`fit`, `width`, `height`, ...) دقیقاً مثل `Image.asset` کار می‌کنند.
class SmartImage {
  SmartImage._();

  /// همهٔ تصاویر زیر `assets/images/` از [AppConfig.serverAssetBase] خوانده
  /// می‌شوند (پیش‌فرض سرور عملیاتی) تا در APK بسته‌بندی نشوند.
  /// فقط `assets/app_icons/` در bundle می‌ماند.
  static const List<String> _movedPrefixes = <String>[
    'assets/images/',
    // هنر بازی‌ها (کوچک‌شده روی سرور: media/app_assets/games/...)
    'assets/games/',
  ];

  static bool isMoved(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return false;
    }
    return _movedPrefixes.any((p) => path.startsWith(p));
  }

  /// معادل `AssetImage(...)` که مسیرهای منتقل‌شده به سرور را به
  /// `CachedNetworkImageProvider` تبدیل می‌کند. برای استفاده در
  /// `CircleAvatar(backgroundImage: ...)` و `DecorationImage(image: ...)`.
  static ImageProvider provider(String path, {String? packageName}) {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return CachedNetworkImageProvider(path);
    }
    if (isMoved(path)) {
      return CachedNetworkImageProvider(toUrl(path));
    }
    return AssetImage(path, package: packageName);
  }

  /// نگاشت مسیر `assets/...` به URL سرور: `${base}/images/...`
  /// هر segment با Uri.encodeComponent انکد می‌شود (نام‌های فارسی/فاصله‌دار).
  static String toUrl(String path) {
    final relative = path.startsWith('assets/') ? path.substring(7) : path;
    final encodedSegments =
        relative.split('/').map((s) => Uri.encodeComponent(s)).join('/');
    final base = AppConfig.serverAssetBase.endsWith('/')
        ? AppConfig.serverAssetBase.substring(0, AppConfig.serverAssetBase.length - 1)
        : AppConfig.serverAssetBase;
    return '$base/$encodedSegments';
  }

  static Widget asset(
    String path, {
    Key? key,
    double scale = 1.0,
    AssetBundle? bundle,
    String? package,
    BoxFit? fit,
    AlignmentGeometry alignment = Alignment.center,
    ImageRepeat repeat = ImageRepeat.noRepeat,
    Rect? centerSlice,
    bool matchTextDirection = false,
    bool gaplessPlayback = false,
    bool isAntiAlias = false,
    String? semanticLabel,
    bool excludeFromSemantics = false,
    double? width,
    double? height,
    Color? color,
    BlendMode? colorBlendMode,
    FilterQuality filterQuality = FilterQuality.low,
    int? cacheWidth,
    int? cacheHeight,
    Widget Function(BuildContext, Object, StackTrace?)? errorBuilder,
    Widget Function(BuildContext, Widget, int?, bool)? frameBuilder,
  }) {
    if (isMoved(path) ||
        path.startsWith('http://') ||
        path.startsWith('https://')) {
      final url = path.startsWith('http://') || path.startsWith('https://')
          ? path
          : toUrl(path);
      final align = alignment is Alignment ? alignment : Alignment.center;
      // placeholder نباید errorBuilder باشد — هر rebuild دوباره «خطا» نشان
      // می‌داد و روی وب/اپ بعد از سرچ تصویر غیب می‌شد / صفحه خاکستری می‌شد.
      // روی صحنه‌های تیرهٔ بازی، جای‌نگهدار روشن چشمک می‌زند → شفاف.
      final Widget softPlaceholder = path.startsWith('assets/games/')
          ? const ColoredBox(color: Colors.transparent)
          : const ColoredBox(color: Color(0xFFE8EEF5));
      // HtmlImage (createImageCodecFromUrl) بعد از خروج و بازگشت به صفحه
      // بافت را سیاهِ خالص می‌کشد؛ روی وب بایت را خودمان دیکد می‌کنیم.
      // FilterQuality.low هم روی CanvasKit همین تصویر تمام‌صفحه را سیاه می‌کند.
      final webFilter = kIsWeb && filterQuality == FilterQuality.low
          ? FilterQuality.medium
          : filterQuality;

      if (kIsWeb) {
        return Image.network(
          url,
          key: key ?? ValueKey<String>('smart_img_$url'),
          width: width,
          height: height,
          fit: fit,
          alignment: alignment,
          repeat: repeat,
          color: color,
          colorBlendMode: colorBlendMode,
          filterQuality: webFilter,
          gaplessPlayback: true,
          webHtmlElementStrategy: WebHtmlElementStrategy.never,
          errorBuilder: (ctx, err, stack) => errorBuilder != null
              ? errorBuilder(ctx, err, stack)
              : softPlaceholder,
          loadingBuilder: (ctx, child, progress) {
            if (progress == null) return child;
            return softPlaceholder;
          },
          frameBuilder: frameBuilder,
        );
      }

      return CachedNetworkImage(
        key: key ?? ValueKey<String>('smart_img_$url'),
        cacheKey: url,
        imageUrl: url,
        width: width,
        height: height,
        fit: fit,
        alignment: align,
        repeat: repeat,
        color: color,
        colorBlendMode: colorBlendMode,
        filterQuality: filterQuality,
        fadeInDuration: Duration.zero,
        fadeOutDuration: Duration.zero,
        useOldImageOnUrlChange: true,
        memCacheWidth: cacheWidth,
        memCacheHeight: cacheHeight,
        maxWidthDiskCache: cacheWidth != null ? cacheWidth * 2 : 1200,
        maxHeightDiskCache: cacheHeight != null ? cacheHeight * 2 : 1200,
        placeholder: (ctx, _) => softPlaceholder,
        errorWidget: (ctx, err, _) => errorBuilder != null
            ? errorBuilder(ctx, err, StackTrace.empty)
            : softPlaceholder,
        imageBuilder: frameBuilder == null
            ? null
            : (ctx, provider) {
                final painted = Image(
                  image: provider,
                  fit: fit,
                  alignment: alignment,
                  repeat: repeat,
                  width: width,
                  height: height,
                  color: color,
                  colorBlendMode: colorBlendMode,
                  filterQuality: filterQuality,
                  gaplessPlayback: true,
                );
                return frameBuilder(ctx, painted, 1, true);
              },
      );
    }
    return Image.asset(
      path,
      key: key,
      scale: scale,
      bundle: bundle,
      package: package,
      fit: fit,
      alignment: alignment,
      repeat: repeat,
      centerSlice: centerSlice,
      matchTextDirection: matchTextDirection,
      gaplessPlayback: gaplessPlayback,
      isAntiAlias: isAntiAlias,
      semanticLabel: semanticLabel,
      excludeFromSemantics: excludeFromSemantics,
      width: width,
      height: height,
      color: color,
      colorBlendMode: colorBlendMode,
      filterQuality: filterQuality,
      cacheWidth: cacheWidth,
      cacheHeight: cacheHeight,
      errorBuilder: errorBuilder,
      frameBuilder: frameBuilder,
    );
  }
}
