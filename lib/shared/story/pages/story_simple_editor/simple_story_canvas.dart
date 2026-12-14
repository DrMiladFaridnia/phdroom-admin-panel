// lib/app/pages/story_simple_editor/simple_story_canvas.dart
//
// سطحِ لمسیِ بوم در ادیتور ساده. رندر هنوز همان `StoryCanvas` مشترک است و
// هندسه هنوز همان `StoryGeometry` (بند ۶۲ — یک هندسه)؛ تنها چیزِ تازه،
// خودِ اَشکالِ حرکت است:
// • یک انگشت روی لایه = جابه‌جایی
// • دو انگشت = بزرگ/کوچک‌نمایی + چرخش هم‌زمان
// • دستگیره‌های گوشه و قلابِ چرخش = ریزِ کاری روی دسکتاپ
// • ناحیهٔ «حذف» تنها وقتی ظاهر می‌شود که انگشت روی لایه نشسته باشد
// • کادرِ انتخاب ابزارهای همان لایه را هم دورش می‌گذارد: متن همان‌جا نوشته
//   می‌شود و اندازه و ترازش همان‌جا عوض می‌شود — بی‌شیت و بی‌پنلِ دائمی
// • رسانه پایینِ اسلاید است و دست‌نخوردنی؛ فهرستِ لایه‌ای این‌جا نیست
//
// هیچ عدد X/Y این‌جا نشان داده نمی‌شود و هیچ پنل تنظیمِ دائمی‌ای نیست —
// دقیقاً همان چیزی که اسپک می‌خواهد.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/story/widgets/story_engine/story_engine.dart';
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_canvas.dart' show StorySlideMedia;
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_controller.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_kit.dart';

/// بومِ تمام‌صفحهٔ اسلایدِ انتخاب‌شده + حرکت‌های لمسی ساده.
class SimpleStoryCanvas extends StatelessWidget {
  const SimpleStoryCanvas({
    super.key,
    required this.editor,
    this.editingLayerId,
    this.onEditChange,
    this.videoPlaying = true,
    this.videoMuted = false,
  });

  final StoryEditorController editor;

  /// لایه‌ای که کاربر همین حالا داخلش تایپ می‌کند؛ بی‌ویرایشِ درجا `null`.
  final String? editingLayerId;
  final ValueChanged<String?>? onEditChange;

  /// پخش زندهٔ ویدیو در ادیتور (از نوار ویدیو کنترل می‌شود).
  final bool videoPlaying;
  final bool videoMuted;

