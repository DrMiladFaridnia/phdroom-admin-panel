// lib/app/pages/story_simple_editor/simple_story_editor_view.dart
//
// پوستهٔ ادیتور ساده — چیدمان شبیه بلهٔ وب:
// • لایهٔ نیمه‌شفاف روی صفحهٔ فعلی (نه صفحهٔ مات جدا)
// • بالا داخل قاب: بازگشت | متن / لینک / بستن / انتشار
// • پایین قاب: تنظیمات مخاطبین | تایید و ارسال
// • همیشه یک بوم؛ نوع محتوا از دیالوگ اول قفل می‌شود و داخل ادیتور عوض نمی‌شود
// • ویدیو روی بوم پخش می‌شود و با متن/لینک قابل ویرایش است

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/story/pages/story_viewer_shared.dart' show StoryCtaFullBar;
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_controller.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_canvas.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_creator_view.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_kit.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_link_sheet.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_media.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_settings_dialog.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_text_bar.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_toolbar.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_video_bar.dart';
import 'package:smart_admin_app/shared/story/pages/video_editor/story_video_editor_page.dart';

/// صفحهٔ ادیتور ساده. `storyId` خالی = استوری تازه.
class SimpleStoryEditorView extends StatefulWidget {
  const SimpleStoryEditorView({
    super.key,
    this.storyId,
    this.templateId,
    this.initialContentKind = SimpleStoryContentKind.choose,
    this.createdInSession = false,
    @Deprecated('ادیتور ساده همیشه یک اسلاید دارد؛ اسلاید دوم ساخته نمی‌شود.')
    this.appendSlide = false,
    this.onExit,
  });

  final int? storyId;
  final int? templateId;
  final SimpleStoryContentKind initialContentKind;

  /// اگر true باشد، با خروج بدون انتشار پیش‌نویس از سرور حذف می‌شود.
  final bool createdInSession;

  /// منسوخ — نادیده گرفته می‌شود؛ هرگز اسلاید دوم ساخته نمی‌شود.
  @Deprecated('ادیتور ساده همیشه یک اسلاید دارد؛ اسلاید دوم ساخته نمی‌شود.')
  final bool appendSlide;

  final VoidCallback? onExit;

  @override
  State<SimpleStoryEditorView> createState() => SimpleStoryEditorState();
}

class SimpleStoryEditorState extends State<SimpleStoryEditorView> {
  late final StoryEditorController editor;
  late SimpleStoryContentKind _contentKind;
  bool _onCanvas = false;
  bool _bootstrapped = false;
  bool _publishing = false;
  String? _editingLayerId;
  Future<XFile?>? _earlyImage;
  bool _videoPlaying = true;
  bool _videoMuted = false;

  bool get _allowMediaTools => _contentKind == SimpleStoryContentKind.media;

  bool get _hasVideo {
    final slide = editor.selectedSlide;
    return slide?.videoUrl != null;
  }

