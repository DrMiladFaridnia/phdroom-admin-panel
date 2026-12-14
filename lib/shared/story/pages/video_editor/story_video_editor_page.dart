// lib/app/pages/story_simple_editor/video_editor/story_video_editor_page.dart
//
// محیط اختصاصی ویرایش ویدیوی استوری — پیش‌نمایش مرکزی، تایم‌لاین، ابزارها
// در شیت پایین (موبایل) یا پنل کناری (وب/دسکتاپ). ذخیره فقط با تأیید کاربر.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_controller.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_kit.dart';
import 'package:smart_admin_app/shared/story/pages/video_editor/story_video_edit.dart';
import 'package:smart_admin_app/shared/story/pages/video_editor/story_video_edit_controller.dart';
import 'package:smart_admin_app/shared/story/pages/video_editor/story_video_timeline.dart';

/// باز کردن ادیتور ویدیو روی اسلاید جاری؛ `true` = ذخیره و استفاده شد.
Future<bool> openStoryVideoEditor(
  BuildContext context,
  StoryEditorController editor,
) async {
  final slide = editor.selectedSlide;
  if (slide == null || slide.videoUrl == null) return false;
  final result = await Navigator.of(context).push<bool>(
    PageRouteBuilder<bool>(
      opaque: true,
      barrierDismissible: false,
      pageBuilder: (_, _, _) => StoryVideoEditorPage(
        editor: editor,
        slide: slide,
      ),
      transitionsBuilder: (_, anim, _, child) =>
          FadeTransition(opacity: anim, child: child),
    ),
  );
  return result == true;
}

class StoryVideoEditorPage extends StatefulWidget {
  const StoryVideoEditorPage({
    super.key,
    required this.editor,
    required this.slide,
  });

  final StoryEditorController editor;
  final StorySlideDraft slide;

  @override
  State<StoryVideoEditorPage> createState() => _StoryVideoEditorPageState();
}

enum _Tool { none, trim, speed, audio, text, filter, frame }

