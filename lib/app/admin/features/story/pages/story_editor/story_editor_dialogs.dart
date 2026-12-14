// lib/app/pages/story_editor/story_editor_dialogs.dart
//
// دیالوگ‌های ادیتور روی پوستهٔ مشترک دیالوگ‌های ادمین (`showAdminDialog`):
// انتخاب نوع لایه، هدفِ منشن، انتخاب قالب، دلایل توقف انتشار و
// «ذخیرهٔ اسلاید به‌عنوان قالب». هیچ‌کدام هدر/فوتر اختصاصی نمی‌سازد و هیچ‌کدام
// مستقیم به سرویس دست نمی‌برد جز همان یک فراخوانیِ خواندنیِ قالب‌ها.
//
// قانون «انتخاب، نه تایپ»: نوع لایه از `meta/layer_types`، دستهٔ قالب از
// `meta/template_categories` و نوع موجودیتِ منشن از رجیستری بستهٔ سرور انتخاب
// می‌شود؛ هیچ واژهٔ آزاد‌ای به‌جای شناسهٔ رکورد وارد نمی‌شود.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/story/pages/story_editor/story_editor_chrome.dart';
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_controller.dart';
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_fields.dart';
import 'package:smart_admin_app/app/admin/features/story/pages/story_editor/story_editor_panels.dart';

// ---------------------------------------------------------------------------
//  انتخاب نوع لایه
// ---------------------------------------------------------------------------

/// نوع لایهٔ انتخابی را برمی‌گرداند؛ `null` یعنی انصراف.
///
/// انواع نیازمندِ منبع (`kStoryLayerNeedsSource`) هم همین‌جا انتخاب می‌شوند:
/// مسئولِ مسیرِ منبع (آپلود فایل یا دیالوگ منشن) ویو است، نه این دیالوگ.
Future<String?> pickStoryLayerType(
  BuildContext context,
  StoryMeta? meta,
) async {
  final choices = meta?.layerTypes ?? const <StoryChoice>[];
  if (choices.isEmpty) return null;
  return showAdminDialog<String>(
    context,
    title: 'افزودن لایه',
    subtitle: 'نوع لایه را از فهرست سرور انتخاب کنید.',
    icon: Icons.layers_outlined,
    width: 620,
    height: 520,
    body: GridView.count(
      padding: const EdgeInsets.all(14),
      crossAxisCount: DialogKit.isDesktopShell(context) ? 3 : 2,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.25,
      children: [
        for (final choice in choices)
          _LayerTypeTile(
            choice: choice,
            needsSource: kStoryLayerNeedsSource.contains(choice.value),
            onTap: () =>
                Navigator.of(context, rootNavigator: true).pop(choice.value),
          ),
      ],
    ),
  );
}

class _LayerTypeTile extends StatelessWidget {
  const _LayerTypeTile({
    required this.choice,
    required this.needsSource,
    required this.onTap,
  });

  final StoryChoice choice;
  final bool needsSource;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AdminTokens.card,
          border: Border.all(color: AdminTokens.border),
          borderRadius: BorderRadius.circular(AdminTokens.radius),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              storyLayerIcon(choice.value),
              size: 22,
              color: AdminTokens.blue,
            ),
            const SizedBox(height: 8),
            Text(
              choice.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AdminText.ts(
                AdminText.field,
                FontWeight.w700,
                AdminTokens.ink,
              ),
            ),
            if (needsSource)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'نیازمند منبع',
                  style: AdminText.ts(
                    AdminText.caption,
                    FontWeight.w500,
                    AdminTokens.orange,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
//  هدفِ لایهٔ منشن
// ---------------------------------------------------------------------------

/// فیلدهای آمادهٔ لایهٔ MENTION را برمی‌گرداند (کلیدهای `entity_type`،
/// `entity_id` و `label`)؛ `null` یعنی انصراف.
Future<Map<String, Object?>?> pickStoryMentionTarget(BuildContext context) {
  final state = GlobalKey<_MentionBodyState>();
  return showAdminDialog<Map<String, Object?>>(
    context,
    title: 'افزودن لایهٔ اشاره',
    subtitle: 'موجودیت را انتخاب کنید؛ سرور وجودش را هنگام انتشار می‌سنجد.',
    icon: Icons.alternate_email_rounded,
    width: 520,
    height: 460,
    body: _MentionBody(key: state),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      const SizedBox(width: 10),
      KitPrimaryButton(
        label: 'افزودن لایه',
        onPressed: () {
          final fields = state.currentState?.fields;
          if (fields != null) {
            Navigator.of(context, rootNavigator: true).pop(fields);
          }
        },
      ),
    ],
  );
}

