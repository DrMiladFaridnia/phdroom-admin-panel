// lib/app/pages/story_simple_editor/video_editor/story_video_edit.dart
//
// تنظیمات محلی ویرایش ویدیوی استوری. تا «ذخیره و استفاده» فقط در حافظه
// می‌مانند؛ بعد در `editor_state.video_edit` + `media_start_ms`/`duration`
// نوشته می‌شوند تا پیش‌نمایش و نمایش منتشرشده یکی بمانند.

import 'package:flutter/material.dart';

/// سرعت‌های مجاز پخش/خروجی.
const kStoryVideoSpeeds = <double>[0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

/// فیلترهای آمادهٔ سبک.
enum StoryVideoFilterPreset {
  none,
  vivid,
  mono,
  warm,
  cool,
  soft,
}

extension StoryVideoFilterPresetX on StoryVideoFilterPreset {
  String get id => name;

  String get labelFa => switch (this) {
        StoryVideoFilterPreset.none => 'بدون فیلتر',
        StoryVideoFilterPreset.vivid => 'زنده',
        StoryVideoFilterPreset.mono => 'سیاه‌وسفید',
        StoryVideoFilterPreset.warm => 'گرم',
        StoryVideoFilterPreset.cool => 'سرد',
        StoryVideoFilterPreset.soft => 'نرم',
      };

  static StoryVideoFilterPreset fromId(String? raw) {
    for (final value in StoryVideoFilterPreset.values) {
      if (value.name == raw) return value;
    }
    return StoryVideoFilterPreset.none;
  }
}

/// یک لایهٔ متن روی ویدیو (قبل از تبدیل به لایهٔ TEXT سند).
class StoryVideoTextOverlay {
  StoryVideoTextOverlay({
    required this.id,
    this.text = '',
    this.fontFamily = 'Vazirmatn',
    this.fontSize = 28,
    this.color = '#FFFFFF',
    this.backgroundColor,
    this.backgroundOpacity = 0.55,
    this.x = 0.1,
    this.y = 0.42,
    this.width = 0.8,
    this.height = 0.14,
    this.startMs = 0,
    this.endMs,
  });

  factory StoryVideoTextOverlay.fromJson(Map<String, dynamic> json) {
    return StoryVideoTextOverlay(
      id: '${json['id'] ?? ''}',
      text: '${json['text'] ?? ''}',
      fontFamily: '${json['font_family'] ?? 'Vazirmatn'}',
      fontSize: (json['font_size'] as num?)?.toInt() ?? 28,
      color: '${json['color'] ?? '#FFFFFF'}',
      backgroundColor: json['background_color']?.toString(),
      backgroundOpacity:
          (json['background_opacity'] as num?)?.toDouble() ?? 0.55,
      x: (json['x'] as num?)?.toDouble() ?? 0.1,
      y: (json['y'] as num?)?.toDouble() ?? 0.42,
      width: (json['width'] as num?)?.toDouble() ?? 0.8,
      height: (json['height'] as num?)?.toDouble() ?? 0.14,
      startMs: (json['start_ms'] as num?)?.toInt() ?? 0,
      endMs: (json['end_ms'] as num?)?.toInt(),
    );
  }

  String id;
  String text;
  String fontFamily;
  int fontSize;
  String color;
  String? backgroundColor;
  double backgroundOpacity;
  double x;
  double y;
  double width;
  double height;
  int startMs;
  int? endMs;

  StoryVideoTextOverlay copy() => StoryVideoTextOverlay(
        id: id,
        text: text,
        fontFamily: fontFamily,
        fontSize: fontSize,
        color: color,
        backgroundColor: backgroundColor,
        backgroundOpacity: backgroundOpacity,
        x: x,
        y: y,
        width: width,
        height: height,
        startMs: startMs,
        endMs: endMs,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'font_family': fontFamily,
        'font_size': fontSize,
        'color': color,
        if (backgroundColor != null) 'background_color': backgroundColor,
        'background_opacity': backgroundOpacity,
        'x': x,
        'y': y,
        'width': width,
        'height': height,
        'start_ms': startMs,
        if (endMs != null) 'end_ms': endMs,
      };

  /// آیا در زمان فعلی پیش‌نمایش دیده شود؟
  bool visibleAt(int positionMs) {
    if (positionMs < startMs) return false;
    final end = endMs;
    if (end != null && positionMs > end) return false;
    return true;
  }
}

/// وضعیت کامل ویرایش ویدیو.
class StoryVideoEdit {
  StoryVideoEdit({
    this.trimStartMs = 0,
    this.trimEndMs = 0,
    this.speed = 1.0,
    this.volume = 1.0,
    this.muted = false,
    this.fit = 'contain',
    this.brightness = 0,
    this.contrast = 0,
    this.saturate = 0,
    this.warmth = 0,
    this.filter = StoryVideoFilterPreset.none,
    List<StoryVideoTextOverlay>? texts,
  }) : texts = texts ?? <StoryVideoTextOverlay>[];

  factory StoryVideoEdit.fromJson(Map<String, dynamic>? json) {
    if (json == null || json.isEmpty) return StoryVideoEdit();
    final textsRaw = json['texts'];
    return StoryVideoEdit(
      trimStartMs: (json['trim_start_ms'] as num?)?.toInt() ?? 0,
      trimEndMs: (json['trim_end_ms'] as num?)?.toInt() ?? 0,
      speed: _clampSpeed((json['speed'] as num?)?.toDouble() ?? 1),
      volume: ((json['volume'] as num?)?.toDouble() ?? 1).clamp(0.0, 1.0),
      muted: json['muted'] == true,
      fit: _fitOf(json['fit']?.toString()),
      brightness: ((json['brightness'] as num?)?.toDouble() ?? 0).clamp(-1.0, 1.0),
      contrast: ((json['contrast'] as num?)?.toDouble() ?? 0).clamp(-1.0, 1.0),
      saturate: ((json['saturate'] as num?)?.toDouble() ?? 0).clamp(-1.0, 1.0),
      warmth: ((json['warmth'] as num?)?.toDouble() ?? 0).clamp(-1.0, 1.0),
      filter: StoryVideoFilterPresetX.fromId(json['filter']?.toString()),
      texts: textsRaw is List
          ? [
              for (final row in textsRaw)
                if (row is Map)
                  StoryVideoTextOverlay.fromJson(
                    Map<String, dynamic>.from(row),
                  ),
            ]
          : null,
    );
  }

  /// از اسلاید فعلی (media_start + duration + video_edit).
  factory StoryVideoEdit.fromSlide({
    required int mediaStartMs,
    required int durationMs,
    required int fileDurationMs,
    Map<String, dynamic>? videoEditJson,
    List<StoryVideoTextOverlay>? existingTexts,
  }) {
    final fileMs = fileDurationMs > 0 ? fileDurationMs : durationMs;
    final edit = StoryVideoEdit.fromJson(videoEditJson);
    final start = mediaStartMs.clamp(0, fileMs);
    var end = edit.trimEndMs > 0
        ? edit.trimEndMs
        : (start + (durationMs > 0 ? durationMs : fileMs));
    end = end.clamp(start + 500, fileMs > 0 ? fileMs : end);
    return StoryVideoEdit(
      trimStartMs: edit.trimStartMs > 0 ? edit.trimStartMs.clamp(0, end) : start,
      trimEndMs: end,
      speed: edit.speed,
      volume: edit.volume,
      muted: edit.muted,
      fit: edit.fit,
      brightness: edit.brightness,
      contrast: edit.contrast,
      saturate: edit.saturate,
      warmth: edit.warmth,
      filter: edit.filter,
      texts: existingTexts ?? edit.texts.map((t) => t.copy()).toList(),
    );
  }

  int trimStartMs;
  int trimEndMs;
  double speed;
  double volume;
  bool muted;
  String fit;
  double brightness;
  double contrast;
  double saturate;
  double warmth;
  StoryVideoFilterPreset filter;
  List<StoryVideoTextOverlay> texts;

  int get selectedDurationMs {
    final raw = (trimEndMs - trimStartMs).clamp(0, 1 << 30);
    if (speed <= 0) return raw;
    return (raw / speed).round().clamp(500, 1 << 30);
  }

  int get trimLengthMs => (trimEndMs - trimStartMs).clamp(0, 1 << 30);

  bool get isDefault =>
      trimStartMs == 0 &&
      speed == 1.0 &&
      volume == 1.0 &&
      !muted &&
      fit == 'contain' &&
      brightness == 0 &&
      contrast == 0 &&
      saturate == 0 &&
      warmth == 0 &&
      filter == StoryVideoFilterPreset.none &&
      texts.isEmpty;

  BoxFit get boxFit => fit == 'cover' ? BoxFit.cover : BoxFit.contain;

  double get effectiveVolume => muted ? 0.0 : volume.clamp(0.0, 1.0);

  StoryVideoEdit copy() => StoryVideoEdit(
        trimStartMs: trimStartMs,
        trimEndMs: trimEndMs,
        speed: speed,
        volume: volume,
        muted: muted,
        fit: fit,
        brightness: brightness,
        contrast: contrast,
        saturate: saturate,
        warmth: warmth,
        filter: filter,
        texts: texts.map((t) => t.copy()).toList(),
      );

  Map<String, dynamic> toJson() => {
        'trim_start_ms': trimStartMs,
        'trim_end_ms': trimEndMs,
        'speed': speed,
        'volume': volume,
        'muted': muted,
        'fit': fit,
        'brightness': brightness,
        'contrast': contrast,
        'saturate': saturate,
        'warmth': warmth,
        'filter': filter.id,
        'texts': [for (final t in texts) t.toJson()],
      };

  /// ماتریس رنگ برای پیش‌نمایش و نمایش.
  ColorFilter get colorFilter {
    var b = brightness;
    var c = contrast;
    var s = saturate;
    var w = warmth;
    switch (filter) {
      case StoryVideoFilterPreset.none:
        break;
      case StoryVideoFilterPreset.vivid:
        s = (s + 0.35).clamp(-1.0, 1.0);
        c = (c + 0.12).clamp(-1.0, 1.0);
      case StoryVideoFilterPreset.mono:
        s = -1.0;
      case StoryVideoFilterPreset.warm:
        w = (w + 0.35).clamp(-1.0, 1.0);
      case StoryVideoFilterPreset.cool:
        w = (w - 0.35).clamp(-1.0, 1.0);
      case StoryVideoFilterPreset.soft:
        c = (c - 0.15).clamp(-1.0, 1.0);
        b = (b + 0.08).clamp(-1.0, 1.0);
    }
    // contrast around 1, saturate around 1, brightness offset, warmth as r/b bias
    final contrastFactor = 1 + c;
    final sat = 1 + s;
    final rw = w * 25;
    final bw = -w * 25;
    // Grayscale mix for saturate: (1-sat)*luma + sat*channel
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

  void resetImage() {
    brightness = 0;
    contrast = 0;
    saturate = 0;
    warmth = 0;
    filter = StoryVideoFilterPreset.none;
  }

  void resetTrim(int fileDurationMs) {
    trimStartMs = 0;
    trimEndMs = fileDurationMs;
  }

  static double _clampSpeed(double value) {
    var best = 1.0;
    var bestDist = double.infinity;
    for (final s in kStoryVideoSpeeds) {
      final d = (s - value).abs();
      if (d < bestDist) {
        bestDist = d;
        best = s;
      }
    }
    return best;
  }

  static String _fitOf(String? raw) {
    if (raw == 'cover' || raw == 'fill') return 'cover';
    return 'contain';
  }
}

/// خواندن/نوشتن `video_edit` روی سند اسلاید.
Map<String, dynamic>? readSlideVideoEdit(Map<String, dynamic> doc) {
  final raw = doc['video_edit'];
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) return Map<String, dynamic>.from(raw);
  return null;
}

void writeSlideVideoEdit(Map<String, dynamic> doc, StoryVideoEdit edit) {
  doc['video_edit'] = edit.toJson();
}

void clearSlideVideoEdit(Map<String, dynamic> doc) {
  doc.remove('video_edit');
}
