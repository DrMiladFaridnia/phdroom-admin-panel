// lib/app/pages/story_simple_editor/simple_story_kit.dart
//
// قطعه‌های مشترک «ادیتور سادهٔ استوری». این فایل هیچ کنترل پایهٔ تازه‌ای
// نمی‌سازد: دیالوگ‌ها همان `showAdminDialog` اند (روی موبایل خودبه‌خود به
// شیت پایین می‌نشیند)، فیلدها همان `Editor*Field` های ادیتور پیشرفته‌اند و
// رنگ‌ها از `AdminTokens` می‌آیند. تنها چیزِ تازه، رنگ‌های روی بومِ تیره است —
// چون موتور رندر استوری ذاتاً روی تصویرِ تیره نوشته می‌شود و هیچ کیت روشنی
// برای آن وجود ندارد.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/story/widgets/story_engine/story_geometry.dart';
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_controller.dart';

/// رنگ‌های سطحِ بوم (روی تصویر/ویدیو). بیرون از بوم، همه‌چیز `AdminTokens` است.
abstract final class SimpleStoryInk {
  static const surface = Color(0xFF0B0F1A);
  static const scrim = Color(0xB3070B14);
  static const chip = Color(0x26FFFFFF);
  static const chipStrong = Color(0x40FFFFFF);
  static const onDark = Colors.white;
  static const onDarkMuted = Color(0xC7FFFFFF);
  static const accent = AdminTokens.blue;
  static const danger = AdminTokens.red;

  /// پالت سریع متن/پس‌زمینه — همان قرارداد HEX سند (`#RRGGBB`).
  static const palette = <String>[
    '#FFFFFF',
    '#101010',
    '#1769E0',
    '#18A879',
    '#F5A623',
    '#F0445E',
    '#7B4CE2',
    '#0E9F94',
    '#E0567F',
    '#FAFBFD',
  ];
}

/// شیت/دیالوگ مشترک ادیتور ساده — پوستهٔ ادمین، محتوای تازه نه.
Future<T?> showSimpleStorySheet<T>({
  required BuildContext context,
  required String title,
  required Widget body,
  IconData? icon,
  String? subtitle,
  List<Widget> actions = const [],
  double width = 560,
  double height = 600,
}) {
  return showAdminDialog<T>(
    context,
    title: title,
    subtitle: subtitle,
    icon: icon,
    width: width,
    height: height,
    body: body,
    actions: actions,
  );
}

/// قلمرو ادیتور — همان چیزی که ادیتور پیشرفته از `CenterProvider` می‌گیرد.
/// کاربر مشتری هیچ مرکزی ندارد؛ `-1` ها را سرور برای مسیرهای عمومی بی‌اثر
/// می‌شمارد، ولی برای `meta/`ی مشتری یک بار بدون قلمرو هم tried می‌شود.
StoryScope simpleStoryScope(BuildContext context) {
  final center = context.read<CenterProvider>();
  return StoryScope(centerId: center.centerId, regionId: center.regionId);
}

/// قلمروِ جاری، انسانی و خواندنی. ادیتور ساده آن را عوض نمی‌کند — همان
/// `center_id`/`region_id` را به سرور می‌فرستد و سرور همان‌جا اعتبارسنجی
/// می‌کند؛ این‌جا فقط نامِ مرکز/منطقه از `CenterProvider` خوانده می‌شود.
String simpleStoryScopeLabel(BuildContext context) {
  final center = context.read<CenterProvider>();
  final centerName = center.currentCenter?.name.trim() ?? '';
  if (centerName.isNotEmpty) return 'مرکز «$centerName»';
  final regionName = center.currentRegion?.name.trim() ?? '';
  if (regionName.isNotEmpty) return 'موسسهٔ «$regionName»';
  return 'سراسری';
}

/// عنوان پیش‌فرض انسانی — `startUpload` بی‌عنوان نمی‌تواند پیش‌نویس بسازد، و
/// در ادیتور ساده تا صفحهٔ انتشار هیچ فیلد عنوانی نیست. پس درست پیش از
/// نخستین آپلود همین یک بار نوشته می‌شود؛ کاربر بعداً همان را ویرایش می‌کند.
void simpleStoryEnsureTitle(StoryEditorController editor) {
  if (editor.storyId != null || editor.title.trim().isNotEmpty) return;
  editor.setTitle('استوری تازه');
}

/// داستان از قالب ساخته شده: چیدمان و رسانه‌اش را قالب داده، پس کاربر روی آن
/// فقط متن اضافه می‌کند (نه استیکر، نه تصویر، نه لینک).
bool simpleStoryIsTemplate(StoryEditorController editor) =>
    editor.sourceTemplateId != null;

const String kSimpleStoryTemplateNote =
    'این استوری از قالب ساخته شده؛ فقط متن اضافه می‌شود.';

/// «Aa» — لایهٔ متنِ آمادهٔ نوشتن، بی‌هیچ شیت. شناسهٔ لایه را برمی‌گرداند تا
/// بوم بلافاصله همان‌جا مکان‌نما بگذارد.
String? simpleStoryAddText(StoryEditorController editor) {
  final slide = editor.selectedSlide;
  final existing = slide?.view.layers.where((row) => row.type == 'TEXT').length ?? 0;
  final y = (0.16 + existing * 0.16).clamp(0.08, 0.72);
  final ok = editor.addLayer(
    'TEXT',
    fields: const {
      'text': '',
      'font_size': 64,
      'color': '#FFFFFF',
      // هنگام تایپ پس‌زمینه نباشد؛ کاربر از نوار قالب می‌تواند کادر بگذارد.
      'background_color': null,
      'background_opacity': 0,
      'border_radius': 0,
      'align': 'center',
      'auto_size': true,
    },
    defaults: StoryDocDefaults(
      x: 0.12,
      y: y,
      width: 0.76,
      height: 0.14,
      endsAtIso: '',
    ),
  );
  return ok ? editor.selectedLayerId : null;
}

/// پالت انتخاب سریع (رنگ متن، پس‌زمینهٔ متن، رنگ شکل).
class SimpleStoryColorRow extends StatelessWidget {
  const SimpleStoryColorRow({
    super.key,
    required this.value,
    required this.onChanged,
    this.size = 26,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: size + 8,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 2),
        itemCount: SimpleStoryInk.palette.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final hex = SimpleStoryInk.palette[index];
          final selected = hex.toUpperCase() == value.toUpperCase();
          return InkWell(
            onTap: () => onChanged(hex),
            customBorder: const CircleBorder(),
            child: Container(
              width: size,
              height: size,
              margin: EdgeInsets.only(top: selected ? 0 : 4),
              decoration: BoxDecoration(
                color: storyColor(hex, SimpleStoryInk.onDark),
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? SimpleStoryInk.accent
                      : SimpleStoryInk.onDarkMuted,
                  width: selected ? 2.4 : 1,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
