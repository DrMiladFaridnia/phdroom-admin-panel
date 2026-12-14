// lib/app/pages/customer/story_viewer_shared.dart
//
// تنها پیاده‌سازیِ «ماشین حالت پخش استوری» در پروژه. صفحهٔ موبایل و صفحهٔ
// دسکتاپ فقط دو چیدمان از همین یک کنترل‌کننده و همین یک دستهٔ ویجت‌اند؛
// هیچ‌کدام تایمر، گزارش پیشرفت، تعامل، واکنش یا مقصد CTA را دوباره
// نمی‌سازد.
//
// سه قانونی که این فایل نگه می‌دارد:
// ۱) هر عدد و هر متنی که کاربر می‌بیند از `StoryApiService` می‌آید (برچسب
//    واکنش‌ها را سرور فارسی می‌فرستد؛ کلاینت چیزی ترجمه نمی‌کند).
// ۲) برای مسیرهای بیننده هیچ قلمرو و هیچ هویتی ارسال نمی‌شود —
//    `StoryScope.none.query` نقشهٔ خالی می‌دهد و توکن را `AuthInterceptor`
//    می‌چسباند.
// ۳) رندر فقط با `StoryCanvas` است، حتی تصویرک‌های نوار کناری دسکتاپ.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/mobile_states/mobile_states.dart';
import 'package:smart_admin_app/shared/story/widgets/story_engine/story_engine.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_entry.dart';

/// نسبت کادر استاندارد استوری (۹:۱۶) — هر دو چیدمان همین را می‌خوانند.
const double kStoryFrameAspect = 9 / 16;

/// از این عرض به بالا، چیدمان دسکتاپ.
const double kStoryDesktopBreakpoint = 900;

/// یک بخشِ پخش‌شوندهٔ اسلاید. برای ویدیوی بلندتر از ۳۰ ثانیه، هر ۳۰ ثانیه یک
/// بخش جدا می‌شود (اسلایدِ مستقل در نوار پیشرفت)؛ بقیهٔ اسلایدها یک بخشِ
/// کامل‌اند.
class StoryPlaySegment {
  const StoryPlaySegment({
    required this.item,
    this.startOffsetMs = 0,
    this.durationMs,
  });

  final StoryViewerItem item;

  /// جابه‌جاییِ شروع پخشِ ویدیو (میلی‌ثانیه).
  final int startOffsetMs;

  /// مدت این بخش (میلی‌ثانیه)؛ null یعنی همان مدتِ خودِ اسلاید.
  final int? durationMs;

  int get effectiveDurationMs => durationMs ?? item.durationMs;

  bool get isVideo => item.itemType == 'VIDEO';

  /// آخرین بخشِ همان اسلاید است؟ گزارشِ «تکمیل» فقط برای آن معنا دارد.
  bool isLastOf(int totalParts) =>
      startOffsetMs + effectiveDurationMs >= item.durationMs ||
      (durationMs == null && item.durationMs <= 30000);
}

/// اندازهٔ هر پارت در *نمایش*: ویدیوی بلندتر از ۳۰ ثانیه به پارت‌های ۳۰
/// ثانیه‌ای می‌شکند و هر پارت یک بخشِ پخش‌شوندهٔ مستقل (اسلایدِ جدا در نوار
/// پیشرفت) است. ادیتور این کار را *نمی‌کند*: روی سرور همان یک فایل، یک
/// اسلاید می‌ماند.
const int kStoryPartMs = 30000;

/// بخش‌های پخشِ یک فهرست اسلاید — تابعیِ خالص (بی‌شبکه، بی‌ویجت) تا تقسیمِ
/// نمایشی سنجیدنی بماند.
List<StoryPlaySegment> storyPlaySegments(List<StoryViewerItem> items) {
  final out = <StoryPlaySegment>[];
  for (final item in items) {
    if (item.itemType == 'VIDEO' && item.durationMs > kStoryPartMs) {
      final parts = (item.durationMs / kStoryPartMs).ceil();
      for (var i = 0; i < parts; i++) {
        final start = i * kStoryPartMs;
        final remaining = item.durationMs - start;
        out.add(
          StoryPlaySegment(
            item: item,
            startOffsetMs: start,
            durationMs: math.min(kStoryPartMs, remaining),
          ),
        );
      }
    } else {
      out.add(StoryPlaySegment(item: item));
    }
  }
  return out;
}

/// سطحِ کروکیٔ Viewer (کارت کنار کادر در دسکتاپ) — همان توکن پروژه.
Color storyOverlayColor(BuildContext context) => context.cardBackground;

/// آگاهی فارسی روی صفحه — همان Toast مشترک پروژه.
void storyNotice(BuildContext context, String message) {
  ToastService().showInfo(context, message);
}

// ---------------------------------------------------------------------------
//  ماشین حالت پخش
// ---------------------------------------------------------------------------

/// نتیجهٔ کلیک روی دکمهٔ اقدام: سرور مقصد را از رکورد می‌خواند، این‌جا فقط
/// «چه کار کنیم» اعلام می‌شود. مقصد ناشناخته = پیام فارسی، نه ناوبری جعلی.
class StoryCtaOutcome {
  const StoryCtaOutcome._({this.externalUrl, this.route, this.notice});

  const StoryCtaOutcome.openUrl(String url) : this._(externalUrl: url);

  const StoryCtaOutcome.openRoute(String route) : this._(route: route);

  const StoryCtaOutcome.notice(String message) : this._(notice: message);

  final String? externalUrl;
  final String? route;
  final String? notice;

  bool get isNotice => notice != null;
}

/// کنترل‌کنندهٔ مشترک Viewer (موبایل + دسکتاپ).
class StoryPlaybackController extends ChangeNotifier {
  StoryPlaybackController({required this.storyId, StoryApiService? api})
    : _api = api ?? StoryApiService();

  static const Duration _tickStep = Duration(milliseconds: 40);

  final int storyId;
  final StoryApiService _api;

  /// پیشرفت اسلایدٔ جاری (۰..۱). جدا از `notifyListeners` می‌نشیند تا هر
  /// فریم فقط نوار پیشرفت rebuild شود، نه کل بوم.
  final ValueNotifier<double> progress = ValueNotifier<double>(0);

  StoryViewer? _viewer;
  List<StoryViewerItem> _items = const [];
  final List<StoryPlaySegment> _segments = <StoryPlaySegment>[];
  String _error = '';
  String _writeFailure = '';
  bool _loading = true;
  bool _ticking = false;
  bool _paused = false;
  bool _finished = false;
  bool _muted = false;
  bool _seenReported = false;
  bool _featured = false;
  int _index = 0;
  int _serverResumeIndex = 0;