  @override
  void initState() {
    super.initState();
    final center = context.read<CenterProvider>();
    editor = StoryEditorController(
      scope: StoryScope(centerId: center.centerId, regionId: center.regionId),
      storyId: widget.storyId,
      initialTemplateId: widget.templateId,
    );
    _contentKind = widget.initialContentKind;
    _onCanvas = widget.storyId != null ||
        widget.templateId != null ||
        _contentKind != SimpleStoryContentKind.choose;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.storyId == null) simpleStoryEnsureTitle(editor);
      if (_contentKind == SimpleStoryContentKind.media &&
          widget.storyId == null) {
        _earlyImage = ImagePicker().pickImage(
          source: ImageSource.gallery,
          maxWidth: 1440,
          maxHeight: 2560,
          imageQuality: 85,
        );
      }
      editor.load().then((_) {
        if (!mounted || _bootstrapped) return;
        _bootstrapped = true;
        _applyInitialContent();
      });
    });
  }

  SimpleStoryContentKind _inferKindFromSlide() {
    final slide = editor.selectedSlide ??
        (editor.slides.isEmpty ? null : editor.slides.first);
    if (slide == null) return SimpleStoryContentKind.choose;
    if (slide.hasMedia) return SimpleStoryContentKind.media;
    for (final layer in slide.view.layers) {
      if (layer.type == 'IMAGE' || layer.type == 'VIDEO') {
        return SimpleStoryContentKind.media;
      }
    }
    return SimpleStoryContentKind.text;
  }

  void _lockKind(SimpleStoryContentKind kind) {
    if (kind == SimpleStoryContentKind.choose) return;
    if (_contentKind == kind) return;
    setState(() => _contentKind = kind);
  }

  Future<void> _applyInitialContent() async {
    if (_contentKind == SimpleStoryContentKind.choose &&
        (widget.storyId != null || widget.templateId != null)) {
      final inferred = _inferKindFromSlide();
      if (inferred != SimpleStoryContentKind.choose) {
        _contentKind = inferred;
      }
      setState(() => _onCanvas = true);
      return;
    }
    switch (_contentKind) {
      case SimpleStoryContentKind.choose:
        return;
      case SimpleStoryContentKind.text:
        if (editor.slides.isEmpty) editor.addSlide();
        final slide = editor.selectedSlide ??
            (editor.slides.isEmpty ? null : editor.slides.first);
        if (slide != null) {
          editor.setSlideDuration(slide, kSimpleStorySlideMs);
        }
        editor.setBackground(const {'type': 'color', 'color': '#1769E0'});
        setState(() => _onCanvas = true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _addText();
        });
      case SimpleStoryContentKind.media:
        if (editor.slides.isEmpty) editor.addSlide();
        setState(() => _onCanvas = true);
        final early = _earlyImage;
        final file = early == null ? null : await early;
        if (!mounted) return;
        if (early != null && file == null) return;
        simpleStoryAddMedia(
          context,
          editor,
          mediaType: 'IMAGE',
          source: ImageSource.gallery,
          file: file,
          replace: true,
        );
    }
  }

  @override
  void dispose() {
    editor.dispose();
    super.dispose();
  }

  void _notice(String message) {
    if (mounted) ToastService().showInfo(context, message);
  }

  void requestClose() => _requestClose();

  Future<void> _requestClose() async {
    if (editor.isReadOnly) {
      _exit();
      return;
    }
    if (editor.hasPendingUploads) {
      _notice('آپلودها تمام نشده‌اند؛ چند لحظه صبر کن.');
      return;
    }
    // ویرایش محلی است؛ ذخیره فقط با «تایید و ارسال».
    if (editor.saveStatus != StorySaveStatus.unsaved) {
      _exit();
      return;
    }
    final leave = await showSimpleStorySheet<bool>(
      context: context,
      title: 'استوری ذخیره نشده است',
      subtitle: 'تغییرها ذخیره نمی‌شوند مگر با تایید و ارسال.',
      icon: Icons.close_rounded,
      width: 480,
      height: 260,
      body: Padding(
        padding: const EdgeInsets.all(AdminTokens.gap),
        child: Text(
          widget.createdInSession
              ? 'با خروج، این پیش‌نویس حذف می‌شود.'
              : 'با خروج، تغییرهای ذخیره‌نشده از بین می‌روند.',
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'ادامه ویرایش',
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(false),
        ),
        KitPrimaryButton(
          label: 'خروج',
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(true),
        ),
      ],
    );
    if (!mounted || leave != true) return;
    await _discardDraft();
  }

  Future<void> _discardDraft() async {
    final id = editor.storyId;
    if (id != null && widget.createdInSession) {
      try {
        await StoryApiService().deleteStory(id, editor.scope);
      } on CommerceApiException catch (error) {
        _notice(error.message);
        return;
      } catch (_) {
        _notice('پیش‌نویس حذف نشد.');
        return;
      }
    }
    _exit();
  }

  void _exit() {
    final onExit = widget.onExit;
    if (onExit != null) {
      onExit();
      return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _openPublish() async {
    if (_publishing) return;
    if (editor.isReadOnly) {
      _exit();
      return;
    }
    if (editor.hasPendingUploads) {
      _notice('آپلودها تمام نشده‌اند؛ چند لحظه صبر کن.');
      return;
    }
    _publishing = true;
    try {
      final ok = await editor.save();
      if (!ok) {
        _notice(editor.saveError ?? 'استوری ذخیره نشد.');
        return;
      }
      final published = await editor.publish();
      if (!published) {
        _notice(_publishFailure());
        return;
      }
      _exit();
    } finally {
      _publishing = false;
    }
  }

  String _publishFailure() {
    final head = editor.saveError ?? 'انتشار انجام نشد.';
    final blockers = editor.publishBlockers;
    return blockers.isEmpty ? head : '$head — ${blockers.join(' / ')}';
  }

  void _setEditing(String? layerId) {
    if (!mounted) return;
    setState(() => _editingLayerId = layerId);
  }

  void _addText() {
    final id = simpleStoryAddText(editor);
    if (id == null) {
      _notice(editor.saveError ?? 'لایهٔ متن اضافه نشد.');
      return;
    }
    _setEditing(id);
  }

  bool _rejectOnTemplate() {
    if (!simpleStoryIsTemplate(editor)) return false;
    _notice(kSimpleStoryTemplateNote);
    return true;
  }

  void _onImage() {
    if (!_allowMediaTools) return;
    if (_rejectOnTemplate()) return;
    simpleStoryAddMedia(
      context,
      editor,
      mediaType: 'IMAGE',
      replace: true,
    );
  }

  Future<void> _onVideo() async {
    if (!_allowMediaTools) return;
    if (_rejectOnTemplate()) return;
    final ok = await simpleStoryAddMedia(
      context,
      editor,
      mediaType: 'VIDEO',
      replace: true,
    );
    if (!mounted || !ok) return;
    // ویدیوی تازه از اول پخش شود؛ سپس ادیتور اختصاصی باز شود.
    setState(() {
      _videoPlaying = true;
      _videoMuted = false;
    });
    await openStoryVideoEditor(context, editor);
    if (mounted) setState(() {});
  }

  /// همیشه دو گزینه: تصویر یا ویدیو.
  Future<void> _onPickMedia() async {
    if (!_allowMediaTools) return;
    if (_rejectOnTemplate()) return;
    final choice = await showSimpleStoryMediaChoice(context);
    if (!mounted || choice == null) return;
    if (choice == 'IMAGE') {
      await simpleStoryAddMedia(
        context,
        editor,
        mediaType: 'IMAGE',
        replace: true,
      );
      return;
    }
    if (choice == 'VIDEO') {
      await _onVideo();
    }
  }

  void _onCreatorStarted({required bool media}) {
    _lockKind(
      media ? SimpleStoryContentKind.media : SimpleStoryContentKind.text,
    );
    setState(() => _onCanvas = true);
  }

  void _onLink() {
    if (_rejectOnTemplate()) return;
    openSimpleLinkSheet(context, editor);
  }

  Future<void> _onSettings() =>
      openSimpleStorySettingsFromEditor(context, editor);

  @override
  Widget build(BuildContext context) {
    final desktop = DialogKit.isDesktopShell(context);
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _requestClose();
      },
      child: Material(
        type: MaterialType.transparency,
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(
            viewInsets: EdgeInsets.zero,
          ),
          child: ListenableBuilder(
            listenable: editor,
            builder: (context, _) {
              if (editor.loading) {
                return Center(
                  child: CircularProgressIndicator(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                );
              }
              if (editor.saveStatus == StorySaveStatus.failed &&
                  editor.slides.isEmpty) {
                return _LoadFailed(
                  message: editor.saveError ?? '',
                  onRetry: editor.load,
                );
              }
              if (!_onCanvas) {
                return SimpleStoryCreatorView(
                  editor: editor,
                  onStarted: () => _onCreatorStarted(media: true),
                  onTextStarted: () => _onCreatorStarted(media: false),
                  onClose: _requestClose,
                  onOpenSettings: _onSettings,
                );
              }
              return SimpleStoryShortcuts(
                editor: editor,
                onClose: _requestClose,
                child: desktop
                    ? _desktopBody(keyboardInset: keyboardInset)
                    : _mobileBody(keyboardInset: keyboardInset),
              );
            },
          ),
        ),
      ),
    );
  }

  bool get _editingText => _editingLayerId != null;

  Widget _ctaPreview() {
    final slide = editor.selectedSlide;
    final cta = slide?.cta;
    if (cta == null) return const SizedBox.shrink();
    final hasLink = cta.targetType == 'EXTERNAL_URL' &&
        cta.targetValue.trim().isNotEmpty &&
        cta.label.trim().isNotEmpty;
    if (!hasLink) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: StoryCtaFullBar(
        label: cta.label,
        onTap: _onLink,
      ),
    );
  }

  StoryLayer? get _focusedTextLayer {
    final id = _editingLayerId ?? editor.selectedLayerId;
    if (id == null) return null;
    final layer = editor.selectedSlide?.view.layerById(id);
    if (layer == null || layer.type != 'TEXT') return null;
    return layer;
  }

  Widget _frameBody({required bool compact, required double keyboardInset}) {
    final textLayer = _focusedTextLayer;
    final showVideoBar = _hasVideo && !_editingText;
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned.fill(
          child: ColoredBox(
            color: SimpleStoryInk.surface,
            child: RepaintBoundary(
              child: SimpleStoryCanvas(
                editor: editor,
                editingLayerId: _editingLayerId,
                onEditChange: _setEditing,
                videoPlaying: _videoPlaying,
                videoMuted: _videoMuted,
              ),
            ),
          ),
        ),
        _UploadOverlay(editor: editor),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SimpleStoryTopBar(
            editor: editor,
            onClose: _requestClose,
            onNext: _openPublish,
            onText: _addText,
            onImage: _allowMediaTools ? _onPickMedia : null,
            onLink: _onLink,
            compact: compact,
            editingText: _editingText,
            showChromeTools: !_editingText,
            showPublish: !_editingText,
            onSaveText: () => _setEditing(null),
            onClearText: () {
              final id = _editingLayerId ?? textLayer?.id;
              if (id != null) editor.removeLayer(id);
              _setEditing(null);
              editor.selectLayer(null);
            },
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Padding(
            padding: EdgeInsets.only(bottom: keyboardInset),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (textLayer != null)
                    SimpleStoryTextBar(editor: editor, layer: textLayer),
                  if (showVideoBar)
                    SimpleStoryVideoBar(
                      editor: editor,
                      playing: _videoPlaying,
                      muted: _videoMuted,
                      onTogglePlay: () =>
                          setState(() => _videoPlaying = !_videoPlaying),
                      onToggleMute: () =>
                          setState(() => _videoMuted = !_videoMuted),
                      onReplaceVideo: _onVideo,
                      onEdited: () {
                        if (!mounted) return;
                        setState(() {
                          _videoPlaying = true;
                          _videoMuted = editor.selectedSlide?.view
                                  .videoEdit['muted'] ==
                              true;
                        });
                      },
                    ),
                  if (!_editingText) _ctaPreview(),
                  if (!_editingText)
                    SimpleStoryActionBar(
                      editor: editor,
                      onText: _addText,
                      onVideo: _allowMediaTools ? _onVideo : null,
                      onImage: _allowMediaTools ? _onImage : null,
                      onPickMedia:
                          _allowMediaTools ? _onPickMedia : null,
                      onLink: _onLink,
                      onPublish: _openPublish,
                      onOpenSettings: _onSettings,
                      overlay: true,
                      desktopFooter: !compact,
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _mobileBody({required double keyboardInset}) {
    return SafeArea(
      top: false,
      bottom: false,
      child: _frameBody(compact: true, keyboardInset: keyboardInset),
    );
  }

  Widget _desktopBody({required double keyboardInset}) {
    final size = MediaQuery.sizeOf(context);
    final maxH = (size.height * 0.92).clamp(480.0, 900.0);
    final maxW = (maxH * 9 / 16).clamp(280.0, 460.0);
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxW,
          maxHeight: maxH,
        ),
        child: AspectRatio(
          aspectRatio: 9 / 16,
          child: Material(
            color: SimpleStoryInk.surface,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            elevation: 12,
            shadowColor: Colors.black54,
            child: _frameBody(compact: false, keyboardInset: keyboardInset),
          ),
        ),
      ),
    );
  }
}

