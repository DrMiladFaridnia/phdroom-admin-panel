// lib/app/widgets/story_bar/story_bar.dart
//
// نوار استوری واقعیِ پروژه: حلقه‌ها از `StoryApiService.feed()` می‌آیند و
// هیچ چیزی در آن ساخته نمی‌شود — نه آواتار تصنیفی، نه لیست دستی.
//
// - حلقهٔ پر = `isSeen` کاذب، حلقهٔ خطی = دیده‌شده (همان `is_seen` سرور).
// - تصویر روی حلقه = `cover_url` سرور (با `MediaUrl.resolve`).
// - «ادامه» = `resume_item_id` سرور.
// - «ویژه» = `is_featured` سرور.
// - شمارندهٔ دیده‌نشده = `unseen_count` سرور.
// - لمس هر حلقه، همان `story_id` را در Viewer باز می‌کند (`openStoryViewer`).
// - خالی بودن خوراک = هیچ چیزی رندر نمی‌شود (بدون جای‌گیر، بدون پیام جعلی).
//
// برای تازه‌سازی بیرون از ویجت (مثلاً داخل `RefreshIndicator`) یک
// `StoryBarController` بسازید و به `StoryBar(controller: …)` بدهید؛ خودٔ
// ویجت هم همین کنترل‌کننده را در صورت ندادن می‌سازد و دور می‌اندازد.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/story/pages/utils/story_cover.dart';
import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/story/pages/story_viewer_mobile_view.dart'
    show openStoryViewer;
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';
import 'package:smart_admin_app/shared/story/widgets/story_engine/story_engine.dart';

/// وضعیت خوراکِ بیننده — تنها جای کد که `feed/` خوانده می‌شود.
class StoryBarController extends ChangeNotifier {
  StoryBarController({StoryApiService? api})
    : _api = api ?? StoryApiService();

  final StoryApiService _api;

  StoryFeedPage _page = const StoryFeedPage();
  bool _loading = true;
  bool _busy = false;
  bool _hasLoaded = false;
  String _error = '';

  StoryFeedPage get page => _page;
  List<StoryFeedEntry> get entries => _page.entries;
  int get unseenCount => _page.unseenCount;
  bool get isLoading => _loading;
  bool get hasLoaded => _hasLoaded;
  String get error => _error;

  /// اولین داستانی که هنوز دیده نشده (برای شمارندهٔ دیده‌نشده).
  StoryFeedEntry? get firstUnseen {
    for (final entry in _page.entries) {
      if (!entry.isSeen && !entry.isExpired) return entry;
    }
    return null;
  }

  /// یک بار می‌خواند؛ فراخوانی‌های هم‌زمان یکی می‌شوند.
  Future<void> load() => _load(force: false);

  /// برای `RefreshIndicator` و بازگشت از Viewer.
  Future<void> refresh() => _load(force: true);

  Future<void> _load({required bool force}) async {
    if (_busy) return;
    if (_hasLoaded && !force) return;
    _busy = true;
    if (!_hasLoaded) {
      _loading = true;
      notifyListeners();
    }
    try {
      // مسیر بیننده: بدون قلمرو، بدون هویت — توکن را `AuthInterceptor` می‌گذارد.
      _page = await _api.feed(StoryScope.none);
      _error = '';
    } on CommerceApiException catch (e) {
      _error = e.message;
      debugPrint('story feed failed: ${e.code} ${e.message}');
    } catch (e) {
      _error = 'دریافت داستان‌ها ممکن نشد.';
      debugPrint('story feed failed: $e');
    }
    _hasLoaded = true;
    _loading = false;
    _busy = false;
    notifyListeners();
  }
}

/// نوار افقی حلقه‌های استوری.
class StoryBar extends StatefulWidget {
  const StoryBar({
    super.key,
    this.controller,
    this.ringSize = 62,
    this.itemWidth = 76,
    this.gap = 12,
    this.padding = EdgeInsets.zero,
    this.showLabels = true,
    this.showUnseenCounter = true,
    this.showResumePill = true,
    this.ringGradient,
  });

  /// اگر میزبان خودش کنترل می‌کند (Pull-to-refresh)؛ وگرنه درونٔ ویجت ساخته
  /// و دور انداخته می‌شود.
  final StoryBarController? controller;

  final double ringSize;
  final double itemWidth;
  final double gap;
  final EdgeInsets padding;

  /// برچسبِ عنوان زیر هر حلقه (`title` سرور).
  final bool showLabels;

  /// شمارندهٔ «دیده‌نشده» از `unseen_count` سرور.
  final bool showUnseenCounter;

  /// برچسب «ادامه» روی حلقهٔ ندیده‌ی نیمه‌خوانده (`resume_item_id` سرور).
  /// در نوار داستانِ قالب Hatef هیچ Badge روی حلقه نمی‌نشیند؛ صفحاتی که
  /// عین آن ظاهر را می‌خواهند این را `false` می‌دهند.
  final bool showResumePill;