  @override
  Widget build(BuildContext context) {
    // فقط canvasEpoch برای ژست زنده؛ انتخاب لایه با ValueListenable جدا.
    return ListenableBuilder(
      listenable: Listenable.merge([
        editor.canvasEpoch,
        editor.selectionTick,
      ]),
      builder: (context, _) {
        final slide = editor.selectedSlide;
        if (slide == null) {
          return const ColoredBox(
            color: SimpleStoryInk.surface,
            child: Center(
              child: Text(
                'بوم استوری آماده نیست.',
                style: TextStyle(
                  color: SimpleStoryInk.onDarkMuted,
                  fontFamily: 'Vazirmatn',
                ),
              ),
            ),
          );
        }
        // رسانهٔ اسلاید (تصویر یا ویدیو) — نه لایهٔ IMAGE تکراری.
        final media = slide.hasMedia
            ? StorySlideMedia(
                key: ValueKey(
                  'media-${slide.id}-${slide.videoUrl}-'
                  '${slide.imageUrl}-${slide.mediaStartMs}',
                ),
                slide: slide,
                live: slide.videoUrl != null,
                muted: videoMuted,
                playing: videoPlaying,
                fit: BoxFit.contain,
              )
            : null;
        final hidden = <String>{
          if (editingLayerId != null) editingLayerId!,
          if (slide.hasMedia)
            for (final layer in slide.view.layers)
              if (layer.type == 'IMAGE' &&
                  layer.width >= 0.85 &&
                  layer.height >= 0.85 &&
                  layer.x <= 0.08 &&
                  layer.y <= 0.08)
                layer.id,
        };
        return ColoredBox(
          color: SimpleStoryInk.surface,
          child: RepaintBoundary(
            child: StoryCanvas(
              doc: slide.view,
              media: media,
              hiddenLayerIds: hidden,
              overlayBuilder: (context, geo) => _SimpleGestureLayer(
                key: ValueKey(slide.id ?? 'new'),
                editor: editor,
                geo: geo,
                slide: slide,
                editingLayerId: editingLayerId,
                onEditChange: onEditChange,
              ),
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
//  حالت‌های حرکت
// ---------------------------------------------------------------------------

enum _Move { none, dragging, resize, rotate }

/// مقادیرِ قفل‌شده در لحظهٔ شروع حرکت. هرگز از خودِ لایه در میانهٔ حرکت
/// خوانده نمی‌شود، چون لایه زنده است و جابه‌جایی روی مقدارِ уже-اعمال‌شده
/// جمع می‌شد (سرعت فزاینده).
class _Anchor {
  _Anchor.of(StoryLayer layer)
    : x = layer.x,
      y = layer.y,
      width = layer.width,
      height = layer.height,
      rotation = layer.rotation,
      scale = layer.scale,
      fontSize = layer.fontSize,
      type = layer.type;

  final double x;
  final double y;
  final double width;
  final double height;
  final double rotation;
  final double scale;
  final int fontSize;
  final String type;

  bool get isText => type == 'TEXT';

  /// `scale` فقط برای این سه نوع در قرارداد سرور مجاز است.
  bool get hasScaleKey =>
      type == 'TEXT' || type == 'IMAGE' || type == 'STICKER';
}

class _SimpleGestureLayer extends StatefulWidget {
  const _SimpleGestureLayer({
    super.key,
    required this.editor,
    required this.geo,
    required this.slide,
    this.editingLayerId,
    this.onEditChange,
  });

  final StoryEditorController editor;
  final StoryGeometry geo;
  final StorySlideDraft slide;
  final String? editingLayerId;
  final ValueChanged<String?>? onEditChange;

  @override
  State<_SimpleGestureLayer> createState() => _SimpleGestureLayerState();
}

class _SimpleGestureLayerState extends State<_SimpleGestureLayer> {
  // دستگیره‌های بزرگ‌تر تا متن و تصویر روی موبایل راحت‌تر جابه‌جا شوند.
  static const double _handleTouch = 40;
  static const double _minSize = 0.03;

  _Move _move = _Move.none;
  int _handle = -1;
  Offset _startFocal = Offset.zero;
  _Anchor? _anchor;
  String? _movedLayerId;
  Size _size = Size.zero;

  StoryGeometry get geo => widget.geo;

  StoryEditorController get editor => widget.editor;

  bool get _editable => editor.canMutateCurrent;

  StoryLayer? get _selected {
    final id = editor.selectedLayerId;
    if (id == null) return null;
    return widget.slide.view.layerById(id);
  }

  /// از رو به زیر — همان ترتیبی که کاربر می‌بیند (متن، تصویر، استیکر…).
  List<StoryLayer> get _ordered {
    final layers = widget.slide.view.layers.toList()
      ..sort((a, b) => b.zIndex.compareTo(a.zIndex));
    return layers;
  }

  @override
  void didUpdateWidget(covariant _SimpleGestureLayer old) {
    super.didUpdateWidget(old);
    if (old.slide.id != widget.slide.id) _reset();
  }

  void _reset() {
    _move = _Move.none;
    _handle = -1;
    _anchor = null;
    _movedLayerId = null;
  }

  // -- هندسه ---------------------------------------------------------------

  int? _handleAt(
    Offset local,
    Rect rect,
    double rotation, {
    bool textSides = false,
  }) {
    final points = _cornerPoints(rect, rotation);
    for (var index = 0; index < points.length; index++) {
      if ((points[index] - local).distance <= _handleTouch) return index;
    }
    // دستگیره‌های چپ/راست متن — گرفتن و کشیدن عرض (مثل بله).
    if (textSides) {
      final left = _rotateAround(rect.centerLeft, rect.center, rotation);
      final right = _rotateAround(rect.centerRight, rect.center, rotation);
      if ((left - local).distance <= _handleTouch) return 4;
      if ((right - local).distance <= _handleTouch) return 5;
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

  void _endEditing() {
    if (widget.editingLayerId == null) return;
    widget.onEditChange?.call(null);
    editor.endBurst();
  }

  bool _isWritableText(StoryLayer layer) =>
      _editable && layer.type == 'TEXT' && !layer.locked;

  void _onTapUp(TapUpDetails details) {
    final hit = _layerAt(details.localPosition);
    if (hit == null) {
      _endEditing();
      editor.selectLayer(null);
      return;
    }
    final alreadySelected = editor.selectedLayerId == hit.id;
    editor.selectLayer(hit.id);
    // ضربهٔ اول = انتخاب + دستگیره برای گرفتن/جابه‌جایی؛
    // ضربهٔ دوم روی همان متن = ورود به نوشتن.
    if (_isWritableText(hit) && alreadySelected) {
      widget.onEditChange?.call(hit.id);
      return;
    }
    _endEditing();
  }

  void _onScaleStart(ScaleStartDetails details) {
    final local = details.localFocalPoint;
    final selected = _selected;
    if (selected != null && _editable && !selected.locked) {
      final rect = geo.rectOf(selected);
      final handle = _handleAt(
        local,
        rect,
        selected.rotation,
        textSides: selected.type == 'TEXT',
      );
      if (handle != null) {
        _begin(_Move.resize, selected, local, handle: handle);
        return;
      }
      if ((_rotatePoint(rect, selected.rotation) - local).distance <=
          _handleTouch) {
        _begin(_Move.rotate, selected, local);
        return;
      }
    }
    final hit = _layerAt(local);
    if (hit == null) {
      _endEditing();
      editor.selectLayer(null);
      _reset();
      return;
    }
    editor.selectLayer(hit.id);
    if (hit.locked || !_editable) {
      _reset();
      return;
    }
    _begin(_Move.dragging, hit, local);
  }

  void _begin(_Move kind, StoryLayer layer, Offset focal, {int handle = -1}) {
    _endEditing();
    setState(() {
      _move = kind;
      _handle = handle;
      _startFocal = focal;
      _anchor = _Anchor.of(layer);
      _movedLayerId = layer.id;
    });
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final anchor = _anchor;
    final id = _movedLayerId;
    if (anchor == null || id == null || _move == _Move.none) return;
    final local = details.localFocalPoint;
    switch (_move) {
      case _Move.resize:
        _resize(anchor, id, local);
      case _Move.rotate:
        _rotate(anchor, id, local);
      case _Move.dragging:
        _drag(anchor, id, details);
      case _Move.none:
        break;
    }
  }

  void _onScaleEnd(ScaleEndDetails _) {
    final moved = _move != _Move.none;
    setState(_reset);
    if (moved) editor.endBurst();
  }

  /// جابه‌جایی با یک انگشت؛ با دو انگشت، بزرگ‌نمایی و چرخش هم روی همان
  /// حرکت سوار می‌شود (قرارداد اینستاگرام).
  void _drag(_Anchor anchor, String id, ScaleUpdateDetails details) {
    final shift = geo.normalizeDelta(details.localFocalPoint - _startFocal);
    final patch = <String, Object?>{
      'x': _unit(anchor.x + shift.dx, anchor.width),
      'y': _unit(anchor.y + shift.dy, anchor.height),
    };
    if (details.pointerCount >= 2) {
      _writeScale(anchor, id, details, extra: patch);
      return;
    }
    editor.updateLayer(id, patch, burst: true);
  }

  void _writeScale(
    _Anchor anchor,
    String id,
    ScaleUpdateDetails details, {
    Map<String, Object?> extra = const {},
  }) {
    final factor = details.scale <= 0 ? 1.0 : details.scale;
    final patch = <String, Object?>{...extra};
    if (anchor.isText) {
      // متن با `scale` بزرگ نمی‌شود (فونت واحدِ بوم است)، پس قلم درشت می‌شود
      // و جعبه هم حول مرکز همان ضریب را می‌گیرد تا دستگیره‌ها گم نشوند.
      final width = (anchor.width * factor).clamp(_minSize, 1.0).toDouble();
      final height = (anchor.height * factor).clamp(_minSize, 1.0).toDouble();
      patch['font_size'] = (anchor.fontSize * factor).clamp(6, 400).round();
      patch['auto_size'] = true;
      patch['width'] = width;
      patch['height'] = height;
      patch['x'] = _unit(anchor.x + (anchor.width - width) / 2, width);
      patch['y'] = _unit(anchor.y + (anchor.height - height) / 2, height);
    } else if (anchor.hasScaleKey) {
      patch['scale'] = (anchor.scale * factor).clamp(0.05, 20.0).toDouble();
    } else {
      final width = (anchor.width * factor).clamp(_minSize, 1.0).toDouble();
      final height = (anchor.height * factor).clamp(_minSize, 1.0).toDouble();
      patch['width'] = width;
      patch['height'] = height;
      patch['x'] = _unit(anchor.x + (anchor.width - width) / 2, width);
      patch['y'] = _unit(anchor.y + (anchor.height - height) / 2, height);
    }
    final rotation = anchor.rotation + details.rotation * 180 / math.pi;
    patch['rotation'] = _normalizedDegrees(rotation).roundToDouble();
    editor.updateLayer(id, patch, burst: true);
  }

  void _resize(_Anchor anchor, String id, Offset local) {
    final raw = geo.normalizeDelta(local - _startFocal);
    // دستگیره روی مستطیلِ نهایی (width × scale) نشسته، پس جابه‌جایی باید به
    // واحدِ قبل از scale برگردد وگرنه انگشت از دسته جلو می‌زند.
    final factor = anchor.hasScaleKey ? anchor.scale : 1.0;
    final shift = Offset(raw.dx / factor, raw.dy / factor);

    // دستگیرهٔ کناری متن: فقط عرض.
    if (_handle == 4 || _handle == 5) {
      final right = _handle == 5;
      final width = (anchor.width + (right ? shift.dx : -shift.dx))
          .clamp(_minSize, 1.0)
          .toDouble();
      var x = anchor.x;
      if (!right) x = anchor.x + anchor.width - width;
      editor.updateLayer(id, {
        'x': _unit(x, width),
        'width': width,
        'auto_size': true,
      }, burst: true);
      return;
    }

    final right = _handle == 0 || _handle == 2;
    final bottom = _handle == 0 || _handle == 1;
    final width = (anchor.width + (right ? shift.dx : -shift.dx))
        .clamp(_minSize, 1.0)
        .toDouble();
    final height = (anchor.height + (bottom ? shift.dy : -shift.dy))
        .clamp(_minSize, 1.0)
        .toDouble();
    var x = anchor.x;
    var y = anchor.y;
    if (!right) x = anchor.x + anchor.width - width;
    if (!bottom) y = anchor.y + anchor.height - height;
    final patch = <String, Object?>{
      'x': _unit(x, width),
      'y': _unit(y, height),
      'width': width,
      'height': height,
    };
    // تغییر اندازهٔ متن: با بزرگ/کوچک‌شدنِ کادر دورش، قلم هم همان ضریب را
    // می‌گیرد تا متن از کادر خارج نشود.
    if (anchor.isText && anchor.width > 0) {
      final ratio = width / anchor.width;
      patch['font_size'] = (anchor.fontSize * ratio).clamp(6, 400).round();
      patch['auto_size'] = true;
    }
    editor.updateLayer(id, patch, burst: true);
  }

  void _rotate(_Anchor anchor, String id, Offset local) {
    // مرکز جعبه — `scale` در `rectOf` حول همین مرکز ضرب می‌شود، پس لازم نیست
    // در محاسبهٔ مرکز وارد شود.
    final center = Offset(
      anchor.x * geo.viewWidth + anchor.width * geo.viewWidth / 2,
      anchor.y * geo.viewHeight + anchor.height * geo.viewHeight / 2,
    );
    final angle =
        math.atan2(local.dy - center.dy, local.dx - center.dx) * 180 / math.pi +
        90;
    editor.setLayerGeometry(
      id,
      rotation: _normalizedDegrees(angle).roundToDouble(),
      burst: true,
    );
  }

  static double _unit(double value, double size) =>
      (value.isNaN ? 0 : value.clamp(0.0, math.max(0.0, 1 - size))).toDouble();

  static double _normalizedDegrees(double degrees) {
    var value = degrees;
    while (value > 180) {
      value -= 360;
    }
    while (value < -180) {
      value += 360;
    }
    return value;
  }

  // -- رسم ------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    final editing = selected != null && widget.editingLayerId == selected.id;
    return LayoutBuilder(
      builder: (context, constraints) {
        _size = Size(constraints.maxWidth, constraints.maxHeight);
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: _onTapUp,
                onScaleStart: _editable ? _onScaleStart : null,
                onScaleUpdate: _editable ? _onScaleUpdate : null,
                onScaleEnd: _editable ? _onScaleEnd : null,
              ),
            ),
            if (selected != null) ...[
              _SelectionFrame(layer: selected, geo: geo),
              if (editing)
                _InlineTextEditor(
                  key: ValueKey('edit-${selected.id}'),
                  editor: editor,
                  layer: selected,
                  geo: geo,
                  onDone: _endEditing,
                )
              else
                _SelectionControls(
                  editor: editor,
                  layer: selected,
                  geo: geo,
                  canvasSize: _size,
                  onEdit: () => widget.onEditChange?.call(selected.id),
                  onDeleted: () {
                    _endEditing();
                    editor.removeLayer(selected.id);
                  },
                ),
            ],
            if (selected != null && !_editable)
              const _DarkBadge(text: 'فقط‌خواند'),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
//  کادر انتخاب و دستگیره‌ها
// ---------------------------------------------------------------------------

class _SelectionFrame extends StatelessWidget {
  const _SelectionFrame({required this.layer, required this.geo});

  final StoryLayer layer;
  final StoryGeometry geo;

  @override
  Widget build(BuildContext context) {
    final rect = geo.rectOf(layer);
    final locked = layer.locked;
    return Stack(
      children: [
        Positioned.fromRect(
          rect: rect,
          child: IgnorePointer(
            child: Transform.rotate(
              angle: layer.rotation * math.pi / 180,
              alignment: Alignment.center,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: locked
                        ? const Color(0xFFF5A623)
                        : Colors.white,
                    width: layer.type == 'TEXT' ? 1.8 : 2,
                  ),
                ),
                child: layer.type == 'TEXT'
                    ? CustomPaint(painter: _DashedBorderPainter())
                    : null,
              ),
            ),
          ),
        ),
        if (!locked)
          for (final corner in _cornerPoints(rect, layer.rotation))
            Positioned(
              left: corner.dx - 9,
              top: corner.dy - 9,
              child: const _Knob(),
            ),
        // دستگیره‌های کناری واقعی برای گرفتن عرض متن.
        if (!locked && layer.type == 'TEXT') ...[
          Positioned(
            left: rect.centerLeft.dx - 12,
            top: rect.center.dy - 12,
            child: _Knob(
              round: true,
              color: Theme.of(context).colorScheme.primary,
              size: 24,
            ),
          ),
          Positioned(
            left: rect.centerRight.dx - 12,
            top: rect.center.dy - 12,
            child: _Knob(
              round: true,
              color: Theme.of(context).colorScheme.primary,
              size: 24,
            ),
          ),
        ],
        if (!locked)
          Positioned(
            left: _rotatePoint(rect, layer.rotation).dx - 10,
            top: _rotatePoint(rect, layer.rotation).dy - 10,
            child: _Knob(
              round: true,
              color: Theme.of(context).colorScheme.tertiary,
            ),
          ),
      ],
    );
  }
}

class _Knob extends StatelessWidget {
  const _Knob({
    this.round = false,
    this.color = SimpleStoryInk.accent,
    this.size,
  });

  final bool round;
  final Color color;
  final double? size;

  @override
  Widget build(BuildContext context) {
    // دستگیرهٔ بزرگ‌تر برای لمس موبایل.
    final dim = size ?? (round ? 22.0 : 18.0);
    return IgnorePointer(
      child: Container(
        width: dim,
        height: dim,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: round ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: round ? null : BorderRadius.circular(4),
          border: Border.all(color: color, width: 2.4),
          boxShadow: const [
            BoxShadow(color: Colors.black38, blurRadius: 4, offset: Offset(0, 1)),
          ],
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    const dash = 6.0;
    const gap = 4.0;
    final path = Path()..addRRect(
      RRect.fromRectAndRadius(
        Offset.zero & size,
        const Radius.circular(2),
      ),
    );
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// ابزارهای همان لحظهٔ انتخاب — فقط ویرایش متن و حذف.
class _SelectionControls extends StatefulWidget {
  const _SelectionControls({
    required this.editor,
    required this.layer,
    required this.geo,
    required this.canvasSize,
    required this.onEdit,
    required this.onDeleted,
  });

  final StoryEditorController editor;
  final StoryLayer layer;
  final StoryGeometry geo;
  final Size canvasSize;
  final VoidCallback onEdit;
  final VoidCallback onDeleted;

  @override
  State<_SelectionControls> createState() => _SelectionControlsState();
}

class _SelectionControlsState extends State<_SelectionControls> {
  static const double _pillHeight = 40;

  @override
  Widget build(BuildContext context) {
    final rect = widget.geo.rectOf(widget.layer);
    final below = rect.bottom + 8;
    final top = below + _pillHeight <= widget.canvasSize.height
        ? below
        : math.max(8.0, rect.top - 8 - _pillHeight);
    return Positioned(
      left: 6,
      right: 6,
      top: top,
      child: _Pill(
        children: [
          if (widget.layer.type == 'TEXT')
            _PillButton(
              icon: Icons.edit_rounded,
              semantics: 'نوشتن متن',
              onTap: widget.onEdit,
            ),
          _PillButton(
            icon: Icons.delete_outline_rounded,
            semantics: 'حذف',
            danger: true,
            onTap: widget.onDeleted,
          ),
        ],
      ),
    );
  }
}

/// همان متن، روی همان جعبه — کاربر چیزی را لمس نمی‌کند که جای دیگری برود.
class _InlineTextEditor extends StatefulWidget {
  const _InlineTextEditor({
    super.key,
    required this.editor,
    required this.layer,
    required this.geo,
    required this.onDone,
  });

  final StoryEditorController editor;
  final StoryLayer layer;
  final StoryGeometry geo;
  final VoidCallback onDone;

  @override
  State<_InlineTextEditor> createState() => _InlineTextEditorState();
}

class _InlineTextEditorState extends State<_InlineTextEditor> {
  late final TextEditingController _text = TextEditingController(
    text: widget.layer.text,
  );
  late final FocusNode _focus = FocusNode()..addListener(_onFocusChange);

  void _onFocusChange() {
    if (_focus.hasFocus) return;
    final id = widget.layer.id;
    // کادرِ خالی نمی‌ماند: چیزی نوشته نشد، پس لایه هم لازم نیست.
    if (_text.text.trim().isEmpty) {
      widget.editor.removeLayer(id);
    } else {
      // تایپ با burst بود؛ یک‌بار وضعیت «ذخیره‌نشده» را ثبت کن (بدون شبکه).
      widget.editor.endBurst();
    }
    widget.onDone();
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChange);
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layer = widget.layer;
    final rect = widget.geo.rectOf(layer);
    // متنِ در‌حالِ تایپ دقیقاً جای متنِ نهایی را می‌گیرد: وسطِ عمودیِ همان
    // جعبه (همان‌طور که `StoryLayerView` می‌چیند) و همان وزنِ قلم.
    return Positioned.fromRect(
      rect: rect,
      child: Transform.rotate(
        angle: layer.rotation * math.pi / 180,
        alignment: Alignment.center,
        child: Directionality(
          textDirection: layer.direction == 'ltr'
              ? TextDirection.ltr
              : TextDirection.rtl,
          child: Align(
            alignment: Alignment.center,
            child: SizedBox(
              width: rect.width,
              child: Theme(
                // تمِ فیلد پیش‌فرض پس‌زمینهٔ سفید می‌گذارد و متن سفید دیده نمی‌شود.
                data: Theme.of(context).copyWith(
                  inputDecorationTheme: const InputDecorationTheme(
                    filled: false,
                    fillColor: Colors.transparent,
                    hoverColor: Colors.transparent,
                    focusColor: Colors.transparent,
                  ),
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: TextField(
                    controller: _text,
                    focusNode: _focus,
                    autofocus: true,
                    keyboardType: TextInputType.multiline,
                    minLines: 1,
                    maxLines: null,
                    cursorColor: storyColor(layer.color, SimpleStoryInk.onDark),
                    textAlign: _textAlign(layer.align),
                    style: TextStyle(
                      color: storyColor(layer.color, SimpleStoryInk.onDark),
                      backgroundColor: Colors.transparent,
                      fontFamily: layer.fontFamily.isEmpty
                          ? 'Vazirmatn'
                          : layer.fontFamily,
                      fontSize: widget.geo.px(layer.fontSize),
                      fontWeight: _fontWeight(layer),
                      fontStyle:
                          layer.italic ? FontStyle.italic : FontStyle.normal,
                      height: layer.lineHeight <= 0 ? null : layer.lineHeight,
                    ),
                    decoration: const InputDecoration(
                      isCollapsed: true,
                      contentPadding: EdgeInsets.zero,
                      filled: false,
                      fillColor: Colors.transparent,
                      border: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                    ),
                    onChanged: (value) => widget.editor.updateLayer(layer.id, {
                      'text': value,
                    }, burst: true),
                    onSubmitted: (_) => widget.onDone(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// وزنِ قلمِ همان موتورِ رندر — تا نوشته‌ای که تایپ می‌شود با نوشته‌ای که
/// بعد از ویرایش می‌ماند یکی بماند (پرشِ ظاهری نداشته باشد).
FontWeight _fontWeight(StoryLayer layer) => layer.bold
    ? FontWeight.w700
    : switch (layer.fontWeight) {
        100 => FontWeight.w100,
        200 => FontWeight.w200,
        300 => FontWeight.w300,
        500 => FontWeight.w500,
        600 => FontWeight.w600,
        700 => FontWeight.w700,
        800 => FontWeight.w800,
        900 => FontWeight.w900,
        _ => FontWeight.w400,
      };

// -- قطعه‌های کادرِ انتخاب ----------------------------------------------------

class _Pill extends StatelessWidget {
  const _Pill({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Center(
    // بوم روی گوشی‌های باریک‌تر از خودِ صفحه است؛ نوار ابزارِ انتخاب به‌جای
    // سرریز کردن، در جا کمی کوچک می‌شود.
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        decoration: BoxDecoration(
          color: SimpleStoryInk.scrim,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: SimpleStoryInk.onDarkMuted, width: 1),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: children),
      ),
    ),
  );
}

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.icon,
    required this.semantics,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String semantics;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? SimpleStoryInk.danger : SimpleStoryInk.onDark;
    return Tooltip(
      message: semantics,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(icon, color: color, size: 20),
          ),
        ),
      ),
    );
  }
}

TextAlign _textAlign(String align) => align == 'end'
    ? TextAlign.end
    : align == 'start'
    ? TextAlign.start
    : TextAlign.center;

class _DarkBadge extends StatelessWidget {
  const _DarkBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Positioned(
    left: 10,
    top: 10,
    child: IgnorePointer(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: SimpleStoryInk.scrim,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: SimpleStoryInk.onDark,
            fontFamily: 'Vazirmatn',
            fontSize: 11,
          ),
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
//  هندسهٔ دستگیره‌ها (مشترکِ لایهٔ لمسی و کادر انتخاب)
// ---------------------------------------------------------------------------

/// چهار گوشه، به همان ترتیبی که `_resize` می‌شناسد: bottom-right،
/// bottom-left، top-right، top-left.
List<Offset> _cornerPoints(Rect rect, double rotation) {
  final corners = [
    rect.bottomRight,
    rect.bottomLeft,
    rect.topRight,
    rect.topLeft,
  ];
  if (rotation == 0) return corners;
  return [
    for (final point in corners) _rotateAround(point, rect.center, rotation),
  ];
}

Offset _rotatePoint(Rect rect, double rotation) =>
    _rotateAround(Offset(rect.center.dx, rect.top - 34), rect.center, rotation);

Offset _rotateAround(Offset point, Offset center, double degrees) {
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
