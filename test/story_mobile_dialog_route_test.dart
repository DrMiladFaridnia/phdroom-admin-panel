// test/story_mobile_dialog_route_test.dart
//
// ادیتورِ موبایل از داخل شل باز می‌شود: صفحهٔ `/stories` روی ناوبرِ تودرتوی
// `ShellRoute` نشسته است (`navigatorKey: _shellNavigatorKey` در
// app_routes.dart) و `openStoryEditor` هم روی همان ناوبر push می‌کند.
// ولی دیالوگ‌های کیت ادمین با `Navigator.of(context, rootNavigator: true)`
// بسته می‌شوند — پس شیت موبایل هم باید روی همان ناوبرِ root بنشیند؛ اگر روی
// ناوبر شل بنشیند، «انتخابِ یک گزینه» به‌جای بستن شیت، خودِ صفحه را از ریشه
// می‌اندازد: صفحه سفید می‌ماند و هیچ‌چیز کار نمی‌کند.
//
// این تست همان دو ناوبر را می‌سازد و دو چیز را یک‌جا می‌خواهد: نتیجهٔ انتخاب
// به فراخوان برمی‌گردد، و صفحهٔ زیرین سرِ جایش می‌ماند.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/app/admin/features/story/pages/story_editor/story_editor_dialogs.dart';

import 'story_fixture.dart';

const Size _phone = Size(430, 932);
const Size _desktop = Size(1536, 1024);

/// دو سطح ناوبر مثل شل: rootِ `MaterialApp` + ناوبر تودرتوی داخل صفحهٔ شل.
Future<void> _pumpShell(
  WidgetTester tester,
  Size size,
  Future<void> Function(BuildContext) action,
) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Navigator(
        // ناوبر شل — صفحهٔ ادمین این‌جا زندگی می‌کند، نه روی root.
        onGenerateRoute: (settings) => MaterialPageRoute<void>(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => action(context),
                child: const Text('صفحهٔ ادمین'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final meta = StoryMeta.fromJson(metaPayload());

  testWidgets('موبایل — انتخاب نوع لایه فقط شیت را می‌بندد، نه صفحهٔ زیرین', (
    tester,
  ) async {
    String? picked;
    await _pumpShell(tester, _phone, (context) async {
      picked = await pickStoryLayerType(context, meta);
    });

    await tester.tap(find.text('صفحهٔ ادمین'));
    await tester.pumpAndSettle();
    expect(find.text('نیازمند منبع'), findsWidgets, reason: 'شیت باز نشد');

    await tester.tap(find.text('متن'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // نتیجه به فراخوان برمی‌گردد...
    expect(picked, 'TEXT');
    // ...و صفحهٔ ادمین که زیر شیت بود هنوز سرِ جایش است.
    expect(find.text('صفحهٔ ادمین'), findsOneWidget);
  });

  testWidgets(
    'موبایل — انصراف از «ذخیرهٔ اسلاید به‌عنوان قالب» صفحه را نمی‌اندازد',
    (tester) async {
      Object? input;
      await _pumpShell(tester, _phone, (context) async {
        input = await promptSlideTemplateTitle(context, meta);
      });

      await tester.tap(find.text('صفحهٔ ادمین'));
      await tester.pumpAndSettle();
      expect(find.text('عنوان قالب'), findsOneWidget);

      await tester.tap(find.text('انصراف'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(input, isNull);
      expect(find.text('صفحهٔ ادمین'), findsOneWidget);
    },
  );

  testWidgets('دسکتاپ — همان دیالوگ روی Modal بسته می‌شود و صفحه می‌ماند', (
    tester,
  ) async {
    String? picked;
    await _pumpShell(tester, _desktop, (context) async {
      picked = await pickStoryLayerType(context, meta);
    });

    await tester.tap(find.text('صفحهٔ ادمین'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('متن'));
    await tester.pumpAndSettle();

    expect(picked, 'TEXT');
    expect(find.text('صفحهٔ ادمین'), findsOneWidget);
  });
}
