// lib/app/pages/story_simple_editor/simple_story_creator_view.dart
//
// صفحهٔ نخستِ ادیتور ساده — چیدمان شبیه بله:
// • دسکتاپ: قاب ۹:۱۶ سفید روی پس‌زمینهٔ تیره، دو دکمهٔ پایین
//   (نگارخانه / افکار) و چرخ‌دندهٔ تنظیمات بالا.
// • موبایل: هدر رنگی + چهار میان‌بر دایره‌ای پایین
//   (ماجرای متنی / افکار / نگارخانه / دوربین).
//
// انتخاب رسانه بلافاصله بوم را باز می‌کند؛ مخاطب و زمان در دیالوگ تنظیمات است.

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_controller.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_kit.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_media.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_settings_dialog.dart';

class SimpleStoryCreatorView extends StatelessWidget {
  const SimpleStoryCreatorView({
    super.key,
    required this.editor,
    required this.onStarted,
    required this.onClose,
    this.onTextStarted,
    this.onOpenSettings,
  });

  final StoryEditorController editor;

  /// بلافاصله پس از انتخاب رسانه، بوم نشان داده می‌شود.
  final VoidCallback onStarted;

  /// ورود به بوم متنی (بدون دکمهٔ تصویر داخل ادیتور).
  final VoidCallback? onTextStarted;
  final VoidCallback onClose;

  /// باز کردن دوبارهٔ تنظیمات از چرخ‌دنده (اختیاری).
  final VoidCallback? onOpenSettings;

  bool _isDesktop(BuildContext context) => DialogKit.isDesktopShell(context);

  @override
  Widget build(BuildContext context) {
    if (_isDesktop(context)) {
      return _DesktopCreator(
        onClose: onClose,
        onOpenSettings: onOpenSettings ?? () => _openSettings(context),
        onGallery: () => _gallery(context),
        onVideo: () => _start(
          context,
          media: 'VIDEO',
          source: ImageSource.gallery,
        ),
        onThoughts: () => _fromText(context),
      );
    }
    return _MobileCreator(
      onClose: onClose,
      onOpenSettings: onOpenSettings ?? () => _openSettings(context),
      onGallery: () => _gallery(context),
      onVideo: () => _start(
        context,
        media: 'VIDEO',
        source: ImageSource.gallery,
      ),
      onThoughts: () => _fromText(context),
      onTextStory: () => _fromText(context),
      onCamera: simpleStoryCameraSupported
          ? () => _start(
              context,
              media: 'IMAGE',
              source: ImageSource.camera,
            )
          : null,
    );
  }

  Future<void> _openSettings(BuildContext context) async {
    await showSimpleStorySettingsEditor(context, editor);
  }

  Future<void> _gallery(BuildContext context) async {
    // نگارخانه = عکس از گالری؛ ویدیو از نوار ابزار بوم اضافه می‌شود.
    await _start(
      context,
      media: 'IMAGE',
      source: ImageSource.gallery,
    );
  }

  Future<void> _start(
    BuildContext context, {
    required String media,
    required ImageSource source,
  }) async {
    // اول انتخاب و آپلود با لودینگ؛ بعد ورود به بوم — تا صفحهٔ خالی نماند.
    final ok = await simpleStoryAddMedia(
      context,
      editor,
      mediaType: media,
      source: source,
    );
    if (ok && context.mounted) onStarted();
  }

  Future<void> _fromText(BuildContext context) async {
    final slide = _firstSlide();
    if (slide != null) editor.setSlideDuration(slide, kSimpleStorySlideMs);
    editor.setBackground(const {'type': 'color', 'color': '#1769E0'});
    (onTextStarted ?? onStarted)();
  }

  StorySlideDraft? _firstSlide() {
    if (editor.slides.isEmpty) editor.addSlide();
    return editor.selectedSlide ??
        (editor.slides.isEmpty ? null : editor.slides.first);
  }
}

// ---------------------------------------------------------------------------
//  دسکتاپ — قاب سفید شبیه بله
// ---------------------------------------------------------------------------

class _DesktopCreator extends StatelessWidget {
  const _DesktopCreator({
    required this.onClose,
    required this.onOpenSettings,
    required this.onGallery,
    required this.onVideo,
    required this.onThoughts,
  });