class _UploadOverlay extends StatelessWidget {
  const _UploadOverlay({required this.editor});

  final StoryEditorController editor;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: editor,
      builder: (context, _) {
        final failed = editor.failedUploads;
        final busy = editor.uploadBusyCount.value;
        if (busy <= 0 && failed.isEmpty) return const SizedBox.shrink();

        final primary = Theme.of(context).colorScheme.primary;
        final onSurface = Theme.of(context).colorScheme.onSurface;
        final error = Theme.of(context).colorScheme.error;

        return Positioned.fill(
          child: ColoredBox(
            color: Colors.black.withValues(alpha: 0.45),
            child: Center(
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(26, 22, 26, 20),
                  child: failed.isNotEmpty && busy <= 0
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.cloud_off_rounded, color: error, size: 36),
                            const SizedBox(height: 12),
                            Text(
                              failed.first.error ?? 'آپلود ناموفق بود.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: onSurface,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextButton(
                                  onPressed: () {
                                    for (final task in List.of(failed)) {
                                      editor.cancelUpload(task);
                                    }
                                  },
                                  child: const Text('بستن'),
                                ),
                                const SizedBox(width: 8),
                                FilledButton.icon(
                                  onPressed: () {
                                    for (final task in List.of(failed)) {
                                      editor.retryUpload(task);
                                    }
                                  },
                                  icon: const Icon(Icons.refresh_rounded, size: 18),
                                  label: const Text('تلاش مجدد'),
                                ),
                              ],
                            ),
                          ],
                        )
                      : ValueListenableBuilder<double>(
                          valueListenable: editor.uploadFraction,
                          builder: (context, fraction, _) {
                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 40,
                                  height: 40,
                                  child: CircularProgressIndicator(
                                    value: fraction > 0.02 ? fraction : null,
                                    strokeWidth: 3.2,
                                    color: primary,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  'در حال آپلود رسانه…',
                                  style: TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: onSurface,
                                  ),
                                ),
                                if (fraction > 0.02) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    '${(fraction * 100).round()}٪',
                                    style: TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: onSurface.withValues(alpha: 0.55),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    width: 180,
                                    child: LinearProgressIndicator(
                                      value: fraction.clamp(0.0, 1.0),
                                      minHeight: 4,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message.isEmpty ? 'استوری باز نشد.' : message,
                textAlign: TextAlign.center,
                style: AdminText.ts(
                  AdminText.field,
                  FontWeight.w600,
                  Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 14),
              KitSecondaryButton(label: 'تلاش دوباره', onPressed: onRetry),
            ],
          ),
        ),
      ),
    );
  }
}
