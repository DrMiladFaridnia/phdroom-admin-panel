// lib/app/pages/story_editor/story_editor_chrome.dart
//
// حاشیهٔ ادیتور: نوار اسلایدها، فهرست لایه‌ها و پنل آپلودها. این‌ها فقط
// «نمایش و دستور»ند؛ هیچ‌کدام سند را دست نمی‌زنند — هر تغییر از متد
// `StoryEditorController` می‌گذرد، پس موبایل و دسکتاپ یک رفتار دارند.
//
// تصویرک اسلایدها هم با همان `StoryCanvas` مشترک رندر می‌شود (بند ۶۲):
// ادیتور هرگز نسخهٔ دومِ رندرر نمی‌سازد.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/story/widgets/story_engine/story_engine.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_canvas.dart';
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_controller.dart';

/// آیکونِ هر نوع لایه — فقط قلابِ بصری است، نه واژهٔ فرم؛ نام فارسی از
/// `meta/layer_types` خوانده می‌شود.
const Map<String, IconData> kStoryLayerIcons = {
  'TEXT': Icons.text_fields_rounded,
  'IMAGE': Icons.image_outlined,
  'STICKER': Icons.sticky_note_2_outlined,
  'EMOJI': Icons.emoji_emotions_outlined,
  'SHAPE': Icons.category_outlined,
  'CTA': Icons.smart_button_outlined,
  'LINK': Icons.link_rounded,
  'POLL': Icons.bar_chart_rounded,
  'QUIZ': Icons.quiz_outlined,
  'MENTION': Icons.alternate_email_rounded,
  'LOCATION': Icons.place_outlined,
  'COUNTDOWN': Icons.timer_outlined,
};

IconData storyLayerIcon(String type) =>
    kStoryLayerIcons[type] ?? Icons.layers_outlined;

/// برچسب فارسیِ مقصدِ آپلود — `StoryUploadTarget` کلاینتی است، نه قلمِ سند.
String storyUploadTargetLabel(StoryUploadTarget target) => switch (target) {
  StoryUploadTarget.slideMedia => 'رسانهٔ اسلاید',
  StoryUploadTarget.background => 'پس‌زمینهٔ بوم',
  StoryUploadTarget.layerImage => 'لایهٔ تصویر',
};

// ---------------------------------------------------------------------------
//  نوار اسلایدها
// ---------------------------------------------------------------------------

/// نوار افقی اسلایدها: انتخاب، افزودن، جابه‌جایی، تکرار و حذف.
class StorySlideStrip extends StatelessWidget {
  const StorySlideStrip({super.key, required this.editor});

  final StoryEditorController editor;

