// lib/app/pages/customer/story_viewer_mobile_view.dart
//
// Viewer موبایل — تمام‌صفحهٔ Edge-to-Edge، جابه‌جایی آنی بدون تعویض Route،
// Gesture یکپارچه (tap فیزیکی L/R / long-press / swipe)، یک اسلاید در هر لحظه،
// precache مجاور، pause در پس‌زمینه، بازگردانی System UI هنگام خروج.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/system_chrome.dart';
import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/comments/widgets/comment_section.dart';
import 'package:smart_admin_app/shared/story/widgets/story_engine/story_media_view.dart';
import 'package:smart_admin_app/shared/story/pages/story_viewer_desktop_view.dart';
import 'package:smart_admin_app/shared/story/pages/story_viewer_shared.dart';

/// صفحهٔ Viewer موبایل — یک استوری کامل با اسلایدهای خودش.
class StoryViewerMobileView extends StatefulWidget {
  const StoryViewerMobileView({
    super.key,
    required this.storyId,
    this.entries = const [],
    this.entryIndex,
  });

  static const String route = '/customer-dashboard/story';

  final int storyId;
  final List<StoryFeedEntry> entries;
  final int? entryIndex;

  @override
  State<StoryViewerMobileView> createState() => StoryViewerMobileViewState();
}

