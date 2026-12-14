// lib/app/widgets/story_engine/story_canvas.dart
//
// بومِ مشترک استوری: رسانهٔ اسلاید + پس‌زمینهٔ سند + لایه‌ها، همه با یک
// هندسه. Viewer، ادیتور، پیش‌نمایش قالب و تصویرک اسلاید همه از همین
// ویجت ساخته می‌شوند تا «یک موتور رندر» تنها یک پیاده‌سازی داشته باشد.

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/story/widgets/story_engine/story_geometry.dart';
import 'package:smart_admin_app/shared/story/widgets/story_engine/story_layer_view.dart';

/// بومِ ۹:۱۶ (یا هر نسبتی که سند بگوید) داخل کادر در دسترس.
class StoryCanvas extends StatelessWidget {
  const StoryCanvas({
    super.key,
    required this.doc,
    this.media,
    this.interactions = const {},
    this.onOptionTap,
    this.onCtaTap,
    this.assetUrlFor,
    this.live = false,
    this.clock,
    this.borderRadius = 0,
    this.cover = false,
    this.overlayBuilder,
    this.hiddenLayerIds = const {},
    this.emptyMessage = 'این اسلاید هنوز لایه‌ای ندارد.',
  });

  /// سند رندر (`editor_state` خوانده‌شده).
  final StoryDoc doc;

  /// رسانهٔ اسلاید (تصویر/ویدیو) که زیر پس‌زمینه و لایه‌ها می‌نشیند.
  final Widget? media;

  final Map<String, StoryInteractionState> interactions;
  final void Function(StoryLayer layer, StoryOption option)? onOptionTap;
  final void Function(StoryLayer layer)? onCtaTap;
  final String? Function(StoryLayer layer)? assetUrlFor;
  final bool live;

  /// ساعت مبدأ شمارش معکوس (خالی = ساعت دستگاه).
  final DateTime Function()? clock;

  /// گِردی گوشهٔ کادر (پیکسل نمایش)؛ پیش‌نمایشِ ادیتور صفر می‌گذارد.
  final double borderRadius;

  /// تمام‌صفحهٔ موبایل: بوم ۹:۱۶ با cover صفحه را پر می‌کند و لبه‌ها بریده
  /// می‌شوند. ادیتور/دسکتاپ باید `false` بمانند تا contain حفظ شود.
  final bool cover;

  /// لایهٔ روی بوم با دسترسی به هندسهٔ نهایی — ادیتور دستگیره‌ها و هایت‌تست
  /// را از همین‌جا می‌سازد تا هرگز دومین محاسبهٔ مقیاس شکل نگیرد.
  final Widget Function(BuildContext context, StoryGeometry geo)?
  overlayBuilder;

  /// لایه‌هایی که این لحظه رسم نمی‌شوند. ادیتورِ ساده وقتی کاربر داخل یک متن
  /// تایپ می‌کند، همان لایه را در این می‌گذارد تا ویجتِ ویرایش تنها نسخهٔ
  /// دیدنیِ آن متن باشد (بندِ «ویرایش در همان کادرِ نمایش»).
  final Set<String> hiddenLayerIds;

  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = ui.Size(
          constraints.maxWidth,
          constraints.maxHeight,
        );
        final geo = cover
            ? StoryGeometry.cover(available: available, doc: doc)
            : StoryGeometry.fit(available: available, doc: doc);
        if (geo.viewWidth == 0 || geo.viewHeight == 0) {
          return const SizedBox.shrink();
        }
        final ctx = StoryRenderContext(
          geo: geo,
          interactions: interactions,
          onOptionTap: onOptionTap,
          onCtaTap: onCtaTap,
          assetUrlFor: assetUrlFor,
          live: live,
          clock: clock,
        );
        final layers = doc.layers.toList(growable: false)
          ..sort((a, b) => a.zIndex.compareTo(b.zIndex));
        final stage = SizedBox(
          width: geo.viewWidth,
          height: geo.viewHeight,
          child: MediaQuery(
            // هندسهٔ بوم با مقیاس فونت سیستم تغییر نمی‌کند؛ اگر بشود،
            // چیزی که ادیتور چیده با چیزی که کاربر می‌بیند یکی نیست.
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.noScaling),
            child: Directionality(
              // موقعیت لایه‌ها همیشه از چپِ بالا شمرده می‌شود؛ جهتِ متن
              // موضوع جداگانه و در خودِ لایه است.
              textDirection: TextDirection.ltr,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(borderRadius),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _StoryBackground(
                      doc: doc,
                      geo: geo,
                      // با رسانهٔ اصلی، تصویر تارِ پس‌زمینه تکرار نمی‌شود.
                      solidOnly: media != null,
                    ),
                    ?media,
                    for (final layer in layers)
                      if (!hiddenLayerIds.contains(layer.id))
                        Positioned.fromRect(
                          rect: geo.rectOf(layer),
                          child: StoryLayerView(layer: layer, ctx: ctx),
                        ),
                    if (layers.isEmpty &&
                        media == null &&
                        emptyMessage.isNotEmpty)
                      Center(
                        child: Text(
                          emptyMessage,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontFamily: 'Vazirmatn',
                            fontSize: geo.px(30),
                          ),
                        ),
                      ),
                    if (overlayBuilder != null)
                      Positioned.fill(child: overlayBuilder!(context, geo)),
                  ],
                ),
              ),
            ),
          ),
        );
        if (!cover) {
          return Align(alignment: Alignment.center, child: stage);
        }
        // cover: بوم ۹:۱۶ صفحه را پر می‌کند؛ FittedBox+Clip از نوارِ کناریِ
        // خالی/تکرار لبه جلوگیری می‌کند (OverflowBox روی وب لبهٔ تکراری می‌داد).
        return ClipRect(
          clipBehavior: Clip.hardEdge,
          child: SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.cover,
              clipBehavior: Clip.hardEdge,
              alignment: Alignment.center,
              child: stage,
            ),
          ),
        );
      },
    );
  }
}

/// پس‌زمینهٔ بوم: رنگ، یا تصویرِ آپلودی با blur/opacity.
class _StoryBackground extends StatelessWidget {
  const _StoryBackground({
    required this.doc,
    required this.geo,
    this.solidOnly = false,
  });

  final StoryDoc doc;
  final StoryGeometry geo;
  final bool solidOnly;

  @override
  Widget build(BuildContext context) {
    final background = doc.background;
    final color = storyColor(background.color, const Color(0xFF101010));
    final src = MediaUrl.resolve(background.src);
    Widget body;
    // با solidOnly فقط رنگ یکدست — تصویر را به‌عنوان بک‌گراند تار/تکراری نگذار.
    if (solidOnly || !background.isImage || src == null) {
      body = ColoredBox(color: color);
    } else {
      body = Image.network(
        src,
        fit: BoxFit.contain,
        gaplessPlayback: false,
        filterQuality: FilterQuality.low,
        cacheWidth: (geo.canvasWidth * 2).round().clamp(480, 1600),
        errorBuilder: (_, _, _) => ColoredBox(color: color),
        loadingBuilder: (_, child, progress) =>
            progress == null ? child : ColoredBox(color: color),
      );
    }
    return Opacity(
      opacity: background.opacity.clamp(0.0, 1.0).toDouble(),
      child: body,
    );
  }
}
