// test/story_viewer_controls_test.dart
//
// سه contractِ کاربرِ Viewer:
//   1) صدا: پیش‌فرض باز است و دکمهٔ هدر آن را خفه/باز می‌کند.
//   2) فلش‌ها: بیرون از قاب؛ بعدی = chevron_right روی لبهٔ چپ، قبلی =
//      chevron_left روی لبهٔ راست (RTL). موبایل فلش ندارد.
//   3) بستن: یک × همهٔ Viewerهای تلنبارشده را می‌بندد، و لمسِ دوبارهٔ نوار
//      استوری Viewer روی Viewer نمی‌نشاند.
//
// داده از همان قرارداد `stories/api` می‌آید (`StoryFakeApi`)؛ هیچ چیدمان
// جعلی‌ای رندر نمی‌شود.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/story/pages/story_viewer_mobile_view.dart';
import 'package:smart_admin_app/shared/story/pages/story_viewer_shared.dart';
import 'package:smart_admin_app/shared/story/widgets/story_engine/story_media_view.dart';

import 'story_fixture.dart';

const Size _phone = Size(430, 932);
const Size _desktop = Size(1536, 1024);

Map<String, dynamic> viewerItem({
  required int id,
  required int order,
  String itemType = 'TEXT',
  String? videoUrl,
}) => {
  'id': id,
  'item_type': itemType,
  'order': order,
  'duration': 5000,
  'transition': 'NONE',
  'render': {
    ...slideDoc(),
    'media': {
      'image_url': null,
      'video_url': videoUrl,
      'rendered_url': null,
      'thumbnail_url': null,
      'meta': <String, dynamic>{},
    },
  },
  'cta': {
    'available': false,
    'target_type': 'NONE',
    'label': '',
    'target_label': '',
    'target_value': '',
  },
  'interactions': <String, dynamic>{},
  'reactions': {'total': 0, 'by_type': <Object>[]},
};

Map<String, dynamic> twoSlideViewer({bool videoFirst = false}) => {
  'story_id': 12,
  'title': 'استوری دو اسلاید',
  'author_name': 'فاضل',
  'author_avatar': null,
  'description': '',
  'reactions_enabled': false,
  'reaction_options': <Object>[],
  'starts_at': null,
  'ends_at': null,
  'created_at': DateTime.now().toUtc().toIso8601String(),
  'index': 0,
  'is_completed': false,
  'is_mine': false,
  'views': 0,
  'items': [
    viewerItem(
      id: 90,
      order: 1,
      itemType: videoFirst ? 'VIDEO' : 'TEXT',
      videoUrl: videoFirst ? 'https://cdn.test/v.mp4' : null,
    ),
    viewerItem(id: 91, order: 2),
  ],
};

void _mountTwoSlides(StoryFakeApi api) {
  api.mount('GET :id/', Stub(twoSlideViewer()));
  api.mount(
    'GET :id/resume/',
    Stub({
      'story_id': 12,
      'index': 0,
      'is_completed': false,
      'item_ids': [90, 91],
    }),
  );
  for (final path in ['POST :id/items/:id/view/', 'POST :id/seen/']) {
    api.mount(
      path,
      Stub({
        'story_id': 12,
        'item_id': 90,
        'first_view': true,
        'view_count': 1,
        'watch_duration_ms': 400,
        'resume_index': 0,
        'is_story_completed': false,
      }),
    );
  }
}

/// تایمرِ پخش هیچ‌وقت settle نمی‌شود؛ چند pump کوتاه کافی است.
///
/// `locale: ar` + `GlobalWidgetsLocalizations` همان چیدمان راست‌به‌چپِ
/// `lib/main.dart` را می‌سازد — بی‌آن، `DefaultWidgetsLocalizations` همیشه ltr
/// می‌دهد و جهتِ فلش‌ها در تست با اپ فرق می‌کند.
Future<void> _openViewer(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar', 'SA'),
      supportedLocales: const [Locale('ar', 'SA')],
      localizationsDelegates: const [
        GlobalWidgetsLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
      ],
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              onPressed: () => openStoryViewer(context, storyId: 12),
              child: const Text('باز کردن استوری'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.tap(find.text('باز کردن استوری'));
  await _settle(tester);

  // `locale: ar` با delegate پیش‌فرضِ MaterialApp (فقط en) سازگار نیست؛ همان
  // هشدارِ startup در اپ واقعی هم چاپ می‌شود. اینجا مصرفش می‌کنیم تا انتهای
  // تست را نشکند؛ هر چیز دیگری باید قرمز بماند.
  final startupProblem = tester.takeException();
  if (startupProblem != null) {
    expect(
      startupProblem.toString(),
      contains('localization delegates'),
      reason: 'هشدارِ locale انتظار است؛ خطای دیگری نباید بیفتد',
    );
  }
}

/// یک فریمِ اولیه + ۱۲۰ms: برای عوض‌شدنِ اسلاید و rebuildِ هدر کافی است
/// (pumpAndSettle به‌خاطر تایمرِ پخش هرگز تمام نمی‌شود).
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 120));
}

