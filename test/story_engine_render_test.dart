// test/story_engine_render_test.dart
//
// دودِ آتشِ موتور رندر: سندِ واقعیِ بک‌اند (لایه‌های نرمال‌شده) باید بدون
// استثنا رسم شود، هندسه دقیقاً همان نسبت بوم را بدهد، و تعامل‌ها به میزبان
// گزارش شوند. هیچ داده‌ای اینجا mock نیست — همان قراردادی است که سرور در
// `editor_state` ذخیره می‌کند.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/story/widgets/story_engine/story_engine.dart';

Future<void> _loadAppFont() async {
  final loader = FontLoader('Vazirmatn');
  final data = await rootBundle.load('fonts/vazirmatn/IRANYekanX-Regular.ttf');
  loader.addFont(Future.value(data.buffer.asByteData()));
  await loader.load();
}

/// صفحهٔ تست را دقیقاً به اندازهٔ کادر می‌کند تا مختصات جهانی، همان مختصات
/// کادر باشد و انتظارهای هندسه حدس‌زدنی نمانند.
void _setScreen(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

StoryDoc _doc(
  List<Map<String, dynamic>> layers, {
  Map<String, dynamic>? background,
}) => StoryDoc({
  'schema_version': 1,
  'canvas': {
    'width': 1080,
    'height': 1920,
    'background': background ?? {'type': 'color', 'color': '#101010'},
  },
  'layers': layers,
});

Widget _harness(Widget child) => MaterialApp(
  home: Scaffold(body: SizedBox.expand(child: child)),
);

Text _textOf(WidgetTester tester, Key key) => tester.widget<Text>(
  find.descendant(of: find.byKey(key), matching: find.byType(Text)).first,
);

void main() {
  setUpAll(_loadAppFont);

  testWidgets('لایه‌های سند روی بوم ۹:۱۶ رسم می‌شوند', (tester) async {
    _setScreen(tester, const Size(324, 576));
    await tester.pumpWidget(
      _harness(
        StoryCanvas(
          doc: _doc([
            {
              'id': 't1',
              'type': 'TEXT',
              'x': 0.1,
              'y': 0.2,
              'width': 0.8,
              'height': 0.1,
              'z_index': 2,
              'text': 'سلام، هفتهٔ نو',
              'font_size': 60,
              'color': '#FFF7F7',
            },
            {
              'id': 's1',
              'type': 'SHAPE',
              'x': 0.2,
              'y': 0.4,
              'width': 0.6,
              'height': 0.05,
              'shape': 'round_rect',
              'fill': '#FF7043',
              'border_radius': 24,
            },
            {
              'id': 'e1',
              'type': 'EMOJI',
              'x': 0.4,
              'y': 0.5,
              'width': 0.2,
              'height': 0.1,
              'char': '🎉',
            },
          ]),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('سلام، هفتهٔ نو'), findsOneWidget);
    expect(find.text('🎉'), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
  });

  testWidgets('هندسه: موقعیت نرمال‌شده به همان نسبت کادر تبدیل می‌شود', (
    tester,
  ) async {
    _setScreen(tester, const Size(324, 576));
    await tester.pumpWidget(
      _harness(
        StoryCanvas(
          doc: _doc([
            {
              'id': 't1',
              'type': 'TEXT',
              'x': 0.25,
              'y': 0.5,
              'width': 0.5,
              'height': 0.1,
              'text': 'موقعیت',
              'align': 'center',
            },
          ]),
        ),
      ),
    );

    // کادر ۳۲۴×۵۷۶ → (81, 288) با اندازهٔ ۱۶۲×۵۷٫۶
    expect(
      tester.getRect(find.byType(StoryLayerView)),
      const Rect.fromLTWH(81, 288, 162, 57.6),
    );
  });

  testWidgets('آپلود نارسِ لایهٔ تصویر بی‌صدا حذف نمی‌شود', (tester) async {
    _setScreen(tester, const Size(324, 576));
    await tester.pumpWidget(
      _harness(
        StoryCanvas(
          doc: _doc([
            {
              'id': 'i1',
              'type': 'IMAGE',
              'x': 0,
              'y': 0,
              'width': 1,
              'height': 1,
              'asset_id': 'a_missing',
            },
          ]),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(Image), findsNothing);
    expect(find.text('a_missing'), findsOneWidget);
  });

  testWidgets('رأیِ ثبت‌شده نتایج را نشان می‌دهد و گزینه‌ها قفل می‌مانند', (
    tester,
  ) async {
    _setScreen(tester, const Size(324, 576));
    var taps = 0;
    const state = StoryInteractionState(
      elementId: 'p1',
      kind: 'POLL',
      responded: true,
      myOptionId: 'o1',
      results: StoryPollResults(
        total: 10,
        options: [
          StoryPollOptionResult(id: 'o1', label: 'زبان', count: 7, percent: 70),
          StoryPollOptionResult(
            id: 'o2',
            label: 'ریاضی',
            count: 3,
            percent: 30,
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      _harness(
        StoryCanvas(
          doc: _doc([
            {
              'id': 'p1',
              'type': 'POLL',
              'x': 0.1,
              'y': 0.6,
              'width': 0.8,
              'height': 0.25,
              'question': 'کدام دوره؟',
              'poll': {
                'question': 'کدام دوره؟',
                'show_results': true,
                'options': [
                  {'id': 'o1', 'label': 'زبان'},
                  {'id': 'o2', 'label': 'ریاضی'},
                ],
              },
            },
          ]),
          interactions: const {'p1': state},
          onOptionTap: (StoryLayer layer, StoryOption option) => taps++,
        ),
      ),
    );

    expect(find.text('کدام دوره؟'), findsOneWidget);
    expect(find.textContaining('۷۰٪'), findsOneWidget);
    expect(find.textContaining('۳۰٪'), findsOneWidget);

    await tester.tap(find.text('ریاضی'));
    await tester.pump();
    expect(taps, 0, reason: 'بعد از رأی، گزینه‌ها قفل‌اند');
  });

  testWidgets('CTA غیرفعال کلیک ندارد و فعال گزارش می‌کند', (tester) async {
    _setScreen(tester, const Size(324, 576));
    var clicks = 0;
    Map<String, dynamic> cta(bool enabled) => {
      'id': 'c1',
      'type': 'CTA',
      'x': 0.2,
      'y': 0.8,
      'width': 0.6,
      'height': 0.08,
      'label': 'ثبت‌نام',
      'target_type': 'COURSE',
      'target_id': 41,
      if (!enabled) 'enabled': false,
    };

    await tester.pumpWidget(
      _harness(
        StoryCanvas(
          doc: _doc([cta(false)]),
          onCtaTap: (StoryLayer layer) => clicks++,
        ),
      ),
    );
    expect(find.text('ثبت‌نام'), findsOneWidget);
    await tester.tap(find.text('ثبت‌نام'));
    await tester.pump();
    expect(clicks, 0);

    await tester.pumpWidget(
      _harness(
        StoryCanvas(
          doc: _doc([cta(true)]),
          onCtaTap: (StoryLayer layer) => clicks++,
        ),
      ),
    );
    await tester.tap(find.text('ثبت‌نام'));
    await tester.pump();
    expect(clicks, 1);
  });

  testWidgets('شمارش معکوس فقط در حالت زنده تیک می‌خورد', (tester) async {
    _setScreen(tester, const Size(324, 576));
    var now = DateTime(2026, 9, 23, 12);
    final endsAt = now.add(const Duration(minutes: 5, seconds: 30));
    final doc = _doc([
      {
        'id': 'd1',
        'type': 'COUNTDOWN',
        'x': 0.1,
        'y': 0.3,
        'width': 0.8,
        'height': 0.12,
        'label': 'تا پایان ثبت‌نام',
        'ends_at': endsAt.toIso8601String(),
      },
    ]);
    const seconds = Key('story-countdown-ثانیه');

    await tester.pumpWidget(
      _harness(StoryCanvas(doc: doc, live: true, clock: () => now)),
    );
    final before = _textOf(tester, seconds).data;
    expect(before, '۳۰');

    now = now.add(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    expect(_textOf(tester, seconds).data, isNot(before));

    // پیش‌نمایش ادیتور بی‌تحرک می‌ماند.
    await tester.pumpWidget(_harness(StoryCanvas(doc: doc, clock: () => now)));
    final frozen = _textOf(tester, seconds).data;
    now = now.add(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    expect(_textOf(tester, seconds).data, frozen);
  });

  testWidgets('opacity پس‌زمینهٔ بوم از سند خوانده می‌شود', (tester) async {
    _setScreen(tester, const Size(324, 576));
    await tester.pumpWidget(
      _harness(
        StoryCanvas(
          doc: _doc(
            const [],
            background: {'type': 'color', 'color': '#22AAFF', 'opacity': 0.5},
          ),
        ),
      ),
    );

    final opacity = tester.widget<Opacity>(
      find
          .descendant(
            of: find.byType(StoryCanvas),
            matching: find.byType(Opacity),
          )
          .first,
    );
    expect(opacity.opacity, 0.5);
    expect(tester.takeException(), isNull);
  });

  testWidgets('بوم در کادر بلندتر از نسبت، letterbox می‌شود', (tester) async {
    _setScreen(tester, const Size(300, 900));
    await tester.pumpWidget(
      _harness(
        StoryCanvas(
          doc: _doc([
            {
              'id': 't1',
              'type': 'TEXT',
              'x': 0,
              'y': 0,
              'width': 1,
              'height': 1,
              'text': 'تمام بوم',
              'align': 'center',
            },
          ]),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    // نسبت ۱۰۸۰:۱۹۲۰ در عرض ۳۰۰ → ۳۰۰×۵۳۳٫۳۳، عموداً وسط‌چین.
    final frame = tester.getRect(find.byType(StoryLayerView));
    expect(frame.left, closeTo(0, 0.01));
    expect(frame.top, closeTo(183.33, 0.01));
    expect(frame.width, closeTo(300, 0.01));
    expect(frame.height, closeTo(533.33, 0.01));

    await tester.pumpWidget(
      _harness(
        StoryCanvas(
          doc: _doc(
            const [],
            background: {'type': 'color', 'color': '#101010'},
          ),
        ),
      ),
    );
    expect(find.text('این اسلاید هنوز لایه‌ای ندارد.'), findsOneWidget);
  });

  // قانونِ خواسته‌شده: تصویر بریده نمی‌شود، ولی حاشیهٔ بالا/پایین را هیچ
  // نسخهٔ تاری از خودِ تصویر پر نمی‌کند — فقط پس‌زمینهٔ اسلاید.
  testWidgets('رسانهٔ بریده‌نشده بی‌پس‌زمینهٔ تار رسم می‌شود', (tester) async {
    _setScreen(tester, const Size(324, 576));
    await tester.pumpWidget(
      _harness(
        StoryCanvas(
          doc: _doc(const []),
          media: const StoryMediaView(
            media: StoryItemMedia(
              imageUrl: 'https://cdn.test/media/wide.png',
              meta: {'width': 1080, 'height': 800},
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(ImageFiltered), findsNothing);
    // تنها یک Image روی بوم است: خودِ رسانه، نه کپیِ تارِ پشتش.
    expect(find.byType(Image), findsOneWidget);
    expect(tester.widget<Image>(find.byType(Image)).fit, BoxFit.contain);
  });

  // قانونِ «ویرایش در همان کادر»: لایه‌ای که کاربر داخلش تایپ می‌کند آن لحظه
  // رسم نمی‌شود تا متن دو نسخه نشود؛ بقیهٔ لایه‌ها دست‌نخورده می‌مانند.
  testWidgets('لایهٔ پنهان رسم نمی‌شود و بقیه سرِ جایشان‌اند', (tester) async {
    _setScreen(tester, const Size(324, 576));
    final doc = _doc([
      {
        'id': 't1',
        'type': 'TEXT',
        'x': 0.1,
        'y': 0.2,
        'width': 0.8,
        'height': 0.1,
        'text': 'در حال ویرایش',
      },
      {
        'id': 't2',
        'type': 'TEXT',
        'x': 0.1,
        'y': 0.5,
        'width': 0.8,
        'height': 0.1,
        'text': 'بی‌ویرایش',
      },
    ]);

    await tester.pumpWidget(_harness(StoryCanvas(doc: doc)));
    expect(find.text('در حال ویرایش'), findsOneWidget);

    await tester.pumpWidget(
      _harness(StoryCanvas(doc: doc, hiddenLayerIds: const {'t1'})),
    );
    expect(find.text('در حال ویرایش'), findsNothing);
    expect(find.text('بی‌ویرایش'), findsOneWidget);
    expect(find.byType(StoryLayerView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