class _StoryVideoEditorPageState extends State<StoryVideoEditorPage> {
  late final StoryVideoEditController _ctrl;
  _Tool _tool = _Tool.trim;
  bool _fullscreen = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _ctrl = StoryVideoEditController(
      editor: widget.editor,
      slide: widget.slide,
    );
    _ctrl.init();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _requestClose() async {
    if (_saving) return;
    if (!_ctrl.hasUnsavedChanges) {
      Navigator.of(context).pop(false);
      return;
    }
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'خروج بدون ذخیره؟',
          style: AdminText.ts(16, FontWeight.w800, Theme.of(ctx).colorScheme.onSurface),
        ),
        content: Text(
          'تغییرات ویرایش ویدیو هنوز ذخیره نشده‌اند.',
          style: AdminText.ts(14, FontWeight.w500, Theme.of(ctx).colorScheme.onSurface),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('ماندن'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('خروج'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.of(context).pop(false);
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final ok = await _ctrl.commit();
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }
    final msg = _ctrl.exportError ?? 'ذخیره انجام نشد.';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _selectTool(_Tool tool) {
    setState(() => _tool = _tool == tool ? _Tool.none : tool);
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final scheme = Theme.of(context).colorScheme;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _requestClose();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: SimpleStoryInk.surface,
          body: SafeArea(
            child: ListenableBuilder(
              listenable: _ctrl,
              builder: (context, _) {
                if (_fullscreen) {
                  return _FullscreenPreview(
                    controller: _ctrl,
                    onExit: () => setState(() => _fullscreen = false),
                  );
                }
                return Column(
                  children: [
                    _TopBar(
                      onBack: _requestClose,
                      onSave: _saving ? null : _save,
                      saving: _saving ||
                          _ctrl.exportPhase ==
                              StoryVideoExportPhase.applying ||
                          _ctrl.exportPhase ==
                              StoryVideoExportPhase.preparing,
                      progress: _ctrl.exportProgress,
                      onCancelExport: _ctrl.cancelExport,
                    ),
                    Expanded(
                      child: wide
                          ? Row(
                              children: [
                                Expanded(child: _PreviewPane(
                                  controller: _ctrl,
                                  onFullscreen: () =>
                                      setState(() => _fullscreen = true),
                                )),
                                SizedBox(
                                  width: 320,
                                  child: _SideTools(
                                    controller: _ctrl,
                                    tool: _tool,
                                    onSelect: _selectTool,
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              children: [
                                Expanded(
                                  child: _PreviewPane(
                                    controller: _ctrl,
                                    onFullscreen: () =>
                                        setState(() => _fullscreen = true),
                                  ),
                                ),
                                _MobileToolRail(
                                  tool: _tool,
                                  onSelect: _selectTool,
                                ),
                                if (_tool != _Tool.none)
                                  _MobileToolSheet(
                                    controller: _ctrl,
                                    tool: _tool,
                                    onClose: () =>
                                        setState(() => _tool = _Tool.none),
                                  ),
                              ],
                            ),
                    ),
                    if (!wide || _tool == _Tool.trim || _tool == _Tool.none)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                        child: StoryVideoTimeline(controller: _ctrl),
                      ),
                    if (_ctrl.error != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: Text(
                          _ctrl.error!,
                          textAlign: TextAlign.center,
                          style: AdminText.ts(
                            13,
                            FontWeight.w600,
                            scheme.error,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
//  کروم
// ---------------------------------------------------------------------------

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.onBack,
    required this.onSave,
    required this.saving,
    required this.progress,
    required this.onCancelExport,
  });

  final VoidCallback onBack;
  final VoidCallback? onSave;
  final bool saving;
  final double progress;
  final VoidCallback onCancelExport;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_forward_rounded, color: Colors.white),
            tooltip: 'بازگشت',
          ),
          const Expanded(
            child: Text(
              'ویرایش ویدیو',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          if (saving)
            TextButton(
              onPressed: onCancelExport,
              child: const Text('لغو', style: TextStyle(color: Colors.white70)),
            ),
          FilledButton(
            onPressed: onSave,
            style: FilledButton.styleFrom(
              backgroundColor: AdminTokens.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            child: saving
                ? SizedBox(
                    width: 88,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('در حال اعمال…', style: TextStyle(fontSize: 11)),
                        const SizedBox(height: 4),
                        LinearProgressIndicator(
                          value: progress <= 0 ? null : progress,
                          minHeight: 3,
                          backgroundColor: Colors.white24,
                        ),
                      ],
                    ),
                  )
                : const Text(
                    'تأیید',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _PreviewPane extends StatelessWidget {
  const _PreviewPane({
    required this.controller,
    required this.onFullscreen,
  });

  final StoryVideoEditController controller;
  final VoidCallback onFullscreen;

  @override
  Widget build(BuildContext context) {
    final player = controller.player;
    final edit = controller.edit;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Center(
        child: AspectRatio(
          aspectRatio: 9 / 16,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: ColoredBox(
              color: Colors.black,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (player != null && controller.ready)
                    ColorFiltered(
                      colorFilter: edit.colorFilter,
                      child: FittedBox(
                        fit: edit.boxFit,
                        clipBehavior: Clip.hardEdge,
                        child: SizedBox(
                          width: player.value.size.width,
                          height: player.value.size.height,
                          child: VideoPlayer(player),
                        ),
                      ),
                    )
                  else
                    const Center(
                      child: CircularProgressIndicator(color: Colors.white54),
                    ),
                  // نواحی امن استوری
                  IgnorePointer(
                    child: CustomPaint(painter: _SafeAreaPainter()),
                  ),
                  // متن‌های روی پیش‌نمایش
                  ValueListenableBuilder<int>(
                    valueListenable: controller.positionTick,
                    builder: (context, pos, _) {
                      return Stack(
                        children: [
                          for (final cue in edit.texts)
                            if (cue.visibleAt(pos))
                              _DraggableText(
                                cue: cue,
                                selected:
                                    controller.selectedTextId == cue.id,
                                onSelect: () =>
                                    controller.selectText(cue.id),
                                onMove: (x, y) {
                                  cue.x = x;
                                  cue.y = y;
                                  controller.updateText(cue);
                                },
                              ),
                        ],
                      );
                    },
                  ),
                  // کنترل پخش
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 12,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ValueListenableBuilder<bool>(
                          valueListenable: controller.playingTick,
                          builder: (context, playing, _) {
                            return _RoundBtn(
                              icon: playing
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              onTap: controller.togglePlay,
                            );
                          },
                        ),
                        const SizedBox(width: 10),
                        ValueListenableBuilder<int>(
                          valueListenable: controller.positionTick,
                          builder: (context, pos, _) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${_fmt(pos)} / ${_fmt(edit.trimEndMs)}',
                                style: const TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 10),
                        _RoundBtn(
                          icon: Icons.fullscreen_rounded,
                          onTap: onFullscreen,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _fmt(int ms) {
    final total = (ms / 1000).floor();
    final m = total ~/ 60;
    final s = total % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}

class _FullscreenPreview extends StatelessWidget {
  const _FullscreenPreview({
    required this.controller,
    required this.onExit,
  });

  final StoryVideoEditController controller;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onExit,
      child: ColoredBox(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _PreviewPane(controller: controller, onFullscreen: onExit),
            Positioned(
              top: 8,
              left: 8,
              child: IconButton(
                onPressed: onExit,
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundBtn extends StatelessWidget {
  const _RoundBtn({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black54,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, color: Colors.white, size: 26),
        ),
      ),
    );
  }
}

class _SafeAreaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final inset = Rect.fromLTRB(
      size.width * 0.04,
      size.height * 0.08,
      size.width * 0.96,
      size.height * 0.88,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(inset, const Radius.circular(12)),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DraggableText extends StatelessWidget {
  const _DraggableText({
    required this.cue,
    required this.selected,
    required this.onSelect,
    required this.onMove,
  });

  final StoryVideoTextOverlay cue;
  final bool selected;
  final VoidCallback onSelect;
  final void Function(double x, double y) onMove;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final left = cue.x * constraints.maxWidth;
        final top = cue.y * constraints.maxHeight;
        final width = cue.width * constraints.maxWidth;
        final height = cue.height * constraints.maxHeight;
        Color parse(String hex) {
          final h = hex.replaceAll('#', '');
          if (h.length == 6) {
            return Color(int.parse('FF$h', radix: 16));
          }
          return Colors.white;
        }

        return Positioned(
          left: left,
          top: top,
          width: width,
          height: height,
          child: GestureDetector(
            onTap: onSelect,
            onPanUpdate: (d) {
              final nx = (cue.x + d.delta.dx / constraints.maxWidth)
                  .clamp(0.0, 1.0 - cue.width);
              final ny = (cue.y + d.delta.dy / constraints.maxHeight)
                  .clamp(0.0, 1.0 - cue.height);
              onMove(nx, ny);
            },
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: cue.backgroundColor == null
                    ? null
                    : parse(cue.backgroundColor!)
                        .withValues(alpha: cue.backgroundOpacity),
                borderRadius: BorderRadius.circular(8),
                border: selected
                    ? Border.all(color: AdminTokens.blue, width: 2)
                    : null,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(
                cue.text,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: cue.fontFamily,
                  fontSize: cue.fontSize.toDouble().clamp(12, 48),
                  fontWeight: FontWeight.w700,
                  color: parse(cue.color),
                  height: 1.25,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
//  ابزارها
// ---------------------------------------------------------------------------

class _MobileToolRail extends StatelessWidget {
  const _MobileToolRail({required this.tool, required this.onSelect});

  final _Tool tool;
  final ValueChanged<_Tool> onSelect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (final item in _tools)
            _ToolChip(
              icon: item.$2,
              label: item.$3,
              active: tool == item.$1,
              onTap: () => onSelect(item.$1),
            ),
        ],
      ),
    );
  }
}

/// فقط امکانات ضروری ادیتور ویدیو — بدون شلوغی.
const _tools = <(_Tool, IconData, String)>[
  (_Tool.trim, Icons.content_cut_rounded, 'برش'),
  (_Tool.audio, Icons.volume_up_rounded, 'صدا'),
];

class _ToolChip extends StatelessWidget {
  const _ToolChip({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? AdminTokens.blue : Colors.white70;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MobileToolSheet extends StatelessWidget {
  const _MobileToolSheet({
    required this.controller,
    required this.tool,
    required this.onClose,
  });

  final StoryVideoEditController controller;
  final _Tool tool;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xF2141824),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Text(
                  _title(tool),
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    fontSize: 14,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: onClose,
                  icon: const Icon(Icons.close, color: Colors.white70, size: 20),
                ),
              ],
            ),
            _ToolBody(controller: controller, tool: tool),
          ],
        ),
      ),
    );
  }

  String _title(_Tool tool) => switch (tool) {
        _Tool.trim => 'برش ویدیو',
        _Tool.speed => 'سرعت پخش',
        _Tool.audio => 'صدا',
        _Tool.text => 'متن روی ویدیو',
        _Tool.filter => 'فیلتر و تصویر',
        _Tool.frame => 'قاب ۹:۱۶',
        _Tool.none => '',
      };
}

class _SideTools extends StatelessWidget {
  const _SideTools({
    required this.controller,
    required this.tool,
    required this.onSelect,
  });

  final StoryVideoEditController controller;
  final _Tool tool;
  final ValueChanged<_Tool> onSelect;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF121826),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(10),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final item in _tools)
                  ChoiceChip(
                    label: Text(item.$3),
                    selected: tool == item.$1,
                    onSelected: (_) => onSelect(item.$1),
                    avatar: Icon(item.$2, size: 16),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: Colors.white12),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: tool == _Tool.none
                  ? const Text(
                      'یک ابزار را انتخاب کنید. تایم‌لاین پایین همیشه برای برش در دسترس است.',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        color: Colors.white70,
                        height: 1.5,
                      ),
                    )
                  : _ToolBody(controller: controller, tool: tool),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolBody extends StatelessWidget {
  const _ToolBody({required this.controller, required this.tool});

  final StoryVideoEditController controller;
  final _Tool tool;

  @override
  Widget build(BuildContext context) {
    final edit = controller.edit;
    return switch (tool) {
      _Tool.trim => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'دستگیره‌های تایم‌لاین را جابه‌جا کنید. مدت انتخاب: '
              '${(edit.trimLengthMs / 1000).toStringAsFixed(1)} ثانیه',
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                color: Colors.white70,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: controller.resetTrim,
              icon: const Icon(Icons.restart_alt_rounded),
              label: const Text('بازگرداندن برش'),
            ),
          ],
        ),
      _Tool.speed => Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in kStoryVideoSpeeds)
              ChoiceChip(
                label: Text('${s}x'),
                selected: edit.speed == s,
                onSelected: (_) => controller.setSpeed(s),
              ),
          ],
        ),
      _Tool.audio => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'قطع صدای اصلی',
                style: TextStyle(fontFamily: 'Vazirmatn', color: Colors.white),
              ),
              value: edit.muted,
              onChanged: controller.setMuted,
            ),
            Text(
              'بلندی صدا',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                color: Colors.white.withValues(alpha: 0.75),
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            Slider(
              value: edit.volume,
              onChanged: edit.muted ? null : controller.setVolume,
            ),
            const SizedBox(height: 6),
            Text(
              'افزودن موسیقی پس‌زمینه در زیرساخت فعلی استوری پشتیبانی نمی‌شود؛ '
              'فقط صدای اصلی ویدیو قابل تنظیم است.',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                color: Colors.white.withValues(alpha: 0.55),
                fontSize: 12,
                height: 1.45,
              ),
            ),
          ],
        ),
      _Tool.text => _TextTool(controller: controller),
      _Tool.filter => _FilterTool(controller: controller),
      _Tool.frame => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'نحوه قرارگیری ویدیو در قاب عمودی ۹:۱۶',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                color: Colors.white70,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 10),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'contain', label: Text('Fit'), icon: Icon(Icons.fit_screen)),
                ButtonSegment(value: 'cover', label: Text('Fill'), icon: Icon(Icons.crop_free)),
              ],
              selected: {edit.fit},
              onSelectionChanged: (v) => controller.setFit(v.first),
            ),
            const SizedBox(height: 8),
            Text(
              edit.fit == 'cover'
                  ? 'ویدیو قاب را پر می‌کند؛ لبه‌ها ممکن است بریده شوند.'
                  : 'کل ویدیو دیده می‌شود؛ بدون کشیدگی.',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                color: Colors.white.withValues(alpha: 0.55),
                fontSize: 12,
              ),
            ),
          ],
        ),
      _Tool.none => const SizedBox.shrink(),
    };
  }
}