  /// حلقهٔ برندِ دیداری (قالب جانا): اگر داده شود، حلقهٔ داستانِ ندیده
  /// به‌جای رنگِ تختِ primary با همین گرادیان از ابتدای خط خوانش کشیده
  /// می‌شود؛ دیده‌شده‌ها همان خط کم‌رنگِ قبل می‌مانند.
  final LinearGradient? ringGradient;

  @override
  State<StoryBar> createState() => StoryBarState();
}

class StoryBarState extends State<StoryBar> {
  late StoryBarController _controller;
  bool _owned = false;

  /// کنترل‌کنندهٔ فعال — برای بیرون از ویجت (RefreshIndicator).
  StoryBarController get stateController => _controller;

  @override
  void initState() {
    super.initState();
    _attach(widget.controller);
    _controller.load();
  }

  @override
  void didUpdateWidget(covariant StoryBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _detach();
      _attach(widget.controller);
      _controller.load();
    }
  }

  void _attach(StoryBarController? provided) {
    if (provided == null) {
      _controller = StoryBarController();
      _owned = true;
    } else {
      _controller = provided;
      _owned = false;
    }
    _controller.addListener(_onChanged);
  }

  void _detach() {
    _controller.removeListener(_onChanged);
    if (_owned) _controller.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }

  Future<void> _open(int index) async {
    final entries = _controller.entries;
    if (index < 0 || index >= entries.length) return;
    await openStoryViewer(
      context,
      storyId: entries[index].storyId,
      entries: entries,
      entryIndex: index,
    );
    if (!mounted) return;
    // دیدن/ادامه در سرور ثبت شده — حلقه‌ها از همان تازه می‌شوند.
    await _controller.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final entries = _controller.entries;
    // خالی = هیچ؛ نه جای‌گیر، نه اسکلتون، نه پیام ساختگی.
    if (entries.isEmpty) return const SizedBox.shrink();
    final height = widget.showLabels
        ? widget.ringSize + 34
        : widget.ringSize + 8;
    final counterSlot =
        widget.showUnseenCounter && _controller.unseenCount > 0;
    return SizedBox(
      height: height,
      child: ListView.separated(
        padding: widget.padding,
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        // اسکرول خانه سبک‌تر: کش کمتر + بدون keepAlive.
        cacheExtent: 180,
        addAutomaticKeepAlives: false,
        addRepaintBoundaries: true,
        itemCount: entries.length + (counterSlot ? 1 : 0),
        separatorBuilder: (context, index) => SizedBox(width: widget.gap),
        itemBuilder: (context, index) {
          final entryIndex = counterSlot ? index - 1 : index;
          if (counterSlot && entryIndex < 0) {
            return _UnseenCounter(
              count: _controller.unseenCount,
              height: height,
              onTap: () {
                final target = _controller.firstUnseen;
                if (target != null) _open(entries.indexOf(target));
              },
            );
          }
          if (entryIndex < 0 || entryIndex >= entries.length) {
            return const SizedBox.shrink();
          }
          return RepaintBoundary(
            child: _StoryRing(
              entry: entries[entryIndex],
              ringSize: widget.ringSize,
              labelWidth: widget.itemWidth,
              showLabel: widget.showLabels,
              showResumePill: widget.showResumePill,
              ringGradient: widget.ringGradient,
              onTap: () => _open(entryIndex),
            ),
          );
        },
      ),
    );
  }
}

/// یک حلقه: تصویر جلد + وضعیت دیدن + «ادامه» + «ویژه».
class _StoryRing extends StatelessWidget {
  const _StoryRing({
    required this.entry,
    required this.ringSize,
    required this.labelWidth,
    required this.showLabel,
    required this.onTap,
    this.showResumePill = true,
    this.ringGradient,
  });

  final StoryFeedEntry entry;
  final double ringSize;
  final double labelWidth;
  final bool showLabel;
  final bool showResumePill;
  final VoidCallback onTap;
  final LinearGradient? ringGradient;

