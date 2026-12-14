// lib/app/widgets/story_engine/story_media_view.dart
//
// رسانهٔ خودِ اسلاید (تصویر یا ویدیو) — زیرِ لایه‌ها. ویدیو فقط در Viewer
// پخش می‌شود؛ پیش‌نمایش ادیتور تصویرک/قابِ خام را نشان می‌دهد تا هزاران
// پلیر هم‌زمان ساخته نشوند.
//
// ادیتور/دسکتاپ: contain تا کل فایل داخل ۹:۱۶ دیده شود.
// Viewer موبایل (cover هندسه): رسانه همان کادر را پر می‌کند؛ برش لبه روی
// خودِ بوم انجام شده، نه با contain دوبل.
//
// صدا: پیش‌فرضِ ویدیو **باز** است (`muted: false`)؛ کاربر همان را از دکمهٔ
// هدرِ نمایشگر خفه/باز می‌کند و میزبان مقدار را اینجا می‌ریزد.

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/story/models/story_models.dart';

class StoryMediaView extends StatelessWidget {
  const StoryMediaView({
    super.key,
    required this.media,
    this.live = false,
    this.playing,
    this.replayKey,
    this.seekTo,
    this.muted = false,
    this.fit = BoxFit.contain,
    this.progressWindowMs,
    this.playbackSpeed,
    this.volume,
    this.colorFilter,
    this.onVideoProgress,
    this.onReady,
    this.onError,
  });

  final StoryItemMedia media;

  /// پخش خودکار ویدیو تنها در Viewer (و ادیتوری که live می‌فرستد).
  final bool live;

  /// اگر ست شود، پخش/توقف را جدا از `live` کنترل می‌کند (ادیتور).
  final bool? playing;

  /// با عوض‌شدن کلید، ویدیو از اول پخش می‌شود (اسلاید تکراری در حلقه).
  final Object? replayKey;

  /// جابه‌جاییِ شروعِ پخشِ ویدیو (میلی‌ثانیه) — برای پارت‌های ۳۰ ثانیه‌ای.
  /// بی‌این، پنجرهٔ خودِ اسلاید (`media.start_ms`) ملاک است.
  final int? seekTo;

  /// خفگیِ صدا — نمایشگر آن را از دکمهٔ هدر کنترل می‌کند.
  final bool muted;

  /// تناسب رسانه داخل بوم. Viewer موبایل معمولاً `cover` می‌فرستد.
  final BoxFit fit;

  /// طول پنجرهٔ پیشرفت (مثلاً پارت ۳۰ثانیه‌ای). خالی = تا انتهای فایل.
  final int? progressWindowMs;

  /// سرعت پخش از `editor_state.video_edit` (پیش‌فرض ۱).
  final double? playbackSpeed;

  /// بلندی صدای فایل (۰..۱)؛ با `muted` ترکیب می‌شود.
  final double? volume;

  /// فیلتر رنگ از تنظیمات ویرایش ویدیو.
  final ColorFilter? colorFilter;

  /// پیشرفت واقعی ویدیو (۰..۱) برای هم‌گام‌سازی نوار پیشرفت.
  final ValueChanged<double>? onVideoProgress;

  /// اولین فریم آماده — برای شروع تایمر پخش پس از بارگذاری.
  final VoidCallback? onReady;

  /// خطای دریافت رسانه.
  final VoidCallback? onError;

  @override
  Widget build(BuildContext context) {
    final videoUrl = MediaUrl.resolve(media.video);
    if (videoUrl != null) {
      final startMs = media.startMs;
      final isPlaying = playing ?? live;
      final metaMuted = media.meta['muted'] == true;
      final metaVolume = (media.meta['volume'] as num?)?.toDouble();
      final metaSpeed = (media.meta['speed'] as num?)?.toDouble();
      Widget video = StoryVideoView(
        key: ValueKey('vid-$videoUrl#$replayKey#$seekTo#$playbackSpeed'),
        url: videoUrl,
        poster: MediaUrl.resolve(media.still),
        playing: isPlaying,
        muted: muted || metaMuted,
        volume: volume ?? metaVolume,
        playbackSpeed: playbackSpeed ?? metaSpeed,
        fit: fit,
        // در Viewer حلقه نزن — پایان ویدیو = اسلاید بعدی.
        // در ادیتور (live با کنترل پخش) حلقه بزن تا پیش‌نمایش راحت باشد.
        loop: !live || playing != null,
        seekTo: seekTo ?? (startMs > 0 ? startMs : null),
        progressWindowMs: progressWindowMs,
        onProgress: live ? onVideoProgress : null,
        onReady: onReady == null
            ? null
            : (_) => onReady!(),
        onLoadError: onError,
      );
      final filter = colorFilter;
      if (filter != null) {
        video = ColorFiltered(colorFilter: filter, child: video);
      }
      return video;
    }
    final imageUrl = MediaUrl.resolve(media.still);
    if (imageUrl == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onReady?.call());
      return const SizedBox.shrink();
    }
    // کلید یکتا + بدون gaplessPlayback تا تصویر قبلی روی جدید نماند.
    return KeyedSubtree(
      key: ValueKey('img-$imageUrl#$replayKey'),
      child: _StoryNetworkImage(
        url: imageUrl,
        fit: fit,
        onReady: onReady,
        onError: onError,
      ),
    );
  }
}

