// lib/app/pages/story_editor/story_editor_canvas.dart
//
// سطحِ لمسیِ بومِ ادیتور. رندر هرگز اینجا ساخته نمی‌شود: همان `StoryCanvas`
// مشترک صحنه را می‌کشد و این فایل فقط از `overlayBuilder` همان بوم بیرون
// می‌آید، پس مقیاس/موقعیت دستگیره‌ها دقیقاً از همان `StoryGeometry` می‌آید که
// لایه‌ها با آن نشسته‌اند (بند ۶۲ — یک هندسه).

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/story/widgets/story_engine/story_engine.dart';
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_controller.dart';

/// بومِ ویرایشِ اسلاید انتخاب‌شده: انتخاب با لمس، کشیدن، اندازه و چرخش.
class StoryEditorCanvas extends StatelessWidget {
  const StoryEditorCanvas({super.key, required this.editor});

  final StoryEditorController editor;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: editor,
      builder: (context, _) {
        final slide = editor.selectedSlide;
        if (slide == null) {
          return const ColoredBox(
            color: Color(0xFF101010),
            child: Center(
              child: Text(
                'اسلایدی برای ویرایش نیست.',
                style: TextStyle(
                  color: Colors.white70,
                  fontFamily: 'Vazirmatn',
                ),
              ),
            ),
          );
        }
        return Container(
          color: const Color(0xFF0B0F1A),
          child: StoryCanvas(
            doc: slide.view,
            media: StorySlideMedia(slide: slide),
            overlayBuilder: (context, geo) => _GestureLayer(
              key: ValueKey(slide.id),
              editor: editor,
              geo: geo,
              slide: slide,
            ),
          ),
        );
      },
    );
  }
}

/// رسانهٔ خودِ اسلاید با همان ویجت Viewer.
/// نوار اسلایدها/تصویرک: `live=false` (قاب ثابت).
/// ادیتور ساده برای ویدیو: `live=true` تا پخش و ویرایش روی همان بوم ممکن باشد.
class StorySlideMedia extends StatelessWidget {
  const StorySlideMedia({
    super.key,
    required this.slide,
    this.live = false,
    this.muted = false,
    this.playing,
    this.fit = BoxFit.contain,
  });

  final StorySlideDraft slide;

  /// پخش زندهٔ ویدیو (ادیتور ساده).
  final bool live;

  final bool muted;

  /// اگر null باشد از `live` پیروی می‌کند.
  final bool? playing;

  /// در ادیتور معمولاً contain تا ویدیو برش نخورد.
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (!slide.hasMedia) return const SizedBox.shrink();
    final videoEdit = slide.view.videoEdit;
    final speed = (videoEdit['speed'] as num?)?.toDouble();
    final volume = (videoEdit['volume'] as num?)?.toDouble();
    final editMuted = videoEdit['muted'] == true;
    final fitRaw = videoEdit['fit']?.toString();
    final resolvedFit = fitRaw == 'cover' || fitRaw == 'fill'
        ? BoxFit.cover
        : fit;
    ColorFilter? filter;
    if (videoEdit.isNotEmpty) {
      // فقط وقتی تنظیم تصویر غیرپیش‌فرض است فیلتر بساز.
      final hasTone = [
        videoEdit['brightness'],
        videoEdit['contrast'],
        videoEdit['saturate'],
        videoEdit['warmth'],
      ].any((v) => v is num && v != 0);
      final preset = videoEdit['filter']?.toString();
      if (hasTone || (preset != null && preset != 'none')) {
        filter = _slideVideoColorFilter(videoEdit);
      }
    }
    return StoryMediaView(
      media: slide.mediaView,
      live: live,
      playing: playing,
      muted: muted || editMuted,
      volume: volume,
      playbackSpeed: speed,
      colorFilter: filter,
      fit: resolvedFit,
    );
  }
}