  final Map<int, String> _myReactionByItem = <int, String>{};
  final Set<String> _busyElements = <String>{};

  Timer? _timer;
  final Stopwatch _watch = Stopwatch();
  int _pausedMs = 0;
  int _pauseStartedAt = 0;
  int _loadGeneration = 0;

  /// پیشرفت از پلیر ویدیو — وقتی زنده است، نوار از این منبع می‌خواند.
  bool _videoDrivenProgress = false;

  /// تا آماده شدن اولین فریم تصویر/ویدیو تایمر جلو نمی‌رود (جلوگیری از پرش نوار).
  bool _awaitingMedia = false;

  /// پس از `dispose` هیچ اطلاع‌رسانی‌ای ارسال نمی‌شود؛ بستن خودکارِ پایان
  /// استوری ممکن است در میانهٔ گزارش‌های async صفحه را بردارد.
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  // ------------------------------------------------------------- وضعیت

  bool get loading => _loading;
  String get error => _error;
  StoryViewer? get viewer => _viewer;
  List<StoryViewerItem> get items => _items;
  int get index => _index;
  int get itemCount => _segments.length;
  int get serverResumeIndex => _serverResumeIndex;
  bool get paused => _paused;
  bool get finished => _finished;
  bool get seenReported => _seenReported;
  bool get featured => _featured;

  /// اسلاید رسانه دارد و هنوز اولین فریم نرسیده — UI می‌تواند shimmer نشان دهد.
  bool get awaitingMedia => _awaitingMedia;

  /// خفگیِ صدای ویدیو — پیش‌فرض **باز** (`false`) و کاربر از دکمهٔ هدر عوضش می‌کند.
  bool get muted => _muted;

  StoryViewerItem? get current {
    final segment = currentSegment;
    return segment?.item;
  }

  /// بخشِ پخش‌شوندهٔ جاری — برای ویدیوهای بلند، یکی از پارت‌های ۳۰ ثانیه‌ای.
  StoryPlaySegment? get currentSegment =>
      (_index < 0 || _index >= _segments.length) ? null : _segments[_index];

  /// جابه‌جاییِ شروعِ پخشِ ویدیویِ بخشِ جاری (۰ برای عکس/متن).
  ///
  /// دو چیز جمع می‌شود: پنجرهٔ خودِ اسلاید داخل فایل (`media.start_ms` —
  /// یک ویدیوی بلند روی سرور چند اسلاید شده) و offset بخشِ ۳۰ ثانیه‌ای درون
  /// همان اسلاید (برای استوری‌های قدیمی که هنوز یک اسلایدِ بلندند).
  int get currentVideoOffsetMs =>
      (current?.media.startMs ?? 0) + (currentSegment?.startOffsetMs ?? 0);

  bool get reactionsEnabled => _viewer?.reactionsEnabled ?? false;

  /// «همهٔ اسلایدها دیده شده» — چه سرور بگوید، چه همین نشست تکمیل شود.
  bool get isCompleted => (_viewer?.isCompleted ?? false) || _seenReported;

  /// زمانٔ انقضای استوری (`ends_at`) گذشته باشد.
  bool get isExpired {
    final ends = _viewer?.endsAt;
    return ends != null && ends.isBefore(DateTime.now());
  }

  Duration get itemDuration => Duration(
    milliseconds: math.max(1000, currentSegment?.effectiveDurationMs ?? 1000),
  );

  /// اسلاید نظرسنجی/آزمونٔ بی‌پاسخ دارد؟ تا پاسخ داده نشده تایمر می‌ایستد تا
  /// کاربر وسط رأی دادن از اسلاید رد نشود.
  bool get waitsForInteraction {
    final item = current;
    if (item == null) return false;
    for (final layer in item.doc.layers) {
      if (layer.type != StoryLayerType.poll &&
          layer.type != StoryLayerType.quiz) {
        continue;
      }
      final state = item.interactions[layer.id];
      if (state == null || !state.responded) return true;
    }
    return false;
  }

  int get elapsedMs =>
      (_watch.isRunning ? _watch.elapsedMilliseconds : 0) - _pausedMs;

  double get itemProgress {
    final total = itemDuration.inMilliseconds;
    if (total <= 0) return _finished ? 1 : 0;
    return (math.max(0, elapsedMs) / total).clamp(0.0, 1.0).toDouble();
  }

  // ------------------------------------------------------------- بارگذاری

  Future<void> load() async {
    final generation = ++_loadGeneration;
    _loading = true;
    _error = '';
    _finished = false;
    _videoDrivenProgress = false;
    _timer?.cancel();
    _timer = null;
    _notify();
    try {
      final loaded = await _api.story(storyId, StoryScope.none);
      if (_disposed || generation != _loadGeneration) return;
      _viewer = loaded;
      final sorted = [...loaded.items]
        ..sort((a, b) => a.order.compareTo(b.order));
      _items = sorted;
      _rebuildSegments();
      // همیشه از اسلاید اول (قطعهٔ سمت چپ نوار) شروع کن — نه نقطهٔ resume.
      _index = 0;
      _error = _segments.isEmpty ? 'این استوری هنوز اسلاید فعالی ندارد.' : '';
    } on CommerceApiException catch (e) {
      if (_disposed || generation != _loadGeneration) return;
      _error = e.message;
    } catch (e) {
      if (_disposed || generation != _loadGeneration) return;
      _error = 'دریافت استوری ممکن نشد.';
    }
    if (_disposed || generation != _loadGeneration) return;
    _loading = false;
    if (_segments.isNotEmpty) _startItem();
    unawaited(_applyResumePoint());
  }

  /// URLهای تصویر/پوستر اسلایدهای مجاور برای precache.
  List<String> adjacentMediaUrls({int radius = 1}) {
    if (_items.isEmpty) return const [];
    final urls = <String>{};
    final currentItemIndex = current == null
        ? 0
        : _items.indexWhere((item) => item.id == current!.id);
    final center = currentItemIndex < 0 ? _index : currentItemIndex;
    for (var i = center - radius; i <= center + radius; i++) {
      if (i < 0 || i >= _items.length || i == center) continue;
      final still = _items[i].media.still;
      final resolved = MediaUrl.resolve(still);
      if (resolved != null) urls.add(resolved);
    }
    return urls.toList(growable: false);
  }

  /// precache تصاویر مجاور — جابه‌جایی سریع‌تر بدون دانلود دوباره.
  void preloadAdjacent(BuildContext context, {int radius = 1}) {
    for (final url in adjacentMediaUrls(radius: radius)) {
      precacheImage(NetworkImage(url), context);
    }
  }

