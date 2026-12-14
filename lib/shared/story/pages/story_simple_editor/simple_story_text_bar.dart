// lib/app/pages/story_simple_editor/simple_story_text_bar.dart
//
// نوار قالب‌بندی متن — شبیه بله هنگام نوشتن/انتخاب متن:
// رنگ، تراز، پس‌زمینهٔ کادر، اندازهٔ قلم، فونت.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_controller.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_kit.dart';

const _kFontSizes = <int>[36, 48, 56, 64, 72, 88, 104, 128];
const _kFonts = <(String, String)>[
  ('Vazirmatn', 'راوی (معمولی)'),
  ('Vazirmatn', 'راوی (ضخیم)'),
];

/// نوار پایین هنگام کار با متن.
class SimpleStoryTextBar extends StatelessWidget {
  const SimpleStoryTextBar({
    super.key,
    required this.editor,
    required this.layer,
    this.onDone,
    this.onClear,
  });

  final StoryEditorController editor;
  final StoryLayer layer;
  final VoidCallback? onDone;
  final VoidCallback? onClear;

  void _cycleAlign() {
    final next = switch (layer.align) {
      'start' => 'center',
      'center' => 'end',
      _ => 'start',
    };
    editor.updateLayer(layer.id, {'align': next});
  }

  void _cycleBackground() {
    final hasBg = (layer.backgroundColor ?? '').isNotEmpty;
    if (!hasBg) {
      editor.updateLayer(layer.id, {
        'background_color': '#000000',
        'background_opacity': 0.75,
        'border_radius': 18,
        'color': '#FFFFFF',
      });
      return;
    }
    if ((layer.backgroundColor ?? '').toUpperCase() == '#000000') {
      editor.updateLayer(layer.id, {
        'background_color': '#FFFFFF',
        'background_opacity': 0.92,
        'border_radius': 18,
        'color': '#101010',
      });
      return;
    }
    editor.updateLayer(layer.id, {
      'background_color': null,
      'background_opacity': 0,
      'border_radius': 0,
    });
  }

  void _bumpSize(int delta) {
    final current = layer.fontSize;
    final index = _kFontSizes.indexWhere((s) => s >= current);
    final at = index < 0 ? _kFontSizes.length - 1 : index;
    final next = (at + delta).clamp(0, _kFontSizes.length - 1);
    editor.updateLayer(layer.id, {
      'font_size': _kFontSizes[next],
      'auto_size': true,
    });
  }

  void _cycleFont() {
    final bold = !layer.bold;
    editor.updateLayer(layer.id, {
      'font_family': 'Vazirmatn',
      'bold': bold,
      'font_weight': bold ? 700 : 400,
    });
  }

  @override
  Widget build(BuildContext context) {
    final primary = context.primary;
    final scheme = Theme.of(context).colorScheme;
    final fontLabel = layer.bold ? _kFonts[1].$2 : _kFonts[0].$2;
    return Material(
      color: Colors.transparent,
      child: Container(
        margin: const EdgeInsets.fromLTRB(10, 0, 10, 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: scheme.inverseSurface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: scheme.onInverseSurface.withValues(alpha: 0.18)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                _RoundTool(
                  semantics: 'رنگ متن',
                  onTap: () => _openColors(context, forBackground: false),
                  child: _ColorWheel(
                    onTap: () => _openColors(context, forBackground: false),
                  ),
                ),
                _RoundTool(
                  icon: Icons.format_align_center_rounded,
                  semantics: 'تراز',
                  onTap: _cycleAlign,
                ),
                _RoundTool(
                  icon: Icons.auto_awesome_rounded,
                  semantics: 'پس‌زمینهٔ کادر',
                  onTap: _cycleBackground,
                ),
                _RoundTool(
                  icon: Icons.remove_rounded,
                  semantics: 'قلم کوچک‌تر',
                  onTap: () => _bumpSize(-1),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    '${layer.fontSize}',
                    style: AdminText.ts(
                      13,
                      FontWeight.w800,
                      scheme.onInverseSurface,
                    ),
                  ),
                ),
                _RoundTool(
                  icon: Icons.add_rounded,
                  semantics: 'قلم بزرگ‌تر',
                  onTap: () => _bumpSize(1),
                ),
                const Spacer(),
                InkWell(
                  onTap: _cycleFont,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.onInverseSurface.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: primary.withValues(alpha: 0.5)),
                    ),
                    child: Text(
                      fontLabel,
                      style: AdminText.ts(
                        12.5,
                        FontWeight.w700,
                        scheme.onInverseSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openColors(
    BuildContext context, {
    required bool forBackground,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  forBackground ? 'رنگ پس‌زمینه' : 'رنگ متن',
                  textAlign: TextAlign.center,
                  style: AdminText.ts(
                    16,
                    FontWeight.w800,
                    Theme.of(ctx).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 14),
                SimpleStoryColorRow(
                  value: forBackground
                      ? (layer.backgroundColor ?? '#000000')
                      : layer.color,
                  size: 34,
                  onChanged: (hex) {
                    if (forBackground) {
                      editor.updateLayer(layer.id, {
                        'background_color': hex,
                        'background_opacity': 0.75,
                        'border_radius': 18,
                      });
                    } else {
                      editor.updateLayer(layer.id, {'color': hex});
                    }
                    Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RoundTool extends StatelessWidget {
  const _RoundTool({
    this.icon,
    this.child,
    required this.semantics,
    required this.onTap,
  });

  final IconData? icon;
  final Widget? child;
  final String semantics;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onInverseSurface;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Tooltip(
        message: semantics,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: child ?? Icon(icon, color: ink, size: 22),
            ),
          ),
        ),
      ),
    );
  }
}

class _ColorWheel extends StatelessWidget {
  const _ColorWheel({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 26,
        height: 26,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: SweepGradient(
            colors: [
              Color(0xFFFF3B30),
              Color(0xFFFFCC00),
              Color(0xFF34C759),
              Color(0xFF007AFF),
              Color(0xFFAF52DE),
              Color(0xFFFF3B30),
            ],
          ),
        ),
        child: Center(
          child: Container(
            width: 10,
            height: 10,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}
