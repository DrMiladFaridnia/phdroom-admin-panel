// test/desktop_fixed_canvas_test.dart
//
// بوم ثابت دسکتاپ: چیدمان باید همیشه روی عرض مرجع بچیند و فقط مقیاس
// بگیرد؛ زیر آستانه دسکتاپ ریسپانسیو دست‌نخورده می‌ماند. ملاک تنها عرض
// است — بستر (اپ نصبی/مرورگر) در آن نقشی ندارد.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/app/core/helpers/responsive/desktop_fixed_canvas.dart';

/// رشته «MediaQuery.width | LayoutBuilder.maxWidth | MediaQuery.height»
/// که بوم داخل کانواس در پنجره [window] گزارش می‌کند.
Future<String> _readout(
  WidgetTester tester,
  Size window, {
  TargetPlatform platform = TargetPlatform.windows,
}) async {
  tester.view.physicalSize = window;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  // تصمیم عرضی است و بستر را نمی‌پرسد، ولی [platform] همچنان قابل تنظیم
  // است تا همین ثابت بماند. فریمورک آزمون در پایان تن بررسی می‌کند این
  // متغیر دیباگ دست‌نخورده برگردد، پس همین‌جا آزاد می‌شود.
  debugDefaultTargetPlatformOverride = platform;
  addTearDown(() => debugDefaultTargetPlatformOverride = null);

  await tester.pumpWidget(
    MaterialApp(
      home: DesktopFixedCanvas(
        child: Builder(
          builder: (context) {
            final mq = MediaQuery.sizeOf(context);
            return LayoutBuilder(
              builder: (context, box) => Text(
                '${mq.width.round()}|${box.maxWidth.round()}|${mq.height.round()}',
                textDirection: TextDirection.ltr,
              ),
            );
          },
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final String readout = tester.widget<Text>(find.byType(Text)).data!;

  debugDefaultTargetPlatformOverride = null;
  return readout;
}

void main() {
  group('Desktop fixed canvas', () {
    testWidgets('1440px window -> 1920px layout, scaled down', (
      tester,
    ) async {
      // ratio = 1440/1920 = 0.75 → ارتفاع بوم = 900/0.75 = 1200
      expect(await _readout(tester, const Size(1440, 900)), '1920|1920|1200');
    });

    testWidgets('900px (کف آستانه داشبورد) -> همان چیدمان 1920px', (
      tester,
    ) async {
      // ratio = 900/1920 → ارتفاع بوم = 800 / (900/1920) ≈ 1707
      expect(await _readout(tester, const Size(900, 800)), '1920|1920|1707');
    });

    testWidgets('1100px -> همان چیدمان 1920px', (tester) async {
      expect(await _readout(tester, const Size(1100, 800)), '1920|1920|1396');
    });

    testWidgets('2560px (بزرگ‌تر از مرجع) -> همان 1920px، فقط بزرگ‌تر', (
      tester,
    ) async {
      expect(await _readout(tester, const Size(2560, 1440)), '1920|1920|1080');
    });

    testWidgets('1920px (دقیقاً مرجع) -> بی‌مقیاس', (tester) async {
      expect(await _readout(tester, const Size(1920, 1080)), '1920|1920|1080');
    });

    testWidgets('800px (زیر آستانه) -> ریسپانسیو عادی، بی‌قفل', (tester) async {
      expect(await _readout(tester, const Size(800, 900)), '800|800|900');
    });

    testWidgets('1366px @ زوم تقریبی ۱۲۵٪ (≈1093) هنوز قفل دسکتاپ', (
      tester,
    ) async {
      // ۱۳۶۶ / ۱.۲۵ ≈ ۱۰۹۲.۸ — قبلاً زیر ۱۱۰۰ از بوم خارج می‌شد و سایدبار
      // را از دست می‌داد؛ حالا با کف ۹۰۰ باید ۱۹۲۰ بماند.
      expect(await _readout(tester, const Size(1093, 768)), '1920|1920|1349');
    });

    testWidgets('1366px -> سرریز یا استثنایی رندر نمی‌شود', (tester) async {
      await _readout(tester, const Size(1366, 768));
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('بستر اندروید با صفحهٔ جادار -> کانواس همان‌طور اعمال می‌شود', (
    tester,
  ) async {
    // تصمیم تنها عرضی است: ۱۴۰ ≥ آستانه → بوم ۱۹۲۰، حتی روی TargetPlatform
    // اندروید (بستری که قبلاً خودش مانع کانواس می‌شد).
    expect(
      await _readout(
        tester,
        const Size(1440, 900),
        platform: TargetPlatform.android,
      ),
      '1920|1920|1200',
    );
  });

  // مقیاس فقط نباید ظاهر را عوض کند — کوردیناتِ ماوس هم باید درست به
  // همان المان برسد، وگرنه کل پنل دسکتاپ بی‌استفاده می‌شود.
  testWidgets('hit-test زیر مقیاس: کلیک 1440px به دکمه می‌رسد', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: DesktopFixedCanvas(
          child: Align(
            alignment: Alignment.topLeft,
            child: Padding(
              // روی بوم ۱۹۲۰: مرکز دکمه ≈ (160, 120)
              padding: const EdgeInsets.only(left: 100, top: 90),
              child: SizedBox(
                width: 120,
                height: 60,
                child: ElevatedButton(
                  onPressed: () => taps++,
                  child: const Text('go'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // ratio = 0.75 → روی صفحه واقعی (120, 90)
    await tester.tapAt(const Offset(120, 90));
    await tester.pump();
    expect(taps, 1);

    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('اسکرول زیر مقیاس: لیست حرکت می‌کند', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await tester.pumpWidget(
      MaterialApp(
        home: DesktopFixedCanvas(
          child: ListView(
            children: [
              for (var i = 0; i < 60; i++)
                SizedBox(height: 80, child: Center(child: Text('item $i'))),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('item 5'), findsOneWidget);

    final gesture = await tester.startGesture(const Offset(700, 500));
    await gesture.moveBy(const Offset(0, -600));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('item 5'), findsNothing);
    expect(find.text('item 20'), findsOneWidget);

    debugDefaultTargetPlatformOverride = null;
  });
}