  /// اسلایدها را به بخش‌های پخش می‌شکند (ویدیوی بلند → پارت‌های ۳۰ ثانیه‌ای).
  void _rebuildSegments() {
    _segments
      ..clear()
      ..addAll(storyPlaySegments(_items));
  }

  Future<void> retry() => load();

  /// خوراک را تازه نمی‌کند؛ فقط نشانٔ «ویژه» را از همان سطری که کاربر لمس کرده
  /// به هدر منتقل می‌کند (`StoryViewer` این پرچم را ندارد، `StoryFeedEntry` دارد).
  void markFeatured(bool value) {
    if (_featured == value) return;
    _featured = value;
    _notify();
  }

  /// نقطهٔ ادامه — `resume/` ترتیب رسمی اسلایدها و شاخص ادامه را می‌دهد.
  Future<void> _applyResumePoint() async {
    final StoryResumePoint point;
    try {
      point = await _api.resume(storyId, StoryScope.none);
    } on CommerceApiException {
      // `story()` همان `index` و `is_completed` را از همان `StoryProgress`
      // می‌فرستد، پس نبودِ این پاسخ چیزی را جعل نمی‌کند: از همان می‌گذریم.
      return;
    }
    if (_items.isEmpty) return;
    var changed = false;
    if (point.itemIds.length == _items.length) {
      final order = <int, int>{
        for (var i = 0; i < point.itemIds.length; i++) point.itemIds[i]: i,
      };
      final ordered = [..._items]
        ..sort((a, b) => (order[a.id] ?? 0).compareTo(order[b.id] ?? 0));
      changed = !_sameOrder(ordered, _items);
      _items = ordered;
      _rebuildSegments();
    }
    _serverResumeIndex = point.index;
    // نقطهٔ ادامه فقط برای سرور نگه داشته می‌شود؛ پخش از اسلاید اول می‌ماند.
    if (changed) _notify();
  }