class StoryViewerMobileViewState extends State<StoryViewerMobileView>
    with WidgetsBindingObserver {
  late int _storyId = widget.storyId;
  late int? _entryIndex = widget.entryIndex;
  late StoryPlaybackController _controller = StoryPlaybackController(
    storyId: _storyId,
  );
  bool _closing = false;
  bool _switching = false;
  int _switchToken = 0;

  /// شناسهٔ اسلایدِ در حال نمایش — فقط یک رسانه روی صفحه.
  int? _visibleItemId;

  /// جلوگیری از چند انتقال هم‌زمان با tap سریع.
  bool _navLocked = false;
  Timer? _navUnlockTimer;

  /// اگر قبل از باز شدن Viewer pause دستی نبود، با lifecycle pause شد.
  bool _pausedByLifecycle = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(applyStoryChrome());
    _bindController();
    final entry = _tappedEntry;
    if (entry != null) _controller.markFeatured(entry.isFeatured);
    _controller.load();
  }

  void _bindController() {
    _controller.addListener(_onControllerChanged);
  }

  StoryFeedEntry? get _tappedEntry {
    final index = _entryIndex;
    if (index == null || index < 0 || index >= widget.entries.length) {
      return null;
    }
    return widget.entries[index];
  }

  StoryFeedEntry? get _nextEntry {
    final index = _entryIndex ?? -1;
    for (var i = index + 1; i < widget.entries.length; i++) {
      final entry = widget.entries[i];
      if (!entry.isExpired) return entry;
    }
    return null;
  }

  StoryFeedEntry? get _previousEntry {
    final index = _entryIndex ?? widget.entries.length;
    for (var i = index - 1; i >= 0; i--) {
      final entry = widget.entries[i];
      if (!entry.isExpired) return entry;
    }
    return null;
  }

  void _onControllerChanged() {
    if (!mounted) return;
    if (_controller.finished && !_closing && !_switching) {
      unawaited(_finishOrAdvance());
      return;
    }
    final failure = _controller.takeWriteFailure();
    if (failure.isNotEmpty) showStoryWriteFailure(context, failure);
    final currentId = _controller.current?.id;
    if (currentId != null && currentId != _visibleItemId) {
      _visibleItemId = currentId;
    }
    setState(() {});
    if (!_controller.loading && _controller.current != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _controller.preloadAdjacent(context);
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_closing || _switching) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (!_controller.paused) {
        _pausedByLifecycle = true;
        _controller.holdToPause();
      }
      return;
    }
    if (state == AppLifecycleState.resumed) {
      unawaited(applyStoryChrome());
      if (_pausedByLifecycle) {
        _pausedByLifecycle = false;
        _controller.releasePause();
      }
    }
  }

  void _lockNavBriefly() {
    _navLocked = true;
    _navUnlockTimer?.cancel();
    _navUnlockTimer = Timer(const Duration(milliseconds: 280), () {
      _navLocked = false;
    });
  }

  Future<void> _switchTo(StoryFeedEntry entry) async {
    if (_switching || _closing) return;
    final idx = widget.entries.indexWhere((e) => e.storyId == entry.storyId);
    final token = ++_switchToken;
    _switching = true;
    final old = _controller;
    old.removeListener(_onControllerChanged);
    // توقف/گزارش بلاک نکند تا جابه‌جایی آنی بماند.
    unawaited(() async {
      await old.stop();
      old.dispose();
    }());
    _closing = false;
    _visibleItemId = null;
    _pausedByLifecycle = false;
    _storyId = entry.storyId;
    _entryIndex = idx < 0 ? null : idx;
    _controller = StoryPlaybackController(storyId: _storyId);
    _bindController();
    _controller.markFeatured(entry.isFeatured);
    if (mounted) setState(() {});
    await _controller.load();
    if (!mounted || token != _switchToken) return;
    _switching = false;
    if (mounted) setState(() {});
  }

  Future<void> _finishOrAdvance() async {
    if (_closing || _switching) return;
    final next = _nextEntry;
    if (next == null) {
      _closing = true;
      await _controller.stop();
      if (!mounted) return;
      closeAllStoryViewers(context);
      return;
    }
    await _switchTo(next);
  }

  Future<void> _goPreviousStoryOrSlide() async {
    if (_switching || _closing || _navLocked) return;
    _lockNavBriefly();
    if (_controller.index > 0) {
      _controller.goPrevious();
      return;
    }
    final prev = _previousEntry;
    if (prev != null) {
      await _switchTo(prev);
      return;
    }
    _controller.goPrevious();
  }

  Future<void> _goNextStoryOrSlide() async {
    if (_switching || _closing || _navLocked) return;
    _lockNavBriefly();
    if (_controller.index < _controller.itemCount - 1) {
      _controller.goNext();
      return;
    }
    final next = _nextEntry;
    if (next != null) {
      await _switchTo(next);
      return;
    }
    _controller.goNext();
  }

  Future<void> _goPreviousUser() async {
    if (_switching || _closing || _navLocked) return;
    _lockNavBriefly();
    final prev = _previousEntry;
    if (prev != null) await _switchTo(prev);
  }

  Future<void> _goNextUser() async {
    if (_switching || _closing || _navLocked) return;
    _lockNavBriefly();
    final next = _nextEntry;
    if (next != null) {
      await _switchTo(next);
      return;
    }
    await _finishOrAdvance();
  }

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    await _controller.stop();
    if (!mounted) return;
    closeAllStoryViewers(context);
  }

  Future<void> _restoreChrome() => applyAppChrome();

  @override
  void dispose() {
    _switchToken++;
    _navUnlockTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    // بازگردانی کروم اپ — async؛ fire-and-forget.
    unawaited(_restoreChrome());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = _controller.current;
    // بارگذاری اولیه با shimmer است؛ پنل فقط برای خطا/انقضا.
    final showBlockPanel = !_switching &&
        (_controller.error.isNotEmpty || _controller.isExpired) &&
        !_controller.finished;
    final interactive = !_switching &&
        !_controller.loading &&
        _controller.error.isEmpty &&
        !_controller.isExpired &&
        !_controller.finished &&
        item != null;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final padding = MediaQuery.paddingOf(context);
    final topSafe = padding.top;
    final bottomSafe = padding.bottom;

    // نوار وضعیت و نوار ناوبری = سیاه؛ استوری فقط بین آن‌ها (بین دو خط قرمز ماکت).
    final bottomChrome = keyboardInset > 0 ? keyboardInset : bottomSafe;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.black,
        statusBarBrightness: Brightness.dark,
        statusBarIconBrightness: Brightness.light,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarColor: Colors.black,
        systemNavigationBarDividerColor: Colors.black,
        systemNavigationBarContrastEnforced: false,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: Colors.black,
        resizeToAvoidBottomInset: false,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // بالای خط قرمز اول: فقط سیاه (status bar).
            ColoredBox(
              color: Colors.black,
              child: SizedBox(height: topSafe, width: double.infinity),
            ),
            Expanded(
              child: ColoredBox(
                color: Colors.black,
                child: Stack(
                  fit: StackFit.expand,
                  clipBehavior: Clip.hardEdge,
                  children: [
                    const ColoredBox(color: Colors.black),
                    // یک محتوای اصلی؛ بدون لایهٔ تکراری زیر تصویر/ویدیو.
                    if (item != null)
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 160),
                        switchInCurve: Curves.easeOut,
                        switchOutCurve: Curves.easeIn,
                        layoutBuilder: (currentChild, previousChildren) {
                          return Stack(
                            fit: StackFit.expand,
                            clipBehavior: Clip.hardEdge,
                            children: [
                              if (previousChildren.isNotEmpty)
                                previousChildren.last,
                              ?currentChild,
                            ],
                          );
                        },
                        transitionBuilder: (child, animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: child,
                          );
                        },
                        child: StorySlideView(
                          key: ValueKey('slide-${item.id}'),
                          controller: _controller,
                          item: item,
                          live: interactive && !_controller.paused,
                          // یک رسانهٔ اصلی تمام فضای محتوا (محدودهٔ قرمز) را پر کند.
                          cover: true,
                          mediaFit: BoxFit.cover,
                        ),
                      ),
                    if ((_switching || _controller.loading) && !showBlockPanel)
                      const Positioned.fill(
                        child: IgnorePointer(child: StoryMediaShimmer()),
                      ),
                    if (interactive && !_controller.waitsForInteraction)
                      Positioned.fill(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 72, bottom: 8),
                          child: _StoryGestureSurface(
                            onNext: () => unawaited(_goNextStoryOrSlide()),
                            onPrevious: () =>
                                unawaited(_goPreviousStoryOrSlide()),
                            onHoldStart: _controller.holdToPause,
                            onHoldEnd: _controller.releasePause,
                            onSwipeHorizontalNext: () =>
                                unawaited(_goNextStoryOrSlide()),
                            onSwipeHorizontalPrevious: () =>
                                unawaited(_goPreviousStoryOrSlide()),
                            onSwipeVerticalNextUser: () =>
                                unawaited(_goNextUser()),
                            onSwipeVerticalPreviousUser: () =>
                                unawaited(_goPreviousUser()),
                          ),
                        ),
                      ),
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: StoryTopOverlay(
                        controller: _controller,
                        onClose: _close,
                      ),
                    ),
                    if (showBlockPanel)
                      Positioned.fill(
                        child: ColoredBox(
                          color: Colors.black.withValues(alpha: 0.72),
                          child: StoryStatePanel(
                            controller: _controller,
                            onRetry: _controller.retry,
                            onClose: _close,
                            onNextStory: _nextEntry == null
                                ? null
                                : () => unawaited(_finishOrAdvance()),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            // پایین خط قرمز دوم: کنترل‌ها روی سیاه (خارج از تصویر استوری).
            ColoredBox(
              color: Colors.black,
              child: Padding(
                padding: EdgeInsets.only(bottom: bottomChrome),
                child: (interactive || (_switching && item != null))
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                        child: _BottomControls(
                          controller: _controller,
                          storyId: _storyId,
                          showInteractionHint: _controller.waitsForInteraction,
                        ),
                      )
                    : const SizedBox(height: 8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// کنترل‌های پایین — لمس‌شان Gesture استوری را فعال نمی‌کند.
class _BottomControls extends StatelessWidget {
  const _BottomControls({
    required this.controller,
    required this.storyId,
    required this.showInteractionHint,
  });

  final StoryPlaybackController controller;
  final int storyId;
  final bool showInteractionHint;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          StoryCtaButton(controller: controller),
          if (showInteractionHint) ...[
            const SizedBox(height: 10),
            const _InteractionHint(),
          ],
          // فقط نظر + لایک — بدون StoryReactionBar و بدون شیر.
          const SizedBox(height: 10),
          StoryEngagementBar(
            key: ValueKey('engage-$storyId'),
            storyId: storyId,
            onFocusChanged: (focused) {
              if (focused) {
                controller.holdToPause();
              } else {
                controller.releasePause();
              }
            },
          ),
        ],
      ),
    );
  }
}

/// سطح لمسی یکپارچه — tap فیزیکی، long-press، swipe افقی/عمودی.
///
/// مختصات **سراسری صفحه** (نه Directionality):
/// نیمهٔ راست فیزیکی = قبلی، نیمهٔ چپ فیزیکی = بعدی (برعکس اینستاگرام).
class _StoryGestureSurface extends StatefulWidget {
  const _StoryGestureSurface({
    required this.onNext,
    required this.onPrevious,
    required this.onHoldStart,
    required this.onHoldEnd,
    required this.onSwipeHorizontalNext,
    required this.onSwipeHorizontalPrevious,
    required this.onSwipeVerticalNextUser,
    required this.onSwipeVerticalPreviousUser,
  });

  final VoidCallback onNext;
  final VoidCallback onPrevious;
  final VoidCallback onHoldStart;
  final VoidCallback onHoldEnd;
  final VoidCallback onSwipeHorizontalNext;
  final VoidCallback onSwipeHorizontalPrevious;
  final VoidCallback onSwipeVerticalNextUser;
  final VoidCallback onSwipeVerticalPreviousUser;

  @override
  State<_StoryGestureSurface> createState() => _StoryGestureSurfaceState();
}

class _StoryGestureSurfaceState extends State<_StoryGestureSurface> {
  static const double _tapSlop = 18;
  static const double _swipeThreshold = 56;
  static const Duration _holdDelay = Duration(milliseconds: 140);

  int? _pointer;
  Offset? _originGlobal;
  bool _holding = false;
  bool _swiped = false;
  Timer? _holdTimer;

  void _clearHoldTimer() {
    _holdTimer?.cancel();
    _holdTimer = null;
  }

  void _endHoldIfNeeded() {
    if (_holding) {
      _holding = false;
      widget.onHoldEnd();
    }
  }

  void _onDown(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _originGlobal = event.position;
    _holding = false;
    _swiped = false;
    _clearHoldTimer();
    _holdTimer = Timer(_holdDelay, () {
      if (_pointer == null || _swiped) return;
      _holding = true;
      widget.onHoldStart();
    });
  }

  void _onMove(PointerMoveEvent event) {
    if (event.pointer != _pointer || _originGlobal == null) return;
    final delta = event.position - _originGlobal!;
    if (delta.distance <= _tapSlop) return;
    _clearHoldTimer();
    if (_holding) {
      _endHoldIfNeeded();
    }
    if (_swiped) return;
    final dx = delta.dx;
    final dy = delta.dy;
    if (dx.abs() >= _swipeThreshold && dx.abs() > dy.abs()) {
      _swiped = true;
      // برعکس قبل: انگشت به چپ → قبلی؛ به راست → بعدی.
      if (dx < 0) {
        widget.onSwipeHorizontalPrevious();
      } else {
        widget.onSwipeHorizontalNext();
      }
      return;
    }
    if (dy.abs() >= _swipeThreshold && dy.abs() > dx.abs()) {
      _swiped = true;
      // انگشت به بالا → کاربر بعدی؛ به پایین → کاربر قبلی.
      if (dy < 0) {
        widget.onSwipeVerticalNextUser();
      } else {
        widget.onSwipeVerticalPreviousUser();
      }
    }
  }

  void _onUp(PointerUpEvent event) {
    if (event.pointer != _pointer) return;
    final origin = _originGlobal;
    _clearHoldTimer();
    final wasHolding = _holding;
    final wasSwiped = _swiped;
    _endHoldIfNeeded();
    _pointer = null;
    _originGlobal = null;
    _swiped = false;
    if (wasHolding || wasSwiped || origin == null) return;
    // tap فیزیکی: راست = قبلی، چپ = بعدی (خواستهٔ کاربر؛ برعکس حالت قبل).
    final width = MediaQuery.sizeOf(context).width;
    if (origin.dx >= width * 0.5) {
      widget.onPrevious();
    } else {
      widget.onNext();
    }
  }

  void _onCancel(PointerCancelEvent event) {
    if (event.pointer != _pointer) return;
    _clearHoldTimer();
    _endHoldIfNeeded();
    _pointer = null;
    _originGlobal = null;
    _swiped = false;
  }

  @override
  void dispose() {
    _clearHoldTimer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _onDown,
      onPointerMove: _onMove,
      onPointerUp: _onUp,
      onPointerCancel: _onCancel,
      child: const SizedBox.expand(),
    );
  }
}

