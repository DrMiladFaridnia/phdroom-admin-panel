// lib/app/pages/story_simple_editor/video_editor/story_video_edit_controller.dart
//
// یک VideoPlayerController برای کل جلسهٔ ویرایش؛ تنظیمات محلی تا commit
// روی اسلاید اعمال نمی‌شوند. خروجی واقعی = media_start_ms + duration +
// editor_state.video_edit + لایه‌های TEXT.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_controller.dart';
import 'package:smart_admin_app/shared/story/pages/video_editor/story_video_edit.dart';

enum StoryVideoExportPhase { idle, preparing, applying, done, cancelled, failed }

class StoryVideoEditController extends ChangeNotifier {
  StoryVideoEditController({
    required this.editor,
    required this.slide,
  });

  final StoryEditorController editor;
  final StorySlideDraft slide;

  late StoryVideoEdit edit;
  late StoryVideoEdit _baseline;

  VideoPlayerController? _player;
  bool _ready = false;
  bool _playing = false;
  bool _disposed = false;
  String? _error;
  int _positionMs = 0;
  int _fileDurationMs = 0;
  StoryVideoExportPhase exportPhase = StoryVideoExportPhase.idle;
  double exportProgress = 0;
  String? exportError;
  bool _exportCancelled = false;
  String? _selectedTextId;

  /// شنوندهٔ سبک برای تایم‌لاین — بدون rebuild کل صفحه.
  final ValueNotifier<int> positionTick = ValueNotifier<int>(0);
  final ValueNotifier<bool> playingTick = ValueNotifier<bool>(false);

  VideoPlayerController? get player => _player;
  bool get ready => _ready;
  bool get playing => _playing;
  String? get error => _error;
  int get positionMs => _positionMs;
  int get fileDurationMs => _fileDurationMs;
  String? get selectedTextId => _selectedTextId;
  bool get hasUnsavedChanges => !_same(_baseline, edit);

  StoryVideoTextOverlay? get selectedText {
    final id = _selectedTextId;
    if (id == null) return null;
    for (final t in edit.texts) {
      if (t.id == id) return t;
    }
    return null;
  }

  Future<void> init() async {
    final url = slide.videoUrl;
    if (url == null || url.isEmpty) {
      _error = 'ویدیویی برای ویرایش نیست.';
      notifyListeners();
      return;
    }

    final metaDur = slide.mediaMeta['duration_ms'];
    final knownFile = metaDur is num && metaDur > 0
        ? metaDur.toInt()
        : (slide.durationMs > 0 ? slide.durationMs : 0);

    final existingTexts = <StoryVideoTextOverlay>[];
    final saved = StoryVideoEdit.fromJson(readSlideVideoEdit(slide.doc));
    if (saved.texts.isNotEmpty) {
      existingTexts.addAll(saved.texts.map((t) => t.copy()));
    } else {
      for (final layer in slide.view.layers) {
        if (layer.type != 'TEXT') continue;
        existingTexts.add(
          StoryVideoTextOverlay(
            id: layer.id,
            text: layer.text,
            fontFamily: layer.fontFamily,
            fontSize: layer.fontSize,
            color: layer.color,
            backgroundColor: layer.backgroundColor,
            backgroundOpacity: layer.backgroundOpacity,
            x: layer.x,
            y: layer.y,
            width: layer.width,
            height: layer.height,
            startMs: (layer.raw['appear_ms'] as num?)?.toInt() ?? 0,
            endMs: (layer.raw['disappear_ms'] as num?)?.toInt(),
          ),
        );
      }
    }

    edit = StoryVideoEdit.fromSlide(
      mediaStartMs: slide.mediaStartMs,
      durationMs: slide.durationMs,
      fileDurationMs: knownFile,
      videoEditJson: readSlideVideoEdit(slide.doc),
      existingTexts: existingTexts,
    );
    _baseline = edit.copy();
    _fileDurationMs = knownFile;
    _positionMs = edit.trimStartMs;

    try {
      final controller = VideoPlayerController.networkUrl(Uri.parse(url));
      _player = controller;
      await controller.initialize();
      if (_disposed) {
        await controller.dispose();
        return;
      }
      final dur = controller.value.duration.inMilliseconds;
      if (dur > 0) {
        _fileDurationMs = dur;
        if (edit.trimEndMs <= 0 || edit.trimEndMs > dur) {
          edit.trimEndMs = dur;
        }
        if (edit.trimStartMs >= edit.trimEndMs) {
          edit.trimStartMs = 0;
        }
        if (_baseline.trimEndMs <= 0 || _baseline.trimEndMs > dur) {
          _baseline = edit.copy()..trimEndMs = dur;
        }
      }
      await controller.setLooping(false);
      await controller.setPlaybackSpeed(edit.speed);
      await controller.setVolume(edit.effectiveVolume);
      await controller.seekTo(Duration(milliseconds: edit.trimStartMs));
      controller.addListener(_onPlayerTick);
      _ready = true;
      _error = null;
      notifyListeners();
    } catch (e) {
      _error = 'این ویدیو قابل پخش نیست یا فرمت پشتیبانی نمی‌شود.';
      _ready = false;
      notifyListeners();
      debugPrint('StoryVideoEditController.init: $e');
    }
  }

