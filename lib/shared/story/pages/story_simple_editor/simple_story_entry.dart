// lib/app/pages/story_simple_editor/simple_story_entry.dart
//
// تنها درِ ورود به ادیتور ساده — و تنها جایی که تصمیم می‌گیرد این در نمایش
// داده شود یا نه.
//
// • مسیر جدیدی به رجیستری اضافه نمی‌شود؛ مثل `openStoryEditor` با `Navigator`
//   باز می‌شود تا `CenterProvider` در دسترس بماند.
// • «Add Story» فقط براساسِ اجازهٔ واقعیِ استوری روشن است: `meta/` سرور در
//   `capabilities.story.add` می‌گوید این کاربر می‌تواند استوری بسازد یا نه.
// • ادیتور به‌صورت لایهٔ نیمه‌شفاف روی صفحهٔ فعلی باز می‌شود (نه صفحهٔ مات جدا).

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_editor_view.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_kit.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_settings_dialog.dart';

/// تنها راه باز کردن ادیتور ساده از بیرون (داشبورد، خانهٔ اسمارت، فهرست
/// استوری‌های ادمین).
///
/// اگر `storyId` داده نشده باشد، ابتدا دیالوگ تنظیمات باز می‌شود؛ اگر کاربر
/// تنظیمات را ذخیره کند یا استوری فعالی انتخاب کند، ادیتور با همان شناسه باز
/// می‌شود.
///
/// دیالوگ اول (نوع متنی / تصویری) حفظ می‌شود و داخل ادیتور دیگر عوض نمی‌شود.
/// اسلاید دوم ساخته نمی‌شود — هر ورود = یک بوم.
Future<void> openSimpleStoryEditor(
  BuildContext context, {
  int? storyId,
  int? templateId,
  @Deprecated('اسلاید دوم در ادیتور ساده وجود ندارد.')
  bool appendSlide = false,
}) async {
  int? effectiveStoryId = storyId;
  var contentKind = SimpleStoryContentKind.choose;
  var createdInSession = false;

  if (storyId == null) {
    final result = await showSimpleStorySettingsDialog(context);
    if (result == null) return;
    effectiveStoryId = result.storyId;
    contentKind = result.contentKind;
    // ساخت تازه از دیالوگ؛ انتخاب «استوری فعال» kind=choose است.
    createdInSession = contentKind != SimpleStoryContentKind.choose;
  }

  if (!context.mounted) return;

  // لایهٔ شفاف روی شل — صفحهٔ زیر دیده می‌شود (مثل بله).
  await Navigator.of(context, rootNavigator: true).push<void>(
    PageRouteBuilder<void>(
      opaque: false,
      barrierDismissible: false,
      barrierColor: const Color(0x99000000),
      transitionDuration: const Duration(milliseconds: 180),
      reverseTransitionDuration: const Duration(milliseconds: 140),
      pageBuilder: (context, animation, secondaryAnimation) {
        return FadeTransition(
          opacity: animation,
          child: SimpleStoryEditorView(
            storyId: effectiveStoryId,
            templateId: templateId,
            initialContentKind: contentKind,
            createdInSession: createdInSession,
          ),
        );
      },
    ),
  );
}

/// «ادامهٔ آخرین استوری» — جدیدترین استوریِ بازِ همین قلمرو.
Future<int?> simpleStoryContinueTarget(StoryScope scope) async {
  final api = StoryApiService();
  final now = DateTime.now();
  final open = <int>[];
  for (final status in const [
    StoryStatusValue.draft,
    StoryStatusValue.published,
  ]) {
    try {
      final page = await api.listStories(
        scope,
        filter: StoryListFilter(status: status, pageSize: 50),
      );
      for (final row in page.results) {
        if (!row.isActive || row.isArchived) continue;
        final endsAt = row.endsAt;
        if (endsAt != null && endsAt.isBefore(now)) continue;
        // باگ ۲۸ — فهرست، استوری سراسری و مرکزهای خواهر را هم برمی‌گرداند.
        if (!_storyInEditorScope(row, scope)) continue;
        open.add(row.id);
      }
    } catch (_) {
      // فهرستی نرسید (اجازه یا شبکه)؛ سراغ وضعیت بعدی می‌رویم.
    }
  }
  if (open.isEmpty) return null;
  return open.reduce((a, b) => a > b ? a : b);
}

/// باگ ۲۸ — ادامه فقط استوریِ همان قلمرویی که ادیتور ذخیره می‌کند.
bool _storyInEditorScope(StoryAdminRow row, StoryScope scope) {
  final center = scope.centerId ?? -1;
  final region = scope.regionId ?? -1;
  if (center > 0) return row.centerId == center;
  if (region > 0) return row.centerId <= 0 && row.regionId == region;
  return row.centerId <= 0 && row.regionId <= 0;
}

/// دکمهٔ «استوری تازه» که خودش با اجازهٔ سرور روشن می‌شود.
class StoryCreateAction extends StatefulWidget {
  const StoryCreateAction({
    super.key,
    this.meta,
    this.label = 'استوری تازه',
    this.icon = Icons.add_circle_outline_rounded,
    this.kind = AdminButtonKind.ghost,
    this.height = AdminTokens.inputHeight,
    this.onClosed,
  });

  final StoryMeta? meta;
  final String label;
  final IconData icon;
  final AdminButtonKind kind;
  final double height;

  /// بعد از بستن ادیتور (انتشار یا انصراف) — مثلاً رفرش نوار استوری.
  final VoidCallback? onClosed;

  @override
  State<StoryCreateAction> createState() => _StoryCreateActionState();
}

class _StoryCreateActionState extends State<StoryCreateAction> {
  StoryMeta? _meta;

  @override
  void initState() {
    super.initState();
    if (widget.meta == null) _loadMeta();
  }

  @override
  void didUpdateWidget(covariant StoryCreateAction oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.meta == null && widget.meta != null) setState(() {});
  }

  Future<void> _loadMeta() async {
    final scope = simpleStoryScope(context);
    StoryMeta? loaded;
    try {
      loaded = await StoryApiService().meta(scope);
    } on CommerceApiException catch (_) {
      loaded = null;
    } catch (_) {
      loaded = null;
    }
    if (mounted) setState(() => _meta = loaded);
  }

  @override
  Widget build(BuildContext context) {
    final meta = widget.meta ?? _meta;
    if (meta == null || !meta.story.canAdd) return const SizedBox.shrink();
    return AdminButton(
      label: widget.label,
      icon: widget.icon,
      kind: widget.kind,
      height: widget.height,
      onPressed: () async {
        await openSimpleStoryEditor(context);
        if (!mounted) return;
        widget.onClosed?.call();
      },
    );
  }
}

/// دکمهٔ «استوری تازه» — به‌جای اسلاید دوم، یک استوری جدید از دیالوگ اول.
class StoryAddSlideAction extends StatelessWidget {
  const StoryAddSlideAction({super.key, required this.storyId, this.meta});

  final int storyId;
  final StoryMeta? meta;

  @override
  Widget build(BuildContext context) {
    return AdminButton(
      label: 'استوری تازه',
      icon: Icons.add_circle_outline_rounded,
      kind: AdminButtonKind.ghost,
      onPressed: () => openSimpleStoryEditor(context),
    );
  }
}