/// تصویر استوری با shimmer تیره، fade-in، و clip سخت — بدون نگه‌داشتن فریم قبلی.
class _StoryNetworkImage extends StatefulWidget {
  const _StoryNetworkImage({
    required this.url,
    required this.fit,
    this.onReady,
    this.onError,
  });

  final String url;
  final BoxFit fit;
  final VoidCallback? onReady;
  final VoidCallback? onError;

  @override
  State<_StoryNetworkImage> createState() => _StoryNetworkImageState();
}

class _StoryNetworkImageState extends State<_StoryNetworkImage> {
  bool _ready = false;
  bool _failed = false;
  int _retryToken = 0;

  void _markReady() {
    if (_ready || _failed) return;
    _ready = true;
    widget.onReady?.call();
    if (mounted) setState(() {});
  }

  void _markFailed() {
    if (_failed) return;
    _failed = true;
    widget.onError?.call();
    if (mounted) setState(() {});
  }

  void _retry() {
    setState(() {
      _failed = false;
      _ready = false;
      _retryToken++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      clipBehavior: Clip.hardEdge,
      child: ColoredBox(
        color: const Color(0xFF101010),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (!_ready && !_failed) const StoryMediaShimmer(),
            if (_failed)
              _StoryMediaError(onRetry: _retry)
            else
              KeyedSubtree(
                key: ValueKey('net-${widget.url}-$_retryToken'),
                child: CachedNetImage(
                  widget.url,
                  fit: widget.fit,
                  gaplessPlayback: false,
                  // یک بُعد — نسبت حفظ شود؛ cover برش می‌زند نه کشش.
                  cacheWidth: 1080,
                  errorBuilder: (_, _, _) {
                    WidgetsBinding.instance
                        .addPostFrameCallback((_) => _markFailed());
                    return const SizedBox.shrink();
                  },
                  frameBuilder: (context, child, frame, sync) {
                    if (sync || frame != null) {
                      final firstFrame = !_ready;
                      if (firstFrame) {
                        // فریم همین‌جا آماده است؛ notify را به بعد از build موکول کن.
                        WidgetsBinding.instance
                            .addPostFrameCallback((_) => _markReady());
                      }
                      return AnimatedOpacity(
                        opacity: firstFrame && !sync ? 0 : 1,
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOut,
                        child: child,
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// نوار روشن متحرک روی پس‌زمینهٔ تیره — شبیه loading اینستاگرام، نه اسپینر.
class StoryMediaShimmer extends StatefulWidget {
  const StoryMediaShimmer({super.key});

  @override
  State<StoryMediaShimmer> createState() => _StoryMediaShimmerState();
}

class _StoryMediaShimmerState extends State<StoryMediaShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-1.2 + 2.4 * t, -0.3),
              end: Alignment(-0.2 + 2.4 * t, 0.3),
              colors: const [
                Color(0xFF141414),
                Color(0xFF2A2A2A),
                Color(0xFF141414),
              ],
              stops: const [0.25, 0.5, 0.75],
            ),
          ),
        );
      },
    );
  }
}

class _StoryMediaError extends StatelessWidget {
  const _StoryMediaError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.broken_image_outlined,
            size: 40,
            color: Colors.white.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 12),
          Text(
            'بارگذاری تصویر ممکن نشد',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 14),
          TextButton.icon(
            onPressed: onRetry,
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text(
              'تلاش دوباره',
              style: TextStyle(fontFamily: 'Vazirmatn'),
            ),
          ),
        ],
      ),
    );
  }
}

class StoryVideoView extends StatefulWidget {
  const StoryVideoView({
    super.key,
    required this.url,
    this.poster,
    this.playing = true,
    this.muted = false,
    this.volume,
    this.playbackSpeed,
    this.loop = true,
    this.fit = BoxFit.contain,
    this.onReady,
    this.onProgress,
    this.onLoadError,
    this.seekTo,
    this.progressWindowMs,
  });

  final String url;
  final String? poster;
  final bool playing;

  /// صدای ویدیو؛ `true` یعنی خفه. با عوض‌شدنش پخشِ همان فریم ادامه می‌یابد.
  final bool muted;

  /// بلندی ۰..۱؛ اگر خالی باشد با muted به ۰/۱ می‌رود.
  final double? volume;

  /// سرعت پخش؛ خالی = ۱.
  final double? playbackSpeed;
  final bool loop;
  final BoxFit fit;

  /// برای هم‌گام‌سازی تایمرِ اسلاید با طول واقعی ویدیو.
  final void Function(Duration duration)? onReady;

  /// پیشرفت ۰..۱ نسبت به پنجرهٔ پخش (از seekTo تا پایان/طول بخش).
  final ValueChanged<double>? onProgress;