  bool _sameOrder(List<StoryViewerItem> a, List<StoryViewerItem> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id) return false;
    }
    return true;
  }

  /// گزینه‌های واکنشٔ همین اسلاید — سرور می‌گوید (`reaction_options`).
  List<StoryChoice> get reactionPalette => _viewer?.reactionOptions ?? const [];

  String? myReactionFor(StoryViewerItem item) => _myReactionByItem[item.id];

  bool isElementBusy(String elementId) => _busyElements.contains(elementId);

  /// خطای نوشتن (رأی/واکنش/کلیک) — چیدمان می‌خواند و یک‌بار نشان می‌دهد.
  String takeWriteFailure() {
    final message = _writeFailure;
    _writeFailure = '';
    return message;
  }

  // ------------------------------------------------------------- پخش

  void _startItem() {
    _timer?.cancel();
    _timer = null;
    _watch
      ..reset()
      ..start();
    _pausedMs = 0;
    _pauseStartedAt = 0;
    _paused = false;
    _ticking = true;
    // تا اولین تیک پلیر، تایمرِ stopwatch پشتیبان است (ویدیوی خراب قفل نکند).
    _videoDrivenProgress = false;
    progress.value = 0;
    final item = current;
    final needsMedia = item != null &&
        (item.media.hasVideo ||
            MediaUrl.resolve(item.media.still) != null);
    _awaitingMedia = needsMedia;
    // بدون رسانهٔ شبکه‌ای همان لحظه آماده است (متن/پس‌زمینهٔ بوم).
    if (!_awaitingMedia) {
      _watch
        ..reset()
        ..start();
    } else {
      // تا onReady زمان سپری‌شده حساب نشود.
      _watch.stop();
      _watch.reset();
    }
    _syncTimer();
    _notify();
  }

  /// اولین فریم تصویر/ویدیو آماده شد — تایمر از صفر این لحظه شروع می‌شود.
  void notifyMediaReady() {
    if (_disposed || !_awaitingMedia) return;
    _awaitingMedia = false;
    _pausedMs = 0;
    _pauseStartedAt = 0;
    progress.value = 0;
    _watch
      ..reset()
      ..start();
    _syncTimer();
    _notify();
  }

  /// خطای رسانه — تایمر را قفل نگذار؛ UI خودش retry نشان می‌دهد.
  void notifyMediaFailed() {
    if (_disposed) return;
    _awaitingMedia = false;
    _syncTimer();
    _notify();
  }

  void _syncTimer() {
    final run =
        !_loading &&
        _error.isEmpty &&
        _items.isNotEmpty &&
        _ticking &&
        !_paused &&
        !_finished &&
        !_awaitingMedia &&
        !_videoDrivenProgress &&
        !waitsForInteraction &&
        !isExpired;
    if (run && _timer == null) {
      _timer = Timer.periodic(_tickStep, (_) => _onTick());
    } else if (!run) {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _onTick() {
    if (current == null) return;
    progress.value = itemProgress;
    if (progress.value >= 1) _advance();
  }

  /// هم‌گام‌سازی نوار با موقعیت واقعی ویدیو (۰..۱).
  void syncVideoProgress(double value) {
    if (_disposed || !_ticking || _paused || _finished) return;
    if (waitsForInteraction || isExpired) return;
    if (_awaitingMedia) {
      _awaitingMedia = false;
      _notify();
    }
    if (!_videoDrivenProgress) {
      _videoDrivenProgress = true;
      _timer?.cancel();
      _timer = null;
    }
    final next = value.clamp(0.0, 1.0).toDouble();
    progress.value = next;
    if (next >= 1) _advance();
  }

  /// نگه‌داشتن/رها کردن (موبایل) — دسکتاپ همان را با کلید فاصله می‌زند.
  void holdToPause() {
    if (_paused || _finished || _awaitingMedia) return;
    _paused = true;
    _pauseStartedAt = _watch.elapsedMilliseconds;
    _syncTimer();
    _notify();
  }

  void releasePause() {
    if (!_paused) return;
    _pausedMs += _watch.elapsedMilliseconds - _pauseStartedAt;
    _pauseStartedAt = 0;
    _paused = false;
    _syncTimer();
    _notify();
  }

  void togglePause() => _paused ? releasePause() : holdToPause();

  /// صدا را خفه/باز می‌کند. پلیرِ داخل `StoryMediaView` با همین مقدار
  /// `setVolume` می‌زند، پس تغییر در میانهٔ پخشِ همان فریم اعمال می‌شود.
  void toggleMute() {
    _muted = !_muted;
    _notify();
  }

  void goNext() {
    if (_segments.isEmpty) return;
    if (_index >= _segments.length - 1) {
      _advance();
      return;
    }
    _jumpTo(_index + 1);
  }

  void goPrevious() {
    if (_segments.isEmpty) return;
    if (_index <= 0) {
      _startItem();
      return;
    }
    _jumpTo(_index - 1);
  }

  void goTo(int target) {
    if (_segments.isEmpty) return;
    final next = target.clamp(0, _segments.length - 1);
    if (next == _index) {
      _startItem();
      return;
    }
    _jumpTo(next);
  }

  void _jumpTo(int target) {
    final leaving = currentSegment;
    if (leaving != null) {
      final isLast = _isLastSegmentOfItem(leaving, _index);
      unawaited(_reportView(leaving, completed: progress.value >= 1 && isLast));
    }
    _finished = false;
    _index = target;
    _startItem();
  }

  bool _isLastSegmentOfItem(StoryPlaySegment segment, int segmentIndex) {
    if (segmentIndex >= _segments.length - 1) return true;
    return _segments[segmentIndex + 1].item.id != segment.item.id;
  }

  void _advance() {
    if (_index >= _segments.length - 1) {
      unawaited(_finishStory());
      return;
    }
    _jumpTo(_index + 1);
  }

  /// پایان داستان: گزارش تکمیلِ اسلایدٔ آخر (سرور روی همان «آخر» بودن،
  /// `is_completed` را می‌گذارد) و اگر آن گزارش تکمیل نرساند، `seen/`.
  Future<void> _finishStory() async {
    if (_finished) return;
    _timer?.cancel();
    _timer = null;
    _finished = true;
    _ticking = false;
    progress.value = 1;
    _notify();
    final last = currentSegment;
    if (last != null) await _reportView(last, completed: true);
    if (!_seenReported) await markSeen();
  }

  /// پیش از بستن صفحه: اسلایدٔ بازشده گزارش می‌شود تا نقطهٔ ادامه درست بماند.
  /// گزارش شبکه بلاک‌کنندهٔ UI نیست مگر `waitForReport: true`.
  Future<void> stop({bool waitForReport = false}) async {
    _timer?.cancel();
    _timer = null;
    _ticking = false;
    _videoDrivenProgress = false;
    _awaitingMedia = false;
    final segment = currentSegment;
    if (segment != null && !_finished) {
      final isLast = _isLastSegmentOfItem(segment, _index);
      final report = _reportView(
        segment,
        completed: progress.value >= 1 && isLast,
      );
      if (waitForReport) {
        await report;
      } else {
        unawaited(report);
      }
    }
  }

  Future<void> markSeen() async {
    if (_seenReported) return;
    try {
      final report = await _api.markSeen(storyId);
      _seenReported = report.isStoryCompleted;
      _serverResumeIndex = report.resumeIndex;
    } on CommerceApiException catch (e) {
      debugPrint('story markSeen failed: ${e.code} ${e.message}');
    }
    _notify();
  }

  Future<void> _reportView(
    StoryPlaySegment segment, {
    required bool completed,
  }) async {
    final item = segment.item;
    final watch = math.max(0, elapsedMs);
    _watch.reset();
    _ticking = false;
    try {
      final report = await _api.recordItemView(
        storyId,
        item.id,
        watchDurationMs: watch,
        completed: completed,
      );
      _serverResumeIndex = report.resumeIndex;
      if (report.isStoryCompleted) _seenReported = true;
      _notify();
    } on CommerceApiException catch (e) {
      // گزارش تماشا تله‌متری است؛ خطایش صفحه را نمی‌شکند.
      debugPrint('story item view report failed: ${e.code} ${e.message}');
    }
  }

  // ------------------------------------------------------------- تعامل

  /// رأی نظرسنجی / پاسخ آزمون — رندر نتیجه با `StoryCanvas` است و این‌جا
  /// فقط پاسخِ سرور در وضعیت همان اسلاید جایگزین می‌شود.
  Future<void> respond(StoryLayer layer, StoryOption option) async {
    final item = current;
    if (item == null) return;
    final previous = item.interactions[layer.id];
    if (previous?.responded ?? false) return;
    if (!_busyElements.add(layer.id)) return;
    _timer?.cancel();
    _timer = null;
    _notify();
    try {
      final result = await _api.respond(
        storyId,
        item.id,
        elementId: layer.id,
        optionId: option.id,
        kind: layer.type == StoryLayerType.quiz ? 'QUIZ' : 'POLL',
      );
      _mergeInteractions(item.id, {layer.id: result.toInteraction(previous)});
    } on CommerceApiException catch (e) {
      _writeFailure = e.message;
    }
    _busyElements.remove(layer.id);
    _syncTimer();
    _notify();
  }

  Future<void> react(String reactionType) async {
    final item = current;
    if (item == null || !reactionsEnabled) return;
    try {
      if (_myReactionByItem[item.id] == reactionType) {
        final tally = await _api.clearReaction(storyId, item.id);
        _myReactionByItem.remove(item.id);
        _replaceReactions(item.id, tally);
      } else {
        final result = await _api.react(
          storyId,
          item.id,
          reactionType: reactionType,
        );
        _myReactionByItem[item.id] = result.reactionType;
        _replaceReactions(item.id, result.counts);
      }
    } on CommerceApiException catch (e) {
      _writeFailure = e.message;
    }
    _notify();
  }

  // ------------------------------------------------------------- CTA

  /// مقصد را از پاسخ سرور می‌سازد. `StoryCtaState` شناسهٔ رکورد را ندارد
  /// (`cta_state()` آن را نمی‌فرستد)، پس برای هدف‌های رکوردی از `target_id`
  /// خودٔ لایه — که همان `editor_state` سرور است — خوانده می‌شود.
  StoryCtaOutcome ctaOutcome(StoryCtaState state, {StoryLayer? layer}) {
    final id = layer?.targetId;
    switch (state.targetType) {
      case 'EXTERNAL_URL':
        final url = state.targetValue;
        return url.isEmpty
            ? const StoryCtaOutcome.notice(
                'نشانی این پیوند نزد سرویس ثبت نشده است.',
              )
            : StoryCtaOutcome.openUrl(url);
      case 'INTERNAL_ROUTE':
        final route = state.targetValue;
        return route.startsWith('/')
            ? StoryCtaOutcome.openRoute(route)
            : const StoryCtaOutcome.notice(
                'مسیر این دکمه نزد سرویس کامل ثبت نشده است.',
              );
      case 'COURSE':
        return id == null
            ? _ctaIncomplete()
            : StoryCtaOutcome.openRoute(
                '/customer-dashboard/course-details?courseId=$id',
              );
      case 'NEWS':
        return id == null
            ? _ctaIncomplete()
            : StoryCtaOutcome.openRoute(
                '/customer-dashboard/blog-detail?postId=$id',
              );
      case 'EXAM':
        return const StoryCtaOutcome.openRoute(
          '/customer-dashboard/my-courses-exams',
        );
      case 'CAMPAIGN':
        return const StoryCtaOutcome.openRoute(
          '/customer-dashboard/campaigns-mobile',
        );
      case 'DISCOUNT':
        return const StoryCtaOutcome.openRoute(
          '/customer-dashboard/offers-mobile',
        );
      case 'SUBSCRIPTION':
        return const StoryCtaOutcome.openRoute(
          '/customer-dashboard/subscriptions',
        );
      case 'WALLET':
        return const StoryCtaOutcome.openRoute('/customer-dashboard/wallet');
      default:
        return StoryCtaOutcome.notice(
          'مقصد این دکمه (${state.targetLabel.isEmpty ? state.targetType : state.targetLabel}) '
          'در این نسخهٔ اپلیکیشن پشتیبانی نمی‌شود.',
        );
    }
  }

  static StoryCtaOutcome _ctaIncomplete() => const StoryCtaOutcome.notice(
    'شناسهٔ مقصد این دکمه نزد سرویس ثبت نشده است.',
  );

  /// اجرای نتیجهٔ CTA — تنها جای کد که ناوبری مقصد انجام می‌شود.
  Future<void> openCta(BuildContext context, StoryCtaOutcome outcome) async {
    if (outcome.isNotice) {
      storyNotice(context, outcome.notice!);
      return;
    }
    final url = outcome.externalUrl;
    if (url != null) {
      final uri = Uri.tryParse(url);
      if (uri == null || !await canLaunchUrl(uri)) {
        if (context.mounted) {
          storyNotice(context, 'باز کردن این پیوند در دستگاه ممکن نشد.');
        }
        return;
      }
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    }
    final route = outcome.route;
    if (route == null) return;
    final router = GoRouter.of(context);
    try {
      router.push(route);
    } on Object {
      if (context.mounted) {
        storyNotice(context, 'صفحهٔ مقصد در این نسخه باز نشد.');
      }
    }
  }

  /// کلیک روی دکمهٔ داخل بوم (لایه) یا دکمهٔ پایین صفحه (CTA خودٔ اسلاید).
  Future<void> tapCta(BuildContext context, {StoryLayer? layer}) async {
    final item = current;
    if (item == null) return;
    final StoryCtaState state;
    try {
      final click = await _api.clickCta(
        storyId,
        item.id,
        elementId: layer?.id ?? '',
      );
      state = click.state;
    } on CommerceApiException catch (e) {
      _writeFailure = e.message;
      _notify();
      return;
    }
    if (!context.mounted) return;
    final isLinkLayer = layer != null && state.targetType == 'NONE';
    await openCta(
      context,
      ctaOutcome(
        isLinkLayer ? _stateFromLayer(layer, state) : state,
        layer: layer,
      ),
    );
  }

  /// لایهٔ LINK مقصدش را روی خودش دارد؛ اگر سرور «بدون» گفت از همان خوانده می‌شود.
  StoryCtaState _stateFromLayer(StoryLayer layer, StoryCtaState fallback) =>
      StoryCtaState(
        available: true,
        targetType: layer.targetType.isEmpty
            ? fallback.targetType
            : layer.targetType,
        label: layer.label ?? '',
        targetValue: layer.targetValue,
      );

  // ------------------------------------------------------------- جایگزینی آیتم

  void _mergeInteractions(
    int itemId,
    Map<String, StoryInteractionState> merged,
  ) {
    _replaceItem(itemId, (item) {
      final next = Map<String, StoryInteractionState>.from(item.interactions)
        ..addAll(merged);
      return _copyItem(item, interactions: Map.unmodifiable(next));
    });
  }

  void _replaceReactions(int itemId, StoryReactionTally tally) =>
      _replaceItem(itemId, (item) => _copyItem(item, reactions: tally));

  void _replaceItem(
    int itemId,
    StoryViewerItem Function(StoryViewerItem) build,
  ) {
    for (var i = 0; i < _items.length; i++) {
      if (_items[i].id == itemId) {
        final replaced = build(_items[i]);
        _items = [..._items]..[i] = replaced;
        // بخش‌ها هم به همان نمونهٔ تازه ارجاع می‌دهند تا تعامل/واکنش در ویدیوی
        // تقسیم‌شده هم منعکس شود.
        for (var s = 0; s < _segments.length; s++) {
          if (_segments[s].item.id == itemId) {
            _segments[s] = StoryPlaySegment(
              item: replaced,
              startOffsetMs: _segments[s].startOffsetMs,
              durationMs: _segments[s].durationMs,
            );
          }
        }
        final viewer = _viewer;
        if (viewer != null) {
          _viewer = _copyViewer(viewer, items: _items);
        }
        return;
      }
    }
  }

  StoryViewerItem _copyItem(
    StoryViewerItem item, {
    Map<String, StoryInteractionState>? interactions,
    StoryReactionTally? reactions,
  }) => StoryViewerItem(
    id: item.id,
    itemType: item.itemType,
    order: item.order,
    durationMs: item.durationMs,
    transition: item.transition,
    doc: item.doc,
    media: item.media,
    cta: item.cta,
    interactions: interactions ?? item.interactions,
    reactions: reactions ?? item.reactions,
  );

  StoryViewer _copyViewer(
    StoryViewer source, {
    required List<StoryViewerItem> items,
  }) => StoryViewer(
    storyId: source.storyId,
    title: source.title,
    authorName: source.authorName,
    authorAvatar: source.authorAvatar,
    description: source.description,
    reactionsEnabled: source.reactionsEnabled,
    reactionOptions: source.reactionOptions,
    startsAt: source.startsAt,
    endsAt: source.endsAt,
    createdAt: source.createdAt,
    index: source.index,
    isCompleted: source.isCompleted || _seenReported,
    isMine: source.isMine,
    views: source.views,
    items: items,
  );

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    _watch.stop();
    _disposed = true;
    progress.dispose();
    super.dispose();
  }
}

