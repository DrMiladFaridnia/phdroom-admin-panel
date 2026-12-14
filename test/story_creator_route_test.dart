// test/story_creator_route_test.dart
//
// پلِ «سطر منو ← ادیتور».
//
// سایدبار با `context.go(url)` به نشانیِ همان سطر می‌رود، ولی هیچ‌کدام از دو
// ادیتور استوری صفحهٔ روتر نیست (هر دو با `Navigator.push` تمام‌صفحه باز
// می‌شوند). `StoryCreatorRouteView` همان کمبود را پر می‌کند، و این تست دو چیز
// را ثابت می‌کند:
// • نشانیِ راه‌انداز، ادیتورِ درست را باز می‌کند (سریع ≠ پیشرفته).
// • بعد از بسته‌شدنِ ادیتور، کاربر روی فهرست استوری می‌نشیند و صفحهٔ خالیِ
//   راه‌انداز پشت ادیتور گیر نمی‌کند.
//
// سرور از `story_fixture.dart` است (قرارداد واقعیِ `stories/api`)؛ ادیتورها
// همان کنترلرِ خودشان را می‌سازند، پس چیزی میانِ تست و UI در نمی‌گذارد.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/pages/pages.dart';
import 'package:smart_admin_app/app/admin/features/story/pages/story_editor/story_editor_view.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_editor_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';

import 'story_fixture.dart';

final _shell = GlobalKey<NavigatorState>();

/// ناوبرِ ریشه — در اپ واقعی هم `GoRouter(navigatorKey:)` همین است و «بازگشتِ»
/// سیستم/مرورگر از همان‌جا به لایهٔ شناورِ ادیتور می‌رسد.
final _root = GlobalKey<NavigatorState>();

/// شلِ کوچکِ تست: همان جایی که `/stories` واقعی روی ناوبرِ تودرتوی شل نشسته است.
Future<GoRouter> _pumpApp(WidgetTester tester, String location) async {
  final router = GoRouter(
    navigatorKey: _root,
    initialLocation: location,
    routes: [
      ShellRoute(
        navigatorKey: _shell,
        builder: (context, state, child) => Scaffold(body: child),
        routes: [
          GoRoute(
            path: '/stories',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: Center(child: Text('فهرست استوری')),
            ),
          ),
          GoRoute(
            path: '/stories/create-simple',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: StoryCreatorRouteView(kind: StoryCreatorKind.simple),
            ),
          ),
          GoRoute(
            path: '/stories/create-advanced',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: StoryCreatorRouteView(kind: StoryCreatorKind.advanced),
            ),
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ChangeNotifierProvider<CenterProvider>(
      create: (_) => CenterProvider(),
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        routerConfig: router,
      ),
    ),
  );
  await _flush(tester);
  return router;
}

/// چند پمپ با زمانِ جلو‌رفته + مکث واقعی — زنجیرهٔ dio بی‌زمانِ fake جلو نمی‌رود.
Future<void> _flush(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _loadVazirmatn() async {
  final loader = FontLoader('Vazirmatn');
  for (final file in const [
    'IRANYekanX-Thin.ttf',
    'IRANYekanX-Light.ttf',
    'IRANYekanX-Regular.ttf',
    'IRANYekanX-Medium.ttf',
    'IRANYekanX-DemiBold.ttf',
    'IRANYekanX-Bold.ttf',
  ]) {
    loader.addFont(rootBundle.load('fonts/vazirmatn/$file'));
  }
  await loader.load();
}

/// همان کاری که کاربر می‌کند: دکمهٔ بازگشتِ ادیتور (pop روی ناوبر شل).
Future<void> _closeEditor(WidgetTester tester, Finder editor) async {
  Navigator.of(tester.element(editor)).pop();
  await _flush(tester);
}

/// «بازگشتِ» سیستم/مرورگر — همان مسیری که پلت‌فرم را می‌پیماید تا ناوبرِ
/// ریشه (و در نتیجه `PopScope`ِ ادیتور) درگیر شود.
Future<void> _systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await _flush(tester);
  // ترنزیشنِ بسته‌شدنِ لایهٔ شناور (~۳۰۰ms) باید تمام شود؛ بی‌آن ویجت وسطِ
  // انیمیشن هنوز در درخت است و انگار ادیتور بسته نشده.
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late StoryFakeApi server;

  setUpAll(_loadVazirmatn);

  setUp(() {
    server = StoryFakeApi()..install();
    server.mount('GET meta/', Stub(metaPayload()));
    server.mount('POST admin/stories/', Stub(storyRow(version: 1)));
  });

  testWidgets('«ایجاد استوری سریع» ادیتور ساده را باز می‌کند', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpApp(tester, '/stories/create-simple');
    expect(find.byType(SimpleStoryEditorView), findsOneWidget);
    expect(find.byType(StoryEditorView), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('«ایجاد استوری پیشرفته» ادیتور کامل را باز می‌کند', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1536, 1024);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpApp(tester, '/stories/create-advanced');
    expect(find.byType(StoryEditorView), findsOneWidget);
    expect(find.byType(SimpleStoryEditorView), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('بستنِ ادیتور کاربر را روی فهرست استوری می‌گذارد', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = await _pumpApp(tester, '/stories/create-simple');
    final editor = find.byType(SimpleStoryEditorView);
    expect(editor, findsOneWidget);

    await _closeEditor(tester, editor);

    expect(find.text('فهرست استوری'), findsOneWidget);
    expect(
      find.byType(StoryCreatorRouteView),
      findsNothing,
      reason: 'صفحهٔ خالیِ راه‌انداز پشت ادیتور ماند',
    );
    expect(router.routerDelegate.currentConfiguration.uri.path, '/stories');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    '«بازگشت» همان `×` است: ادیتور بسته می‌شود، نه اینکه آدرس عوض شود',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = await _pumpApp(tester, '/stories/create-simple');
      expect(find.byType(SimpleStoryEditorView), findsOneWidget);

      await _systemBack(tester);

      expect(
        find.byType(SimpleStoryEditorView),
        findsNothing,
        reason:
            'بازگشت باید ادیتور را ببندد (مثل `×`)، نه اینکه روی صفحهٔ زیرین باز بماند',
      );
      expect(find.text('فهرست استوری'), findsOneWidget);
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        '/stories',
        reason: 'بعد از بازگشت، آدرس باید همان مقصدِ بسته‌شدنِ ادیتور باشد',
      );
      expect(tester.takeException(), isNull);
    },
  );
}
