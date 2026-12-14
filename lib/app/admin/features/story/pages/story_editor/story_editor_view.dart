// lib/app/pages/story_editor/story_editor_view.dart
//
// پوستهٔ پاسخگوی «یک ادیتور»: دسکتاپ سه ستون است (ویژگی‌ها | بوم | لایه‌ها) و
// موبایل همان ویجت‌ها را در شیت باز می‌کند. هیچ دومی ساخته نمی‌شود — هر دو
// نمایندهٔ یک `StoryEditorController`‌اند و سند را فقط او می‌نویسد.
//
// مسئولیت‌های این فایل:
// • ساخت/آزادسازی کنترل‌کننده و بارگذاری `meta/` + سند.
// • انتخاب فایل با `image_picker` و سپردن بایت‌ها به `startUpload` (آپلود فقط
//   سمت سرور معتبر می‌شود؛ اینجا هیچ مسیری ساخته نمی‌شود).
// • گذارهای چرخهٔ حیات با تأیید سرور (انتشار/زمان‌بندی/برداشتن/بایگانی/تکرار).
// • قفلِ خواندنی: اگر سربرگ اجازهٔ ویرایش ندهد، هیچ دستوری به سند نمی‌رسد و
//   دلیلش روی همان صفحه نوشته می‌شود.

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_canvas.dart';
import 'package:smart_admin_app/app/admin/features/story/pages/story_editor/story_editor_chrome.dart';
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_controller.dart';
import 'package:smart_admin_app/app/admin/features/story/pages/story_editor/story_editor_dialogs.dart';
import 'package:smart_admin_app/app/admin/features/story/pages/story_editor/story_editor_panels.dart';

/// صفحهٔ ویرایش استوری. `storyId` خالی = استوری تازه (با `templateId` اختیاری).
class StoryEditorView extends StatefulWidget {
  const StoryEditorView({
    super.key,
    this.storyId,
    this.templateId,
    this.onExit,
  });

  final int? storyId;
  final int? templateId;

  /// وقتی ادیتور به‌جایِ `Navigator.push` به‌صورت صفحهٔ روتر سوار است، بستن
  /// از ناوبریِ go_router می‌گذرد (مثلاً `context.go('/stories')`) تا لایهٔ
  /// شناوری روی بقیهٔ منوها باقی نماند. در حالت `Navigator.push` null است.
  final VoidCallback? onExit;

  @override
  State<StoryEditorView> createState() => _StoryEditorViewState();
}

class _StoryEditorViewState extends State<StoryEditorView> {
  late final StoryEditorController editor;

