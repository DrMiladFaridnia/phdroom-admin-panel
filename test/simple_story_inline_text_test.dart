// test/simple_story_inline_text_test.dart
//
// قانونِ «ویرایش در همان کادرِ نمایش»: وقتی کاربر روی بومِ ادیتورِ ساده داخل
// یک متن تایپ می‌کند، باید همان جعبه‌ای که متن را نشان می‌دهد ویرایش شود —
// نه اینکه یک باکسِ نوشتنِ دیگر بالای آن ظاهر شود و متن دو نسخه شود.
//
// پوستهٔ واقعی (`SimpleStoryEditorView`) از راهِ «استوری متنی» به بوم می‌رود
// (بی‌شبکه، چون رنگِ پس‌زمینه محلی است) و «Aa» همان مسیری می‌رود که کاربر
// می‌رود: لایه روی بوم + مکان‌نمای درجا.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_canvas.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_editor_view.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_toolbar.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/story/widgets/story_engine/story_engine.dart';

import 'story_fixture.dart';

late StoryFakeApi _server;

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

/// ادیتور روی گوشی ۳۹۰×۸۴۴، واردِ بوم از راهِ «استوری متنی».
Future<void> _openCanvas(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ChangeNotifierProvider<CenterProvider>(
      create: (_) => CenterProvider(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const SimpleStoryEditorView(),
      ),
    ),
  );
  await _pump(tester);
  await tester.tap(find.text('ماجرای متنی'), warnIfMissed: false);
  await _pump(tester);
  expect(find.byType(SimpleStoryCanvas), findsOneWidget);
}

Future<void> _pump(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _tapTextTool(WidgetTester tester) async {
  final bar = tester.widget<SimpleStoryActionBar>(
    find.byType(SimpleStoryActionBar),
  );
  bar.onText();
  await _pump(tester);
}

/// مستطیلِ واقعیِ بومِ ۹:۱۶ (همان کادری که لایه‌ها در آن چیده می‌شوند).
Rect _canvasRect(WidgetTester tester) => tester.getRect(
  find
      .descendant(
        of: find.byType(SimpleStoryCanvas),
        matching: find.byType(ClipRRect),
      )
      .first,
);

void main() {
  setUpAll(_loadVazirmatn);

  setUp(() {
    _server = StoryFakeApi()..install();
    _server.mount('GET meta/', Stub(metaPayload()));
  });

  testWidgets('نوشتنِ درجا یک متن دارد، نه دو تا', (tester) async {
    await _openCanvas(tester);
    await _tapTextTool(tester);
    expect(find.byType(TextField), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'هفتهٔ نو');
    await _pump(tester);

    // لایهٔ متنِ در‌حالِ ویرایش روی بومِ اصلی رسم نمی‌شود؛ پس «هفتهٔ نو»
    // دو نسخه ندارد (نوارِ اسلایدها هم دیگر تصویرک نمی‌کشد).
    expect(
      find.descendant(
        of: find.byType(SimpleStoryCanvas),
        matching: find.byType(StoryLayerView),
      ),
      findsNothing,
      reason: 'لایهٔ در‌حالِ تایپ زیرِ فیلد هم رسم شده است',
    );
    expect(
      find.descendant(
        of: find.byType(SimpleStoryCanvas),
        matching: find.text('هفتهٔ نو'),
      ),
      findsOneWidget,
      reason: 'روی بوم فقط فیلدِ تایپ هست',
    );
    expect(
      find.byType(StoryLayerView),
      findsNothing,
      reason: 'اسلایدها پایینِ ادیتور رسم می‌شوند (تصویرکِ نوار اسلاید)',
    );
  });

  testWidgets('فیلدِ نوشتن وسطِ همان کادر می‌نشیند، نه بالای آن', (
    tester,
  ) async {
    await _openCanvas(tester);
    await _tapTextTool(tester);
    await tester.enterText(find.byType(TextField), 'هفتهٔ نو');
    await _pump(tester);

    // کادرِ پیش‌فرضِ متن (x=۰٫۰۸ w=۰٫۸۴، y=۰٫۴۲ h=۰٫۱۶) مرکزِ بوم را دارد؛
    // فیلدِ ویرایش هم باید همان مرکز را بگیرد، وگرنه «بالای کادر» نشسته است.
    final canvas = _canvasRect(tester);
    final field = tester.getRect(find.byType(TextField));
    expect(
      (field.center - canvas.center).dx,
      lessThan(canvas.width * 0.02),
      reason: 'فیلدِ نوشتن افقاً با کادرِ متن یکی نیست',
    );
    expect(
      (field.center - canvas.center).dy,
      lessThan(canvas.height * 0.02),
      reason: 'فیلدِ نوشتن عموداً بالای کادرِ متن نشسته است',
    );
  });

  testWidgets('پایانِ ویرایش، همان متن را در همان کادر برمی‌گرداند', (
    tester,
  ) async {
    await _openCanvas(tester);
    await _tapTextTool(tester);
    await tester.enterText(find.byType(TextField), 'هفتهٔ نو');
    await _pump(tester);

    // ضربه روی فضای خالیِ بوم = پایانِ ویرایش. نقطه بی‌میلِ نوارِ ابزارِ
    // بالایی و بالای کادرِ متنِ پیش‌فرض (y=۰٫۴۲) است.
    final canvas = _canvasRect(tester);
    await tester.tapAt(
      Offset(canvas.center.dx, canvas.top + canvas.height * 0.28),
    );
    await _pump(tester);

    expect(find.byType(TextField), findsNothing);
    // لایه دیگر پنهان نیست و روی همان بوم یکی رسم می‌شود.
    expect(
      find.descendant(
        of: find.byType(SimpleStoryCanvas),
        matching: find.byType(StoryLayerView),
      ),
      findsOneWidget,
    );
    expect(
      find.byType(StoryLayerView),
      findsOneWidget,
      reason: 'بیرونِ بوم هم لایه‌ای رسم می‌شود (تصویرکِ اسلاید؟)',
    );
    expect(
      find.descendant(
        of: find.byType(SimpleStoryCanvas),
        matching: find.text('هفتهٔ نو'),
      ),
      findsOneWidget,
    );
  });
}