  final VoidCallback? onLoadError;

  /// جابه‌جاییِ شروعِ پخش (میلی‌ثانیه) — پارت‌های ویدیویِ بلند.
  final int? seekTo;

  /// طول بخش برای نوار پیشرفت؛ اگر خالی باشد تا انتهای فایل حساب می‌شود.
  final int? progressWindowMs;

  @override
  State<StoryVideoView> createState() => _StoryVideoViewState();
}

class _StoryVideoViewState extends State<StoryVideoView> {
  VideoPlayerController? _controller;
  Object? _error;
  int _loadToken = 0;
  bool _readyNotified = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant StoryVideoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _disposeController();
      _readyNotified = false;
      _load();
      return;
    }
    if (oldWidget.seekTo != widget.seekTo) {
      final controller = _controller;
      final seekTo = widget.seekTo;
      if (controller != null &&
          controller.value.isInitialized &&
          seekTo != null &&
          seekTo > 0) {
        controller.seekTo(Duration(milliseconds: seekTo));
      }
    }
    _syncPlayback();
  }

  Future<void> _load() async {
    final token = ++_loadToken;
    final controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    if (!mounted || token != _loadToken) {
      await controller.dispose();
      return;
    }
    setState(() {
      _controller = controller;
      _error = null;
    });
    controller.addListener(_onTick);
    try {
      await controller.initialize();
      if (!mounted || token != _loadToken) {
        await controller.dispose();
        return;
      }
      await controller.setVolume(_targetVolume);
      final speed = widget.playbackSpeed;
      if (speed != null && speed > 0) {
        await controller.setPlaybackSpeed(speed);
      }
      await controller.setLooping(widget.loop);
      final seekTo = widget.seekTo;
      if (seekTo != null && seekTo > 0) {
        await controller.seekTo(Duration(milliseconds: seekTo));
      }
      if (!_readyNotified) {
        _readyNotified = true;
        widget.onReady?.call(controller.value.duration);
      }
      _syncPlayback();
      if (mounted && token == _loadToken) setState(() {});
    } catch (error) {
      if (mounted && token == _loadToken) {
        setState(() => _error = error);
        widget.onLoadError?.call();
      }
    }
  }

  void _onTick() {
    final controller = _controller;
    final onProgress = widget.onProgress;
    if (controller == null ||
        !controller.value.isInitialized ||
        onProgress == null) {
      return;
    }
    final total = controller.value.duration.inMilliseconds;
    if (total <= 0) return;
    final start = widget.seekTo ?? 0;
    final position = controller.value.position.inMilliseconds;
    final window =
        (widget.progressWindowMs ?? (total - start)).clamp(1, 1 << 30);
    final elapsed = (position - start).clamp(0, window);
    onProgress(elapsed / window);
  }

  double get _targetVolume {
    if (widget.muted) return 0.0;
    final volume = widget.volume;
    if (volume == null) return 1.0;
    return volume.clamp(0.0, 1.0);
  }

  void _syncPlayback() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (controller.value.volume != _targetVolume) {
      controller.setVolume(_targetVolume);
    }
    final speed = widget.playbackSpeed;
    if (speed != null &&
        speed > 0 &&
        (controller.value.playbackSpeed - speed).abs() > 0.01) {
      controller.setPlaybackSpeed(speed);
    }
    if (widget.playing && !controller.value.isPlaying) {
      controller.play();
    } else if (!widget.playing && controller.value.isPlaying) {
      controller.pause();
    }
  }

  void _disposeController() {
    final controller = _controller;
    _controller = null;
    controller?.removeListener(_onTick);
    controller?.dispose();
  }

  @override
  void dispose() {
    _loadToken++;
    _disposeController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (_error != null) {
      return _PosterOrError(poster: widget.poster, fit: widget.fit);
    }
    if (controller == null || !controller.value.isInitialized) {
      return widget.poster == null
          ? const StoryMediaShimmer()
          : ColoredBox(
              color: const Color(0xFF101010),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const StoryMediaShimmer(),
                  CachedNetImage(
                    widget.poster!,
                    fit: widget.fit,
                    gaplessPlayback: false,
                    cacheWidth: 1080,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ],
              ),
            );
    }
    return ClipRect(
      clipBehavior: Clip.hardEdge,
      child: ColoredBox(
        color: const Color(0xFF101010),
        child: FittedBox(
          fit: widget.fit,
          clipBehavior: Clip.hardEdge,
          child: SizedBox(
            width: controller.value.size.width,
            height: controller.value.size.height,
            child: VideoPlayer(controller),
          ),
        ),
      ),
    );
  }
}

class _PosterOrError extends StatelessWidget {
  const _PosterOrError({this.poster, this.fit = BoxFit.contain});

  final String? poster;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (poster == null) return const ColoredBox(color: Color(0xFF101010));
    return ColoredBox(
      color: const Color(0xFF101010),
      child: CachedNetImage(
        poster!,
        fit: fit,
        gaplessPlayback: false,
        cacheWidth: 1080,
        errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF101010)),
      ),
    );
  }
}