  @override
  void initState() {
    super.initState();
    final center = context.read<CenterProvider>();
    editor = StoryEditorController(
      scope: StoryScope(centerId: center.centerId, regionId: center.regionId),
      storyId: widget.storyId,
      initialTemplateId: widget.templateId,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) editor.load();
    });
  }

  @override
  void dispose() {
    editor.dispose();
    super.dispose();
  }

  void _notice(String message) {
    if (mounted) ToastService().showInfo(context, message);
  }

  // ---------------------------------------------------------------------------
  //  رسانه
  // ---------------------------------------------------------------------------

  /// انتخاب فایل و سپردنش به مسیر آپلودِ سرور. سقف حجم از `meta/limits`
  /// می‌آید؛ اگر فایل بزرگ‌تر بود، همان‌جا می‌گردد تا فایل بیهوده نرود.
  Future<void> _pickAndUpload(
    StorySlideDraft slide,
    String mediaType,
    StoryUploadTarget target, {
    String? replaceLayerId,
  }) async {
    if (editor.isReadOnly) {
      _notice(editor.readOnlyReason);
      return;
    }
    final isVideo = mediaType == 'VIDEO';
    final picked = isVideo
        ? await ImagePicker().pickVideo(source: ImageSource.gallery)
        : await ImagePicker().pickImage(
            source: ImageSource.gallery,
            maxWidth: 1440,
            maxHeight: 2560,
            imageQuality: 85,
          );
    if (picked == null) return;
    // ترجیح استریم از مسیر فایل تا UI با بایت‌های حجیم قفل نشود.
    final path = picked.path.trim();
    final usePath = path.isNotEmpty && !path.startsWith('blob:');
    final byteLength = usePath
        ? await picked.length()
        : (await picked.readAsBytes()).length;
    final limit = isVideo
        ? editor.limits.maxVideoBytes
        : editor.limits.maxImageBytes;
    if (byteLength > limit) {
      _notice(
        'حجم فایل از سقفِ مجازِ سرور (${_megaBytes(limit)} مگابایت) '
        'بیشتر است.',
      );
      return;
    }
    final task = await editor.startUpload(
      slide: slide,
      mediaType: mediaType,
      target: target,
      filePath: usePath ? path : null,
      bytes: usePath ? null : await picked.readAsBytes(),
      filename: picked.name,
      replaceLayerId: replaceLayerId,
    );
    if (!mounted) return;
    if (task == null) {
      _notice(editor.saveError ?? 'آپلود آغاز نشد.');
    } else if (task.isFailed) {
      _notice(task.error ?? 'آپلود ناموفق بود.');
    }
  }

  static String _megaBytes(int bytes) =>
      (bytes / (1024 * 1024)).toStringAsFixed(0);

  Future<void> _addLayer() async {
    if (editor.isReadOnly) {
      _notice(editor.readOnlyReason);
      return;
    }
    final slide = editor.selectedSlide;
    if (slide == null) {
      _notice('اول یک اسلاید انتخاب کنید.');
      return;
    }
    final type = await pickStoryLayerType(context, editor.meta);
    if (type == null || !mounted) return;
    if (type == 'IMAGE' || type == 'STICKER') {
      // لایهٔ تصویری بی‌فایل آپلودشده ساخته نمی‌شود.
      await _pickAndUpload(slide, 'IMAGE', StoryUploadTarget.layerImage);
      return;
    }
    if (type == 'MENTION') {
      final fields = await pickStoryMentionTarget(context);
      if (fields != null) editor.addLayer(type, fields: fields);
      return;
    }
    editor.addLayer(type);
  }

  Future<void> _replaceLayerSource(Map<String, dynamic> layer) async {
    final slide = editor.selectedSlide;
    if (slide == null) return;
    await _pickAndUpload(
      slide,
      'IMAGE',
      StoryUploadTarget.layerImage,
      replaceLayerId: '${layer['id']}',
    );
  }

  // ---------------------------------------------------------------------------
  //  قالب
  // ---------------------------------------------------------------------------

  Future<void> _applyTemplate() async {
    final template = await pickStoryTemplate(context, scope: editor.scope);
    if (template == null) return;
    final ok = await editor.applyTemplate(template.id);
    if (mounted && !ok) _notice(editor.saveError ?? 'قالب اعمال نشد.');
  }

  Future<void> _saveSlideAsTemplate() async {
    final slide = editor.selectedSlide;
    if (slide == null) return;
    final input = await promptSlideTemplateTitle(context, editor.meta);
    if (input == null) return;
    final ok = await editor.saveSlideAsTemplate(
      slide,
      title: input.title,
      category: input.category,
    );
    if (mounted) {
      _notice(ok ? 'اسلاید به کتابخانهٔ قالب‌ها اضافه شد.' : 'قالب ساخته نشد.');
    }
  }

  // ---------------------------------------------------------------------------
  //  چرخهٔ حیات
  // ---------------------------------------------------------------------------

  Future<void> _publish() async {
    if (editor.hasPendingUploads) {
      _notice('تا آپلودهای باز بسته نشوند، انتشار ممکن نیست.');
      return;
    }
    final ok = await editor.publish();
    if (!mounted || ok) return;
    final blockers = editor.publishBlockers;
    if (blockers.isEmpty) {
      _notice(editor.saveError ?? 'انتشار نشد.');
      return;
    }
    await showStoryPublishBlockers(context, blockers);
  }

  Future<void> _schedule() async {
    final ok = await editor.schedule(
      starts: editor.startsAt,
      ends: editor.endsAt,
    );
    if (mounted && !ok) _notice(editor.saveError ?? 'زمان‌بندی نشد.');
  }

  Future<void> _transition(
    String title,
    String message,
    Future<bool> Function() action,
  ) async {
    final result = await showAdminConfirm(
      context,
      title: title,
      message: message,
      confirmLabel: title,
    );
    if (!result.confirmed) return;
    final ok = await action();
    if (mounted && !ok) _notice(editor.saveError ?? 'انجام نشد.');
  }

  Future<void> _duplicate() async {
    final id = await editor.duplicate();
    if (mounted) {
      _notice(
        id == null
            ? editor.saveError ?? 'نسخهٔ تازه ساخته نشد.'
            : 'نسخهٔ تازه با شناسهٔ $id ساخته شد.',
      );
    }
  }

  // ---------------------------------------------------------------------------
  //  چیدمان
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: editor,
      builder: (context, _) {
        if (editor.loading) {
          return const Center(
            child: SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.6,
                color: AdminTokens.blue,
              ),
            ),
          );
        }
        final desktop =
            MediaQuery.sizeOf(context).width >= AdminTokens.pageBreakpoint;
        // ریشهٔ `Material` — همین که ادیتور به‌صورت تمام‌صفحه (`Navigator.push`
        // با `fullscreenDialog`) باز می‌شود، فیلدهای `TextField` بدونِ Material
        // «No Material widget found» می‌خوانند.
        return Material(
          color: AdminTokens.card,
          child: Column(
            children: [
              _EditorToolbar(
                editor: editor,
                onApplyTemplate: _applyTemplate,
                onPublish: _publish,
                onSchedule: _schedule,
                onUnpublish: () => _transition(
                  'برداشتن از انتشار',
                  'استوری از دیدِ مخاطب‌ها برداشته شود.',
                  editor.unpublish,
                ),
                onArchive: () => _transition(
                  'بایگانی',
                  'پس از بایگانی، استوری قابل‌ویرایش نخواهد بود.',
                  editor.archive,
                ),
                onDuplicate: _duplicate,
              ),
              if (editor.isReadOnly)
                _ReadOnlyBanner(reason: editor.readOnlyReason),
              Expanded(child: desktop ? _desktopBody() : _mobileBody(context)),
            ],
          ),
        );
      },
    );
  }

  Widget _desktopBody() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 340,
          child: _PropertiesScroll(
            editor: editor,
            onSaveAsTemplate: _saveSlideAsTemplate,
            onUpload: _pickAndUpload,
            onReplaceSource: _replaceLayerSource,
          ),
        ),
        const VerticalDivider(width: 1, color: AdminTokens.border),
        Expanded(
          child: Column(
            children: [
              Expanded(child: StoryEditorCanvas(editor: editor)),
              StorySlideStrip(editor: editor),
            ],
          ),
        ),
        const VerticalDivider(width: 1, color: AdminTokens.border),
        SizedBox(
          width: 290,
          child: ColoredBox(
            color: AdminTokens.headerBg,
            child: Column(
              children: [
                Expanded(
                  child: StoryLayerRail(editor: editor, onAddLayer: _addLayer),
                ),
                const Divider(height: 1, color: AdminTokens.border),
                StoryUploadsPanel(editor: editor),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _mobileBody(BuildContext context) {
    return Column(
      children: [
        Expanded(child: StoryEditorCanvas(editor: editor)),
        StorySlideStrip(editor: editor),
        _MobileActionBar(
          editor: editor,
          onAddLayer: _addLayer,
          onLayers: () => _openSheet(
            context,
            title: 'لایه‌های اسلاید',
            icon: Icons.layers_rounded,
            body: StoryLayerRail(editor: editor, onAddLayer: _addLayer),
          ),
          onSettings: () => _openSheet(
            context,
            title: 'تنظیمات اسلاید و استوری',
            icon: Icons.tune_rounded,
            body: _PropertiesScroll(
              editor: editor,
              onSaveAsTemplate: _saveSlideAsTemplate,
              onUpload: _pickAndUpload,
              onReplaceSource: _replaceLayerSource,
            ),
          ),
          onUploads: () => _openSheet(
            context,
            title: 'آپلود رسانه‌ها',
            icon: Icons.cloud_upload_rounded,
            body: SingleChildScrollView(
              child: StoryUploadsPanel(editor: editor),
            ),
          ),
        ),
      ],
    );
  }

  /// شیت‌های موبایل — همان کیت دیالوگ ادمین؛ بدنه اسکرولش با خودش است.
  void _openSheet(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Widget body,
  }) {
    showAdminDialog<void>(context, title: title, icon: icon, body: body);
  }
}

// ---------------------------------------------------------------------------
//  نوار بالا
// ---------------------------------------------------------------------------

class _EditorToolbar extends StatelessWidget {
  const _EditorToolbar({
    required this.editor,
    required this.onApplyTemplate,
    required this.onPublish,
    required this.onSchedule,
    required this.onUnpublish,
    required this.onArchive,
    required this.onDuplicate,
  });

  final StoryEditorController editor;
  final VoidCallback onApplyTemplate;
  final VoidCallback onPublish;
  final VoidCallback onSchedule;
  final VoidCallback onUnpublish;
  final VoidCallback onArchive;
  final VoidCallback onDuplicate;

  bool get _writable => !editor.isReadOnly;

  List<PopupMenuEntry<String>> get _lifecycleItems {
    final status = editor.status;
    return [
      if (status != 'PUBLISHED' &&
          status != 'SCHEDULED' &&
          status != 'ARCHIVED')
        const PopupMenuItem(
          value: 'publish',
          child: _MenuRow('انتشار همین حالا'),
        ),
      if (status != 'SCHEDULED' && status != 'ARCHIVED')
        const PopupMenuItem(
          value: 'schedule',
          child: _MenuRow('زمان‌بندی انتشار'),
        ),
      if (status == 'PUBLISHED' || status == 'SCHEDULED')
        const PopupMenuItem(
          value: 'unpublish',
          child: _MenuRow('برداشتن از انتشار'),
        ),
      if (status != 'ARCHIVED')
        const PopupMenuItem(value: 'archive', child: _MenuRow('بایگانی')),
      if (editor.storyId != null)
        const PopupMenuItem(
          value: 'duplicate',
          child: _MenuRow('ساختن نسخهٔ تازه'),
        ),
      if (editor.meta?.template.canAdd ?? false)
        const PopupMenuItem(value: 'template', child: _MenuRow('اعمال قالب…')),
    ];
  }

  void _run(String key) {
    switch (key) {
      case 'publish':
        onPublish();
      case 'schedule':
        onSchedule();
      case 'unpublish':
        onUnpublish();
      case 'archive':
        onArchive();
      case 'duplicate':
        onDuplicate();
      case 'template':
        onApplyTemplate();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AdminTokens.headerBg,
        border: Border(bottom: BorderSide(color: AdminTokens.border)),
      ),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 17,
              color: AdminTokens.rowIcon,
            ),
            tooltip: 'بازگشت',
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  editor.title.trim().isEmpty ? 'استوری تازه' : editor.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(
                    AdminText.emptyTitle,
                    FontWeight.w700,
                    AdminTokens.ink,
                  ),
                ),
                _SaveLine(editor: editor),
              ],
            ),
          ),
          _IconTool(
            icon: Icons.undo_rounded,
            tooltip: 'برگشت',
            enabled: _writable && editor.canUndo,
            onTap: editor.undo,
          ),
          _IconTool(
            icon: Icons.redo_rounded,
            tooltip: 'مجدد',
            enabled: _writable && editor.canRedo,
            onTap: editor.redo,
          ),
          _IconTool(
            icon: Icons.save_rounded,
            tooltip: 'ذخیره',
            enabled: _writable,
            onTap: editor.save,
          ),
          const SizedBox(width: 6),
          AdminButton(
            label: 'انتشار',
            icon: Icons.publish_rounded,
            height: 34,
            onPressed: _writable && editor.status != 'PUBLISHED'
                ? onPublish
                : null,
          ),
          PopupMenuButton<String>(
            tooltip: 'کارهای استوری',
            icon: const Icon(
              Icons.more_horiz_rounded,
              color: AdminTokens.rowIcon,
            ),
            onSelected: _run,
            itemBuilder: (_) => _lifecycleItems,
          ),
        ],
      ),
    );
  }
}

