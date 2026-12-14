// lib/app/pages/story_simple_editor/simple_story_link_sheet.dart
//
// شیتِ «🔗 لینک» در ادیتور ساده — فقط دو چیز می‌گیرد: یک عنوان و یک نشانی
// اینترنتی. هیچ گزینهٔ دیگری لازم نیست.
//
// این لینک به‌جای یک لایهٔ روی بوم، CTA خودِ اسلاید را می‌سازد؛ همان‌جایی که
// موتور نمایش در پایینِ استوری یک دکمه با همین عنوان نشان می‌دهد (`StoryCtaButton`
// در viewer از `cta.label` می‌خواند).
//
// هر اسلاید **یکی** بیشتر لینک ندارد (CTA روی خودِ `StoryItem` است)، پس این شیت
// همان یکی را می‌خواند و جایگزین می‌کند — و نوشتن تنها با دکمهٔ «افزودن» روی
// اسلاید می‌نشیند، نه با هر ضربهٔ کلید.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_controller.dart';
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_fields.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_kit.dart';

/// مقدارهای در حالِ نوشتنِ شیت — تا «افزودن» زده نشده، چیزی روی اسلاید
/// نمی‌نشیند (و ذخیرهٔ خودکار هم بی‌نشانیِ ناقص راه نمی‌افتد).
class _LinkDraft {
  _LinkDraft({required this.label, required this.url});

  String label;
  String url;
}

Future<void> openSimpleLinkSheet(
  BuildContext context,
  StoryEditorController editor,
) async {
  if (!editor.canMutateCurrent) {
    ToastService().showInfo(
      context,
      editor.lockSavedSlides && editor.selectedSlide?.id != null
          ? 'اسلاید ذخیره‌شده فقط حذف می‌شود.'
          : editor.readOnlyReason,
    );
    return;
  }
  final slide = editor.selectedSlide;
  if (slide == null) {
    ToastService().showInfo(context, 'اول یک اسلاید اضافه کن.');
    return;
  }
  final hasLink =
      slide.cta.targetType == 'EXTERNAL_URL' &&
      slide.cta.targetValue.trim().isNotEmpty;
  final draft = _LinkDraft(
    label: slide.cta.label,
    url: hasLink ? slide.cta.targetValue : '',
  );
  final navigator = Navigator.of(context, rootNavigator: true);
  await showSimpleStorySheet<void>(
    context: context,
    title: 'لینک',
    subtitle: 'یک عنوان و یک نشانی اینترنتی؛ هر اسلاید فقط یک لینک دارد.',
    icon: Icons.link_rounded,
    width: 560,
    height: 420,
    body: _LinkBody(draft: draft),
    actions: [
      KitSecondaryButton(label: 'بستن', onPressed: navigator.pop),
      if (hasLink)
        KitSecondaryButton(
          label: 'حذف لینک',
          onPressed: () {
            editor.setSlideCta(slide, const StoryCtaDraft());
            navigator.pop();
          },
        ),
      KitPrimaryButton(
        label: 'افزودن',
        onPressed: () {
          final label = draft.label.trim();
          final url = draft.url.trim();
          if (label.isEmpty) {
            ToastService().showInfo(context, 'عنوان دکمه را بنویس.');
            return;
          }
          if (!_isHttpUrl(url)) {
            ToastService().showInfo(
              context,
              'نشانی باید با https:// یا http:// شروع شود.',
            );
            return;
          }
          editor.setSlideCta(
            slide,
            StoryCtaDraft(
              label: label,
              targetType: 'EXTERNAL_URL',
              targetValue: url,
            ),
          );
          navigator.pop();
        },
      ),
    ],
  );
}

bool _isHttpUrl(String value) =>
    RegExp(r'^https?://[^ ]+\.[^ ]+', caseSensitive: false).hasMatch(value);

class _LinkBody extends StatelessWidget {
  const _LinkBody({required this.draft});

  final _LinkDraft draft;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AdminTokens.gap),
      children: [
        EditorTextField(
          key: const ValueKey('link-title'),
          label: 'عنوان دکمه',
          initial: draft.label,
          maxLength: 60,
          help: 'همین عنوان روی دکمهٔ زیرِ استوری نمایش داده می‌شود.',
          onChanged: (value) => draft.label = value,
        ),
        const SizedBox(height: AdminTokens.gap),
        EditorTextField(
          key: const ValueKey('link-url'),
          label: 'نشانی اینترنتی',
          initial: draft.url,
          ltr: true,
          maxLength: 500,
          help: 'با https:// یا http:// شروع شود.',
          onChanged: (value) => draft.url = value,
        ),
      ],
    );
  }
}