// ---------------------------------------------------------------------------
//  ویجت‌های مشترک دو چیدمان
// ---------------------------------------------------------------------------

BoxFit _viewerVideoFit(Map<String, dynamic> videoEdit, BoxFit fallback) {
  final fit = videoEdit['fit']?.toString();
  if (fit == 'cover' || fit == 'fill') return BoxFit.cover;
  if (fit == 'contain') return BoxFit.contain;
  return fallback;
}

ColorFilter? _viewerVideoColorFilter(Map<String, dynamic> videoEdit) {
  if (videoEdit.isEmpty) return null;
  final hasTone = [
    videoEdit['brightness'],
    videoEdit['contrast'],
    videoEdit['saturate'],
    videoEdit['warmth'],
  ].any((v) => v is num && v != 0);
  final preset = videoEdit['filter']?.toString();
  if (!hasTone && (preset == null || preset == 'none')) return null;
  var b = (videoEdit['brightness'] as num?)?.toDouble() ?? 0;
  var c = (videoEdit['contrast'] as num?)?.toDouble() ?? 0;
  var s = (videoEdit['saturate'] as num?)?.toDouble() ?? 0;
  var w = (videoEdit['warmth'] as num?)?.toDouble() ?? 0;
  switch (preset) {
    case 'vivid':
      s = (s + 0.35).clamp(-1.0, 1.0);
      c = (c + 0.12).clamp(-1.0, 1.0);
    case 'mono':
      s = -1.0;
    case 'warm':
      w = (w + 0.35).clamp(-1.0, 1.0);
    case 'cool':
      w = (w - 0.35).clamp(-1.0, 1.0);
    case 'soft':
      c = (c - 0.15).clamp(-1.0, 1.0);
      b = (b + 0.08).clamp(-1.0, 1.0);
  }
  final contrastFactor = 1 + c;
  final sat = 1 + s;
  final rw = w * 25;
  final bw = -w * 25;
  const lr = 0.213, lg = 0.715, lb = 0.072;
  final inv = 1 - sat;
  final r = inv * lr;
  final g = inv * lg;
  final bl = inv * lb;
  return ColorFilter.matrix(<double>[
    (r + sat) * contrastFactor,
    g * contrastFactor,
    bl * contrastFactor,
    0,
    b * 255 + rw,
    r * contrastFactor,
    (g + sat) * contrastFactor,
    bl * contrastFactor,
    0,
    b * 255,
    r * contrastFactor,
    g * contrastFactor,
    (bl + sat) * contrastFactor,
    0,
    b * 255 + bw,
    0,
    0,
    0,
    1,
    0,
  ]);
}