class _TextTool extends StatefulWidget {
  const _TextTool({required this.controller});

  final StoryVideoEditController controller;

  @override
  State<_TextTool> createState() => _TextToolState();
}

class _TextToolState extends State<_TextTool> {
  TextEditingController? _textCtrl;
  String? _boundId;

  StoryVideoEditController get controller => widget.controller;

  void _syncField() {
    final selected = controller.selectedText;
    if (selected == null) {
      _textCtrl?.dispose();
      _textCtrl = null;
      _boundId = null;
      return;
    }
    if (_boundId != selected.id || _textCtrl == null) {
      _textCtrl?.dispose();
      _textCtrl = TextEditingController(text: selected.text);
      _boundId = selected.id;
    }
  }

  @override
  void dispose() {
    _textCtrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        _syncField();
        final selected = controller.selectedText;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.tonalIcon(
              onPressed: () => controller.addText(),
              icon: const Icon(Icons.add),
              label: const Text('افزودن متن'),
            ),
            const SizedBox(height: 8),
            for (final cue in controller.edit.texts)
              ListTile(
                dense: true,
                selected: controller.selectedTextId == cue.id,
                title: Text(
                  cue.text.isEmpty ? 'متن خالی' : cue.text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    color: Colors.white,
                  ),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.white54),
                  onPressed: () => controller.removeText(cue.id),
                ),
                onTap: () => controller.selectText(cue.id),
              ),
            if (selected != null && _textCtrl != null) ...[
              const Divider(color: Colors.white12),
              TextField(
                controller: _textCtrl,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  color: Colors.white,
                ),
                decoration: const InputDecoration(
                  labelText: 'متن',
                  labelStyle: TextStyle(color: Colors.white54),
                ),
                onChanged: (v) {
                  selected.text = v;
                  controller.updateText(selected);
                },
              ),
              Row(
                children: [
                  const Text(
                    'اندازه',
                    style: TextStyle(
                      color: Colors.white70,
                      fontFamily: 'Vazirmatn',
                    ),
                  ),
                  Expanded(
                    child: Slider(
                      min: 16,
                      max: 64,
                      value: selected.fontSize.toDouble().clamp(16, 64),
                      onChanged: (v) {
                        selected.fontSize = v.round();
                        controller.updateText(selected);
                      },
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 6,
                children: [
                  for (final hex in SimpleStoryInk.palette)
                    GestureDetector(
                      onTap: () {
                        selected.color = hex;
                        controller.updateText(selected);
                      },
                      child: CircleAvatar(
                        radius: 12,
                        backgroundColor: Color(
                          int.parse('FF${hex.substring(1)}', radix: 16),
                        ),
                        child: selected.color.toUpperCase() == hex
                            ? const Icon(
                                Icons.check,
                                size: 14,
                                color: Colors.black,
                              )
                            : null,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  for (final hex in ['#000000', '#FFFFFF', '#1769E0', null])
                    ActionChip(
                      label: Text(hex == null ? 'بدون پس‌زمینه' : 'پس‌زمینه'),
                      avatar: hex == null
                          ? null
                          : CircleAvatar(
                              backgroundColor: Color(
                                int.parse('FF${hex.substring(1)}', radix: 16),
                              ),
                              radius: 8,
                            ),
                      onPressed: () {
                        selected.backgroundColor = hex;
                        controller.updateText(selected);
                      },
                    ),
                ],
              ),
              Text(
                'شروع نمایش (از ابتدای فایل)',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 12,
                ),
              ),
              Slider(
                min: 0,
                max: controller.fileDurationMs.toDouble().clamp(1, 1e9),
                value: selected.startMs
                    .toDouble()
                    .clamp(0, controller.fileDurationMs.toDouble()),
                onChanged: (v) {
                  selected.startMs = v.round();
                  controller.updateText(selected);
                },
              ),
            ],
          ],
        );
      },
    );
  }
}

class _FilterTool extends StatelessWidget {
  const _FilterTool({required this.controller});

  final StoryVideoEditController controller;

  @override
  Widget build(BuildContext context) {
    final edit = controller.edit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final p in StoryVideoFilterPreset.values)
              ChoiceChip(
                label: Text(p.labelFa),
                selected: edit.filter == p,
                onSelected: (_) => controller.setFilter(p),
              ),
          ],
        ),
        const SizedBox(height: 8),
        _slider('روشنایی', edit.brightness, controller.setBrightness),
        _slider('کنتراست', edit.contrast, controller.setContrast),
        _slider('اشباع', edit.saturate, controller.setSaturate),
        _slider('گرمی/سردی', edit.warmth, controller.setWarmth),
        TextButton(
          onPressed: controller.resetImage,
          child: const Text('بازگشت به تنظیمات اولیه'),
        ),
      ],
    );
  }

  Widget _slider(String label, double value, ValueChanged<double> onChanged) {
    return Row(
      children: [
        SizedBox(
          width: 88,
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              color: Colors.white70,
              fontSize: 12.5,
            ),
          ),
        ),
        Expanded(
          child: Slider(
            min: -1,
            max: 1,
            value: value,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