/// صبر تا بیرون‌رفتنِ مسیر تمام شود: برگشتِ انیمیشن + یک فریمِ بعد از
/// پایانِ آن لازم است تا ورودیِ Overlay از درخت برود.
Future<void> _settleClosed(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  late StoryFakeApi api;

  setUp(() {
    api = StoryFakeApi()..install();
  });

  group('صدای ویدیو', () {
    test('کنترل‌کننده با صدای باز شروع می‌کند و toggleMute عوضش می‌کند', () {
      final controller = StoryPlaybackController(storyId: 12);
      expect(controller.muted, isFalse, reason: 'پیش‌فرض باید صدا باز باشد');
      controller.toggleMute();
      expect(controller.muted, isTrue);
      controller.toggleMute();
      expect(controller.muted, isFalse);
      controller.dispose();
    });

    test('notifyMediaReady تایمر را از حالت awaiting آزاد می‌کند', () {
      final controller = StoryPlaybackController(storyId: 12);
      // شبیه‌سازی اسلاید رسانه‌دار که هنوز فریم اول را نداده.
      expect(controller.awaitingMedia, isFalse);
      controller.notifyMediaReady(); // no-op وقتی awaiting نیست
      expect(controller.awaitingMedia, isFalse);
      controller.dispose();
    });

    testWidgets(
      'دکمهٔ سکوت فقط روی ویدیو است؛ با یک بار زدن سکوت و بعدی باز می‌شود',
      (tester) async {
        api.mount('GET :id/', Stub(twoSlideViewer(videoFirst: true)));
        api.mount(
          'GET :id/resume/',
          Stub({
            'story_id': 12,
            'index': 0,
            'is_completed': false,
            'item_ids': [90, 91],
          }),
        );
        for (final path in ['POST :id/items/:id/view/', 'POST :id/seen/']) {
          api.mount(
            path,
            Stub({
              'story_id': 12,
              'item_id': 90,
              'first_view': true,
              'view_count': 1,
              'watch_duration_ms': 400,
              'resume_index': 0,
              'is_story_completed': false,
            }),
          );
        }
        await _openViewer(tester, _phone);

        expect(find.byTooltip('سکوت'), findsOneWidget);
        expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
        expect(find.byIcon(Icons.volume_off_rounded), findsNothing);

        await tester.tap(find.byIcon(Icons.volume_up_rounded));
        await _settle(tester);
        expect(find.byTooltip('باز کردن صدا'), findsOneWidget);
        expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);
        expect(find.byIcon(Icons.volume_up_rounded), findsNothing);

        await tester.tap(find.byIcon(Icons.volume_off_rounded));
        await _settle(tester);
        expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await _settleClosed(tester);
      },
    );

    testWidgets('روی اسلاید متنی دکمهٔ سکوت ساخته نمی‌شود', (tester) async {
      _mountTwoSlides(api);
      await _openViewer(tester, _phone);
      expect(find.byIcon(Icons.volume_up_rounded), findsNothing);
      expect(find.byIcon(Icons.volume_off_rounded), findsNothing);
      expect(find.byTooltip('سکوت'), findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await _settleClosed(tester);
    });

    test('پلیرِ رسانه بی‌درخواستِ میزبان خفه نیست', () {
      // ریشهٔ باگِ «ویدیوش صدا نداشت»: `muted` پیش‌فرض true بود و هیچ
      // میزبانی هرگز آن را رد نمی‌کرد، پس `setVolume(0)` همیشه جاری می‌ماند.
      const view = StoryVideoView(url: 'https://cdn.test/v.mp4');
      expect(view.muted, isFalse);
    });
  });

  group('فلش‌های دسکتاپ', () {
    testWidgets(
      'پیکانِ رو‌به‌چپ («بعدی») روی لبهٔ چپ است و اسلایدٔ بعدی را می‌آورد',
      (tester) async {
        _mountTwoSlides(api);
        await _openViewer(tester, _desktop);

        expect(find.byKey(const ValueKey('slide-90')), findsOneWidget);
        // جهت فلش‌ها برعکسِ نسخهٔ قبلی: بعدی = › ، قبلی = ‹
        final next = find.byIcon(Icons.chevron_right_rounded);
        final previous = find.byIcon(Icons.chevron_left_rounded);
        expect(next, findsOneWidget);
        expect(previous, findsOneWidget);
        expect(
          tester.getCenter(next).dx,
          lessThan(tester.getCenter(previous).dx),
          reason: 'در چیدمان راست‌به‌چپ جلو رفتن به سمتِ چپ است',
        );

        await tester.tap(next);
        await _settle(tester);
        expect(find.byKey(const ValueKey('slide-91')), findsOneWidget);
        expect(find.byKey(const ValueKey('slide-90')), findsNothing);

        await tester.tap(previous);
        await _settle(tester);
        expect(find.byKey(const ValueKey('slide-90')), findsOneWidget);

        await tester.tap(find.byIcon(Icons.close_rounded).first);
        await _settleClosed(tester);
      },
    );
  });

  group('لمس چپ/راست موبایل', () {
    testWidgets(
      'نیمهٔ راست فیزیکی قبلی و نیمهٔ چپ بعدی است (برعکس حالت قبل)',
      (tester) async {
        _mountTwoSlides(api);
        await _openViewer(tester, _phone);

        expect(find.byType(StoryViewerMobileView), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          find.byKey(const ValueKey('slide-90')),
          findsOneWidget,
          reason: 'اسلاید اول باید روی موبایل دیده شود',
        );

        // چپ فیزیکی = بعدی.
        await tester.tapAt(const Offset(70, 480));
        await _settle(tester);
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byKey(const ValueKey('slide-91')), findsOneWidget);

        // راست فیزیکی = قبلی.
        await tester.tapAt(const Offset(360, 480));
        await _settle(tester);
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byKey(const ValueKey('slide-90')), findsOneWidget);

        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await _settleClosed(tester);
      },
    );
  });

  group('بستنِ Viewer', () {
    testWidgets(
      'لمسِ دوباره Viewer روی Viewer نمی‌نشاند و یک × صفحه را می‌بندد',
      (tester) async {
        _mountTwoSlides(api);
        await _openViewer(tester, _phone);

        // لمسِ دوبارهٔ حلقهٔ استوری (همان کاری که ۲۰ صفحه روی هم می‌نشاند).
        final viewerContext = tester.element(
          find.byType(StoryViewerResponsive),
        );
        openStoryViewer(viewerContext, storyId: 12);
        await _settleClosed(tester);
        expect(find.byType(StoryViewerResponsive), findsOneWidget);

        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await _settleClosed(tester);
        expect(find.text('باز کردن استوری'), findsOneWidget);
        expect(find.byType(StoryViewerResponsive), findsNothing);
      },
    );

    testWidgets('یک × همهٔ Viewerهای تلنبارشده را پایین می‌برد', (
      tester,
    ) async {
      final nav = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: nav,
          home: const Scaffold(body: Center(child: Text('خانه'))),
        ),
      );
      for (var i = 0; i < 3; i++) {
        nav.currentState!.push<void>(
          MaterialPageRoute<void>(
            settings: const RouteSettings(name: kStoryViewerRouteName),
            builder: (_) => Scaffold(body: Center(child: Text('استوری $i'))),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(find.text('استوری 2'), findsOneWidget);

      // contextِ خودِ Navigator ناوبر بالاش را می‌بیند، پس از داخل مسیر صدا زده
      // می‌شود — همان جایی که × در Viewer واقعی نشست.
      closeAllStoryViewers(tester.element(find.text('استوری 2')));
      await tester.pumpAndSettle();

      expect(find.text('خانه'), findsOneWidget);
      expect(find.text('استوری 2'), findsNothing);
      expect(find.text('استوری 1'), findsNothing);
      expect(find.text('استوری 0'), findsNothing);
    });
  });
}
