// lib/app/pages/story_admin/story_template_admin_dialogs.dart
//
// سه دیالوگ صفحهٔ «قالب‌های استوری»: ویرایش متاداده، ساخت قالب از یک اسلایدِ
// آماده، و پیش‌نمایش با همان موتور رندرِ Viewer.
//
// چرا ساختِ قالب از «بوم خالی» وجود ندارد: محتوای قالب (`editor_state`) تنها از
// یک اسلاید واقعی می‌آید (`templates/from-story/`); قالب بی‌محتوا در فهرست
// می‌ماند و ادیتور چیزی برای نشاندن ندارد. پس این‌جا یا یک اسلاید انتخاب
// می‌شود، یا فقط متادادهٔ یک قالب موجود ویرایش می‌شود.
//
// هیچ کلیدی دست‌ساز فرستاده نمی‌شود: دسته‌ها از `meta/templateCategories`،
// نوع اسلاید از `meta/itemTypes` و قلمرو از `meta/scopes` (واژگان سرور).

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/story/widgets/story_engine/story_canvas.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_fields.dart';

// ---------------------------------------------------------------------------
//  ویرایش متاداده + تصویرها
// ---------------------------------------------------------------------------

/// بازگشت `true` یعنی سرور ذخیره کرد و فهرست باید تازه شود.
Future<bool?> showTemplateFormDialog(
  BuildContext context, {
  required StoryApiService api,
  required StoryScope scope,
  required StoryMeta meta,
  required StoryTemplate template,
}) {
  final formKey = GlobalKey<_TemplateFormState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'ویرایش قالب',
    subtitle:
        'متاداده و تصویرها؛ محتوای قالب از اسلاید جای دیگری ساخته می‌شود.',
    icon: Icons.dashboard_customize_outlined,
    width: 780,
    height: 760,
    body: _TemplateForm(
      key: formKey,
      busy: busy,
      api: api,
      scope: scope,
      meta: meta,
      template: template,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ذخیره',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _TemplateForm extends StatefulWidget {
  const _TemplateForm({
    super.key,
    required this.busy,
    required this.api,
    required this.scope,
    required this.meta,
    required this.template,
  });

  final ValueNotifier<bool> busy;
  final StoryApiService api;
  final StoryScope scope;
  final StoryMeta meta;
  final StoryTemplate template;

  @override
  State<_TemplateForm> createState() => _TemplateFormState();
}

class _TemplateFormState extends State<_TemplateForm> {
  late String _title = widget.template.title;
  late String _description = widget.template.description;
  late String _category = widget.template.category;
  late bool _isActive = widget.template.isActive;
  late bool _isFeatured = widget.template.isFeatured;
  late num _sortOrder = widget.template.sortOrder;
  late StoryTemplate _current = widget.template;

  Future<void> submit() async {
    if (widget.busy.value) return;
    if (_title.trim().isEmpty) {
      ToastService().showError(context, 'عنوان قالب لازم است.');
      return;
    }
    widget.busy.value = true;
    try {
      await widget.api.updateTemplate(widget.template.id, {
        'title': _title.trim(),
        'description': _description.trim(),
        'category': _category,
        'is_active': _isActive,
        'is_featured': _isFeatured,
        'sort_order': _sortOrder,
      }, widget.scope);
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(true);
    } on Object catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
    } finally {
      widget.busy.value = false;
    }
  }

  Future<void> _upload(String field) async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() => widget.busy.value = true);
    try {
      final updated = await widget.api.uploadTemplateImage(
        widget.template.id,
        field: field,
        bytes: bytes,
        filename: picked.name,
        scope: widget.scope,
      );
      if (!mounted) return;
      setState(() => _current = updated);
    } on Object catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
    } finally {
      if (mounted) setState(() => widget.busy.value = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(4),
      children: [
        EditorGroup(
          title: 'شناسهٔ قالب',
          children: [
            EditorTextField(
              label: 'عنوان',
              initial: _title,
              maxLength: 191,
              onChanged: (v) => _title = v,
            ),
            EditorTextField(
              label: 'توضیح',
              initial: _description,
              maxLines: 3,
              onChanged: (v) => _description = v,
            ),
            EditorChoiceField(
              label: 'دستهٔ قالب',
              choices: widget.meta.templateCategories,
              value: _category,
              onSelected: (v) => setState(() => _category = v),
            ),
            EditorNumberField(
              label: 'ترتیب نمایش',
              initial: _sortOrder,
              min: 0,
              max: 9999,
              help: 'عدد کوچک‌تر زودتر در انتخاب‌گر قالب دیده می‌شود.',
              onChanged: (v) => _sortOrder = v,
            ),
          ],
        ),
        const SizedBox(height: 12),
        EditorGroup(
          title: 'نمایش در فهرست',
          children: [
            EditorSwitchField(
              label: 'فعال',
              value: _isActive,
              onChanged: (v) => setState(() => _isActive = v),
            ),
            EditorSwitchField(
              label: 'ویژه',
              value: _isFeatured,
              onChanged: (v) => setState(() => _isFeatured = v),
            ),
          ],
        ),
        const SizedBox(height: 12),
        EditorGroup(
          title: 'تصویرها',
          children: [
            _TemplateImageField(
              label: 'تصویر پیش‌نمایش',
              url: _current.previewUrl,
              busy: widget.busy,
              onPick: () => _upload('preview_image'),
            ),
            _TemplateImageField(
              label: 'تصویر پس‌زمینه',
              url: _current.backgroundUrl,
              busy: widget.busy,
              onPick: () => _upload('background_image'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        EditorGroup(
          title: 'قلمرو و مصرف',
          children: [
            _fact(
              'قلمرو',
              widget.meta.labelFor(widget.meta.scopes, _current.scope),
            ),
            _fact(
              'مرکز / موسسه',
              '${CommerceFormat.qty(_current.centerId)} / ${CommerceFormat.qty(_current.regionId)}',
            ),
            _fact(
              'استوری‌های ساخته‌شده',
              CommerceFormat.qty(_current.storyCount),
            ),
            _fact(
              'لایه‌های سند',
              CommerceFormat.qty(_current.doc.layers.length),
            ),
          ],
        ),
      ],
    );
  }

  Widget _fact(String label, String value) =>
      KitDetailRow(label: label, value: KitValueText(value), last: true);
}

/// سطر تصویر: تصویرک + دکمهٔ انتخاب که بی‌واسطه به سرور آپلود می‌کند.
class _TemplateImageField extends StatelessWidget {
  const _TemplateImageField({
    required this.label,
    required this.url,
    required this.busy,
    required this.onPick,
  });

  final String label;
  final String? url;
  final ValueNotifier<bool> busy;
  final Future<void> Function() onPick;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: busy,
      builder: (context, isBusy, _) => Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 42,
              height: 74,
              child: (url == null || isBusy)
                  ? const ColoredBox(color: Color(0xFF0B0F1A))
                  : CachedNetImage(
                      url!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          const ColoredBox(color: Color(0xFF0B0F1A)),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label, style: AdminText.header),
          ),
          AdminButton(
            label: isBusy ? 'در حال آپلود…' : 'انتخاب تصویر',
            icon: Icons.upload_outlined,
            kind: AdminButtonKind.ghost,
            onPressed: isBusy ? null : onPick,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
//  ساخت قالب از یک اسلاید
// ---------------------------------------------------------------------------

Future<bool?> showTemplateFromSlideDialog(
  BuildContext context, {
  required StoryApiService api,
  required StoryScope scope,
  required StoryMeta meta,
}) {
  final formKey = GlobalKey<_FromSlideState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'قالب از اسلاید',
    subtitle: 'یک اسلایدِ آمادهٔ استوری‌های شما کتابخانهٔ قالب را بزرگ می‌کند.',
    icon: Icons.playlist_add_outlined,
    width: 760,
    height: 700,
    body: _FromSlide(
      key: formKey,
      busy: busy,
      api: api,
      scope: scope,
      meta: meta,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ساخت قالب',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _FromSlide extends StatefulWidget {
  const _FromSlide({
    super.key,
    required this.busy,
    required this.api,
    required this.scope,
    required this.meta,
  });

  final ValueNotifier<bool> busy;
  final StoryApiService api;
  final StoryScope scope;
  final StoryMeta meta;

  @override
  State<_FromSlide> createState() => _FromSlideState();
}

class _FromSlideState extends State<_FromSlide> {
  List<StoryAdminRow> _stories = const [];
  List<StoryItemAdmin> _items = const [];
  int? _storyId;
  int? _itemId;
  String _title = '';
  String _description = '';
  String _category = '';
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _loadStories();
  }

  Future<void> _loadStories() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final page = await widget.api.listStories(
        widget.scope,
        filter: const StoryListFilter(pageSize: 50),
      );
      if (!mounted) return;
      setState(() {
        _stories = page.results;
        if (_category.isEmpty && widget.meta.templateCategories.isNotEmpty) {
          _category = widget.meta.templateCategories.first.value;
        }
        _loading = false;
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e is CommerceApiException
            ? e.message
            : 'استوری‌ها خوانده نشدند.';
      });
    }
  }

  Future<void> _pickStory(int? storyId) async {
    setState(() {
      _storyId = storyId;
      _itemId = null;
      _items = const [];
    });
    if (storyId == null) return;
    try {
      final items = await widget.api.listItems(storyId, widget.scope);
      if (!mounted || _storyId != storyId) return;
      setState(() {
        _items = items.where((item) => item.isActive).toList(growable: false);
        if (_title.isEmpty) {
          for (final row in _stories) {
            if (row.id == storyId) {
              _title = row.title;
              _description = row.description;
              break;
            }
          }
        }
      });
    } on Object catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
    }
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    final itemId = _itemId;
    if (itemId == null) {
      ToastService().showError(
        context,
        'اول استوری و بعد اسلاید را انتخاب کنید.',
      );
      return;
    }
    if (_title.trim().isEmpty) {
      ToastService().showError(context, 'عنوان قالب لازم است.');
      return;
    }
    widget.busy.value = true;
    try {
      await widget.api.templateFromStory(
        itemId,
        title: _title.trim(),
        description: _description.trim(),
        category: _category,
        scope: widget.scope,
      );
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(true);
    } on Object catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
    } finally {
      widget.busy.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final meta = widget.meta;
    return CommerceFeedbackBody(
      loading: _loading,
      error: _error,
      onRetry: _loadStories,
      child: ListView(
        padding: const EdgeInsets.all(4),
        children: [
          EditorGroup(
            title: 'منبع محتوا',
            children: [
              EditorChoiceField(
                label: 'استوری',
                choices: [
                  for (final row in _stories)
                    StoryChoice(value: '${row.id}', label: row.title),
                ],
                value: '${_storyId ?? ''}',
                onSelected: (v) => _pickStory(int.tryParse(v)),
              ),
              EditorChoiceField(
                label: 'اسلاید',
                choices: [
                  for (var i = 0; i < _items.length; i++)
                    StoryChoice(
                      value: '${_items[i].id}',
                      label:
                          'اسلاید ${CommerceFormat.qty(i + 1)} · '
                          '${meta.labelFor(meta.itemTypes, _items[i].itemType)}',
                    ),
                ],
                value: '${_itemId ?? ''}',
                onSelected: (v) => setState(() => _itemId = int.tryParse(v)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          EditorGroup(
            title: 'اطلاعات قالب',
            children: [
              EditorTextField(
                label: 'عنوان',
                initial: _title,
                maxLength: 191,
                onChanged: (v) => _title = v,
              ),
              EditorTextField(
                label: 'توضیح',
                initial: _description,
                maxLines: 3,
                onChanged: (v) => _description = v,
              ),
              EditorChoiceField(
                label: 'دستهٔ قالب',
                choices: meta.templateCategories,
                value: _category,
                onSelected: (v) => setState(() => _category = v),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
//  پیش‌نمایش
// ---------------------------------------------------------------------------

/// پیش‌نمایش با `StoryCanvas` — همان بومِ Viewer، تا هیچ رندر دوم ساخته نشود.
Future<void> showTemplatePreviewDialog(
  BuildContext context, {
  required StoryTemplate template,
  required StoryMeta meta,
}) {
  final aspect = template.doc.aspect;
  return showAdminDialog<void>(
    context,
    title: 'پیش‌نمایش «${template.title}»',
    subtitle: 'بدون رسانهٔ اسلاید؛ آنچه می‌بینید چیدمانِ لایه‌هاست.',
    icon: Icons.slideshow_outlined,
    width: 820,
    height: 720,
    body: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(4),
          child: SizedBox(
            width: 230,
            height: 230 / (aspect <= 0 ? 9 / 16 : aspect),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AdminTokens.radius),
              child: StoryCanvas(doc: template.doc),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(4),
            children: [
              KitSectionCard(
                icon: Icons.info_outline_rounded,
                title: ' مشخصات',
                child: Column(
                  children: [
                    _row('دسته', template.categoryLabel),
                    _row('قلمرو', meta.labelFor(meta.scopes, template.scope)),
                    _row(
                      'لایه‌ها',
                      CommerceFormat.qty(template.doc.layers.length),
                    ),
                    _row(
                      'استوری‌های ساخته‌شده',
                      CommerceFormat.qty(template.storyCount),
                    ),
                    _row('ترتیب', CommerceFormat.qty(template.sortOrder)),
                    _row('فعال', template.isActive ? 'بله' : 'خیر'),
                    _row('ویژه', template.isFeatured ? 'بله' : 'خیر'),
                    _row(
                      'به‌روزرسانی',
                      CommerceFormat.dateTime(template.updatedAt),
                      last: true,
                    ),
                  ],
                ),
              ),
              if (template.description.isNotEmpty) ...[
                const SizedBox(height: 12),
                KitSectionCard(
                  icon: Icons.notes_outlined,
                  title: 'توضیح',
                  child: Text(template.description, style: AdminText.body),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

Widget _row(String label, String value, {bool last = false}) =>
    KitDetailRow(label: label, value: KitValueText(value), last: last);
