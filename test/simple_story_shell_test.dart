// test/simple_story_shell_test.dart
//
// پوستهٔ ادیتور ساده باید روی هر عرضِ خواسته‌شده در اسپک جا بشیند:
// • موبایل ۳۶۰/۳۹۰/۴۳۰ — بوم، نوار شش‌اقدامی و «بعدی» روی صفحه‌اند؛ کیبورد
//   که باز شود «بعدی» زیرش نمی‌رود.
// • دسکتاپ ۱۲۸۰/۱۴۴۰/۱۹۲۰ — بوم همان ۹:۱۶ می‌ماند (نه کش‌آمده، نه مربع).
//
// سرریزِ چیدمان را خودِ `flutter test` می‌شکند (استثنای RenderFlex حین پمپ)،
// پس این‌جا فقط هندسه سنجیده می‌شود. اندازه از `tester.view` می‌آید، نه از
// محدود کردن والد — وگرنه تستِ «ریسپانسیو» معنای خود را از دست می‌دهد.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_canvas.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_editor_view.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_toolbar.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';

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

Future<void> _pump(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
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
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// ورود به بوم از راهِ ماجرای متنی (موبایل) یا افکار (دسکتاپ).
Future<void> _toCanvas(WidgetTester tester) async {
  final mobile = find.text('ماجرای متنی');
  final target = mobile.evaluate().isNotEmpty ? mobile : find.text('افکار');
  await tester.tap(target, warnIfMissed: false);
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(find.byType(SimpleStoryCanvas), findsOneWidget);
}

Finder _tool(String label) => find.descendant(
  of: find.byType(SimpleStoryActionBar),
  matching: find.text(label),
);

/// مستطیلِ واقعیِ بوم — `ClipRRect`ِ درونِ `StoryCanvas` دقیقاً همان جعبهٔ
/// ۹:۱۶ است که `StoryGeometry.fit` می‌سازد.
Rect _canvasRect(WidgetTester tester) => tester.getRect(
  find
      .descendant(
        of: find.byType(SimpleStoryCanvas),
        matching: find.byType(ClipRRect),
      )
      .first,
);

void _expectInside(WidgetTester tester, Finder target, Rect bounds) {
  expect(target, findsOneWidget, reason: '$target روی صفحه نیست');
  final rect = tester.getRect(target);
  expect(
    bounds.contains(rect.center),
    isTrue,
    reason: 'مرکز ${rect.center} بیرون از $bounds افتاد',
  );
  expect(rect.left, greaterThanOrEqualTo(bounds.left - 1));
  expect(rect.right, lessThanOrEqualTo(bounds.right + 1));
}

void main() {
  setUpAll(_loadVazirmatn);

  setUp(() {
    _server = StoryFakeApi()..install();
    _server.mount('GET meta/', Stub(metaPayload()));
  });

  group('موبایل', () {
    for (final width in const [360.0, 390.0, 430.0]) {
      final screen = Size(width, 780);
      testWidgets('$width — بوم، نوار ابزار و «بعدی» روی صفحه می‌مانند', (
        tester,
      ) async {
        await _pump(tester, screen);
        await _toCanvas(tester);

        final page = Rect.fromLTRB(0, 0, screen.width, screen.height);
        _expectInside(tester, find.text('تمام').first, page);
        // مسیر «ماجرای متنی» = استوری متنی؛ دکمهٔ تصویر/ویدیو نباید باشد.
        for (final label in const ['متن', 'لینک']) {
          _expectInside(tester, _tool(label), page);
        }
        expect(_tool('تصویر'), findsNothing);
        expect(_tool('ویدیو'), findsNothing);
        final canvas = _canvasRect(tester);
        expect(canvas.width, greaterThan(0));
        expect(canvas.height / canvas.width, closeTo(16 / 9, 0.06));

        // کیبورد ۳۰۰ پیکسل از پایین را می‌گیرد؛ ارسال باید هنوز دسترس بماند.
        tester.view.viewInsets = FakeViewPadding(bottom: 300);
        addTearDown(tester.view.resetViewInsets);
        await tester.pump(const Duration(milliseconds: 50));
        _expectInside(
          tester,
          find.text('تمام').first,
          Rect.fromLTRB(0, 0, screen.width, screen.height - 300),
        );
      });
    }
  });

  group('دسکتاپ', () {
    for (final width in const [1280.0, 1440.0, 1920.0]) {
      final screen = Size(width, 900);
      testWidgets('$width — بوم نسبت ۹:۱۶ را نگه می‌دارد', (tester) async {
        await _pump(tester, screen);
        await _toCanvas(tester);

        final canvas = _canvasRect(tester);
        expect(canvas.width, greaterThan(0));
        expect(canvas.height / canvas.width, closeTo(16 / 9, 0.02));
        _expectInside(
          tester,
          find.text('تمام').first,
          Rect.fromLTRB(0, 0, screen.width, screen.height),
        );
      });
    }
  });
}
