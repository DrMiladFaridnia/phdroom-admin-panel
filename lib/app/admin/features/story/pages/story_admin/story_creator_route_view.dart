// lib/app/pages/story_admin/story_creator_route_view.dart
//
// پلِ «منو ← ادیتور».
//
// سطرِ جدول منوها فقط یک `url` دارد و سایدبار با `context.go(url)` به همان
// نشانی می‌رود. این صفحهٔ روتر خودِ ادیتور را به‌صورت یک لایهٔ تمام‌صفحه
// (`Navigator.push` با `fullscreenDialog`) روی صفحهٔ قبلی باز می‌کند — همان
// رفتاری که «افزودن» از فهرست‌ها هم دارد.
//
// چرا؟ چون ادیتور باید بقیهٔ صفحه‌ها را قفل کند (تمام‌صفحه باشد) و با ✕ یا بعد
// از انتشار به همان صفحهٔ قبلی برگردد. اگر ادیتور به‌جایِ `Navigator.push`
// به‌صورت خودِ صفحهٔ روتر سوار شود، سایدبارِ شل همچنان در دسترس می‌ماند و
// «بستن» نمی‌تواند به صفحهٔ قبلی برگردد. با pushِ تمام‌صفحه، لایهٔ شناور روی
// همه‌چیز می‌نشیند و `pop` هم به همان صفحهٔ قبلی برمی‌گردد.
//
// بعد از بسته‌شدنِ ادیتور، خودِ این صفحهٔ روتر هم بسته می‌شود تا به صفحهٔ
// قبلیِ واقعی (نه یک صفحهٔ خالی) برسیم. چون سایدبار با `context.go` جایگزین
// می‌کند و استکِ پایینی ندارد، `pop` نیست؛ `context.go('/stories')` است — همان
// صفحهٔ فهرستِ استوری که از آن به ادیتور رسیده‌ایم.
//
// درِ منو «استوریِ کاملِ تازه» نمی‌سازد: اول آخرین استوریِ باز (پیش‌نویس یا
// منتشرشدهٔ فعال) را می‌یابد و ادیتور را با همان `storyId` باز می‌کند تا
// اسلایدهای تازه در ادامهٔ همان بنشینند.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:smart_admin_app/app/admin/features/story/pages/story_editor/story_editor_view.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_editor_view.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_entry.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_kit.dart';

/// کدام ادیتور از این در باز شود.
enum StoryCreatorKind { simple, advanced }

/// مسیر `/stories/create-simple/` و `/stories/create-advanced/`.
class StoryCreatorRouteView extends StatefulWidget {
  const StoryCreatorRouteView({super.key, required this.kind});

  final StoryCreatorKind kind;

  @override
  State<StoryCreatorRouteView> createState() => _StoryCreatorRouteViewState();
}

class _StoryCreatorRouteViewState extends State<StoryCreatorRouteView> {
  /// کلیدِ ادیتورِ ساده — تا «بازگشت» بتواند بستنِ محافظت‌شدهٔ خودش را بخواهد.
  final GlobalKey<SimpleStoryEditorState> _simpleKey =
      GlobalKey<SimpleStoryEditorState>();

  /// ناوبرِ ریشه‌ای که ادیتور روی آن push شده، و اینکه هنوز باز است یا نه.
  NavigatorState? _root;
  bool _overlayOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  Future<void> _open() async {
    if (!mounted) return;
    final kind = widget.kind;
    int? storyId;
    if (kind == StoryCreatorKind.simple) {
      // «ادامهٔ آخرین استوری» — `null` یعنی چیزی باز نیست؛ آنگاه واقعاً
      // استوریِ تازه ساخته می‌شود (صفحهٔ نخستِ ادیتور).
      storyId = await simpleStoryContinueTarget(simpleStoryScope(context));
      if (!mounted) return;
    }
    final editor = switch (kind) {
      // «onExit» داده نمی‌شود: ادیتور روی ناوبرِ ریشه push شده، پس
      // `Navigator.pop()` از contextِ خودش همان لایهٔ تمام‌صفحه را می‌بندد.
      // pop از contextِ این صفحهٔ روتر، ناوبرِ تودرتوی شل را می‌بست و ادیتور
      // روی صفحه می‌ماند در حالی که فقط آدرس عوض می‌شد.
      StoryCreatorKind.simple => SimpleStoryEditorView(
        key: _simpleKey,
        storyId: storyId,
      ),
      StoryCreatorKind.advanced => StoryEditorView(),
    };
    _root = Navigator.of(context, rootNavigator: true);
    _overlayOpen = true;
    await _root!.push<void>(
      PageRouteBuilder<void>(
        opaque: false,
        barrierDismissible: false,
        barrierColor: const Color(0x99000000),
        transitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (context, animation, secondaryAnimation) {
          return FadeTransition(opacity: animation, child: editor);
        },
      ),
    );
    _overlayOpen = false;
    // «go» به‌جای «pop»: استکِ پایینِ این نشانی فقط خودش است (سایدبار با go
    // جایگزین می‌کند)، پس pop می‌گوید «چیزی برای بازگشت نیست». این‌جا همان
    // صفحهٔ فهرست استوری است که از آن آمده‌ایم.
    if (mounted) context.go('/stories');
  }

  @override
  void dispose() {
    if (_overlayOpen) {
      // «بازگشتِ» مرورگر این صفحهٔ روتر را از تاریخچه بیرون می‌کند ولی
      // لایهٔ شناورِ ادیتور را نمی‌شناسد؛ بی‌این خط، ادیتور روی صفحهٔ جدیدِ
      // زیرین باز می‌ماند و کاربر فقط عوض‌شدنِ آدرس را می‌دید. بستن از خودِ
      // ادیتور خواسته می‌شود تا دقیقاً مثلِ `×` رفتار کند (نگهبانِ «ذخیره
      // نشده»؛ اگر کاربر «ادامه ویرایش» را زد، ادیتور درست می‌ماند).
      final navigator = _root;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final state = _simpleKey.currentState;
        if (state != null) {
          state.requestClose();
        } else if (navigator != null && navigator.mounted) {
          navigator.pop();
        }
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