  void _onPlayerTick() {
    final c = _player;
    if (c == null || !c.value.isInitialized) return;
    final pos = c.value.position.inMilliseconds;
    final wasPlaying = _playing;
    _playing = c.value.isPlaying;
    if (_playing && pos >= edit.trimEndMs - 40) {
      unawaited(_loopOrPause());
      return;
    }
    if ((pos - _positionMs).abs() >= 16) {
      _positionMs = pos.clamp(edit.trimStartMs, edit.trimEndMs);
      positionTick.value = _positionMs;
    }
    if (wasPlaying != _playing) {
      playingTick.value = _playing;
    }
  }

  Future<void> _loopOrPause() async {
    final c = _player;
    if (c == null) return;
    await c.pause();
    await c.seekTo(Duration(milliseconds: edit.trimStartMs));
    _positionMs = edit.trimStartMs;
    positionTick.value = _positionMs;
    _playing = false;
    playingTick.value = false;
  }

  Future<void> togglePlay() async {
    final c = _player;
    if (c == null || !_ready) return;
    if (_playing) {
      await c.pause();
      _playing = false;
      playingTick.value = false;
      return;
    }
    if (_positionMs < edit.trimStartMs || _positionMs >= edit.trimEndMs - 80) {
      await c.seekTo(Duration(milliseconds: edit.trimStartMs));
      _positionMs = edit.trimStartMs;
      positionTick.value = _positionMs;
    }
    await c.play();
    _playing = true;
    playingTick.value = true;
  }

  Future<void> pause() async {
    final c = _player;
    if (c == null) return;
    await c.pause();
    _playing = false;
    playingTick.value = false;
  }

  Future<void> seekTo(int ms, {bool scrubbing = false}) async {
    final c = _player;
    if (c == null || !_ready) return;
    final clamped = ms.clamp(edit.trimStartMs, edit.trimEndMs);
    _positionMs = clamped;
    positionTick.value = clamped;
    if (!scrubbing) {
      await c.seekTo(Duration(milliseconds: clamped));
    } else {
      // در حین درگ فقط state محلی؛ seek واقعی در پایان درگ.
      unawaited(c.seekTo(Duration(milliseconds: clamped)));
    }
  }

  void setTrimStart(int ms) {
    final maxStart = edit.trimEndMs - 500;
    edit.trimStartMs = ms.clamp(0, maxStart < 0 ? 0 : maxStart);
    if (_positionMs < edit.trimStartMs) {
      unawaited(seekTo(edit.trimStartMs));
    }
    _touch();
  }