class _SaveLine extends StatelessWidget {
  const _SaveLine({required this.editor});

  final StoryEditorController editor;

  @override
  Widget build(BuildContext context) {
    final conflict = editor.conflictMessage;
    final failure = editor.saveError;
    return Row(
      children: [
        _SavePill(status: editor.saveStatus),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            conflict ??
                (editor.saveStatus == StorySaveStatus.failed && failure != null
                    ? failure
                    : ''),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AdminText.ts(
              AdminText.caption,
              FontWeight.w500,
              AdminTokens.red,
            ),
          ),
        ),
      ],
    );
  }
}

class _SavePill extends StatelessWidget {
  const _SavePill({required this.status});

  final StorySaveStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      StorySaveStatus.loading => ('در حال بارگذاری…', AdminTokens.muted),
      StorySaveStatus.saved => ('ذخیره شد', AdminTokens.green),
      StorySaveStatus.unsaved => ('تغییر ذخیره‌نشده', AdminTokens.orange),
      StorySaveStatus.saving => ('در حال ذخیره…', AdminTokens.blue),
      StorySaveStatus.failed => ('ذخیره نشد', AdminTokens.red),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: AdminText.ts(AdminText.caption, FontWeight.w600, color),
        ),
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AdminText.ts(AdminText.field, FontWeight.w500, AdminTokens.ink),
    );
  }
}