/// یک اسلاید با همان موتور رندرٔ پروژه.
class StorySlideView extends StatelessWidget {
  const StorySlideView({
    super.key,
    required this.controller,
    required this.item,
    this.live = true,
    this.replayKey,
    this.borderRadius = 0,
    this.cover = false,
    this.mediaFit = BoxFit.contain,
  });

  final StoryPlaybackController controller;
  final StoryViewerItem item;

  /// ویدیو فقط در اسلایدٔ جاریِ پخش‌شونده زنده است؛ تصویرک/پیش‌نمایش نه.
  final bool live;
  final Object? replayKey;
  final double borderRadius;

  /// تمام‌صفحهٔ موبایل — بوم با cover صفحه را پر می‌کند.
  final bool cover;

  /// تناسب رسانه؛ موبایل معمولاً `BoxFit.cover`.
  final BoxFit mediaFit;

  @override
  Widget build(BuildContext context) {
    final hasMedia = item.media.hasVideo ||
        MediaUrl.resolve(item.media.still) != null;
    // اگر رسانهٔ اسلاید هست، لایهٔ IMAGE تمام‌صفحهٔ تکراری را پنهان کن
    // تا زیر محتوای اصلی، تصویر دوم / پس‌زمینهٔ تکراری دیده نشود.
    final hidden = hasMedia
        ? {
            for (final layer in item.doc.layers)
              if (_isRedundantFullscreenImageLayer(layer)) layer.id,
          }
        : const <String>{};
    // فقط وقتی رسانهٔ واقعی هست ویجت media بده؛ وگرنه solidOnly پس‌زمینهٔ
    // سند را می‌بلعد و تصویر بک‌گراند دیده نمی‌شود.
    return StoryCanvas(
      doc: item.doc,
      borderRadius: borderRadius,
      live: live,
      cover: cover,
      hiddenLayerIds: hidden,
      // Viewer پیام خالیِ ادیتور را نشان نمی‌دهد؛ پس‌زمینهٔ سند کافی است.
      emptyMessage: '',
      media: hasMedia
          ? StoryMediaView(
              media: item.media,
              live: live,
              replayKey: replayKey ?? item.id,
              seekTo: controller.currentVideoOffsetMs,
              muted: controller.muted || item.doc.videoEdit['muted'] == true,
              volume: (item.doc.videoEdit['volume'] as num?)?.toDouble(),
              playbackSpeed:
                  (item.doc.videoEdit['speed'] as num?)?.toDouble(),
              colorFilter: _viewerVideoColorFilter(item.doc.videoEdit),
              fit: _viewerVideoFit(item.doc.videoEdit, mediaFit),
              progressWindowMs: controller.currentSegment?.effectiveDurationMs,
              onVideoProgress: live ? controller.syncVideoProgress : null,
              onReady: live ? controller.notifyMediaReady : null,
              onError: live ? controller.notifyMediaFailed : null,
            )
          : null,
      interactions: item.interactions,
      onOptionTap: (layer, option) => controller.respond(layer, option),
      onCtaTap: (layer) => controller.tapCta(context, layer: layer),
    );
  }
}

/// لایهٔ IMAGE تقریباً تمام‌بوم — وقتی still/video اسلاید هست تکراری است.
bool _isRedundantFullscreenImageLayer(StoryLayer layer) {
  if (layer.type != 'IMAGE') return false;
  return layer.width >= 0.85 &&
      layer.height >= 0.85 &&
      layer.x <= 0.08 &&
      layer.y <= 0.08;
}

/// بالای کادر: پردهٔ گرادیانی تیره + نوار پیشرفت + هدر سازنده.
///
/// گرادیان لازم است چون استوری‌ها معمولاً تصویر دارند؛ بدون آن، خطِ سفیدِ
/// پیشرفت، آواتار و ضربدر روی تصویرِ روشن (مثل آسمان/دیوار سفید) ناپدید
/// می‌شوند — همان کاری که اینستاگرام و سروش‌پلاس می‌کنند.
class StoryTopOverlay extends StatelessWidget {
  const StoryTopOverlay({
    super.key,
    required this.controller,
    this.onClose,
    this.barHeight = 3,
    this.barGap = 4,
    this.padding = const EdgeInsets.fromLTRB(10, 8, 10, 0),
  });

  final StoryPlaybackController controller;
  final VoidCallback? onClose;
  final double barHeight;
  final double barGap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        PositionedDirectional(
          top: 0,
          start: 0,
          end: 0,
          height: 150,
          child: const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xCC000000), Color(0x00000000)],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              StorySegmentBar(
                controller: controller,
                height: barHeight,
                gap: barGap,
              ),
              const SizedBox(height: 8),
              StoryViewerHeader(controller: controller, onClose: onClose),
            ],
          ),
        ),
      ],
    );
  }
}

