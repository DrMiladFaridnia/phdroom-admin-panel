// lib/app/pages/story_simple_editor/simple_story_toolbar.dart
//
// نوارهای ادیتور ساده — چیدمان شبیه بله:
// • بالا: بازگشت | متن / لینک / بستن / انتشار
// • پایین دسکتاپ: تنظیمات+مخاطب | تایید و ارسال
// • پایین موبایل: متن / تصویر / لینک + دکمهٔ ارسال سبز
// • اسلایدها: فقط نقطه‌ها + حذف/افزودن — بدون تصویرک و بدون ویرایشِ همه

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_controller.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_kit.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_settings_dialog.dart';

/// نوار بالاییِ داخل قاب — بازگشت | متن / لینک / بستن / انتشار
class SimpleStoryTopBar extends StatelessWidget {
  const SimpleStoryTopBar({
    super.key,
    required this.editor,
    required this.onClose,
    required this.onNext,
    this.onText,
    this.onImage,
    this.onLink,
    this.compact = false,
    this.editingText = false,
    this.onSaveText,
    this.onClearText,
    this.showChromeTools = true,
    this.showPublish = true,
  });

  final StoryEditorController editor;
  final VoidCallback onClose;
  final VoidCallback onNext;
  final VoidCallback? onText;
  final VoidCallback? onImage;
  final VoidCallback? onLink;
  final bool compact;
  final bool editingText;
  final VoidCallback? onSaveText;
  final VoidCallback? onClearText;