class _InteractionHint extends StatelessWidget {
  const _InteractionHint();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        'برای ادامه، یکی از گزینه‌ها را انتخاب کنید.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 12.5,
          color: Colors.white.withValues(alpha: 0.85),
        ),
      ),
    );
  }
}

class StoryViewerResponsive extends StatelessWidget {
  const StoryViewerResponsive({
    super.key,
    required this.storyId,
    this.entries = const [],
    this.entryIndex,
  });

  static const double desktopBreakpoint = kStoryDesktopBreakpoint;

  final int storyId;
  final List<StoryFeedEntry> entries;
  final int? entryIndex;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= desktopBreakpoint;
    return wide
        ? StoryViewerDesktopView(
            storyId: storyId,
            entries: entries,
            entryIndex: entryIndex,
          )
        : StoryViewerMobileView(
            storyId: storyId,
            entries: entries,
            entryIndex: entryIndex,
          );
  }
}

/// نام Route برای تشخیص و بستن یک‌جای همهٔ Viewerها.
const String kStoryViewerRouteName = 'story-viewer';

/// همهٔ صفحات Viewer بازشده را می‌بندد (rootNavigator).
void closeAllStoryViewers(BuildContext context) {
  final nav = Navigator.of(context, rootNavigator: true);
  nav.popUntil((route) => route.settings.name != kStoryViewerRouteName);
}

Future<void> openStoryViewer(
  BuildContext context, {
  required int storyId,
  List<StoryFeedEntry> entries = const [],
  int? entryIndex,
  bool replace = false,
}) {
  final page = StoryViewerResponsive(
    storyId: storyId,
    entries: entries,
    entryIndex: entryIndex,
  );
  final route = MaterialPageRoute<void>(
    settings: const RouteSettings(name: kStoryViewerRouteName),
    builder: (_) => page,
  );
  final nav = Navigator.of(context, rootNavigator: true);
  final alreadyOpen =
      ModalRoute.of(context)?.settings.name == kStoryViewerRouteName;
  // جابه‌جایی بین استوری‌ها داخل State است؛ Route تازه نساز.
  if (alreadyOpen && !replace) return Future<void>.value();
  if (replace || alreadyOpen) {
    return nav.pushReplacement(route);
  }
  return nav.push(route);
}