/// نوار پیشرفت قطعه‌بندی‌شده — یک قطعه برای هر اسلاید.
class StorySegmentBar extends StatelessWidget {
  const StorySegmentBar({
    super.key,
    required this.controller,
    this.height = 3,
    this.gap = 4,
  });

  final StoryPlaybackController controller;
  final double height;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final count = controller.itemCount;
    if (count == 0) return const SizedBox.shrink();
    // RTL: اسلاید اول = راست‌ترین قطعه؛ چند قطعه هم از راست چیده می‌شوند.
    return RepaintBoundary(
      child: ValueListenableBuilder<double>(
        valueListenable: controller.progress,
        builder: (context, value, _) => Directionality(
          textDirection: TextDirection.rtl,
          child: Row(
            children: [
              for (var i = 0; i < count; i++) ...[
                if (i > 0) SizedBox(width: gap),
                Expanded(
                  child: _Segment(
                    progress: i < controller.index
                        ? 1
                        : (i == controller.index ? value : 0),
                    height: height,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.progress, required this.height});

  final double progress;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: ColoredBox(
          color: Colors.white.withValues(alpha: 0.28),
          child: FractionallySizedBox(
            // پر شدن از راست به چپ داخل هر قطعه.
            alignment: Alignment.centerRight,
            widthFactor: progress.clamp(0.0, 1.0),
            child: const ColoredBox(color: Colors.white),
          ),
        ),
      ),
    );
  }
}

/// برچسب زمان انتشار مثل تصویر: «امروز در ۲۰:۴۴» / «دیروز در ۲۰:۴۴» / تاریخ.
String storyPostedLabel(DateTime? at) {
  if (at == null) return '';
  final local = at.toLocal();
  final now = DateTime.now();
  final days = DateTime(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime(local.year, local.month, local.day)).inDays;
  final time = DateHelper.toPersianTime(local);
  if (days == 0) return 'امروز در $time';
  if (days == 1) return 'دیروز در $time';
  return DateHelper.toPersianDateShort(local);
}

/// آواتار گرد سازنده — بدون تصویر، آیکون پروفایل.
class _AuthorAvatar extends StatelessWidget {
  const _AuthorAvatar({this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final resolved = MediaUrl.resolve(url);
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.18),
        border: Border.all(color: Colors.white, width: 1.6),
        boxShadow: const [
          BoxShadow(color: Colors.black54, blurRadius: 8, offset: Offset(0, 1)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: resolved == null
          ? const Icon(Icons.person_rounded, size: 20, color: Colors.white)
          : Image.network(
              resolved,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              filterQuality: FilterQuality.low,
              cacheWidth: 72,
              errorBuilder: (_, _, _) =>
                  const Icon(Icons.person_rounded, size: 20, color: Colors.white),
              // بدون اسپینر/کادر روی آواتار (جلوگیری از «تصویر روی تصویر»).
              frameBuilder: (context, child, frame, sync) {
                if (sync || frame != null) return child;
                return const ColoredBox(color: Color(0x33FFFFFF));
              },
            ),
    );
  }
}

/// هدر مطابق تصویر: آواتار + نام سازنده + زمان انتشار، دکمهٔ صدا و × بستن.
/// بدون سه‌نقطه، بدون شمارٔ اسلاید — همان چیدمان سروش‌پلاس.
///
/// دکمهٔ صدا فقط روی اسلاید ویدیویی دیده می‌شود (برچسب: «سکوت»).
/// سازندهٔ استوری تعداد بازدید و دکمهٔ «افزودن اسلاید» را هم می‌بیند.
class StoryViewerHeader extends StatelessWidget {
  const StoryViewerHeader({super.key, required this.controller, this.onClose});

  final StoryPlaybackController controller;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final viewer = controller.viewer;
    final name = (viewer?.authorName.isNotEmpty ?? false)
        ? viewer!.authorName
        : (viewer?.title ?? '');
    final isVideo = controller.currentSegment?.isVideo ?? false;
    final isMine = viewer?.isMine ?? false;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _AuthorAvatar(url: viewer?.authorAvatar),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  shadows: [Shadow(color: Colors.black87, blurRadius: 8)],
                ),
              ),
              if (storyPostedLabel(
                viewer?.createdAt ?? viewer?.startsAt,
              ).isNotEmpty) ...[
                const SizedBox(height: 1),
                Text(
                  storyPostedLabel(viewer?.createdAt ?? viewer?.startsAt),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    color: Colors.white,
                    fontSize: 11,
                    shadows: [Shadow(color: Colors.black87, blurRadius: 8)],
                  ),
                ),
              ],
              if (isMine) ...[
                const SizedBox(height: 2),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.visibility_rounded,
                      size: 12,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${NumberHelper.toPersian('${viewer?.views ?? 0}')} بازدید',
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        shadows: [Shadow(color: Colors.black87, blurRadius: 8)],
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (isMine) ...[
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            onPressed: () {
              final storyId = viewer?.storyId;
              if (storyId == null) return;
              controller.holdToPause();
              openSimpleStoryEditor(context);
            },
            tooltip: 'استوری تازه',
            icon: const Icon(
              Icons.add_circle_outline_rounded,
              color: Colors.white,
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            onPressed: () => _deleteOwnStory(context, controller),
            tooltip: 'حذف استوری',
            icon: const Icon(Icons.delete_outline_rounded, color: Colors.white),
          ),
        ],
        if (isVideo)
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            onPressed: controller.toggleMute,
            tooltip: controller.muted ? 'باز کردن صدا' : 'سکوت',
            icon: Icon(
              controller.muted
                  ? Icons.volume_off_rounded
                  : Icons.volume_up_rounded,
              color: Colors.white,
            ),
          ),
        if (onClose != null)
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            onPressed: onClose,
            tooltip: 'بستن',
            // فلش ← مثل ماکت؛ LTR تا در RTL آینه نشود.
            icon: const Directionality(
              textDirection: TextDirection.ltr,
              child: Icon(Icons.arrow_back_rounded, color: Colors.white),
            ),
          ),
      ],
    );
  }
}

