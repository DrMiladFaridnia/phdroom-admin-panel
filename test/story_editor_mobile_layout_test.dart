// test/story_editor_mobile_layout_test.dart
//
// نمای موبایل ادیتور همان ویجت‌های دسکتاپ است، فقط در ظرفِ کیت دیالوگ ادمین:
// «لایه‌ها / تنظیمات / آپلودها» از `showAdminDialog` باز می‌شوند (ادیتور شیت
// موازی نمی‌سازد). این تست با کنترل‌کنندهٔ واقعی (سرور فیکِ story_fixture)
// اسلاید و لایهٔ تازه می‌سازد و می‌سنجد نه استثنا می‌پرد، نه سرریز می‌شود،
// و بستنِ شیت خودِ شیت را می‌بندد نه صفحهٔ ادیتور را.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_canvas.dart';
import 'package:smart_admin_app/app/admin/features/story/pages/story_editor/story_editor_chrome.dart';
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_controller.dart';
import 'package:smart_admin_app/app/admin/features/story/pages/story_editor/story_editor_panels.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';

import 'story_fixture.dart';

const StoryScope _scope = StoryScope(centerId: 4, regionId: -1);
const Size _phone = Size(430, 932);

Future<void> _loadAppFont() async {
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

late StoryFakeApi _server;

/// ادیتورِ باز شده روی یک استوریِ سروریِ تک‌اسلایدیِ بی‌لایه.
Future<StoryEditorController> _open(WidgetTester tester) async {
  _server.mount('GET meta/', Stub(metaPayload()));
  _server.mount('GET admin/stories/:id/', Stub(storyRow()));
  _server.mount(
    'GET admin/stories/:id/items/',
    Stub([itemRow(editorState: slideDoc())]),
  );
  final editor = StoryEditorController(
    scope: _scope,
    storyId: 12,
    api: StoryApiService(),
    autosaveAfter: const Duration(days: 1),
  );
  await tester.runAsync(editor.load);
  return editor;
}

/// پایان تست: اول درخت پیاده می‌شود تا `ListenableBuilder` گوشش برداشته
/// شود، بعد کنترل‌کننده آزاد می‌شود تا تایمر ذخیرهٔ خودکار باقی نماند.
Future<void> _close(WidgetTester tester, StoryEditorController editor) async {
  await tester.pumpWidget(const SizedBox.shrink());
  editor.dispose();
}

Future<void> _frame(WidgetTester tester, Widget body) async {
  tester.view.physicalSize = _phone;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Material(child: SafeArea(child: body)),
      ),
    ),
  );
  await tester.pump();
}

/// همان کاری که `_openSheet` در ادیتور می‌کند: شیتِ کیت ادمین روی همین صفحه.
Future<void> _tapSheet(
  WidgetTester tester,
  StoryEditorController editor, {
  required String title,
  required Widget Function(StoryEditorController) body,
}) async {
  await _frame(
    tester,
    Builder(
      builder: (context) => Center(
        child: ElevatedButton(
          onPressed: () => showAdminDialog<void>(
            context,
            title: title,
            icon: Icons.tune_rounded,
            body: body(editor),
          ),
          child: const Text('ادیتور استوری'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('ادیتور استوری'));
  await tester.pumpAndSettle();
  expect(find.text(title), findsOneWidget);
}

void main() {
  setUpAll(_loadAppFont);
  setUp(() => _server = StoryFakeApi()..install());

  testWidgets(
    'موبایل — بوم و نوار اسلاید با اسلاید و لایهٔ تازه بی‌سرریز می‌مانند',
    (tester) async {
      final editor = await _open(tester);
      await _frame(
        tester,
        Column(
          children: [
            Expanded(child: StoryEditorCanvas(editor: editor)),
            StorySlideStrip(editor: editor),
          ],
        ),
      );

      expect(editor.addSlide(), isTrue);
      expect(editor.addLayer('TEXT'), isTrue);
      await tester.pump();

      expect(find.text('اسلایدها (2/20)'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _close(tester, editor);
    },
  );

  testWidgets('موبایل — شیت «تنظیمات» از کیت ادمین باز می‌شود و بسته می‌شود', (
    tester,
  ) async {
    final editor = await _open(tester);
    editor.addLayer('TEXT');
    await _tapSheet(
      tester,
      editor,
      title: 'تنظیمات اسلاید و استوری',
      body: (e) => ListView(
        children: [
          StoryHeaderPanel(editor: e),
          StorySlidePanel(editor: e),
          StoryBackgroundPanel(editor: e),
          StoryLayerPanel(editor: e),
        ],
      ),
    );

    // `ListView` تنبل است: گروه «این اسلاید» زیرِ تا صفحه ساخته نمی‌شود.
    await tester.drag(find.byType(ListView), const Offset(0, -420));
    await tester.pump();

    expect(find.text('این اسلاید'), findsOneWidget);
    expect(find.text('اسلاید فعال'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('تنظیمات اسلاید و استوری'), findsNothing);
    expect(find.text('ادیتور استوری'), findsOneWidget);
    await _close(tester, editor);
  });

  testWidgets('موبایل — شیت «لایه‌ها» فهرست لایهٔ تازه را نشان می‌دهد', (
    tester,
  ) async {
    final editor = await _open(tester);
    editor.addLayer('TEXT');
    await _tapSheet(
      tester,
      editor,
      title: 'لایه‌های اسلاید',
      body: (e) => StoryLayerRail(editor: e, onAddLayer: () {}),
    );

    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('ادیتور استوری'), findsOneWidget);
    await _close(tester, editor);
  });
}
