// lib/app/widgets/cached_net_image.dart
//
// جایگزین امن Image.network برای اپ: دیکود را به اندازهٔ روی صفحه محدود
// می‌کند تا اسکرول لیست‌های پر‌کاور نلرزد.

import 'package:flutter/material.dart';

class CachedNetImage extends StatelessWidget {
  const CachedNetImage(
    this.url, {
    super.key,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.alignment = Alignment.center,
    this.gaplessPlayback = false,
    this.filterQuality = FilterQuality.low,
    this.cacheWidth,
    this.cacheHeight,
    this.errorBuilder,
    this.loadingBuilder,
    this.frameBuilder,
    this.semanticLabel,
  });

  final String url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final AlignmentGeometry alignment;
  final bool gaplessPlayback;
  final FilterQuality filterQuality;
  final int? cacheWidth;
  final int? cacheHeight;
  final ImageErrorWidgetBuilder? errorBuilder;
  final ImageLoadingBuilder? loadingBuilder;
  final ImageFrameBuilder? frameBuilder;
  final String? semanticLabel;

  static int? decodePx(BuildContext context, double logical) {
    if (!logical.isFinite || logical <= 0) return null;
    return (logical * MediaQuery.devicePixelRatioOf(context)).round();
  }

  /// یک بُعد برای decode تا نسبت تصویر حفظ شود؛ `BoxFit.cover` برش می‌زند نه کشش.
  static (int?, int?) _aspectSafeCache(int? w, int? h) {
    if (w == null && h == null) return (null, null);
    if (w == null) return (null, h);
    if (h == null) return (w, null);
    return w >= h ? (w, null) : (null, h);
  }

  @override
  Widget build(BuildContext context) {
    if (cacheWidth != null || cacheHeight != null || width != null || height != null) {
      final rawW = cacheWidth ??
          (width != null ? decodePx(context, width!) : null);
      final rawH = cacheHeight ??
          (height != null ? decodePx(context, height!) : null);
      final (cw, ch) = _aspectSafeCache(rawW, rawH);
      return Image.network(
        url,
        fit: fit,
        width: width,
        height: height,
        alignment: alignment,
        gaplessPlayback: gaplessPlayback,
        filterQuality: filterQuality,
        cacheWidth: cw,
        cacheHeight: ch,
        errorBuilder: errorBuilder,
        loadingBuilder: loadingBuilder,
        frameBuilder: frameBuilder,
        semanticLabel: semanticLabel,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final dpr = MediaQuery.devicePixelRatioOf(context);
        final w = constraints.maxWidth.isFinite && constraints.maxWidth > 0
            ? (constraints.maxWidth * dpr).round()
            : null;
        final h = constraints.maxHeight.isFinite && constraints.maxHeight > 0
            ? (constraints.maxHeight * dpr).round()
            : null;
        final (cw, ch) = _aspectSafeCache(w, h);
        return Image.network(
          url,
          fit: fit,
          width: width,
          height: height,
          alignment: alignment,
          gaplessPlayback: gaplessPlayback,
          filterQuality: filterQuality,
          cacheWidth: cw,
          cacheHeight: ch,
          errorBuilder: errorBuilder,
          loadingBuilder: loadingBuilder,
          frameBuilder: frameBuilder,
          semanticLabel: semanticLabel,
        );
      },
    );
  }
}