  static const double _thumbWidth = 74;
  static const double _thumbHeight = _thumbWidth * 16 / 9;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: editor,
      builder: (context, _) {
        final slides = editor.slides;
        return SizedBox(
          height: _thumbHeight + 46,
          child: ColoredBox(
            color: AdminTokens.headerBg,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'اسلایدها (${slides.length}/${editor.limits.maxItems})',
                          style: AdminText.ts(
                            AdminText.field,
                            FontWeight.w700,
                            AdminTokens.ink,
                          ),
                        ),
                      ),
                      if (!editor.isReadOnly)
                        AdminButton(
                          label: 'اسلاید تازه',
                          icon: Icons.add_rounded,
                          kind: AdminButtonKind.ghost,
                          height: 30,
                          onPressed: slides.length >= editor.limits.maxItems
                              ? null
                              : editor.addSlide,
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.all(12),
                    itemCount: slides.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) => _SlideThumb(
                      editor: editor,
                      index: index,
                      slide: slides[index],
                      width: _thumbWidth,
                      height: _thumbHeight,
                      selected: index == editor.selectedIndex,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SlideThumb extends StatelessWidget {
  const _SlideThumb({
    required this.editor,
    required this.index,
    required this.slide,
    required this.width,
    required this.height,
    required this.selected,
  });

  final StoryEditorController editor;
  final int index;
  final StorySlideDraft slide;
  final double width;
  final double height;
  final bool selected;

  Future<void> _remove(BuildContext context) async {
    final result = await showAdminConfirm(
      context,
      title: 'حذف اسلاید',
      message: 'اسلاید ${index + 1} حذف شود؟ این کار برگشت‌پذیر نیست.',
      confirmLabel: 'حذف اسلاید',
      danger: true,
    );
    if (result.confirmed) await editor.removeSlide(index);
  }

  @override
  Widget build(BuildContext context) {
    final readOnly = editor.isReadOnly;
    final meta = editor.meta;
    return SizedBox(
      width: width + 8,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => editor.selectSlide(index),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF0B0F1A),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: selected ? AdminTokens.blue : AdminTokens.border,
                    width: selected ? 2 : 1,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    StoryCanvas(
                      doc: slide.view,
                      media: StorySlideMedia(slide: slide),
                      emptyMessage: '',
                    ),
                    if (!slide.isActive)
                      const ColoredBox(
                        color: Color(0x66000000),
                        child: Center(
                          child: Icon(
                            Icons.visibility_off_rounded,
                            color: Colors.white70,
                            size: 18,
                          ),
                        ),
                      ),
                    Positioned(
                      top: 3,
                      right: 3,
                      child: _Chip(label: '${index + 1}'),
                    ),
                    if (slide.dirty || slide.orderDirty)
                      const Positioned(
                        bottom: 3,
                        left: 3,
                        child: _Dot(color: AdminTokens.orange),
                      ),
                    if (slide.pendingUploads.isNotEmpty)
                      const Positioned(
                        bottom: 3,
                        right: 3,
                        child: _Dot(color: AdminTokens.blue),
                      ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(
            height: 26,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  meta == null
                      ? slide.itemType
                      : meta.labelFor(meta.itemTypes, slide.itemType),
                  style: AdminText.ts(
                    AdminText.caption,
                    FontWeight.w500,
                    AdminTokens.muted,
                  ),
                ),
                if (!readOnly)
                  PopupMenuButton<String>(
                    tooltip: 'کارهای اسلاید',
                    icon: const Icon(
                      Icons.more_horiz_rounded,
                      size: 16,
                      color: AdminTokens.rowIcon,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 150),
                    onSelected: (value) => switch (value) {
                      'left' => editor.moveSlide(index, index - 1),
                      'right' => editor.moveSlide(index, index + 1),
                      'duplicate' => editor.duplicateSlide(index),
                      _ => _remove(context),
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'left',
                        child: _MenuLabel('اسلاید قبلی'),
                      ),
                      PopupMenuItem(
                        value: 'right',
                        child: _MenuLabel('اسلاید بعدی'),
                      ),
                      PopupMenuItem(
                        value: 'duplicate',
                        child: _MenuLabel('تکرار اسلاید'),
                      ),
                      PopupMenuItem(
                        value: 'remove',
                        child: _MenuLabel('حذف اسلاید'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuLabel extends StatelessWidget {
  const _MenuLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Text(
        text,
        style: AdminText.ts(AdminText.field, FontWeight.w500, AdminTokens.ink),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: .55),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontFamily: 'Vazirmatn',
          fontSize: 9,
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

// ---------------------------------------------------------------------------
//  فهرست لایه‌ها
// ---------------------------------------------------------------------------

/// فهرست لایه‌های اسلایدِ انتخابی (از رو به زیر) با انتخاب، دیدنی/پنهان،
/// قفل و حذف. افزودن لایه از دیالوگِ نوع لایه انجام می‌شود (`onAddLayer`).
class StoryLayerRail extends StatelessWidget {
  const StoryLayerRail({super.key, required this.editor, this.onAddLayer});

  final StoryEditorController editor;
  final VoidCallback? onAddLayer;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: editor,
      builder: (context, _) {
        final slide = editor.selectedSlide;
        final layers = [
          for (final raw in slide?.layers ?? const <Map<String, dynamic>>[])
            StoryLayer(raw),
        ]..sort((a, b) => b.zIndex.compareTo(a.zIndex));
        final meta = editor.meta;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'لایه‌ها (${layers.length}/${editor.limits.maxLayers})',
                      style: AdminText.ts(
                        AdminText.field,
                        FontWeight.w700,
                        AdminTokens.ink,
                      ),
                    ),
                  ),
                  if (!editor.isReadOnly)
                    IconButton(
                      onPressed: layers.length >= editor.limits.maxLayers
                          ? null
                          : onAddLayer,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      tooltip: 'افزودن لایه',
                    ),
                ],
              ),
            ),
            const Divider(height: 1, color: AdminTokens.border),
            Expanded(
              child: layers.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        'این اسلاید لایه‌ای ندارد. از دکمهٔ «+» یک لایه اضافه کنید.',
                        style: AdminText.soft,
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      itemCount: layers.length,
                      itemBuilder: (context, position) {
                        final layer = layers[position];
                        return _LayerRow(
                          editor: editor,
                          layer: layer,
                          title: meta == null
                              ? layer.type
                              : meta.labelFor(meta.layerTypes, layer.type),
                          selected: layer.id == editor.selectedLayerId,
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _LayerRow extends StatelessWidget {
  const _LayerRow({
    required this.editor,
    required this.layer,
    required this.title,
    required this.selected,
  });

  final StoryEditorController editor;
  final StoryLayer layer;
  final String title;
  final bool selected;

  String get _detail {
    if (layer.type == StoryLayerType.text) return layer.text;
    if (layer.type == StoryLayerType.emoji) return layer.char;
    final question = layer.question;
    if (question.isNotEmpty) return question;
    return layer.label ?? layer.targetValue;
  }

  @override
  Widget build(BuildContext context) {
    final readOnly = editor.isReadOnly;
    final id = layer.id;
    return InkWell(
      onTap: () => editor.selectLayer(id),
      child: Container(
        color: selected ? AdminTokens.bluePale : null,
        padding: const EdgeInsets.only(right: 6),
        child: Row(
          children: [
            Icon(
              storyLayerIcon(layer.type),
              size: 16,
              color: selected ? AdminTokens.blue : AdminTokens.rowIcon,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: AdminText.ts(
                      AdminText.field,
                      FontWeight.w600,
                      selected ? AdminTokens.blue : AdminTokens.ink,
                    ),
                  ),
                  if (_detail.trim().isNotEmpty)
                    Text(
                      _detail,
                      overflow: TextOverflow.ellipsis,
                      style: AdminText.ts(
                        AdminText.caption,
                        FontWeight.w500,
                        AdminTokens.muted,
                      ),
                    ),
                ],
              ),
            ),
            IconButton(
              onPressed: readOnly
                  ? null
                  : () => editor.setLayerVisible(id, !layer.visible),
              icon: Icon(
                layer.visible
                    ? Icons.visibility_rounded
                    : Icons.visibility_off_rounded,
                size: 15,
                color: layer.visible ? AdminTokens.rowIcon : AdminTokens.muted,
              ),
              tooltip: layer.visible ? 'پنهان کردن' : 'نشان دادن',
            ),
            IconButton(
              onPressed: readOnly
                  ? null
                  : () => editor.setLayerLocked(id, !layer.locked),
              icon: Icon(
                layer.locked ? Icons.lock_rounded : Icons.lock_open_rounded,
                size: 15,
                color: layer.locked ? AdminTokens.orange : AdminTokens.muted,
              ),
              tooltip: layer.locked ? 'باز کردن' : 'قفل کردن',
            ),
            IconButton(
              onPressed: readOnly ? null : () => editor.removeLayer(id),
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 15,
                color: AdminTokens.red,
              ),
              tooltip: 'حذف لایه',
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
//  پنل آپلودها
// ---------------------------------------------------------------------------

/// وضعیت آپلودهای رسانه — پیشرفت، لغو و تلاش دوباره. تا وقتی این‌جا کاری
/// باز است، انتشار ممکن نیست و همین جمله نشان داده می‌شود.
class StoryUploadsPanel extends StatelessWidget {
  const StoryUploadsPanel({super.key, required this.editor});

  final StoryEditorController editor;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: editor,
      builder: (context, _) {
        final tasks = editor.uploads;
        if (tasks.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: Text(
                'آپلود رسانه‌ها',
                style: TextStyle(
                  fontFamily: AdminTokens.font,
                  fontSize: AdminText.field,
                  fontWeight: FontWeight.w700,
                  color: AdminTokens.ink,
                ),
              ),
            ),
            for (final task in tasks)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 3, 12, 3),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${task.filename} · '
                            '${storyUploadTargetLabel(task.target)}',
                            overflow: TextOverflow.ellipsis,
                            style: AdminText.ts(
                              AdminText.caption,
                              FontWeight.w500,
                              AdminTokens.ink,
                            ),
                          ),
                          if (task.isFailed)
                            Text(
                              task.error ?? 'آپلود ناموفق بود.',
                              style: AdminText.ts(
                                AdminText.caption,
                                FontWeight.w500,
                                AdminTokens.red,
                              ),
                            )
                          else
                            LinearProgressIndicator(
                              minHeight: 3,
                              value: task.finished ? 1 : task.fraction,
                              color: AdminTokens.blue,
                              backgroundColor: AdminTokens.border,
                            ),
                        ],
                      ),
                    ),
                    if (task.isFailed)
                      IconButton(
                        onPressed: () => editor.retryUpload(task),
                        icon: const Icon(
                          Icons.refresh_rounded,
                          size: 16,
                          color: AdminTokens.blue,
                        ),
                        tooltip: 'تلاش دوباره',
                      )
                    else if (!task.finished)
                      IconButton(
                        onPressed: () => editor.cancelUpload(task),
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: AdminTokens.muted,
                        ),
                        tooltip: 'لغو آپلود',
                      )
                    else
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 16,
                        color: AdminTokens.green,
                      ),
                  ],
                ),
              ),
            if (editor.runningUploads.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                child: Text(
                  'تا تکمیل آپلودها، انتشار ممکن نیست.',
                  style: AdminText.soft,
                ),
              ),
          ],
        );
      },
    );
  }
}
