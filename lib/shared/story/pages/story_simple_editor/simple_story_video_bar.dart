// lib/app/pages/story_simple_editor/simple_story_video_bar.dart
//
// نوار فشردهٔ ویدیو — فقط امکانات ضروری: پخش، صدا، برش، تعویض، مدت.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_controller.dart';
import 'package:smart_admin_app/shared/story/pages/video_editor/story_video_editor_page.dart';

/// نوار پایین برای استوری ویدیویی.
class SimpleStoryVideoBar extends StatelessWidget {
  const SimpleStoryVideoBar({
    super.key,
    required this.editor,
    required this.playing,
    required this.muted,
    required this.onTogglePlay,
    required this.onToggleMute,
    required this.onReplaceVideo,
    this.onEdited,
  });

  final StoryEditorController editor;
  final bool playing;
  final bool muted;
  final VoidCallback onTogglePlay;
  final VoidCallback onToggleMute;
  final VoidCallback onReplaceVideo;
  final VoidCallback? onEdited;

  int? get _knownDurationMs {
    final slide = editor.selectedSlide;
    if (slide == null) return null;
    final meta = slide.mediaMeta['duration_ms'];
    if (meta is num && meta > 0) return meta.toInt();
    if (slide.durationMs > 0) return slide.durationMs;
    return null;
  }

  Future<void> _openEditor(BuildContext context) async {
    final ok = await openStoryVideoEditor(context, editor);
    if (ok) onEdited?.call();
  }

  @override
  Widget build(BuildContext context) {
    final slide = editor.selectedSlide;
    if (slide == null || slide.videoUrl == null) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    final durationMs = _knownDurationMs;
    final startLabel = _fmt(slide.mediaStartMs);
    final totalLabel =
        durationMs == null ? null : _fmt(slide.mediaStartMs + durationMs);

    return Material(
      color: Colors.transparent,
      child: Container(
        margin: const EdgeInsets.fromLTRB(10, 0, 10, 8),
        padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
        decoration: BoxDecoration(
          color: scheme.inverseSurface.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: scheme.onInverseSurface.withValues(alpha: 0.18),
          ),
        ),
        child: Row(
          children: [
            _Tool(
              icon: playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              label: playing ? 'توقف' : 'پخش',
              onTap: onTogglePlay,
            ),
            _Tool(
              icon: muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
              label: muted ? 'بی‌صدا' : 'صدا',
              onTap: onToggleMute,
            ),
            _Tool(
              icon: Icons.content_cut_rounded,
              label: 'برش',
              onTap: () => _openEditor(context),
            ),
            _Tool(
              icon: Icons.movie_outlined,
              label: 'تعویض',
              onTap: onReplaceVideo,
            ),
            const Spacer(),
            Text(
              totalLabel == null ? startLabel : '$startLabel / $totalLabel',
              style: AdminText.ts(
                12,
                FontWeight.w700,
                scheme.onInverseSurface.withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _fmt(int ms) {
    final total = (ms / 1000).round();
    final m = total ~/ 60;
    final s = total % 60;
    return '${m.toString().padLeft(1, '0')}:${s.toString().padLeft(2, '0')}';
  }
}

class _Tool extends StatelessWidget {
  const _Tool({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onInverseSurface;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: ink, size: 22),
              const SizedBox(height: 2),
              Text(
                label,
                style: AdminText.ts(10.5, FontWeight.w600, ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