ColorFilter _slideVideoColorFilter(Map<String, dynamic> videoEdit) {
  // همان منطق سبک StoryVideoEdit.colorFilter بدون وابستگی به ماژول ادیتور.
  var b = (videoEdit['brightness'] as num?)?.toDouble() ?? 0;
  var c = (videoEdit['contrast'] as num?)?.toDouble() ?? 0;
  var s = (videoEdit['saturate'] as num?)?.toDouble() ?? 0;
  var w = (videoEdit['warmth'] as num?)?.toDouble() ?? 0;
  switch (videoEdit['filter']?.toString()) {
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

// ---------------------------------------------------------------------------
//  لایهٔ لمسی
// ---------------------------------------------------------------------------

enum _DragKind { none, move, resize, rotate }

class _GestureLayer extends StatefulWidget {
  const _GestureLayer({
    super.key,
    required this.editor,
    required this.geo,
    required this.slide,
  });

  final StoryEditorController editor;
  final StoryGeometry geo;
  final StorySlideDraft slide;

  @override
  State<_GestureLayer> createState() => _GestureLayerState();
}

class _GestureLayerState extends State<_GestureLayer> {
  static const double _handleTouch = 26;
  static const double _minSize = 0.02;

  _DragKind _kind = _DragKind.none;
  int _handle = -1;
  Offset _start = Offset.zero;
  StoryLayer? _startLayer;

  StoryGeometry get geo => widget.geo;

  StoryEditorController get editor => widget.editor;

  List<StoryLayer> get _ordered {
    final layers = widget.slide.view.layers.toList()
      ..sort((a, b) => b.zIndex.compareTo(a.zIndex)); // از رو به زیر
    return layers;
  }

  StoryLayer? get _selected {
    final id = editor.selectedLayerId;
    return id == null ? null : widget.slide.view.layerById(id);
  }

  bool get _editable => !editor.isReadOnly;

  @override
  void didUpdateWidget(covariant _GestureLayer old) {
    super.didUpdateWidget(old);
    if (old.slide.id != widget.slide.id) {
      _kind = _DragKind.none;
      _startLayer = null;
    }
  }

  // -- هندسهٔ دستگیره‌ها ----------------------------------------------------

  /// چهار گوشه + دستگیرهٔ چرخش، به ترتیبِ bottom-right، bottom-left،
  /// top-right، top-left (برای resize نسبت به گوشهٔ روبه‌رو).
  List<Offset> _handlePoints(Rect rect, double rotation) {
    final corners = [
      rect.bottomRight,
      rect.bottomLeft,
      rect.topRight,
      rect.topLeft,
    ];
    if (rotation == 0) return corners;
    return [
      for (final corner in corners) _rotate(corner, rect.center, rotation),
    ];
  }

  Offset _rotate(Offset point, Offset center, double degrees) {
    final angle = degrees * math.pi / 180;
    final cos = math.cos(angle);
    final sin = math.sin(angle);
    final dx = point.dx - center.dx;
    final dy = point.dy - center.dy;
    return Offset(
      dx * cos - dy * sin + center.dx,
      dx * sin + dy * cos + center.dy,
    );
  }

  Offset _rotationHandle(Rect rect, double rotation) =>
      _rotate(Offset(rect.center.dx, rect.top - 30), rect.center, rotation);

  int? _handleAt(Offset local, Rect rect, double rotation) {
    final points = _handlePoints(rect, rotation);
    for (var index = 0; index < points.length; index++) {
      if ((points[index] - local).distance <= _handleTouch) return index;
    }
    return null;
  }

  StoryLayer? _layerAt(Offset local) {
    for (final layer in _ordered) {
      if (!layer.visible) continue;
      if (geo.contains(local, geo.rectOf(layer), layer)) return layer;
    }
    return null;
  }

  // -- رویدادها -------------------------------------------------------------

  void _onTapUp(TapUpDetails details) {
    final local = details.localPosition;
    final hit = _layerAt(local);
    editor.selectLayer(hit?.id);
  }

  void _onPanStart(DragStartDetails details) {
    final local = details.localPosition;
    final selected = _selected;
    if (selected != null && !_selectedLocked) {
      final rect = geo.rectOf(selected);
      final handle = _handleAt(local, rect, selected.rotation);
      if (handle != null) {
        _kind = _DragKind.resize;
        _handle = handle;
        _start = local;
        _startLayer = selected;
        return;
      }
      if ((_rotationHandle(rect, selected.rotation) - local).distance <=
          _handleTouch) {
        _kind = _DragKind.rotate;
        _start = local;
        _startLayer = selected;
        return;
      }
    }
    final hit = _layerAt(local);
    if (hit == null) {
      editor.selectLayer(null);
      _kind = _DragKind.none;
      return;
    }
    editor.selectLayer(hit.id);
    if (hit.locked || !_editable) {
      _kind = _DragKind.none;
      return;
    }
    _kind = _DragKind.move;
    _handle = -1;
    _start = local;
    _startLayer = hit;
  }

  bool get _selectedLocked {
    final selected = _selected;
    return selected == null || selected.locked || !_editable;
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final source = _startLayer;
    if (_kind == _DragKind.none || source == null) return;
    final delta = details.localPosition - _start;
    switch (_kind) {
      case _DragKind.move:
        _move(source, delta);
      case _DragKind.resize:
        _resize(source, delta);
      case _DragKind.rotate:
        _rotateLayer(source, details.localPosition);
      case _DragKind.none:
        break;
    }
  }

  void _onPanEnd(DragEndDetails _) => _finishPan();

  void _onPanCancel() => _finishPan();

  void _finishPan() {
    final moved = _kind != _DragKind.none;
    _kind = _DragKind.none;
    _handle = -1;
    _startLayer = null;
    if (moved) editor.endBurst();
  }

  void _move(StoryLayer source, Offset delta) {
    final shift = geo.normalizeDelta(delta);
    final origin = geo.clampOrigin(
      source.x + shift.dx,
      source.y + shift.dy,
      source,
    );
    editor.setLayerGeometry(
      source.id,
      x: _unit(origin.dx),
      y: _unit(origin.dy),
      burst: true,
    );
  }

  void _resize(StoryLayer source, Offset delta) {
    final shift = geo.normalizeDelta(delta);
    final right = _handle == 0 || _handle == 2;
    final bottom = _handle == 0 || _handle == 1;
    var width = source.width + (right ? shift.dx : -shift.dx);
    var height = source.height + (bottom ? shift.dy : -shift.dy);
    width = width.clamp(_minSize, 1.0).toDouble();
    height = height.clamp(_minSize, 1.0).toDouble();
    var x = source.x;
    var y = source.y;
    if (source.rotation == 0) {
      if (!right) x = source.x + source.width - width;
      if (!bottom) y = source.y + source.height - height;
      x = x.clamp(0.0, 1 - width).toDouble();
      y = y.clamp(0.0, 1 - height).toDouble();
    } else {
      // با چرخش، مرکز لایه مرجعِ مستطیلِ on-screen است؛ اندازه حول همان
      // مرکز عوض می‌شود تا دستگیره از انگشت جدا نیفتد.
      x = (x + source.width / 2 - width / 2).clamp(0.0, 1 - width).toDouble();
      y = (y + source.height / 2 - height / 2)
          .clamp(0.0, 1 - height)
          .toDouble();
    }
    editor.setLayerGeometry(
      source.id,
      x: _unit(x),
      y: _unit(y),
      width: _unit(width),
      height: _unit(height),
      burst: true,
    );
  }

  void _rotateLayer(StoryLayer source, Offset local) {
    final center = geo.rectOf(source).center;
    final angle =
        math.atan2(local.dy - center.dy, local.dx - center.dx) * 180 / math.pi +
        90;
    var degrees = angle;
    while (degrees > 180) {
      degrees -= 360;
    }
    while (degrees < -180) {
      degrees += 360;
    }
    editor.setLayerGeometry(
      source.id,
      rotation: degrees.roundToDouble(),
      burst: true,
    );
  }

  static double _unit(double value) =>
      (value.isNaN ? 0 : value.clamp(0.0, 1.0)).toDouble();

  // -- رسم ------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: _onTapUp,
            onPanStart: _onPanStart,
            onPanUpdate: _onPanUpdate,
            onPanEnd: _onPanEnd,
            onPanCancel: _onPanCancel,
          ),
        ),
        if (selected != null) _Frame(layer: selected, geo: geo),
        if (selected != null && !_editable) const _Badge(text: 'فقط‌خواند'),
      ],
    );
  }
}