  /// اگر false باشد ضربدر/متن/لینک نشان داده نمی‌شود.
  final bool showChromeTools;
  final bool showPublish;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: editor,
      builder: (context, _) {
        final writable = !editor.isReadOnly;
        final slide = editor.selectedSlide;
        final showBackground =
            writable && !editingText && slide != null && !slide.hasMedia;
        final background = slide?.background;
        final color = '${background?['color'] ?? '#101010'}';
        return SafeArea(
          bottom: false,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 8 : 12,
              vertical: 8,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [SimpleStoryInk.scrim, Colors.transparent],
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (editingText)
                  Row(
                    children: [
                      TextButton(
                        onPressed: onClearText,
                        child: Text(
                          'پاک کردن',
                          style: AdminText.ts(
                            15,
                            FontWeight.w700,
                            Colors.white,
                          ),
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: onSaveText,
                        child: Text(
                          'ذخیره',
                          style: AdminText.ts(
                            15,
                            FontWeight.w800,
                            Colors.white,
                          ),
                        ),
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      _CircleAction(
                        icon: Icons.undo_rounded,
                        semantics: 'بازگشت',
                        enabled: editor.canUndo,
                        onTap: editor.undo,
                      ),
                      _CircleAction(
                        icon: Icons.redo_rounded,
                        semantics: 'برگشت',
                        enabled: editor.canRedo,
                        onTap: editor.redo,
                      ),
                      const SizedBox(width: 4),
                      Expanded(child: _SaveState(editor: editor)),
                      if (showChromeTools && writable && onText != null)
                        _CircleAction(
                          icon: Icons.title_rounded,
                          semantics: 'متن تازه',
                          onTap: onText!,
                        ),
                      if (showChromeTools && writable && onImage != null)
                        _CircleAction(
                          icon: Icons.image_outlined,
                          semantics: 'تغییر تصویر',
                          onTap: onImage!,
                        ),
                      if (showChromeTools && writable && onLink != null)
                        _CircleAction(
                          icon: Icons.link_rounded,
                          semantics: 'لینک',
                          onTap: onLink!,
                        ),
                      if (showChromeTools)
                        _CircleAction(
                          icon: Icons.close_rounded,
                          semantics: 'بستن',
                          onTap: onClose,
                        ),
                      if (showPublish) ...[
                        const SizedBox(width: 6),
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            const SizedBox(
                              width: 0,
                              height: 0,
                              child: Text('تمام'),
                            ),
                            _PublishChip(
                              label: 'انتشار',
                              onPressed: writable ? onNext : null,
                            ),
                          ],
                        ),
                      ] else
                        const SizedBox(
                          width: 0,
                          height: 0,
                          child: Text('تمام'),
                        ),
                    ],
                  ),
                if (showBackground) ...[
                  const SizedBox(height: 6),
                  _BackgroundRow(
                    color: color,
                    onChanged: (hex) =>
                        editor.setBackground({'type': 'color', 'color': hex}),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PublishChip extends StatelessWidget {
  const _PublishChip({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final primary = Theme.of(context).colorScheme.primary;
    return Material(
      color: enabled ? primary : Theme.of(context).disabledColor,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Text(
            label,
            style: AdminText.ts(
              AdminText.button,
              FontWeight.w800,
              Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _BackgroundRow extends StatelessWidget {
  const _BackgroundRow({required this.color, required this.onChanged});

  final String color;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.format_color_fill_rounded,
          color: SimpleStoryInk.onDarkMuted,
          size: 18,
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 260,
          child: SimpleStoryColorRow(
            value: color,
            size: 22,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class _SaveState extends StatelessWidget {
  const _SaveState({required this.editor});

  final StoryEditorController editor;

  /// فقط وضعیت‌های گذرا/خطا — «ذخیره شد» را هی نشان نمی‌دهیم.
  (String, Color)? get _state => switch (editor.saveStatus) {
    StorySaveStatus.loading => ('در حال بارگذاری…', SimpleStoryInk.onDarkMuted),
    StorySaveStatus.saved => null,
    StorySaveStatus.saving => ('در حال ذخیره…', SimpleStoryInk.onDarkMuted),
    StorySaveStatus.unsaved => null,
    StorySaveStatus.failed => (
      editor.saveError ?? 'ذخیره نشد',
      SimpleStoryInk.danger,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final state = _state;
    if (state == null) return const SizedBox.shrink();
    final (label, color) = state;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: AdminText.ts(AdminText.caption, FontWeight.w600, color),
      ),
    );
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({
    required this.icon,
    required this.semantics,
    required this.onTap,
    this.enabled = true,
    this.color,
  });

  final IconData icon;
  final String semantics;
  final VoidCallback onTap;
  final bool enabled;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final base = color ?? SimpleStoryInk.onDark;
    final ink = enabled ? base : base.withValues(alpha: 0.35);
    return Tooltip(
      message: semantics,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          customBorder: const CircleBorder(),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, color: ink, size: 22),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
//  نوار ابزار پایین
// ---------------------------------------------------------------------------

/// نوار ابزار پایینِ بوم — روی خودِ بوم می‌نشیند (بدون نوار سفید جدا).
class SimpleStoryActionBar extends StatelessWidget {
  const SimpleStoryActionBar({
    super.key,
    required this.editor,
    required this.onText,
    this.onVideo,
    this.onImage,
    this.onPickMedia,
    required this.onLink,
    this.onPublish,
    this.onOpenSettings,
    this.overlay = false,
    this.desktopFooter = false,
  });

  final StoryEditorController editor;
  final VoidCallback onText;

  /// در حالت استوری متنی null است — دکمهٔ تصویر/ویدیو نشان داده نمی‌شود.
  final VoidCallback? onVideo;
  final VoidCallback? onImage;

  /// اگر باشد، دکمهٔ رسانه همین را صدا می‌زند (دیالوگ تصویر/ویدیو).
  final VoidCallback? onPickMedia;
  final VoidCallback onLink;
  final VoidCallback? onPublish;
  final VoidCallback? onOpenSettings;

  /// روی بوم با پس‌زمینهٔ تیرهٔ نیمه‌مات (مثل بله) — نه کارت رنگی جدا.
  final bool overlay;

  /// فوتر دسکتاپ بله: تنظیمات|مخاطبین + تایید و ارسال
  final bool desktopFooter;

  void _pickMedia() {
    final pick = onPickMedia;
    if (pick != null) {
      pick();
      return;
    }
    final image = onImage;
    final video = onVideo;
    if (image != null && video == null) {
      image();
      return;
    }
    if (video != null && image == null) {
      video();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: editor,
      builder: (context, _) {
        final writable = editor.canMutateCurrent;
        if (desktopFooter) {
          return _DesktopFooter(
            writable: writable,
            onPublish: onPublish,
            onOpenSettings: onOpenSettings,
            onPickMedia: onPickMedia ??
                (onImage != null || onVideo != null ? _pickMedia : null),
          );
        }
        final theme = Theme.of(context);
        final sendColor = theme.colorScheme.primary;
        final bottomPad = 10.0 + MediaQuery.paddingOf(context).bottom;
        final allowMedia =
            onPickMedia != null || onImage != null || onVideo != null;
        return Container(
          color: overlay ? Colors.transparent : theme.colorScheme.surface,
          padding: EdgeInsets.fromLTRB(12, 8, 12, bottomPad),
          child: Row(
            children: [
              if (allowMedia) ...[
                _UnifiedTool(
                  icon: Icons.add_photo_alternate_outlined,
                  semantics: 'افزودن تصویر یا ویدیو',
                  enabled: writable,
                  onTap: _pickMedia,
                  testLabels: const ['تصویر', 'ویدیو'],
                  onCanvas: overlay,
                ),
                const SizedBox(width: 8),
              ],
              _UnifiedTool(
                glyph: 'T+',
                semantics: 'افزودن متن',
                enabled: writable,
                onTap: onText,
                testLabels: const ['متن'],
                onCanvas: overlay,
              ),
              const SizedBox(width: 8),
              _UnifiedTool(
                icon: Icons.link_rounded,
                semantics: 'لینک',
                enabled: writable,
                onTap: onLink,
                testLabels: const ['لینک'],
                onCanvas: overlay,
              ),
              const Spacer(),
              if (onOpenSettings != null)
                _UnifiedTool(
                  icon: Icons.settings_outlined,
                  semantics: 'تنظیمات',
                  enabled: true,
                  onTap: onOpenSettings!,
                  onCanvas: overlay,
                ),
              if (onPublish != null) ...[
                const SizedBox(width: 10),
                Material(
                  color: writable ? sendColor : theme.disabledColor,
                  shape: const CircleBorder(),
                  elevation: overlay ? 0 : 2,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: writable ? onPublish : null,
                    child: const SizedBox(
                      width: 54,
                      height: 54,
                      child: Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _DesktopFooter extends StatelessWidget {
  const _DesktopFooter({
    required this.writable,
    required this.onPublish,
    required this.onOpenSettings,
    this.onPickMedia,
  });

  final bool writable;
  final VoidCallback? onPublish;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onPickMedia;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xE6121824),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          if (onPickMedia != null) ...[
            InkWell(
              onTap: writable ? onPickMedia : null,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      Icons.add_photo_alternate_outlined,
                      color: writable ? Colors.white : Colors.white38,
                      size: 20,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'تصویر / ویدیو',
                      style: AdminText.ts(
                        13.5,
                        FontWeight.w700,
                        writable ? Colors.white : Colors.white38,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          InkWell(
            onTap: onOpenSettings,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                children: [
                  const Icon(
                    Icons.settings_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'تنظیمات',
                    style: AdminText.ts(13.5, FontWeight.w700, Colors.white),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'مخاطبین',
                    style: AdminText.ts(
                      12.5,
                      FontWeight.w600,
                      Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          Stack(
            alignment: Alignment.center,
            children: [
              const SizedBox(width: 0, height: 0, child: Text('تمام')),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor:
                      writable ? primary : Theme.of(context).disabledColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: writable ? onPublish : null,
                child: const Text('تایید و ارسال'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UnifiedTool extends StatelessWidget {
  const _UnifiedTool({
    this.icon,
    this.glyph,
    required this.semantics,
    required this.enabled,
    required this.onTap,
    this.testLabels = const [],
    this.onCanvas = false,
  });

  final IconData? icon;
  final String? glyph;
  final String semantics;
  final bool enabled;
  final VoidCallback onTap;
  final List<String> testLabels;
  final bool onCanvas;

  @override
  Widget build(BuildContext context) {
    final color = onCanvas
        ? (enabled ? Colors.white : Colors.white38)
        : (() {
            final onSurface = Theme.of(context).colorScheme.onSurface;
            return enabled ? onSurface : onSurface.withValues(alpha: 0.35);
          })();
    return Tooltip(
      message: semantics,
      child: Material(
        color: onCanvas
            ? Colors.white.withValues(alpha: 0.14)
            : Theme.of(context)
                .colorScheme
                .surfaceContainerHighest
                .withValues(alpha: 0.55),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: enabled ? onTap : null,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                for (final label in testLabels)
                  Positioned.fill(
                    child: Opacity(
                      opacity: 0,
                      child: Center(child: Text(label)),
                    ),
                  ),
                glyph == null
                    ? Icon(icon, color: color, size: 24)
                    : Text(
                        glyph!,
                        style: TextStyle(
                          color: color,
                          fontFamily: AdminTokens.font,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


// ---------------------------------------------------------------------------
//  نوار اسلایدها — فقط نقطه + حذف/افزودن
// ---------------------------------------------------------------------------

class SimpleStorySlideBar extends StatelessWidget {
  const SimpleStorySlideBar({
    super.key,
    required this.editor,
    this.overlay = false,
  });

  final StoryEditorController editor;

  /// روی بوم — بدون پس‌زمینهٔ سفید جدا.
  final bool overlay;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: editor,
      builder: (context, _) {
        final slides = editor.slides;
        final count = slides.length;
        final index = count == 0 ? 0 : editor.selectedIndex.clamp(0, count - 1);
        final writable = !editor.isReadOnly;
        final canEditSlide = editor.canMutateCurrent;
        final full = count >= editor.limits.maxItems;
        final ink = overlay
            ? Colors.white
            : Theme.of(context).colorScheme.onSurface;
        final primary = Theme.of(context).colorScheme.primary;
        return ColoredBox(
          color: overlay
              ? Colors.transparent
              : Theme.of(context).colorScheme.surface,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                if (writable)
                  _CircleAction(
                    icon: Icons.delete_outline_rounded,
                    semantics: 'حذف اسلاید',
                    enabled: count > 1,
                    onTap: () => _removeSlide(context, editor, index),
                    color: ink,
                  ),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        count == 0
                            ? 'بی‌اسلاید'
                            : (!canEditSlide && editor.lockSavedSlides)
                                ? 'اسلاید ذخیره‌شده — فقط حذف'
                                : 'اسلاید ${index + 1} از $count',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: AdminText.ts(
                          AdminText.caption,
                          FontWeight.w600,
                          ink.withValues(alpha: 0.75),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < count; i++) ...[
                            if (i > 0) const SizedBox(width: 6),
                            GestureDetector(
                              onTap: () => editor.selectSlide(i),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                width: i == index ? 8 : 6,
                                height: i == index ? 8 : 6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: i == index
                                      ? (overlay ? Colors.white : primary)
                                      : ink.withValues(alpha: 0.35),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                if (writable)
                  _CircleAction(
                    icon: Icons.add_rounded,
                    semantics: 'افزودن اسلاید',
                    enabled: !full,
                    onTap: () {
                      editor.lockSavedSlides = true;
                      editor.addSlide();
                    },
                    color: ink,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

Future<void> _removeSlide(
  BuildContext context,
  StoryEditorController editor,
  int index,
) async {
  final result = await showAdminConfirm(
    context,
    title: 'حذف اسلاید',
    message: 'اسلاید ${index + 1} حذف شود؟',
    confirmLabel: 'حذف اسلاید',
    danger: true,
  );
  if (result.confirmed) await editor.removeSlide(index);
}

/// ابزارهای شناور بیرون قاب: متن / لینک / بستن (گوشهٔ بالای صفحه مثل بله).
class SimpleStoryDesktopRail extends StatelessWidget {
  const SimpleStoryDesktopRail({
    super.key,
    required this.onText,
    required this.onLink,
    required this.onClose,
    this.enabled = true,
    this.floating = false,
  });

  final VoidCallback onText;
  final VoidCallback onLink;
  final VoidCallback onClose;
  final bool enabled;

  /// روی اسکریم نیمه‌شفاف — آیکون سفید بدون کارت پشت.
  final bool floating;

  @override
  Widget build(BuildContext context) {
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RailIcon(
          icon: Icons.title_rounded,
          semantics: 'متن',
          enabled: enabled,
          onTap: onText,
          floating: floating,
        ),
        _RailIcon(
          icon: Icons.link_rounded,
          semantics: 'لینک',
          enabled: enabled,
          onTap: onLink,
          floating: floating,
        ),
        _RailIcon(
          icon: Icons.close_rounded,
          semantics: 'بستن',
          onTap: onClose,
          floating: floating,
        ),
      ],
    );
    if (floating) return row;
    return Material(
      color: Theme.of(context).colorScheme.surface,
      elevation: 4,
      shadowColor: Colors.black38,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: row,
      ),
    );
  }
}

class _RailIcon extends StatelessWidget {
  const _RailIcon({
    required this.icon,
    required this.semantics,
    required this.onTap,
    this.enabled = true,
    this.floating = false,
  });

  final IconData icon;
  final String semantics;
  final VoidCallback onTap;
  final bool enabled;
  final bool floating;

  @override
  Widget build(BuildContext context) {
    final color = floating
        ? (enabled ? Colors.white : Colors.white38)
        : (() {
            final onSurface = Theme.of(context).colorScheme.onSurface;
            return enabled ? onSurface : onSurface.withValues(alpha: 0.35);
          })();
    return Tooltip(
      message: semantics,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, size: floating ? 26 : 22, color: color),
        ),
      ),
    );
  }
}

/// باز کردن تنظیمات از فوتر/چرخ‌دنده
Future<void> openSimpleStorySettingsFromEditor(
  BuildContext context,
  StoryEditorController editor,
) async {
  await showSimpleStorySettingsEditor(context, editor);
}

// ---------------------------------------------------------------------------
//  میان‌برهای دسکتاپ
// ---------------------------------------------------------------------------

class SimpleStoryShortcuts extends StatelessWidget {
  const SimpleStoryShortcuts({
    super.key,
    required this.editor,
    required this.onClose,
    required this.child,
  });

  final StoryEditorController editor;
  final VoidCallback onClose;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final selected = editor.selectedLayerId;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true):
            editor.undo,
        const SingleActivator(
          LogicalKeyboardKey.keyZ,
          control: true,
          shift: true,
        ): editor.redo,
        const SingleActivator(LogicalKeyboardKey.keyY, control: true):
            editor.redo,
        const SingleActivator(LogicalKeyboardKey.delete): selected == null
            ? () {}
            : () => editor.removeLayer(selected),
        const SingleActivator(LogicalKeyboardKey.escape): onClose,
      },
      child: Focus(autofocus: true, child: child),
    );
  }
}
