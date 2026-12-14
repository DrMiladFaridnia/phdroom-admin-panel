// lib/app/pages/story_editor/story_editor_panels.dart
//
// پنل‌های ویژگیِ ادیتور: سربرگ استوری، تنظیمات اسلاید، پس‌زمینه و لایهٔ
// انتخابی. تنها راه نوشتن در سند، متدهای `StoryEditorController` است؛ این
// فایل هیچ درخواستی نمی‌فرستد و هیچ کلیدی نمی‌سازد.
//
// هر قلمی که اینجا نوشته می‌شود، کلیدِ allowlist شدهٔ
// `stories/validators.py` است. واژگان (نوع مخاطب، نوع اسلاید، نوع لایه،
// گذار، مقصد CTA، حد گزینه‌ها) همه از `meta/` می‌آیند — انتخاب، نه تایپ.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/role_service.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_controller.dart';
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_fields.dart';

/// مقادیر ثابتِ enum که اعتبارسنج سرور می‌شناسد و `meta/` آن‌ها را نمی‌فرستد
/// (ترازِ متن، جهت، fit، شکل هندسی، نوع اشاره). برچسب فارسی این‌جا است،
/// مقدار نهایی همان کلید انگلیسی به سرور می‌رود.
const Map<String, String> kStoryAlignLabels = {
  'start': 'آغاز',
  'center': 'وسط',
  'end': 'پایان',
  'left': 'چپ',
  'right': 'راست',
  'justify': 'دوطرفه',
};

const Map<String, String> kStoryDirectionLabels = {
  'rtl': 'راست‌به‌چپ',
  'ltr': 'چپ‌به‌راست',
};

const Map<String, String> kStoryFitLabels = {
  'cover': 'پُرکردن',
  'contain': 'جاگرفتن',
  'fill': 'کشیدن',
};

const Map<String, String> kStoryShapeLabels = {
  'rect': 'مستطیل',
  'circle': 'دایره',
  'round_rect': 'مستطیل گرد',
  'line': 'خط',
  'triangle': 'مثلث',
};

const Map<String, String> kStoryEntityLabels = {
  'center': 'مرکز',
  'course': 'دوره',
  'news': 'خبر',
  'campaign': 'کمپین',
  'customer': 'مشتری',
  'user': 'کاربر',
};

const List<int> kStoryFontWeights = [
  100,
  200,
  300,
  400,
  500,
  600,
  700,
  800,
  900,
];

List<StoryChoice> _choices(Map<String, String> source) => [
  for (final entry in source.entries)
    StoryChoice(value: entry.key, label: entry.value),
];

// ---------------------------------------------------------------------------
//  سربرگ استوری
// ---------------------------------------------------------------------------

/// عنوان، توضیح، مخاطب، قوانین، نقش‌ها، پنجرهٔ زمانی و پرچم‌ها.
class StoryHeaderPanel extends StatelessWidget {
  const StoryHeaderPanel({super.key, required this.editor});

  final StoryEditorController editor;

  @override
  Widget build(BuildContext context) {
    final meta = editor.meta;
    return EditorGroup(
      title: 'استوری',
      trailing: _StatusPill(editor: editor),
      children: [
        EditorTextField(
          label: 'عنوان',
          initial: editor.title,
          maxLength: 180,
          onChanged: (value) {
            if (!editor.isReadOnly) editor.setTitle(value);
          },
        ),
        EditorTextField(
          label: 'توضیح',
          initial: editor.description,
          maxLines: 2,
          maxLength: 500,
          onChanged: (value) {
            if (!editor.isReadOnly) editor.setDescription(value);
          },
        ),
        EditorChoiceField(
          label: 'مخاطب',
          choices: storyAudienceChoices(meta?.audienceTypes),
          value: canonicalStoryAudience(editor.audienceType),
          onSelected: editor.setAudienceType,
          help: 'همه، متقاضیان، یا کادر سازمان. قوانین فقط برای متقاضی است.',
        ),
        if (canonicalStoryAudience(editor.audienceType) == 'CUSTOMERS' &&
            meta != null)
          for (final field in meta.audienceRules)
            _AudienceRuleField(editor: editor, field: field),
        if (canonicalStoryAudience(editor.audienceType) == 'STAFF')
          _RoleTargetsField(editor: editor, scope: editor.scope),
        EditorNumberField(
          label: 'اولویت نمایش',
          initial: editor.priority,
          min: 0,
          max: 999,
          onChanged: (value) => editor.setPriority(value.toInt()),
        ),
        EditorNumberField(
          label: 'ترتیب',
          initial: editor.sortOrder,
          min: 0,
          max: 9999,
          onChanged: (value) => editor.setSortOrder(value.toInt()),
        ),
        EditorSwitchField(
          label: 'ویژه (نمایش در نوار استوری)',
          value: editor.isFeatured,
          onChanged: editor.setFeatured,
        ),
        EditorSwitchField(
          label: 'فعال',
          value: editor.isActive,
          onChanged: editor.setActive,
          help:
              'غیرفعال یعنی هیچ بیننده‌ای آن را نمی‌بیند، حتی در پنجرهٔ زمانی.',
        ),
        EditorSwitchField(
          label: 'واکنش‌ها',
          value: editor.reactionsEnabled,
          onChanged: editor.setReactionsEnabled,
        ),
        EditorDateTimeField(
          label: 'شروع',
          value: editor.startsAt,
          onChanged: (value) => editor.setWindow(starts: value),
        ),
        EditorDateTimeField(
          label: 'پایان',
          value: editor.endsAt,
          onChanged: (value) => editor.setWindow(ends: value),
          onClear: editor.clearWindow,
          help: 'پایان باید بعد از شروع باشد؛ سرور همان‌جا رد می‌کند.',
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.editor});

  final StoryEditorController editor;

  @override
  Widget build(BuildContext context) {
    final label = editor.effectiveStatusLabel.isNotEmpty
        ? editor.effectiveStatusLabel
        : (editor.statusLabel.isNotEmpty ? editor.statusLabel : 'پیش‌نویس');
    final live = editor.effectiveStatus == 'PUBLISHED' && editor.isActive;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: live ? AdminTokens.greenPale : AdminTokens.headerBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AdminTokens.border),
      ),
      child: Text(
        label,
        style: AdminText.ts(
          AdminText.caption,
          FontWeight.w700,
          live ? AdminTokens.green : AdminTokens.muted,
        ),
      ),
    );
  }
}

