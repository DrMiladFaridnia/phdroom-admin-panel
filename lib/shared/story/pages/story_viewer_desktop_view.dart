// lib/app/pages/customer/story_viewer_desktop_view.dart
//
// Viewer دسکتاپ — همان ماشین حالتِ `StoryPlaybackController` و همان
// `StoryCanvas`؛ این‌جا فقط چیدمان عوض می‌شود: کادر ۹:۱۶ وسط صفحهٔ تیره،
// فلش‌ها بیرون از قاب، کامنت زیر تصویر.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/comments/widgets/comment_section.dart';
import 'package:smart_admin_app/shared/story/pages/story_viewer_mobile_view.dart' show closeAllStoryViewers;
import 'package:smart_admin_app/shared/story/pages/story_viewer_shared.dart';

class _StoryNextIntent extends Intent {
  const _StoryNextIntent();
}

class _StoryPreviousIntent extends Intent {
  const _StoryPreviousIntent();
}

class _StoryPauseIntent extends Intent {
  const _StoryPauseIntent();
}

class _StoryCloseIntent extends Intent {
  const _StoryCloseIntent();
}

class StoryViewerDesktopView extends StatefulWidget {
  const StoryViewerDesktopView({
    super.key,
    required this.storyId,
    this.entries = const [],
    this.entryIndex,
  });

  final int storyId;
  final List<StoryFeedEntry> entries;
  final int? entryIndex;

  @override
  State<StoryViewerDesktopView> createState() => StoryViewerDesktopViewState();
}

class StoryViewerDesktopViewState extends State<StoryViewerDesktopView> {
  late int _storyId = widget.storyId;
  late int? _entryIndex = widget.entryIndex;
  late StoryPlaybackController _controller = StoryPlaybackController(
    storyId: _storyId,
  );
  final FocusNode _stageFocus = FocusNode();
  bool _closing = false;
  bool _switching = false;
  int _switchToken = 0;