/// کادر انتخاب + دستگیره‌ها (خودِ لایه را همان `StoryCanvas` می‌کشد).
class _Frame extends StatelessWidget {
  const _Frame({required this.layer, required this.geo});

  final StoryLayer layer;
  final StoryGeometry geo;

  @override
  Widget build(BuildContext context) {
    final rect = geo.rectOf(layer);
    return Stack(
      children: [
        Positioned.fromRect(
          rect: rect,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(
                  color: layer.locked
                      ? const Color(0xFFF5A623)
                      : const Color(0xFF1769E0),
                  width: 1.6,
                ),
              ),
            ),
          ),
        ),
        if (!layer.locked)
          for (final corner in _corners(rect, layer.rotation))
            Positioned(
              left: corner.dx - 6,
              top: corner.dy - 6,
              child: const _Knob(),
            ),
        if (!layer.locked)
          Positioned(
            left: _rotationPoint(rect, layer.rotation).dx - 8,
            top: _rotationPoint(rect, layer.rotation).dy - 8,
            child: const _Knob(round: true, color: Color(0xFF18A879)),
          ),
      ],
    );
  }

  static List<Offset> _corners(Rect rect, double rotation) {
    final points = [
      rect.bottomRight,
      rect.bottomLeft,
      rect.topRight,
      rect.topLeft,
    ];
    if (rotation == 0) return points;
    return [for (final point in points) _rotated(point, rect.center, rotation)];
  }

  static Offset _rotationPoint(Rect rect, double rotation) =>
      _rotated(Offset(rect.center.dx, rect.top - 30), rect.center, rotation);

  static Offset _rotated(Offset point, Offset center, double degrees) {
    final angle = degrees * math.pi / 180;
    final cos = math.cos(angle);
    final sin = math.sin(angle);
    final dx = point.dx - center.dx;
    final dy = point.dy - center.dy;
    return Offset(
      dx * cos - dy * sin + center.dx,
      dx * sin + dy * cos + center.dy,
    );
  }
}

class _Knob extends StatelessWidget {
  const _Knob({this.round = false, this.color = const Color(0xFF1769E0)});

  final bool round;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: round ? 16 : 12,
        height: round ? 16 : 12,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: round ? BoxShape.circle : BoxShape.rectangle,
          border: Border.all(color: color, width: 2),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 8,
      top: 8,
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.black54,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontFamily: 'Vazirmatn',
              fontSize: 11,
            ),
          ),
        ),
      ),
    );
  }
}
