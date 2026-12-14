// lib/app/pages/story_simple_editor/video_editor/story_video_timeline.dart
//
// تایم‌لاین لمسی با دستگیره‌های بزرگ؛ درگ روی دستگیره اسکرول صفحه را
// قفل می‌کند تا پرش نداشته باشد.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/story/pages/video_editor/story_video_edit_controller.dart';

class StoryVideoTimeline extends StatefulWidget {
  const StoryVideoTimeline({
    super.key,
    required this.controller,
    this.height = 64,
  });

  final StoryVideoEditController controller;
  final double height;

  @override
  State<StoryVideoTimeline> createState() => _StoryVideoTimelineState();
}

enum _DragTarget { none, start, end, scrub }

class _StoryVideoTimelineState extends State<StoryVideoTimeline> {
  static const _handleW = 18.0;
  _DragTarget _drag = _DragTarget.none;

  StoryVideoEditController get c => widget.controller;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final fileMs = c.fileDurationMs <= 0 ? 1 : c.fileDurationMs;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  Text(
                    _fmt(c.edit.trimStartMs),
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'انتخاب‌شده ${_fmt(c.edit.trimLengthMs)}'
                    '${c.edit.speed != 1.0 ? ' → ${_fmt(c.edit.selectedDurationMs)}' : ''}',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: scheme.primary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _fmt(c.edit.trimEndMs),
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: widget.height,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  double xOf(int ms) =>
                      (ms / fileMs).clamp(0.0, 1.0) * width;
                  int msOf(double x) =>
                      ((x / width).clamp(0.0, 1.0) * fileMs).round();

                  final startX = xOf(c.edit.trimStartMs);
                  final endX = xOf(c.edit.trimEndMs);

                  return ValueListenableBuilder<int>(
                    valueListenable: c.positionTick,
                    builder: (context, pos, _) {
                      final playX = xOf(pos);
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onHorizontalDragStart: (details) {
                          c.pause();
                          final local = details.localPosition.dx;
                          final dStart = (local - startX).abs();
                          final dEnd = (local - endX).abs();
                          final dPlay = (local - playX).abs();
                          if (dStart <= 28 && dStart <= dEnd && dStart <= dPlay + 10) {
                            _drag = _DragTarget.start;
                          } else if (dEnd <= 28 && dEnd <= dPlay + 10) {
                            _drag = _DragTarget.end;
                          } else {
                            _drag = _DragTarget.scrub;
                          }
                        },
                        onHorizontalDragUpdate: (details) {
                          final local = details.localPosition.dx;
                          switch (_drag) {
                            case _DragTarget.start:
                              c.setTrimStart(msOf(local));
                            case _DragTarget.end:
                              c.setTrimEnd(msOf(local));
                            case _DragTarget.scrub:
                              c.seekTo(msOf(local), scrubbing: true);
                            case _DragTarget.none:
                              break;
                          }
                        },
                        onHorizontalDragEnd: (_) {
                          final was = _drag;
                          _drag = _DragTarget.none;
                          if (was == _DragTarget.scrub) {
                            c.seekTo(c.positionMs);
                          }
                        },
                        onTapDown: (details) {
                          if (_drag != _DragTarget.none) return;
                          c.seekTo(msOf(details.localPosition.dx));
                        },
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            // فیلم‌استریپ ساده
                            Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  gradient: LinearGradient(
                                    colors: [
                                      for (var i = 0; i < 8; i++)
                                        Color.lerp(
                                          scheme.surfaceContainerHighest,
                                          scheme.primary.withValues(alpha: 0.35),
                                          (i % 3) / 3,
                                        )!,
                                    ],
                                  ),
                                ),
                                child: CustomPaint(
                                  painter: _TickPainter(
                                    color: scheme.onSurface
                                        .withValues(alpha: 0.18),
                                  ),
                                ),
                              ),
                            ),
                            // ناحیهٔ خارج از انتخاب
                            Positioned(
                              left: 0,
                              top: 0,
                              bottom: 0,
                              width: startX,
                              child: ColoredBox(
                                color: Colors.black.withValues(alpha: 0.55),
                              ),
                            ),
                            Positioned(
                              left: endX,
                              right: 0,
                              top: 0,
                              bottom: 0,
                              child: ColoredBox(
                                color: Colors.black.withValues(alpha: 0.55),
                              ),
                            ),
                            // قاب انتخاب
                            Positioned(
                              left: startX,
                              width: (endX - startX).clamp(4.0, width),
                              top: 0,
                              bottom: 0,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: scheme.primary,
                                    width: 2.5,
                                  ),
                                ),
                              ),
                            ),
                            // دستگیره شروع
                            Positioned(
                              left: startX - _handleW / 2,
                              top: -2,
                              bottom: -2,
                              width: _handleW,
                              child: _Handle(
                                color: scheme.primary,
                                alignEnd: false,
                              ),
                            ),
                            // دستگیره پایان
                            Positioned(
                              left: endX - _handleW / 2,
                              top: -2,
                              bottom: -2,
                              width: _handleW,
                              child: _Handle(
                                color: scheme.primary,
                                alignEnd: true,
                              ),
                            ),
                            // نشانگر پخش
                            Positioned(
                              left: playX - 1.5,
                              top: -4,
                              bottom: -4,
                              width: 3,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: scheme.onPrimary,
                                  borderRadius: BorderRadius.circular(2),
                                  boxShadow: [
                                    BoxShadow(
                                      color: scheme.primary
                                          .withValues(alpha: 0.5),
                                      blurRadius: 4,
                                    ),
                                  ],
                                  border: Border.all(
                                    color: scheme.primary,
                                    width: 1,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  String _fmt(int ms) {
    final total = (ms / 1000).floor();
    final m = total ~/ 60;
    final s = total % 60;
    return '${m.toString().padLeft(1, '0')}:${s.toString().padLeft(2, '0')}';
  }
}

class _Handle extends StatelessWidget {
  const _Handle({required this.color, required this.alignEnd});

  final Color color;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.horizontal(
          left: Radius.circular(alignEnd ? 4 : 10),
          right: Radius.circular(alignEnd ? 10 : 4),
        ),
      ),
      child: Center(
        child: Container(
          width: 3,
          height: 22,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
}

class _TickPainter extends CustomPainter {
  _TickPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    const count = 12;
    for (var i = 1; i < count; i++) {
      final x = size.width * i / count;
      canvas.drawLine(
        Offset(x, size.height * 0.25),
        Offset(x, size.height * 0.75),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TickPainter oldDelegate) =>
      oldDelegate.color != color;
}