  @override
  void initState() {
    super.initState();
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
    setState(() {});
    if (!_controller.loading && _controller.current != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _controller.preloadAdjacent(context);
      });
    }
  }

  Future<void> _switchTo(StoryFeedEntry entry) async {
    if (_switching || _closing) return;
    final idx = widget.entries.indexWhere((e) => e.storyId == entry.storyId);
    final token = ++_switchToken;
    _switching = true;
    final old = _controller;
    old.removeListener(_onControllerChanged);
    // گزارش شبکه جابه‌جایی را بلاک نکند.
    unawaited(() async {
      await old.stop();
      old.dispose();
    }());
    _closing = false;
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
    if (_switching || _closing) return;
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
    if (_switching || _closing) return;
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

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    await _controller.stop();
    if (!mounted) return;
    closeAllStoryViewers(context);
  }

  @override
  void dispose() {
    _switchToken++;
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    _stageFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showBlockPanel = !_switching &&
        (_controller.loading ||
            _controller.error.isNotEmpty ||
            _controller.isExpired) &&
        !_controller.finished;
    final interactive = !_switching &&
        !_controller.loading &&
        _controller.error.isEmpty &&
        !_controller.isExpired &&
        !_controller.finished;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Shortcuts(
        shortcuts: <ShortcutActivator, Intent>{
          const SingleActivator(LogicalKeyboardKey.arrowLeft):
              const _StoryNextIntent(),
          const SingleActivator(LogicalKeyboardKey.arrowRight):
              const _StoryPreviousIntent(),
          const SingleActivator(LogicalKeyboardKey.space):
              const _StoryPauseIntent(),
          const SingleActivator(LogicalKeyboardKey.escape):
              const _StoryCloseIntent(),
        },
        child: Actions(
          actions: <Type, Action<Intent>>{
            _StoryNextIntent: CallbackAction<_StoryNextIntent>(
              onInvoke: (_) {
                unawaited(_goNextStoryOrSlide());
                return null;
              },
            ),
            _StoryPreviousIntent: CallbackAction<_StoryPreviousIntent>(
              onInvoke: (_) {
                unawaited(_goPreviousStoryOrSlide());
                return null;
              },
            ),
            _StoryPauseIntent: CallbackAction<_StoryPauseIntent>(
              onInvoke: (_) => _controller.togglePause(),
            ),
            _StoryCloseIntent: CallbackAction<_StoryCloseIntent>(
              onInvoke: (_) => _close(),
            ),
          },
          child: Focus(
            autofocus: true,
            focusNode: _stageFocus,
            child: Stack(
              fit: StackFit.expand,
              children: [
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                    child: _Stage(
                      controller: _controller,
                      storyId: _storyId,
                      interactive: interactive,
                      showBlockPanel: showBlockPanel,
                      onClose: _close,
                      onNextStory: _nextEntry == null
                          ? null
                          : () => unawaited(_finishOrAdvance()),
                      onNext: () => unawaited(_goNextStoryOrSlide()),
                      onPrevious: () => unawaited(_goPreviousStoryOrSlide()),
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  top: 12,
                  child: _ScreenCloseButton(onTap: _close),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// صحنه: فلش‌ها بیرون قاب، تصویر پر، کامنت زیر تصویر.
class _Stage extends StatelessWidget {
  const _Stage({
    required this.controller,
    required this.storyId,
    required this.interactive,
    required this.showBlockPanel,
    required this.onClose,
    required this.onNextStory,
    required this.onNext,
    required this.onPrevious,
  });

  final StoryPlaybackController controller;
  final int storyId;
  final bool interactive;
  final bool showBlockPanel;
  final VoidCallback onClose;
  final VoidCallback? onNextStory;
  final VoidCallback onNext;
  final VoidCallback onPrevious;

  @override
  Widget build(BuildContext context) {
    final item = controller.current;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // RTL: اول = راست فیزیکی = قبلی. فلش برعکسِ نسخهٔ قبل.
              if (interactive)
                _OutsideNavButton(
                  icon: Icons.chevron_left_rounded,
                  tooltip: 'قبلی',
                  onTap: onPrevious,
                ),
              Expanded(
                child: StoryFrame(
                  borderRadius: 18,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    clipBehavior: Clip.hardEdge,
                    child: Stack(
                      fit: StackFit.expand,
                      clipBehavior: Clip.hardEdge,
                      children: [
                        const ColoredBox(color: Color(0xFF101010)),
                        if (item != null)
                          StorySlideView(
                            key: ValueKey('slide-${item.id}'),
                            controller: controller,
                            item: item,
                            live: interactive && !controller.paused,
                            // داخل قاب ۹:۱۶ بدون نوار کناریِ خالی/تکرار.
                            mediaFit: BoxFit.cover,
                          ),
                        PositionedDirectional(
                          top: 0,
                          start: 0,
                          end: 0,
                          child: StoryTopOverlay(
                            controller: controller,
                            barHeight: 4,
                            barGap: 6,
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                          ),
                        ),
                        if (showBlockPanel)
                          Positioned.fill(
                            child: ColoredBox(
                              color: Colors.black.withValues(alpha: 0.72),
                              child: StoryStatePanel(
                                controller: controller,
                                onRetry: controller.retry,
                                onClose: onClose,
                                onNextStory: onNextStory,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              // RTL: آخر = چپ فیزیکی = بعدی.
              if (interactive)
                _OutsideNavButton(
                  icon: Icons.chevron_right_rounded,
                  tooltip: 'بعدی',
                  onTap: onNext,
                ),
            ],
          ),
        ),
        // کامنت / لایک / CTA — زیر تصویر، نه روی آن.
        if (interactive) ...[
          const SizedBox(height: 12),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  StoryCtaButton(controller: controller),
                  if (controller.waitsForInteraction) ...[
                    const SizedBox(height: 8),
                    const _InteractionHint(),
                  ],
                  const SizedBox(height: 8),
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
            ),
          ),
        ],
        const SizedBox(height: 12),
        const _KeyboardHint(),
      ],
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

class _KeyboardHint extends StatelessWidget {
  const _KeyboardHint();

  @override
  Widget build(BuildContext context) {
    return Text(
      'با کلیدهای چپ و راست بین اسلایدها جابه‌جا شوید؛ فاصله پخش را متوقف می‌کند و Esc صفحه را می‌بندد.',
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 12,
        color: Colors.white.withValues(alpha: 0.7),
      ),
    );
  }
}

class _ScreenCloseButton extends StatelessWidget {
  const _ScreenCloseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.45),
      shape: const CircleBorder(),
      child: IconButton(
        onPressed: onTap,
        tooltip: 'بستن',
        iconSize: 24,
        icon: const Icon(Icons.close_rounded, color: Colors.white),
      ),
    );
  }
}

/// فلش بیرون از قاب استوری (فقط دسکتاپ).
class _OutsideNavButton extends StatelessWidget {
  const _OutsideNavButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Material(
        color: Colors.white.withValues(alpha: 0.14),
        shape: const CircleBorder(),
        child: IconButton(
          onPressed: onTap,
          tooltip: tooltip,
          iconSize: 28,
          icon: Icon(icon, color: Colors.white),
        ),
      ),
    );
  }
}