  void setTrimEnd(int ms) {
    final minEnd = edit.trimStartMs + 500;
    final maxEnd = _fileDurationMs > 0 ? _fileDurationMs : ms;
    edit.trimEndMs = ms.clamp(minEnd, maxEnd);
    if (_positionMs > edit.trimEndMs) {
      unawaited(seekTo(edit.trimEndMs));
    }
    _touch();
  }

  void resetTrim() {
    edit.resetTrim(_fileDurationMs > 0 ? _fileDurationMs : edit.trimEndMs);
    unawaited(seekTo(edit.trimStartMs));
    _touch();
  }

  Future<void> setSpeed(double speed) async {
    edit.speed = StoryVideoEdit.fromJson({'speed': speed}).speed;
    final c = _player;
    if (c != null && c.value.isInitialized) {
      await c.setPlaybackSpeed(edit.speed);
    }
    _touch();
  }

  Future<void> setVolume(double volume) async {
    edit.volume = volume.clamp(0.0, 1.0);
    if (edit.volume > 0) edit.muted = false;
    final c = _player;
    if (c != null && c.value.isInitialized) {
      await c.setVolume(edit.effectiveVolume);
    }
    _touch();
  }

  Future<void> setMuted(bool muted) async {
    edit.muted = muted;
    final c = _player;
    if (c != null && c.value.isInitialized) {
      await c.setVolume(edit.effectiveVolume);
    }
    _touch();
  }

  void setFit(String fit) {
    edit.fit = fit == 'cover' || fit == 'fill' ? 'cover' : 'contain';
    _touch();
  }

  void setBrightness(double v) {
    edit.brightness = v.clamp(-1.0, 1.0);
    _touch();
  }

  void setContrast(double v) {
    edit.contrast = v.clamp(-1.0, 1.0);
    _touch();
  }

  void setSaturate(double v) {
    edit.saturate = v.clamp(-1.0, 1.0);
    _touch();
  }

  void setWarmth(double v) {
    edit.warmth = v.clamp(-1.0, 1.0);
    _touch();
  }

  void setFilter(StoryVideoFilterPreset preset) {
    edit.filter = preset;
    _touch();
  }

  void resetImage() {
    edit.resetImage();
    _touch();
  }

  void selectText(String? id) {
    _selectedTextId = id;
    notifyListeners();
  }

  StoryVideoTextOverlay addText({String text = 'متن استوری'}) {
    final id = 'vtx_${DateTime.now().microsecondsSinceEpoch}';
    final overlay = StoryVideoTextOverlay(
      id: id,
      text: text,
      startMs: edit.trimStartMs,
      endMs: edit.trimEndMs,
    );
    edit.texts.add(overlay);
    _selectedTextId = id;
    _touch();
    return overlay;
  }

  void updateText(StoryVideoTextOverlay overlay) {
    _touch();
  }

  void removeText(String id) {
    edit.texts.removeWhere((t) => t.id == id);
    if (_selectedTextId == id) _selectedTextId = null;
    _touch();
  }

  void cancelExport() {
    if (exportPhase == StoryVideoExportPhase.preparing ||
        exportPhase == StoryVideoExportPhase.applying) {
      _exportCancelled = true;
      exportPhase = StoryVideoExportPhase.cancelled;
      exportProgress = 0;
      notifyListeners();
    }
  }