Future<void> _deleteOwnStory(
  BuildContext context,
  StoryPlaybackController controller,
) async {
  final storyId = controller.viewer?.storyId;
  if (storyId == null) return;
  controller.holdToPause();
  final result = await showAdminConfirm(
    context,
    title: 'حذف استوری',
    message: 'این ماجرا برای همه حذف شود؟',
    confirmLabel: 'حذف استوری',
    danger: true,
  );
  if (!result.confirmed || !context.mounted) {
    controller.releasePause();
    return;
  }
  var scope = StoryScope.none;
  try {
    final center = context.read<CenterProvider>();
    scope = StoryScope(centerId: center.centerId, regionId: center.regionId);
  } catch (_) {
    // بیننده بدون قلمرو — سرور با توکن مالک را می‌شناسد.
  }
  try {
    await StoryApiService().deleteStory(storyId, scope);
    if (!context.mounted) return;
    ToastService().showInfo(context, 'استوری حذف شد.');
    // بستن همهٔ لایه‌های بیننده (همان نام مسیرِ story-viewer).
    Navigator.of(context, rootNavigator: true).popUntil(
      (route) =>
          route.isFirst || route.settings.name != 'story-viewer',
    );
  } on CommerceApiException catch (error) {
    if (context.mounted) {
      ToastService().showInfo(context, error.message);
      controller.releasePause();
    }
  } catch (_) {
    if (context.mounted) {
      ToastService().showInfo(context, 'حذف استوری انجام نشد.');
      controller.releasePause();
    }
  }
}

/// نوار واکنش — نوع‌ها و برچسب‌ها از سرور (`meta/` یا شمارشٔ همان اسلاید).
class StoryReactionBar extends StatelessWidget {
  const StoryReactionBar({super.key, required this.controller});

  final StoryPlaybackController controller;

  @override
  Widget build(BuildContext context) {
    final item = controller.current;
    if (item == null || !controller.reactionsEnabled) {
      return const SizedBox.shrink();
    }
    final palette = controller.reactionPalette;
    if (palette.isEmpty) return const SizedBox.shrink();
    final mine = controller.myReactionFor(item);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final choice in palette)
              _ReactionPill(
                label: choice.label,
                count: item.reactions.of(choice.value)?.count,
                selected: mine == choice.value,
                onTap: () => controller.react(choice.value),
              ),
          ],
        ),
        if (item.reactions.total > 0)
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 4),
            child: Text(
              '${storyDigits(item.reactions.total)} واکنش',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ),
      ],
    );
  }
}

class _ReactionPill extends StatelessWidget {
  const _ReactionPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Colors.white : Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? context.onSurface : Colors.white,
                ),
              ),
              if (count != null && count! > 0) ...[
                const SizedBox(width: 4),
                Text(
                  storyDigits(count!),
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11,
                    color: selected ? context.onSurfaceVariant : Colors.white70,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// دکمهٔ اقدام پایین صفحه — باکس تمام‌عرض زیر استوری.
class StoryCtaButton extends StatelessWidget {
  const StoryCtaButton({super.key, required this.controller});

  final StoryPlaybackController controller;

  @override
  Widget build(BuildContext context) {
    final item = controller.current;
    final cta = item?.cta;
    if (item == null || cta == null || !cta.available) {
      return const SizedBox.shrink();
    }
    return StoryCtaFullBar(
      label: cta.label.isEmpty ? 'مشاهده' : cta.label,
      onTap: () => controller.tapCta(context),
    );
  }
}

/// باکس لینک تمام‌عرض — مشترک ادیتور و بیننده.
class StoryCtaFullBar extends StatelessWidget {
  const StoryCtaFullBar({
    super.key,
    required this.label,
    this.onTap,
  });

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    return Material(
      color: primary,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: double.infinity,
          height: 48,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: onPrimary,
                    ),
                  ),
                ),
                Icon(
                  Icons.north_east_rounded,
                  size: 18,
                  color: onPrimary.withValues(alpha: 0.9),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// پنل وضعیت‌ها روی پس‌زمینهٔ تیره: بارگذاری / خطا / منقضی / پایان.
class StoryStatePanel extends StatelessWidget {
  const StoryStatePanel({
    super.key,
    required this.controller,
    this.onRetry,
    this.onClose,
    this.onNextStory,
  });

  final StoryPlaybackController controller;
  final VoidCallback? onRetry;
  final VoidCallback? onClose;
  final VoidCallback? onNextStory;

  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (controller.loading) {
      body = const MobileLoadingState(message: 'در حال دریافت استوری…');
    } else if (controller.error.isNotEmpty) {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MobileErrorState(
            message: controller.error,
            onRetry: onRetry,
            retryLabel: 'تلاش دوباره',
          ),
          if (onNextStory != null) ...[
            const SizedBox(height: 14),
            FilledButton(
              onPressed: onNextStory,
              child: const Text(
                'داستان بعدی',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      );
    } else if (controller.isExpired) {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MobileEmptyState(
            icon: Icons.hourglass_bottom_rounded,
            kind: HatefEmptyKind.generic,
            title: 'زمان این داستان تمام شده است',
            subtitle: 'این استوری از دسترس خارج شده است.',
          ),
          if (onNextStory != null) ...[
            const SizedBox(height: 14),
            FilledButton(
              onPressed: onNextStory,
              child: const Text(
                'داستان بعدی',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      );
    } else {
      body = _EndedBlock(onClose: onClose, onNextStory: onNextStory);
    }
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: context.cardBackground,
          borderRadius: BorderRadius.circular(20),
        ),
        child: body,
      ),
    );
  }
}

class _EndedBlock extends StatelessWidget {
  const _EndedBlock({this.onClose, this.onNextStory});

  final VoidCallback? onClose;
  final VoidCallback? onNextStory;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.check_circle_rounded, size: 40),
        const SizedBox(height: 12),
        Text(
          'به پایان این داستان رسیدید',
          textAlign: TextAlign.center,
          style: context.ts.cardTitle.style.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onNextStory != null)
              FilledButton(
                onPressed: onNextStory,
                child: const Text(
                  'داستان بعدی',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            if (onNextStory != null) const SizedBox(width: 10),
            OutlinedButton(
              onPressed: onClose,
              child: const Text(
                'بستن',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// کادر ۹:۱۶ با نسبت درستِ اسلاید — هر دو چیدمان همین را می‌گذارند.
class StoryFrame extends StatelessWidget {
  const StoryFrame({
    super.key,
    required this.child,
    this.maxHeight,
    this.borderRadius = 0,
  });

  final Widget child;
  final double? maxHeight;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight ?? double.infinity),
        child: AspectRatio(
          aspectRatio: kStoryFrameAspect,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(borderRadius),
            clipBehavior: Clip.hardEdge,
            child: ColoredBox(
              color: const Color(0xFF101010),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// خطای نوشتن (رأی/واکنش/کلیک) یک‌بار روی صفحه می‌نشیند.
void showStoryWriteFailure(BuildContext context, String message) {
  if (message.isEmpty) return;
  storyNotice(context, message);
}