/// یک قانون مخاطب، با همون kind که سرور اعلام کرده (choice / int / number).
class _AudienceRuleField extends StatelessWidget {
  const _AudienceRuleField({required this.editor, required this.field});

  final StoryEditorController editor;
  final StoryAudienceRuleField field;

  @override
  Widget build(BuildContext context) {
    final current = editor.audienceRules[field.key];
    if (field.isMultiSelect) {
      return EditorMultiChoiceField(
        label: field.label,
        help: field.helpText,
        options: [
          for (final choice in field.options) (choice.value, choice.label),
        ],
        selected: {
          for (final row in current is List ? current : const []) '$row',
        },
        onToggle: (value, on) {
          final next = <String>{
            for (final row in current is List ? current : const []) '$row',
          };
          if (on) {
            next.add(value);
          } else {
            next.remove(value);
          }
          editor.setAudienceRule(field.key, next.toList()..sort());
        },
      );
    }
    if (field.isNumber) {
      return EditorNumberField(
        label: field.label,
        help: field.helpText,
        initial: current is num ? current : 0,
        min: 0,
        max: 120,
        onChanged: (value) => editor.setAudienceRule(field.key, value.toInt()),
      );
    }
    if (field.options.isNotEmpty) {
      return EditorChoiceField(
        label: field.label,
        help: field.helpText,
        choices: field.options,
        value: '$current',
        onSelected: (value) => editor.setAudienceRule(field.key, value),
      );
    }
    return EditorTextField(
      label: field.label,
      help: field.helpText,
      initial: '$current',
      onChanged: (value) => editor.setAudienceRule(field.key, value),
    );
  }
}

/// نقش‌ها از رجیستری `/access/roles/` انتخاب می‌شوند — هرگز تایپ شناسه.
class _RoleTargetsField extends StatefulWidget {
  const _RoleTargetsField({required this.editor, required this.scope});

  final StoryEditorController editor;
  final StoryScope scope;

  @override
  State<_RoleTargetsField> createState() => _RoleTargetsFieldState();
}

class _RoleTargetsFieldState extends State<_RoleTargetsField> {
  late final Future<List<(String, String)>> _roles = _load();