  /// اعمال تنظیمات روی اسلاید — بدون پردازش مجدد فایل تا کاربر تأیید کند.
  Future<bool> commit() async {
    if (!_ready) {
      exportError = _error ?? 'ویدیو آماده نیست.';
      exportPhase = StoryVideoExportPhase.failed;
      notifyListeners();
      return false;
    }
    _exportCancelled = false;
    exportPhase = StoryVideoExportPhase.preparing;
    exportProgress = 0.08;
    exportError = null;
    notifyListeners();

    await Future<void>.delayed(const Duration(milliseconds: 40));
    if (_exportCancelled || _disposed) return false;

    exportPhase = StoryVideoExportPhase.applying;
    exportProgress = 0.35;
    notifyListeners();

    try {
      await pause();

      // برش: قرارداد فعلی سرور — شروع + مدت اسلاید.
      editor.setSlideMediaStart(slide, edit.trimStartMs);
      final outDuration = edit.selectedDurationMs.clamp(
        1000,
        editor.limits.maxVideoDurationMs > 0
            ? editor.limits.maxVideoDurationMs
            : 300000,
      );
      editor.setSlideDuration(slide, outDuration);

      // همگام‌سازی متن‌های مدیریت‌شده در ادیتور ویدیو با لایه‌های TEXT.
      final managedIds = <String>{};
      final previous = readSlideVideoEdit(slide.doc);
      if (previous != null) {
        final texts = previous['texts'];
        if (texts is List) {
          for (final row in texts) {
            if (row is Map && row['id'] != null) {
              managedIds.add('${row['id']}');
            }
          }
        }
      }
      for (final cue in edit.texts) {
        managedIds.add(cue.id);
      }
      final keepIds = {
        for (final cue in edit.texts)
          if (cue.text.trim().isNotEmpty) cue.id,
      };
      for (final id in managedIds.difference(keepIds)) {
        if (slide.layer(id) != null) editor.removeLayer(id);
      }

      exportProgress = 0.55;
      notifyListeners();
      if (_exportCancelled || _disposed) return false;

      for (final cue in edit.texts) {
        if (cue.text.trim().isEmpty) continue;
        if (slide.layer(cue.id) == null) {
          final ok = editor.addLayer(
            'TEXT',
            fields: {
              'id': cue.id,
              'text': cue.text,
            },
          );
          if (!ok) continue;
          if (slide.layer(cue.id) == null) {
            final selected = editor.selectedLayerId;
            if (selected != null) cue.id = selected;
          }
        }
        editor.updateLayer(cue.id, {
          'text': cue.text,
          'font_family': cue.fontFamily,
          'font_size': cue.fontSize,
          'color': cue.color,
          if (cue.backgroundColor != null)
            'background_color': cue.backgroundColor,
          'background_opacity': cue.backgroundOpacity,
          'x': cue.x.clamp(0.0, 1.0),
          'y': cue.y.clamp(0.0, 1.0),
          'width': cue.width.clamp(0.05, 1.0),
          'height': cue.height.clamp(0.05, 1.0),
          'appear_ms': cue.startMs,
          if (cue.endMs != null) 'disappear_ms': cue.endMs,
          'align': 'center',
          'direction': 'rtl',
        });
      }

      exportProgress = 0.8;
      notifyListeners();
      if (_exportCancelled || _disposed) return false;

      writeSlideVideoEdit(slide.doc, edit);
      slide.dirty = true;
      editor.markDirty();
      editor.canvasEpoch.value++;

      exportProgress = 1;
      exportPhase = StoryVideoExportPhase.done;
      _baseline = edit.copy();
      notifyListeners();
      return true;
    } catch (e) {
      exportError = 'اعمال تنظیمات ناموفق بود. تغییرات محلی حفظ شد.';
      exportPhase = StoryVideoExportPhase.failed;
      notifyListeners();
      debugPrint('StoryVideoEditController.commit: $e');
      return false;
    }
  }

  void _touch() {
    if (_disposed) return;
    notifyListeners();
  }

  bool _same(StoryVideoEdit a, StoryVideoEdit b) {
    return a.trimStartMs == b.trimStartMs &&
        a.trimEndMs == b.trimEndMs &&
        a.speed == b.speed &&
        a.volume == b.volume &&
        a.muted == b.muted &&
        a.fit == b.fit &&
        a.brightness == b.brightness &&
        a.contrast == b.contrast &&
        a.saturate == b.saturate &&
        a.warmth == b.warmth &&
        a.filter == b.filter &&
        a.texts.length == b.texts.length;
  }

  @override
  void dispose() {
    _disposed = true;
    final c = _player;
    _player = null;
    c?.removeListener(_onPlayerTick);
    c?.dispose();
    positionTick.dispose();
    playingTick.dispose();
    super.dispose();
  }
}