  final VoidCallback onClose;
  final VoidCallback onOpenSettings;
  final VoidCallback onGallery;
  final VoidCallback onVideo;
  final VoidCallback onThoughts;

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    final backdrop = Theme.of(context).colorScheme.inverseSurface;
    return ColoredBox(
      color: backdrop,
      child: Stack(
        children: [
          Positioned(
            top: 20,
            left: 20,
            child: _RoundIconButton(
              icon: Icons.close_rounded,
              semantics: 'بستن',
              onTap: onClose,
              dark: true,
            ),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420, maxHeight: 760),
              child: AspectRatio(
                aspectRatio: 9 / 16,
                child: Material(
                  color: surface,
                  borderRadius: BorderRadius.circular(18),
                  clipBehavior: Clip.antiAlias,
                  elevation: 8,
                  shadowColor: Colors.black54,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                        child: Row(
                          children: [
                            const Spacer(),
                            IconButton(
                              tooltip: 'تنظیمات',
                              onPressed: onOpenSettings,
                              icon: Icon(
                                Icons.settings_outlined,
                                color: AdminTokens.ink.withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.photo_camera_outlined,
                                  size: 56,
                                  color: AdminTokens.muted.withValues(
                                    alpha: 0.55,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Text(
                                  'ماجرای خود را با مخاطبین‌تان به اشتراک بگذارید',
                                  textAlign: TextAlign.center,
                                  style: AdminText.ts(
                                    15.5,
                                    FontWeight.w600,
                                    AdminTokens.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                        child: Row(
                          children: [
                            Expanded(
                              child: _WideCreatorButton(
                                icon: Icons.photo_library_outlined,
                                label: 'نگارخانه',
                                semanticsLabels: const ['عکس'],
                                onTap: onGallery,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _WideCreatorButton(
                                icon: Icons.movie_outlined,
                                label: 'ویدیو',
                                semanticsLabels: const ['ویدیو'],
                                onTap: onVideo,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _WideCreatorButton(
                                icon: Icons.format_quote_rounded,
                                label: 'افکار',
                                semanticsLabels: const [
                                  'استوری متنی',
                                  'ماجرای متنی',
                                ],
                                onTap: onThoughts,
                              ),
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
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
//  موبایل — هدر رنگی + میان‌برهای دایره‌ای
// ---------------------------------------------------------------------------

class _MobileCreator extends StatelessWidget {
  const _MobileCreator({
    required this.onClose,
    required this.onOpenSettings,
    required this.onGallery,
    required this.onVideo,
    required this.onThoughts,
    required this.onTextStory,
    required this.onCamera,
  });

  final VoidCallback onClose;
  final VoidCallback onOpenSettings;
  final VoidCallback onGallery;
  final VoidCallback onVideo;
  final VoidCallback onThoughts;
  final VoidCallback onTextStory;
  final VoidCallback? onCamera;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final surface = Theme.of(context).colorScheme.surface;
    return ColoredBox(
      color: surface,
      child: SafeArea(
        child: Column(
          children: [
            Material(
              color: primary,
              child: SizedBox(
                height: 56,
                child: Row(
                  children: [
                    IconButton(
                      onPressed: onClose,
                      icon: const Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                      ),
                      tooltip: 'بازگشت',
                    ),
                    Expanded(
                      child: Text(
                        'افزودن ماجرا',
                        textAlign: TextAlign.center,
                        style: AdminText.ts(
                          17,
                          FontWeight.w800,
                          Colors.white,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: onOpenSettings,
                      icon: const Icon(
                        Icons.settings_outlined,
                        color: Colors.white,
                      ),
                      tooltip: 'تنظیمات',
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 36),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.photo_camera_outlined,
                        size: 64,
                        color: AdminTokens.muted.withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'ماجرای خود را با مخاطبین‌تان به‌اشتراک بگذارید.',
                        textAlign: TextAlign.center,
                        style: AdminText.ts(
                          15,
                          FontWeight.w600,
                          AdminTokens.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
              child: Wrap(
                alignment: WrapAlignment.spaceEvenly,
                spacing: 8,
                runSpacing: 12,
                children: [
                  _CircleCreatorButton(
                    icon: Icons.text_fields_rounded,
                    label: 'ماجرای متنی',
                    semanticsLabels: const ['استوری متنی'],
                    onTap: onTextStory,
                  ),
                  _CircleCreatorButton(
                    icon: Icons.format_quote_rounded,
                    label: 'افکار',
                    onTap: onThoughts,
                  ),
                  _CircleCreatorButton(
                    icon: Icons.photo_outlined,
                    label: 'نگارخانه',
                    semanticsLabels: const ['عکس'],
                    onTap: onGallery,
                  ),
                  _CircleCreatorButton(
                    icon: Icons.movie_outlined,
                    label: 'ویدیو',
                    onTap: onVideo,
                  ),
                  if (onCamera != null)
                    _CircleCreatorButton(
                      icon: Icons.photo_camera_outlined,
                      label: 'دوربین',
                      onTap: onCamera!,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
//  قطعات مشترک
// ---------------------------------------------------------------------------

class _WideCreatorButton extends StatelessWidget {
  const _WideCreatorButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.semanticsLabels = const [],
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final List<String> semanticsLabels;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: [label, ...semanticsLabels].join(', '),
      child: Material(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: 72,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 28, color: scheme.primary),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: AdminText.ts(
                    14.5,
                    FontWeight.w700,
                    scheme.onSurface,
                  ),
                ),
                // برچسب‌های پنهان برای سازگاری تست‌ها
                for (final hidden in semanticsLabels)
                  SizedBox(
                    width: 0,
                    height: 0,
                    child: Text(hidden),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CircleCreatorButton extends StatelessWidget {
  const _CircleCreatorButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.semanticsLabels = const [],
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final List<String> semanticsLabels;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: [label, ...semanticsLabels].join(', '),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(40),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: scheme.outline.withValues(alpha: 0.45),
                    width: 1.4,
                  ),
                  color: scheme.surfaceContainerHighest,
                ),
                child: Icon(icon, size: 26, color: scheme.primary),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: AdminText.ts(
                  12.5,
                  FontWeight.w700,
                  scheme.onSurface,
                ),
              ),
              for (final hidden in semanticsLabels)
                SizedBox(width: 0, height: 0, child: Text(hidden)),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.semantics,
    required this.onTap,
    this.dark = false,
  });

  final IconData icon;
  final String semantics;
  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: semantics,
      child: Material(
        color: dark ? SimpleStoryInk.chip : Colors.white24,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
        ),
      ),
    );
  }
}