class _IconTool extends StatelessWidget {
  const _IconTool({
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool enabled;
  final void Function() onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: enabled ? () => onTap() : null,
      icon: Icon(icon, size: 18, color: AdminTokens.rowIcon),
      tooltip: tooltip,
    );
  }
}

class _ReadOnlyBanner extends StatelessWidget {
  const _ReadOnlyBanner({required this.reason});

  final String reason;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AdminTokens.orangePale,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Row(
        children: [
          const Icon(
            Icons.lock_outline_rounded,
            size: 16,
            color: AdminTokens.orange,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$reason — فقط مشاهده می‌کنید.',
              style: AdminText.ts(
                AdminText.field,
                FontWeight.w600,
                AdminTokens.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
//  ستون ویژگی‌ها (در دسکتاپ ستون، در موبایل محتوای شیت)
// ---------------------------------------------------------------------------

class _PropertiesScroll extends StatelessWidget {
  const _PropertiesScroll({
    required this.editor,
    required this.onSaveAsTemplate,
    required this.onUpload,
    required this.onReplaceSource,
  });

  final StoryEditorController editor;
  final VoidCallback onSaveAsTemplate;
  final void Function(Map<String, dynamic> layer) onReplaceSource;
  final void Function(
    StorySlideDraft slide,
    String mediaType,
    StoryUploadTarget target, {
    String? replaceLayerId,
  })
  onUpload;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
      children: [
        StoryHeaderPanel(editor: editor),
        const SizedBox(height: AdminTokens.gap),
        StorySlidePanel(
          editor: editor,
          onUpload: (slide, mediaType) =>
              onUpload(slide, mediaType, StoryUploadTarget.slideMedia),
          onSaveAsTemplate: onSaveAsTemplate,
        ),
        const SizedBox(height: AdminTokens.gap),
        StoryBackgroundPanel(
          editor: editor,
          onUpload: () {
            final slide = editor.selectedSlide;
            if (slide != null) {
              onUpload(slide, 'IMAGE', StoryUploadTarget.background);
            }
          },
        ),
        const SizedBox(height: AdminTokens.gap),
        StoryLayerPanel(editor: editor, onReplaceSource: onReplaceSource),
      ],
    );
  }
}

/// نوار اقدامات موبایل: افزودن لایه، فهرست لایه‌ها، تنظیمات و آپلودها.
class _MobileActionBar extends StatelessWidget {
  const _MobileActionBar({
    required this.editor,
    required this.onAddLayer,
    required this.onLayers,
    required this.onSettings,
    required this.onUploads,
  });

  final StoryEditorController editor;
  final VoidCallback onAddLayer;
  final VoidCallback onLayers;
  final VoidCallback onSettings;
  final VoidCallback onUploads;

  @override
  Widget build(BuildContext context) {
    final writable = !editor.isReadOnly;
    return Container(
      decoration: const BoxDecoration(
        color: AdminTokens.headerBg,
        border: Border(top: BorderSide(color: AdminTokens.border)),
      ),
      padding: EdgeInsets.fromLTRB(
        6,
        2,
        6,
        4 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _BarButton(
            icon: Icons.add_box_outlined,
            label: 'لایه',
            enabled: writable,
            onTap: onAddLayer,
          ),
          _BarButton(
            icon: Icons.layers_outlined,
            label: 'لایه‌ها',
            enabled: true,
            onTap: onLayers,
          ),
          _BarButton(
            icon: Icons.tune_rounded,
            label: 'تنظیمات',
            enabled: true,
            onTap: onSettings,
          ),
          _BarButton(
            icon: Icons.cloud_upload_outlined,
            label: editor.uploads.isEmpty ? 'آپلود' : 'آپلودها',
            enabled: true,
            onTap: onUploads,
          ),
        ],
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = enabled ? AdminTokens.blue : AdminTokens.muted;
    return InkWell(
      onTap: enabled ? onTap : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 19, color: color),
            const SizedBox(height: 3),
            Text(
              label,
              style: AdminText.ts(AdminText.caption, FontWeight.w600, color),
            ),
          ],
        ),
      ),
    );
  }
}

/// تنها راه باز کردن ادیتور از بیرون (فهرست ادمین، داشبورد، خانه).
///
/// مثل `openStoryViewer` با `Navigator` و روی **ناوبر ریشه** کار می‌کند: هم
/// `CenterProvider` (بالای MaterialApp) در دسترس می‌ماند، هم ادیتور تمام‌صفحه
/// روی هدر/سایدبارِ شل می‌نشیند؛ push روی ناوبر تودرتوی شل، ادیتور را داخل
/// ناحیهٔ محتوا حبس می‌کرد.
Future<void> openStoryEditor(
  BuildContext context, {
  int? storyId,
  int? templateId,
}) async {
  await Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => StoryEditorView(storyId: storyId, templateId: templateId),
    ),
  );
}