  Future<List<(String, String)>> _load() async {
    final response = await RoleService().getRoles(
      centerId: widget.scope.centerId ?? -1,
      regionId: widget.scope.regionId ?? -1,
    );
    if (response['success'] != true) return const [];
    return [
      for (final role in (response['results'] as List).cast<RoleModel>())
        ('${role.id}', role.name),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<(String, String)>>(
      future: _roles,
      builder: (context, snapshot) {
        final options = snapshot.data ?? const <(String, String)>[];
        final selected = {for (final id in widget.editor.roleTargetIds) '$id'};
        return EditorMultiChoiceField(
          label: 'نقش‌های مجاز',
          help: snapshot.connectionState == ConnectionState.waiting
              ? 'در حال خواندن نقش‌ها…'
              : 'فقط کاربرانِ همین نقش‌ها استوری را می‌بینند.',
          options: options,
          emptyLabel: options.isEmpty ? 'نقشی در این قلمرو نیست.' : '—',
          selected: selected,
          onToggle: (value, on) {
            final next = <int>{
              for (final id in widget.editor.roleTargetIds) id,
            };
            final parsed = int.tryParse(value);
            if (parsed == null) return;
            if (on) {
              next.add(parsed);
            } else {
              next.remove(parsed);
            }
            widget.editor.setRoleTargetIds(next.toList()..sort());
          },
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
//  اسلاید
// ---------------------------------------------------------------------------

class StorySlidePanel extends StatelessWidget {
  const StorySlidePanel({
    super.key,
    required this.editor,
    this.onUpload,
    this.onSaveAsTemplate,
  });

  final StoryEditorController editor;

  /// `mediaType` + `target` را می‌گیرد و فایل انتخاب می‌کند (کار ویو است).
  final void Function(StorySlideDraft slide, String mediaType)? onUpload;
  final VoidCallback? onSaveAsTemplate;

  @override
  Widget build(BuildContext context) {
    final slide = editor.selectedSlide;
    if (slide == null) return const SizedBox.shrink();
    final meta = editor.meta;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EditorGroup(
          title: 'این اسلاید',
          trailing: slide.isNew
              ? const _Tiny(label: 'ذخیره‌نشده', color: AdminTokens.orange)
              : null,
          children: [
            EditorChoiceField(
              label: 'نوع اسلاید',
              choices: meta?.itemTypes ?? const [],
              value: slide.itemType,
              onSelected: (value) => editor.setSlideType(slide, value),
            ),
            EditorSliderField(
              label: 'نمایش (ثانیه)',
              value: slide.durationMs / 1000,
              min: 1,
              max: 120,
              divisions: 119,
              format: (value) => '${value.round()}s',
              onChangeStart: () => editor.pushHistory(burst: true),
              onChanged: (value) =>
                  editor.setSlideDuration(slide, (value * 1000).round()),
            ),
            EditorChoiceField(
              label: 'گذار',
              choices: meta?.transitions ?? const [],
              value: slide.transition,
              onSelected: (value) => editor.setSlideTransition(slide, value),
            ),
            EditorSwitchField(
              label: 'اسلاید فعال',
              value: slide.isActive,
              onChanged: (value) => editor.setSlideActive(slide, value),
            ),
          ],
        ),
        _SlideMediaGroup(editor: editor, slide: slide, onUpload: onUpload),
        _CtaGroup(editor: editor, slide: slide),
        if (onSaveAsTemplate != null && !slide.isNew)
          AdminButton(
            label: 'ذخیرهٔ این اسلاید به‌عنوان قالب',
            icon: Icons.bookmark_add_outlined,
            kind: AdminButtonKind.ghost,
            onPressed: onSaveAsTemplate,
          ),
      ],
    );
  }
}

class _Tiny extends StatelessWidget {
  const _Tiny({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: AdminText.ts(AdminText.caption, FontWeight.w700, color),
    );
  }
}

class _SlideMediaGroup extends StatelessWidget {
  const _SlideMediaGroup({
    required this.editor,
    required this.slide,
    this.onUpload,
  });

  final StoryEditorController editor;
  final StorySlideDraft slide;
  final void Function(StorySlideDraft slide, String mediaType)? onUpload;

  @override
  Widget build(BuildContext context) {
    final isVideo = slide.isVideo;
    final hasMedia = isVideo ? slide.videoUrl != null : slide.imageUrl != null;
    return EditorGroup(
      title: 'رسانهٔ اسلاید',
      children: [
        Row(
          children: [
            Expanded(
              child: AdminButton(
                label: isVideo ? 'انتخاب ویدیو' : 'انتخاب تصویر',
                icon: isVideo
                    ? Icons.movie_creation_outlined
                    : Icons.image_outlined,
                kind: AdminButtonKind.ghost,
                onPressed: onUpload == null
                    ? null
                    : () => onUpload!(slide, isVideo ? 'VIDEO' : 'IMAGE'),
              ),
            ),
          ],
        ),
        Text(
          hasMedia
              ? 'فایل روی سرور آماده است.'
              : slide.pendingUploads.isNotEmpty
              ? 'آپلود در انتظار تکمیل است؛ تا آن را نگه دارید.'
              : 'بی‌رسانه: فقط رنگ/تصویرِ پس‌زمینه و لایه‌ها دیده می‌شوند.',
          style: AdminText.ts(
            AdminText.caption,
            FontWeight.w500,
            hasMedia ? AdminTokens.green : AdminTokens.muted,
          ),
        ),
        if (slide.mediaMeta.isNotEmpty)
          Text(
            _metaLine(slide),
            style: AdminText.ts(
              AdminText.caption,
              FontWeight.w400,
              AdminTokens.muted,
            ),
          ),
      ],
    );
  }

  String _metaLine(StorySlideDraft slide) {
    final meta = slide.mediaMeta;
    final width = meta['width'];
    final height = meta['height'];
    final duration = meta['duration_ms'];
    return [
      if (width != null && height != null) '$width×$height',
      if (duration != null) '${(duration as num) / 1000}s',
    ].join(' · ');
  }
}

/// CTA اسلاید — مقصد از `meta.cta_targets` و `needs_id` از همان‌جا.
class _CtaGroup extends StatelessWidget {
  const _CtaGroup({required this.editor, required this.slide});

  final StoryEditorController editor;
  final StorySlideDraft slide;

  @override
  Widget build(BuildContext context) {
    final meta = editor.meta;
    final cta = slide.cta;
    final kinds = meta?.ctaTargets ?? const [];
    final current = kinds
        .where((row) => row.value == cta.targetType)
        .firstOrNull;

    void write({String? label, String? type, int? id, String? value}) {
      editor.setSlideCta(
        slide,
        StoryCtaDraft(
          label: label ?? cta.label,
          targetType: type ?? cta.targetType,
          targetId: id ?? cta.targetId,
          targetValue: value ?? cta.targetValue,
        ),
      );
    }

    return EditorGroup(
      title: 'دکمهٔ اقدام (CTA)',
      children: [
        EditorTextField(
          label: 'برچسب دکمه',
          initial: cta.label,
          maxLength: 60,
          onChanged: (value) => write(label: value),
        ),
        if (kinds.isNotEmpty)
          AdminDropdown<String>(
            value: cta.targetType.isEmpty ? null : cta.targetType,
            items: [for (final kind in kinds) (kind.value, kind.label)],
            onChanged: (value) {
              if (value != null) write(type: value, id: null, value: '');
            },
          ),
        if (current?.needsId ?? false)
          EditorNumberField(
            label: 'شناسهٔ مقصد',
            initial: cta.targetId ?? 0,
            min: 1,
            help: 'سرور وجود و دسترسی همین شناسه را هنگام انتشار بررسی می‌کند.',
            onChanged: (value) => write(id: value.toInt()),
          ),
        if (cta.targetType == 'EXTERNAL_URL' ||
            cta.targetType == 'INTERNAL_ROUTE')
          EditorTextField(
            label: cta.targetType == 'EXTERNAL_URL' ? 'پیوند' : 'مسیر داخلی',
            initial: cta.targetValue,
            ltr: true,
            maxLength: 500,
            onChanged: (value) => write(value: value),
          ),
        if (cta.targetTitle.isNotEmpty)
          _Tiny(
            label: 'مقصد فعلی: ${cta.targetTitle}',
            color: cta.targetAvailable ? AdminTokens.green : AdminTokens.red,
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
//  پس‌زمینه
// ---------------------------------------------------------------------------

class StoryBackgroundPanel extends StatelessWidget {
  const StoryBackgroundPanel({super.key, required this.editor, this.onUpload});

  final StoryEditorController editor;
  final VoidCallback? onUpload;

  @override
  Widget build(BuildContext context) {
    final slide = editor.selectedSlide;
    if (slide == null) return const SizedBox.shrink();
    final background = slide.view.background;
    return EditorGroup(
      title: 'پس‌زمینهٔ بوم',
      children: [
        EditorChoiceField(
          label: 'نوع',
          choices: const [
            StoryChoice(value: 'color', label: 'رنگ'),
            StoryChoice(value: 'image', label: 'تصویر'),
          ],
          value: background.type,
          onSelected: (value) => editor.setBackground({'type': value}),
        ),
        EditorColorField(
          label: 'رنگ',
          value: background.color,
          onChanged: (value) => editor.setBackground({'color': value}),
        ),
        EditorSliderField(
          label: 'شفافیت',
          value: background.opacity,
          min: 0,
          max: 1,
          divisions: 100,
          format: (value) => value.toStringAsFixed(2),
          onChanged: (value) => editor.setBackground({'opacity': value}),
        ),
        EditorSliderField(
          label: 'محو (بلور)',
          value: background.blur.toDouble(),
          min: 0,
          max: 80,
          divisions: 80,
          onChanged: (value) => editor.setBackground({'blur': value.round()}),
        ),
        if (onUpload != null)
          AdminButton(
            label: 'تصویر پس‌زمینه…',
            icon: Icons.wallpaper_outlined,
            kind: AdminButtonKind.ghost,
            onPressed: onUpload,
          ),
        if (background.assetId != null)
          _Tiny(label: 'فایل: ${background.assetId}', color: AdminTokens.muted),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
//  لایهٔ انتخابی
// ---------------------------------------------------------------------------

/// پنل لایه: قلم‌های مشترک + قلم‌های اختصاصیِ همان نوع.
class StoryLayerPanel extends StatelessWidget {
  const StoryLayerPanel({
    super.key,
    required this.editor,
    this.onReplaceSource,
    this.onDelete,
  });

  final StoryEditorController editor;

  /// «فایل تازه‌ای جای این لایه بگذار» — انتخاب فایل با همان آپلودگر ویو.
  final void Function(Map<String, dynamic> layer)? onReplaceSource;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final slide = editor.selectedSlide;
    final layer = editor.selectedLayer;
    if (slide == null || layer == null) {
      return EditorGroup(
        title: 'لایهٔ انتخابی',
        children: [
          Text(
            'برای ویرایش، یک لایه را روی بوم یا از فهرست لایه‌ها انتخاب کنید.',
            style: AdminText.ts(
              AdminText.field,
              FontWeight.w500,
              AdminTokens.muted,
            ),
          ),
        ],
      );
    }
    final view = StoryLayer(layer);
    final id = view.id;

    void set(String key, Object? value) => editor.updateLayer(
          id,
          {key: value},
          burst: value is String,
        );
    void setBurst(String key, Object? value) =>
        editor.updateLayer(id, {key: value}, burst: true);

    final meta = editor.meta;

    return EditorGroup(
      title:
          'لایه — ${meta == null ? view.type : meta.labelFor(meta.layerTypes, view.type)}',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: () => editor.nudgeZIndex(id, 1),
            icon: const Icon(
              Icons.arrow_upward_rounded,
              size: 18,
              color: AdminTokens.rowIcon,
            ),
            tooltip: 'یک لایه رو‌تر',
          ),
          IconButton(
            onPressed: () => editor.nudgeZIndex(id, -1),
            icon: const Icon(
              Icons.arrow_downward_rounded,
              size: 18,
              color: AdminTokens.rowIcon,
            ),
            tooltip: 'یک لایه پس‌تر',
          ),
          IconButton(
            onPressed: () => editor.setLayerVisible(id, !view.visible),
            icon: Icon(
              view.visible
                  ? Icons.visibility_rounded
                  : Icons.visibility_off_rounded,
              size: 18,
              color: AdminTokens.rowIcon,
            ),
            tooltip: view.visible ? 'پنهان' : 'نمایش',
          ),
          IconButton(
            onPressed: () => editor.setLayerLocked(id, !view.locked),
            icon: Icon(
              view.locked ? Icons.lock_rounded : Icons.lock_open_rounded,
              size: 18,
              color: view.locked ? AdminTokens.orange : AdminTokens.rowIcon,
            ),
            tooltip: view.locked ? 'باز کردن' : 'قفل',
          ),
          if (onDelete != null)
            IconButton(
              onPressed: onDelete,
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 18,
                color: AdminTokens.red,
              ),
              tooltip: 'حذف لایه',
            ),
        ],
      ),
      children: [
        _Geometry(editor: editor, id: id, view: view),
        ...switch (view.type) {
          StoryLayerType.text => _textFields(
            view,
            set,
            setBurst,
            editor.endBurst,
          ),
          StoryLayerType.image => _imageFields(
            view,
            set,
            setBurst,
            onReplaceSource,
            editor.endBurst,
          ),
          StoryLayerType.sticker => _stickerFields(view, set, onReplaceSource),
          StoryLayerType.emoji => _emojiFields(view, set),
          StoryLayerType.shape => _shapeFields(
            view,
            set,
            setBurst,
            editor.endBurst,
          ),
          StoryLayerType.cta => _ctaFields(view, set, editor),
          StoryLayerType.link => _linkFields(view, set),
          StoryLayerType.poll => _pollFields(view, set, editor, quiz: false),
          StoryLayerType.quiz => _pollFields(view, set, editor, quiz: true),
          StoryLayerType.mention => _mentionFields(view, set),
          StoryLayerType.location => _locationFields(view, set),
          StoryLayerType.countdown => _countdownFields(view, set),
          _ => [
            Text(
              'این نوع لایه در ویرایشگر پشتیبانی نمی‌شود.',
              style: AdminText.soft,
            ),
          ],
        },
      ],
    );
  }
}

class _Geometry extends StatelessWidget {
  const _Geometry({required this.editor, required this.id, required this.view});

  final StoryEditorController editor;
  final String id;
  final StoryLayer view;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EditorSliderField(
          label: 'اندازه',
          value: view.width.clamp(0.02, 1),
          min: 0.02,
          max: 1,
          format: (value) => '${(value * 100).round()}%',
          onChangeStart: () => editor.pushHistory(burst: true),
          onChangeEnd: editor.endBurst,
          onChanged: (value) =>
              editor.setLayerGeometry(id, width: value, burst: true),
        ),
        EditorSliderField(
          label: 'چرخش',
          value: view.rotation,
          min: -180,
          max: 180,
          format: (value) => '${value.round()}°',
          onChangeStart: () => editor.pushHistory(burst: true),
          onChangeEnd: editor.endBurst,
          onChanged: (value) =>
              editor.setLayerGeometry(id, rotation: value, burst: true),
        ),
        EditorSliderField(
          label: 'شفافیت',
          value: view.opacity,
          min: 0,
          max: 1,
          divisions: 100,
          format: (value) => value.toStringAsFixed(2),
          onChangeStart: () => editor.pushHistory(burst: true),
          onChangeEnd: editor.endBurst,
          onChanged: (value) =>
              editor.updateLayer(id, {'opacity': value}, burst: true),
        ),
      ],
    );
  }
}

// -- قلم‌های هر نوع ----------------------------------------------------------

List<Widget> _textFields(
  StoryLayer view,
  void Function(String, Object?) set,
  void Function(String, Object?) setBurst,
  VoidCallback onBurstEnd,
) => [
  EditorTextField(
    label: 'متن',
    initial: view.text,
    maxLines: 3,
    maxLength: 2000,
    onChanged: (value) => set('text', value),
  ),
  Row(
    children: [
      Expanded(
        child: EditorNumberField(
          label: 'اندازهٔ قلم',
          initial: view.fontSize,
          min: 6,
          max: 400,
          onChanged: (value) => set('font_size', value.toInt()),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: EditorChoiceField(
          label: 'ضخامت',
          choices: [
            for (final weight in kStoryFontWeights)
              StoryChoice(value: '$weight', label: '$weight'),
          ],
          value: '${view.fontWeight}',
          onSelected: (value) => set('font_weight', int.parse(value)),
        ),
      ),
    ],
  ),
  EditorTextField(
    label: 'خانوادهٔ قلم',
    initial: view.fontFamily,
    ltr: true,
    maxLength: 60,
    onChanged: (value) => set('font_family', value),
  ),
  Wrap(
    spacing: 8,
    children: [
      _Toggle(
        label: 'درشت',
        value: view.bold,
        onChanged: (v) => set('bold', v),
      ),
      _Toggle(
        label: 'کج',
        value: view.italic,
        onChanged: (v) => set('italic', v),
      ),
      _Toggle(
        label: 'زیرخط',
        value: view.underline,
        onChanged: (v) => set('underline', v),
      ),
      _Toggle(
        label: 'اندازهٔ خودکار',
        value: view.autoSize,
        onChanged: (v) => set('auto_size', v),
      ),
    ],
  ),
  EditorColorField(
    label: 'رنگ متن',
    value: view.color,
    onChanged: (value) => set('color', value),
  ),
  EditorColorField(
    label: 'رنگ زمینهٔ متن',
    value: view.backgroundColor ?? '#00000000',
    onChanged: (value) => set('background_color', value),
  ),
  EditorSliderField(
    label: 'شفافیت زمینه',
    value: view.backgroundOpacity,
    min: 0,
    max: 1,
    divisions: 100,
    onChangeEnd: onBurstEnd,
    onChanged: (value) => setBurst('background_opacity', value),
  ),
  Row(
    children: [
      Expanded(
        child: EditorChoiceField(
          label: 'تراز',
          choices: _choices(kStoryAlignLabels),
          value: view.align,
          onSelected: (value) => set('align', value),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: EditorChoiceField(
          label: 'جهت',
          choices: _choices(kStoryDirectionLabels),
          value: view.direction,
          onSelected: (value) => set('direction', value),
        ),
      ),
    ],
  ),
  EditorSliderField(
    label: 'فاصلهٔ خطوط',
    value: view.lineHeight,
    min: 0.5,
    max: 4,
    divisions: 35,
    format: (value) => value.toStringAsFixed(2),
    onChangeEnd: onBurstEnd,
    onChanged: (value) => setBurst('line_height', value),
  ),
  EditorSliderField(
    label: 'فاصلهٔ حروف',
    value: view.letterSpacing,
    min: -5,
    max: 20,
    onChangeEnd: onBurstEnd,
    onChanged: (value) => setBurst('letter_spacing', value),
  ),
  EditorColorField(
    label: 'رنگ خط دور',
    value: view.strokeColor ?? '#000000',
    onChanged: (value) => set('stroke_color', value),
  ),
  EditorNumberField(
    label: 'ضخامت خط دور',
    initial: view.strokeWidth,
    min: 0,
    max: 20,
    onChanged: (value) => set('stroke_width', value.toInt()),
  ),
  EditorNumberField(
    label: 'گِردی گوشه',
    initial: view.borderRadius,
    min: 0,
    max: 400,
    onChanged: (value) => set('border_radius', value.toInt()),
  ),
  _ShadowField(view: view, set: set),
];

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(
        label,
        style: AdminText.ts(
          AdminText.field,
          FontWeight.w500,
          value ? Colors.white : AdminTokens.ink,
        ),
      ),
      selected: value,
      showCheckmark: false,
      selectedColor: AdminTokens.blue,
      backgroundColor: Colors.white,
      side: const BorderSide(color: AdminTokens.border),
      onSelected: onChanged,
    );
  }
}

/// سایه: یا کاملِ ساختار مجاز نوشته می‌شود یا کلید حذف می‌گردد.
class _ShadowField extends StatelessWidget {
  const _ShadowField({required this.view, required this.set});

  final StoryLayer view;
  final void Function(String, Object?) set;

  @override
  Widget build(BuildContext context) {
    final shadow = view.shadow;
    final on = shadow.isNotEmpty;
    Map<String, Object?> next({
      String? color,
      int? offsetX,
      int? offsetY,
      int? blur,
      double? opacity,
    }) => {
      'color': color ?? '${shadow['color'] ?? '#000000'}',
      'offset_x': offsetX ?? (shadow['offset_x'] as num?)?.toInt() ?? 0,
      'offset_y': offsetY ?? (shadow['offset_y'] as num?)?.toInt() ?? 0,
      'blur': blur ?? (shadow['blur'] as num?)?.toInt() ?? 8,
      'opacity': opacity ?? (shadow['opacity'] as num?)?.toDouble() ?? 0.5,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EditorSwitchField(
          label: 'سایه',
          value: on,
          onChanged: (value) => set('shadow', value ? next() : null),
        ),
        if (on) ...[
          EditorColorField(
            label: 'رنگ سایه',
            value: '${shadow['color'] ?? '#000000'}',
            onChanged: (value) => set('shadow', next(color: value)),
          ),
          EditorNumberField(
            label: 'افق',
            initial: (shadow['offset_x'] as num?)?.toInt() ?? 0,
            min: -200,
            max: 200,
            onChanged: (value) => set('shadow', next(offsetX: value.toInt())),
          ),
          EditorNumberField(
            label: 'عمود',
            initial: (shadow['offset_y'] as num?)?.toInt() ?? 0,
            min: -200,
            max: 200,
            onChanged: (value) => set('shadow', next(offsetY: value.toInt())),
          ),
          EditorNumberField(
            label: 'محو',
            initial: (shadow['blur'] as num?)?.toInt() ?? 8,
            min: 0,
            max: 200,
            onChanged: (value) => set('shadow', next(blur: value.toInt())),
          ),
          EditorSliderField(
            label: 'شفافیت سایه',
            value: (shadow['opacity'] as num?)?.toDouble() ?? 0.5,
            min: 0,
            max: 1,
            divisions: 100,
            onChanged: (value) => set('shadow', next(opacity: value)),
          ),
        ],
      ],
    );
  }
}

List<Widget> _imageFields(
  StoryLayer view,
  void Function(String, Object?) set,
  void Function(String, Object?) setBurst,
  void Function(Map<String, dynamic> layer)? onReplaceSource,
  VoidCallback onBurstEnd,
) => [
  Row(
    children: [
      Expanded(
        child: AdminButton(
          label: 'تصویر تازه…',
          icon: Icons.swap_horiz_rounded,
          kind: AdminButtonKind.ghost,
          onPressed: onReplaceSource == null
              ? null
              : () => onReplaceSource(view.raw),
        ),
      ),
      if (view.assetId != null)
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: _Tiny(label: view.assetId!, color: AdminTokens.muted),
        ),
    ],
  ),
  EditorChoiceField(
    label: 'نحوهٔ جاگذاری',
    choices: _choices(kStoryFitLabels),
    value: view.fit,
    onSelected: (value) => set('fit', value),
  ),
  Wrap(
    spacing: 8,
    children: [
      _Toggle(
        label: 'آینهٔ افقی',
        value: view.flipX,
        onChanged: (v) => set('flip_x', v),
      ),
      _Toggle(
        label: 'آینهٔ عمودی',
        value: view.flipY,
        onChanged: (v) => set('flip_y', v),
      ),
    ],
  ),
  EditorSliderField(
    label: 'روشنایی',
    value: view.brightness,
    min: -1,
    max: 1,
    format: (v) => v.toStringAsFixed(2),
    onChangeEnd: onBurstEnd,
    onChanged: (v) => setBurst('brightness', v),
  ),
  EditorSliderField(
    label: 'کنتراست',
    value: view.contrast,
    min: -1,
    max: 1,
    format: (v) => v.toStringAsFixed(2),
    onChangeEnd: onBurstEnd,
    onChanged: (v) => setBurst('contrast', v),
  ),
  EditorSliderField(
    label: 'اشباع رنگ',
    value: view.saturate,
    min: -1,
    max: 1,
    format: (v) => v.toStringAsFixed(2),
    onChangeEnd: onBurstEnd,
    onChanged: (v) => setBurst('saturate', v),
  ),
  EditorChoiceField(
    label: 'ماسک',
    choices: [
      const StoryChoice(value: '', label: 'بی‌ماسک'),
      ..._choices(kStoryShapeLabels),
    ],
    value: view.maskShape ?? '',
    onSelected: (value) => set('mask_shape', value.isEmpty ? null : value),
  ),
  EditorNumberField(
    label: 'گِردی گوشه',
    initial: view.borderRadius,
    min: 0,
    max: 4000,
    onChanged: (v) => set('border_radius', v.toInt()),
  ),
];

List<Widget> _stickerFields(
  StoryLayer view,
  void Function(String, Object?) set,
  void Function(Map<String, dynamic> layer)? onReplaceSource,
) => [
  AdminButton(
    label: 'استیکر تازه…',
    icon: Icons.swap_horiz_rounded,
    kind: AdminButtonKind.ghost,
    onPressed: onReplaceSource == null ? null : () => onReplaceSource(view.raw),
  ),
  EditorTextField(
    label: 'برچسب',
    initial: view.label ?? '',
    maxLength: 120,
    onChanged: (v) => set('label', v),
  ),
  EditorSliderField(
    label: 'بزرگنمایی',
    value: view.scale,
    min: 0.05,
    max: 5,
    format: (v) => '${v.toStringAsFixed(2)}×',
    onChanged: (v) => set('scale', v),
  ),
  EditorNumberField(
    label: 'گِردی گوشه',
    initial: view.borderRadius,
    min: 0,
    max: 4000,
    onChanged: (v) => set('border_radius', v.toInt()),
  ),
];

List<Widget> _emojiFields(
  StoryLayer view,
  void Function(String, Object?) set,
) => [
  EditorTextField(
    label: 'ایموجی',
    initial: view.char,
    maxLength: 4,
    help: 'حداکثر ۱۶ نویسه در سند مجاز است.',
    onChanged: (value) => set('char', value),
  ),
];

List<Widget> _shapeFields(
  StoryLayer view,
  void Function(String, Object?) set,
  void Function(String, Object?) setBurst,
  VoidCallback onBurstEnd,
) => [
  EditorChoiceField(
    label: 'شکل',
    choices: _choices(kStoryShapeLabels),
    value: view.shape,
    onSelected: (value) => set('shape', value),
  ),
  EditorColorField(
    label: 'رنگ بدنه',
    value: view.fill ?? '#FFFFFF',
    onChanged: (value) => set('fill', value),
  ),
  EditorColorField(
    label: 'رنگ خط دور',
    value: view.strokeColor ?? '#000000',
    onChanged: (value) => set('stroke_color', value),
  ),
  EditorNumberField(
    label: 'ضخامت خط دور',
    initial: view.strokeWidth,
    min: 0,
    max: 50,
    onChanged: (v) => set('stroke_width', v.toInt()),
  ),
  EditorSliderField(
    label: 'گِردی گوشه',
    value: view.borderRadius.toDouble(),
    min: 0,
    max: 400,
    onChangeEnd: onBurstEnd,
    onChanged: (v) => setBurst('border_radius', v.round()),
  ),
];

List<Widget> _ctaFields(
  StoryLayer view,
  void Function(String, Object?) set,
  StoryEditorController editor,
) {
  final kinds = editor.meta?.ctaTargets ?? const [];
  final current = kinds
      .where((row) => row.value == view.targetType)
      .firstOrNull;
  final style = view.style;
  return [
    EditorTextField(
      label: 'برچسب',
      initial: view.label ?? '',
      maxLength: 60,
      onChanged: (v) => set('label', v),
    ),
    EditorChoiceField(
      label: 'مقصد',
      choices: [
        for (final kind in kinds)
          StoryChoice(value: kind.value, label: kind.label),
      ],
      value: view.targetType,
      onSelected: (value) {
        // عوض‌شدن نوع، مقصد قبلی را بی‌معنا می‌کند؛ پاک شود تا سرور رد نکند.
        editor.updateLayer(view.id, {
          'target_type': value,
          'target_id': null,
          'target_value': null,
          'url': null,
        });
      },
    ),
    if (current?.needsId ?? false)
      EditorNumberField(
        label: 'شناسهٔ مقصد',
        initial: view.targetId ?? 0,
        min: 1,
        onChanged: (v) => set('target_id', v.toInt()),
      ),
    if (view.targetType == 'EXTERNAL_URL' ||
        view.targetType == 'INTERNAL_ROUTE')
      EditorTextField(
        label: view.targetType == 'EXTERNAL_URL' ? 'پیوند' : 'مسیر داخلی',
        initial: view.targetValue,
        ltr: true,
        maxLength: 500,
        onChanged: (v) => set('target_value', v),
      ),
    EditorTextField(
      label: 'آیکون',
      initial: view.icon ?? '',
      ltr: true,
      maxLength: 60,
      onChanged: (v) => set('icon', v.isEmpty ? null : v),
    ),
    EditorSwitchField(
      label: 'فعال',
      value: view.enabled,
      onChanged: (v) => set('enabled', v),
    ),
    EditorColorField(
      label: 'رنگ متن دکمه',
      value: '${style['color'] ?? '#FFFFFF'}',
      onChanged: (value) => set('style', {...style, 'color': value}),
    ),
    EditorColorField(
      label: 'رنگ زمینهٔ دکمه',
      value: '${style['background_color'] ?? '#1769E0'}',
      onChanged: (value) => set('style', {...style, 'background_color': value}),
    ),
    EditorNumberField(
      label: 'گِردی دکمه',
      initial: (style['border_radius'] as num?)?.toInt() ?? 0,
      min: 0,
      max: 400,
      onChanged: (v) => set('style', {...style, 'border_radius': v.toInt()}),
    ),
  ];
}

/// لینک: ادیتور `url` می‌نویسد و سرور آن را به `target_value` ترجمه می‌کند.
List<Widget> _linkFields(StoryLayer view, void Function(String, Object?) set) =>
    [
      EditorTextField(
        label: 'برچسب',
        initial: view.label ?? '',
        maxLength: 60,
        onChanged: (v) => set('label', v),
      ),
      EditorTextField(
        label: 'پیوند',
        initial: view.targetValue,
        ltr: true,
        maxLength: 500,
        onChanged: (v) => set('url', v),
      ),
    ];

List<Widget> _pollFields(
  StoryLayer view,
  void Function(String, Object?) set,
  StoryEditorController editor, {
  required bool quiz,
}) {
  final slide = editor.selectedSlide;
  final layer = slide?.layer(view.id);
  final payload = quiz ? view.quiz : view.poll;
  final options = [for (final row in view.options) row.raw];
  final maxOptions = quiz ? 6 : 5;

  void write({
    String? question,
    List<Map<String, dynamic>>? opts,
    int? correct,
    bool? showResults,
    bool? multi,
  }) {
    if (layer == null) return;
    final body = <String, Object?>{
      'question': question ?? '${payload['question'] ?? ''}',
      'options': opts ?? options,
      'show_results': showResults ?? payload['show_results'] == true,
      if (quiz)
        'correct_index':
            correct ?? (payload['correct_index'] as num?)?.toInt() ?? 0
      else
        'multi': multi ?? payload['multi'] == true,
    };
    set(quiz ? 'quiz' : 'poll', body);
  }

  return [
    EditorOptionsField(
      question: view.question,
      options: options.isEmpty
          ? [
              {'label': ''},
              {'label': ''},
            ]
          : options,
      minOptions: 2,
      maxOptions: maxOptions,
      correctIndex: quiz ? view.correctIndex : null,
      onCorrect: quiz ? (index) => write(correct: index) : null,
      showResults: view.showResults,
      onShowResults: (value) => write(showResults: value),
      multi: quiz ? false : view.multiChoice,
      onMulti: quiz ? null : (value) => write(multi: value),
      onQuestion: (value) => write(question: value),
      onOptionLabel: (index, label) {
        final next = [
          for (final row in options) Map<String, dynamic>.from(row),
        ];
        if (index < next.length) next[index]['label'] = label;
        write(opts: next);
      },
      onAdd: () {
        final next = [
          for (final row in options) Map<String, dynamic>.from(row),
        ];
        if (next.length >= maxOptions) return;
        next.add({'label': ''});
        write(opts: next);
      },
      onRemove: (index) {
        final next = [for (final row in options) Map<String, dynamic>.from(row)]
          ..removeAt(index);
        if (next.length < 2) return;
        write(
          opts: next,
          correct: quiz
              ? (view.correctIndex >= next.length
                    ? next.length - 1
                    : view.correctIndex)
              : null,
        );
      },
    ),
  ];
}

List<Widget> _mentionFields(
  StoryLayer view,
  void Function(String, Object?) set,
) => [
  EditorChoiceField(
    label: 'نوع اشاره',
    choices: _choices(kStoryEntityLabels),
    value: view.entity,
    onSelected: (value) => set('entity_type', value),
  ),
  EditorNumberField(
    label: 'شناسهٔ موجود',
    initial: view.entityId ?? 0,
    min: 1,
    help: 'سرور وجود و دسترسی این شناسه را هنگام انتشار می‌سنجد.',
    onChanged: (value) => set('entity_id', value.toInt()),
  ),
  EditorTextField(
    label: 'برچسب',
    initial: view.label ?? '',
    maxLength: 120,
    onChanged: (v) => set('label', v),
  ),
];

List<Widget> _locationFields(
  StoryLayer view,
  void Function(String, Object?) set,
) => [
  EditorTextField(
    label: 'نام مکان',
    initial: view.label ?? '',
    maxLength: 120,
    onChanged: (v) => set('label', v),
  ),
  EditorNumberField(
    label: 'عرض جغرافیایی',
    initial: view.latitude,
    min: -180,
    max: 180,
    isDouble: true,
    onChanged: (v) => set('latitude', v),
  ),
  EditorNumberField(
    label: 'طول جغرافیایی',
    initial: view.longitude,
    min: -180,
    max: 180,
    isDouble: true,
    onChanged: (v) => set('longitude', v),
  ),
];

List<Widget> _countdownFields(
  StoryLayer view,
  void Function(String, Object?) set,
) => [
  EditorTextField(
    label: 'برچسب',
    initial: view.label ?? '',
    maxLength: 120,
    onChanged: (v) => set('label', v),
  ),
  Text(
    'پایان شمارش معکوس',
    style: AdminText.ts(AdminText.field, FontWeight.w600, AdminTokens.ink),
  ),
  Text(
    view.endsAt == null ? 'هنوز انتخاب نشده است.' : '${view.endsAt}',
    style: AdminText.ts(AdminText.caption, FontWeight.w500, AdminTokens.muted),
  ),
  // سند، تاریخ را رشتهٔ ISO می‌خواهد؛ همان چیزی که `_short_str` ۴۰ نویسه‌ای
  // می‌پذیرد (پس بی‌منطقهٔ محلی با آفست ارسال می‌شود).
  AdminButton(
    label: 'انتخاب تاریخ و ساعت',
    icon: Icons.schedule_rounded,
    kind: AdminButtonKind.ghost,
    onPressed: () => set('ends_at', ''),
  ),
];