  @override
  Widget build(BuildContext context) {
    final unseen = !entry.isSeen && !entry.isExpired;
    // دیده‌شده: فقط حلقهٔ رنگی برداشته می‌شود — کاور/متن خاکستری نمی‌شود.
    final ringColor = unseen ? context.primary : Colors.transparent;
    final gradient = ringGradient;
    // جهت گرادیان از جهت خوانش صفحه حل می‌شود (peach → teal به‌سمت پایان)؛
    // AlignmentDirectional دستی به Alignment تبدیل می‌شود (در RTL آینه).
    final rtl =
        (Directionality.maybeOf(context) ?? TextDirection.rtl) ==
        TextDirection.rtl;
    Alignment toAlign(AlignmentGeometry g) => g is AlignmentDirectional
        ? Alignment(g.start * (rtl ? -1 : 1), g.y)
        : g as Alignment;
    final resolvedRing = gradient == null
        ? null
        : LinearGradient(
            begin: toAlign(gradient.begin),
            end: toAlign(gradient.end),
            colors: gradient.colors,
            stops: gradient.stops,
          );
    return SizedBox(
      width: labelWidth,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: ringSize + 8,
              height: ringSize + 8,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  if (resolvedRing == null || !unseen)
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: ringColor, width: 2.5),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(3.5),
                          child: _Cover(url: StoryCover.resolve(entry.coverUrl)),
                        ),
                      ),
                    )
                  else
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _GradientRingPainter(
                          gradient: resolvedRing,
                          width: 2.5,
                        ),
                        child: Padding(
                          // 2.5 حلقه + 3.5 فاصله — همان ریتم نسخهٔ تخت.
                          padding: const EdgeInsets.all(6),
                          child: _Cover(url: StoryCover.resolve(entry.coverUrl)),
                        ),
                      ),
                    ),
                  if (showResumePill &&
                      entry.resumeItemId != null &&
                      unseen)
                    PositionedDirectional(
                      bottom: -2,
                      end: -2,
                      child: _Pill(
                        label: 'ادامه',
                        color: context.primary,
                        foreground: context.onPrimary,
                      ),
                    ),
                  if (entry.isFeatured)
                    PositionedDirectional(
                      top: -1,
                      start: -1,
                      child: _StarBadge(size: ringSize * 0.28),
                    ),
                ],
              ),
            ),
            if (showLabel) ...[
              const SizedBox(height: 6),
              SizedBox(
                width: labelWidth,
                child: Text(
                  entry.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: context.onSurface,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// حلقهٔ گرادیانی — خط‌کشی دایره‌ای با شیدرِ گرادیانِ حل‌شده؛ همان
/// geometry نسخهٔ تخت (`Border.all`) ولی با رنگِ برندِ دوآلت.
class _GradientRingPainter extends CustomPainter {
  const _GradientRingPainter({required this.gradient, required this.width});

  final Gradient gradient;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawCircle(
      rect.center,
      (size.shortestSide / 2) - width / 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..shader = gradient.createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _GradientRingPainter old) =>
      old.gradient != gradient || old.width != width;
}

/// جلد داستان — `cover_url` سرور؛ بی‌جلد = لوگوی دایره‌ای متنی (تم + سرور).
class _Cover extends StatelessWidget {
  const _Cover({this.url});

  final String? url;

  static const String textStoryAsset =
      'assets/images/stories/text_story_cover.png';

  @override
  Widget build(BuildContext context) {
    final resolved = MediaUrl.resolve(url);
    return ClipOval(
      child: SizedBox.expand(
        child: resolved == null
            ? const _TextStoryCover()
            : LayoutBuilder(
                builder: (context, constraints) {
                  final dpr = MediaQuery.devicePixelRatioOf(context);
                  final side = constraints.biggest.shortestSide;
                  final cache =
                      side.isFinite && side > 0 ? (side * dpr).round() : null;
                  return Image.network(
                    resolved,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    gaplessPlayback: true,
                    semanticLabel: 'جلد داستان',
                    cacheWidth: cache,
                    filterQuality: FilterQuality.low,
                    errorBuilder: (_, _, _) => const _TextStoryCover(),
                    // مثل بله: بدون کادر/جای‌گیر جدا — فقط فید نرم روی همان دایره.
                    frameBuilder: (context, child, frame, sync) {
                      if (sync || frame != null) return child;
                      return ColoredBox(
                        color: context.primary.withValues(alpha: 0.12),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}

/// لوگوی دایره‌ای استوری متنی — گرادیان تم زیر تصویر سرور (بدون کادر خاکستری).
class _TextStoryCover extends StatelessWidget {
  const _TextStoryCover();

  @override
  Widget build(BuildContext context) {
    final gradient = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [context.brandSecondary, context.primary],
        ),
      ),
    );
    final url = SmartImage.toUrl(_Cover.textStoryAsset);
    return Stack(
      fit: StackFit.expand,
      children: [
        gradient,
        CachedNetworkImage(
          imageUrl: url,
          cacheKey: url,
          fit: BoxFit.cover,
          fadeInDuration: Duration.zero,
          fadeOutDuration: Duration.zero,
          memCacheWidth: 160,
          placeholder: (_, _) => const SizedBox.shrink(),
          errorWidget: (_, _, _) => Center(
            child: Icon(
              Icons.chat_bubble_outline_rounded,
              size: 26,
              color: context.onPrimary.withValues(alpha: 0.95),
            ),
          ),
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.color,
    required this.foreground,
  });

  final String label;
  final Color color;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: context.cardBackground, width: 1.5),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 9,
          height: 1.3,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }
}

class _StarBadge extends StatelessWidget {
  const _StarBadge({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'داستان ویژه',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: context.warning,
          shape: BoxShape.circle,
          border: Border.all(color: context.cardBackground, width: 1.5),
        ),
        child: Icon(Icons.star_rounded, size: size * 0.7, color: Colors.white),
      ),
    );
  }
}

/// شمارندهٔ «دیده‌نشده» — از `unseen_count` سرور؛ لمس آن را از اول باز می‌کند.
class _UnseenCounter extends StatelessWidget {
  const _UnseenCounter({
    required this.count,
    required this.height,
    required this.onTap,
  });

  final int count;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: height,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: context.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.primary, width: 1.2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.remove_red_eye_rounded, size: 16, color: context.primary),
                  const SizedBox(height: 2),
                  Text(
                    storyDigits(count),
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: context.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'دیده‌نشده',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11,
                color: context.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