class _MentionBody extends StatefulWidget {
  const _MentionBody({super.key});

  @override
  State<_MentionBody> createState() => _MentionBodyState();
}

class _MentionBodyState extends State<_MentionBody> {
  final List<StoryChoice> _kinds = [
    for (final entry in kStoryEntityLabels.entries)
      StoryChoice(value: entry.key, label: entry.value),
  ];

  String _entityType = '';
  int? _entityId;
  String _label = '';

  /// فقط وقتی کامل است که سرور هم آن را بپذیرد: نوع + شناسهٔ مثبت.
  Map<String, Object?>? get fields => (_entityType.isEmpty || _entityId == null)
      ? null
      : {
          'entity_type': _entityType,
          'entity_id': _entityId,
          if (_label.trim().isNotEmpty) 'label': _label.trim(),
        };

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        EditorChoiceField(
          label: 'نوع موجودیت',
          choices: _kinds,
          value: _entityType,
          onSelected: (value) => setState(() => _entityType = value),
        ),
        const SizedBox(height: AdminTokens.gap),
        EditorNumberField(
          label: 'شناسهٔ موجودیت',
          initial: 0,
          min: 1,
          help: 'شناسهٔ همان رکورد در ماژول خودش.',
          onChanged: (value) => setState(() => _entityId = value.toInt()),
        ),
        const SizedBox(height: AdminTokens.gap),
        EditorTextField(
          label: 'متن روی لایه',
          initial: '',
          maxLength: 120,
          onChanged: (value) => _label = value,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
//  انتخاب قالب
// ---------------------------------------------------------------------------

/// قالب انتخاب‌شده را برمی‌گرداند؛ `null` یعنی انصراف.
Future<StoryTemplate?> pickStoryTemplate(
  BuildContext context, {
  required StoryScope scope,
  StoryApiService? api,
}) async {
  return showAdminDialog<StoryTemplate>(
    context,
    title: 'انتخاب قالب',
    subtitle: 'قالب را سرور روی استوری می‌نشاند؛ ادیتور چیزی نمی‌سازد.',
    icon: Icons.dashboard_customize_outlined,
    width: 860,
    height: 640,
    body: _TemplateBody(scope: scope, api: api ?? StoryApiService()),
  );
}

class _TemplateBody extends StatefulWidget {
  const _TemplateBody({required this.scope, required this.api});

  final StoryScope scope;
  final StoryApiService api;

  @override
  State<_TemplateBody> createState() => _TemplateBodyState();
}

class _TemplateBodyState extends State<_TemplateBody> {
  List<StoryTemplate> _templates = const [];
  List<StoryChoice> _categories = const [];
  String? _category;
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final meta = await widget.api.meta(widget.scope);
      final templates = await widget.api.listTemplates(
        widget.scope,
        category: _category,
      );
      if (!mounted) return;
      setState(() {
        _categories = meta.templateCategories;
        _templates = templates;
        _loading = false;
      });
    } on CommerceApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'قالب‌ها از سرور خوانده نشدند.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_categories.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
            child: Row(
              children: [
                Expanded(
                  child: EditorChoiceField(
                    label: 'دستهٔ قالب',
                    choices: [
                      const StoryChoice(value: '', label: 'همهٔ دسته‌ها'),
                      ..._categories,
                    ],
                    value: _category ?? '',
                    onSelected: (value) {
                      setState(() => _category = value.isEmpty ? null : value);
                      _load();
                    },
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: CommerceFeedbackBody(
            loading: _loading,
            error: _error,
            isEmpty: _templates.isEmpty,
            emptyText: 'قالبی در این دسته وجود ندارد.',
            onRetry: _load,
            child: ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: _templates.length,
              itemBuilder: (context, index) => _TemplateTile(
                template: _templates[index],
                onTap: () => Navigator.of(
                  context,
                  rootNavigator: true,
                ).pop(_templates[index]),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TemplateTile extends StatelessWidget {
  const _TemplateTile({required this.template, required this.onTap});

  final StoryTemplate template;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AdminTokens.card,
            border: Border.all(color: AdminTokens.border),
            borderRadius: BorderRadius.circular(AdminTokens.radius),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 54,
                  height: 96,
                  child: template.previewUrl == null
                      ? const ColoredBox(color: Color(0xFF0B0F1A))
                      : CachedNetImage(
                          template.previewUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              const ColoredBox(color: Color(0xFF0B0F1A)),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      template.title,
                      style: AdminText.ts(
                        AdminText.button,
                        FontWeight.w700,
                        AdminTokens.ink,
                      ),
                    ),
                    if (template.description.isNotEmpty)
                      Text(
                        template.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AdminText.soft,
                      ),
                    Text(
                      '${template.categoryLabel} · '
                      '${template.doc.layers.length} لایه',
                      style: AdminText.ts(
                        AdminText.caption,
                        FontWeight.w500,
                        AdminTokens.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_back_rounded,
                size: 16,
                color: AdminTokens.rowIcon,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
//  دلایل توقف انتشار
// ---------------------------------------------------------------------------

/// فهرست blockerهای سرور را نشان می‌دهد (هیچ‌کدام در کلاینت ساخته نشده‌اند).
Future<void> showStoryPublishBlockers(
  BuildContext context,
  List<String> blockers,
) {
  return showAdminDialog<void>(
    context,
    title: 'انتشار ممکن نیست',
    subtitle: 'سرور این موارد را ناقص می‌داند.',
    icon: Icons.error_outline_rounded,
    width: 560,
    height: 460,
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final blocker in blockers)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(Icons.circle, size: 7, color: AdminTokens.red),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    blocker,
                    style: AdminText.ts(
                      AdminText.field,
                      FontWeight.w500,
                      AdminTokens.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
    actions: [
      KitSecondaryButton(
        label: 'باشه',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

// ---------------------------------------------------------------------------
//  ذخیرهٔ اسلاید به‌عنوان قالب
// ---------------------------------------------------------------------------

/// ورودیِ «ذخیره به‌عنوان قالب»؛ `null` یعنی انصراف.
Future<({String title, String category})?> promptSlideTemplateTitle(
  BuildContext context,
  StoryMeta? meta,
) {
  final state = GlobalKey<_TemplateTitleBodyState>();
  final categories = meta?.templateCategories ?? const <StoryChoice>[];
  return showAdminDialog<({String title, String category})>(
    context,
    title: 'ذخیرهٔ اسلاید به‌عنوان قالب',
    subtitle: 'قالب در کتابخانهٔ همین قلمرو ساخته می‌شود.',
    icon: Icons.bookmark_add_outlined,
    width: 520,
    height: 420,
    body: _TemplateTitleBody(key: state, categories: categories),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      const SizedBox(width: 10),
      KitPrimaryButton(
        label: 'ساخت قالب',
        onPressed: () {
          final value = state.currentState?.value;
          if (value != null) {
            Navigator.of(context, rootNavigator: true).pop(value);
          }
        },
      ),
    ],
  );
}

class _TemplateTitleBody extends StatefulWidget {
  const _TemplateTitleBody({super.key, required this.categories});

  final List<StoryChoice> categories;

  @override
  State<_TemplateTitleBody> createState() => _TemplateTitleBodyState();
}

class _TemplateTitleBodyState extends State<_TemplateTitleBody> {
  String _title = '';
  String _category = '';

  ({String title, String category})? get value => _title.trim().isEmpty
      ? null
      : (
          title: _title.trim(),
          category: _category.isEmpty && widget.categories.isNotEmpty
              ? widget.categories.first.value
              : _category,
        );

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        EditorTextField(
          label: 'عنوان قالب',
          initial: '',
          maxLength: 150,
          onChanged: (value) => _title = value,
        ),
        if (widget.categories.isNotEmpty) ...[
          const SizedBox(height: AdminTokens.gap),
          EditorChoiceField(
            label: 'دستهٔ قالب',
            choices: widget.categories,
            value: _category.isEmpty
                ? widget.categories.first.value
                : _category,
            onSelected: (value) => setState(() => _category = value),
          ),
        ],
      ],
    );
  }
}
