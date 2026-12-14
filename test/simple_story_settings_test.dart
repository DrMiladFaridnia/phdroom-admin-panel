// test/simple_story_settings_test.dart
//
// درِ ورود به استوری — دو چیز که از ادیتور *بیرون* رفته‌اند:
//  • دیالوگ تنظیمات (عنوان، مخاطب، زمان انتشار، مدت نمایش)
//  • «استوری‌های فعال من»: انتخاب یک استوریِ باز تا اسلایدِ تازه به *همان*
//    استوری اضافه شود، نه اینکه یک استوریِ کاملِ تازه ساخته شود.
//
// قانونِ تست‌های استوری همان «قرارداد روی سیم» است: چیزی که ثابت می‌شود بدنهٔ
// درخواستی است که سرور می‌بیند (`title`/`audience_type`/`role_target_ids`/
// `starts_at`/`ends_at`)، نه متنِ روی صفحه. سرور از `story_fixture.dart` می‌آید
// که آینهٔ `stories/api` است.

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_controller.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_canvas.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_entry.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_settings_dialog.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_toolbar.dart';
import 'package:smart_admin_app/shared/story/widgets/story_engine/story_engine.dart' show StoryCanvas;
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';

import 'story_fixture.dart';

const Size _phone = Size(390, 844);

late StoryFakeApi _server;
final List<int?> _dialogResults = <int?>[];
final List<StoryEditorController> _editors = <StoryEditorController>[];

/// سرورِ استوری + بدنهٔ خامِ رجیستری `/access/roles/` (پوششِ پروژه ندارد).
class _Router implements HttpClientAdapter {
  _Router(this.api, this.raw);

  final StoryFakeApi api;
  final Map<String, Object?> raw;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    for (final entry in raw.entries) {
      if (options.path.endsWith(entry.key)) {
        return Future.value(
          ResponseBody.fromString(
            jsonEncode(entry.value),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          ),
        );
      }
    }
    return api.handle(options, requestStream);
  }
}

void _mountReads({int storyId = 12}) {
  _server.mount('GET meta/', Stub(metaPayload()));
  _server.mount('POST admin/stories/', Stub(storyRow(id: storyId, version: 1)));
  _server.mount('GET admin/stories/', Stub(paged([storyRow(id: storyId)])));
  _server.mount('GET admin/stories/:id/', Stub(storyRow(id: storyId)));
  _server.mount(
    'GET admin/stories/:id/items/',
    Stub([itemRow(id: 90, storyId: storyId, editorState: slideDoc())]),
  );
  _server.mount(
    'PATCH admin/stories/:id/',
    Stub(storyRow(id: storyId, version: 2)),
  );
  _server.mount(
    'POST admin/stories/:id/items/',
    Stub(itemRow(id: 91, storyId: storyId, storyVersion: 2)),
  );
}

/// پوستهٔ تست: یک دکمه که یا دیالوگ تنظیمات را باز می‌کند (`viaEntry: false`)
/// یا کل درِ ورود به ادیتور را می‌رود (`viaEntry: true`) — همان مسیری که منو
/// می‌رود.
Future<void> _mountShell(WidgetTester tester, {required bool viaEntry}) async {
  tester.view.physicalSize = Size(viaEntry ? 1000 : _phone.width, 900);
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
        home: Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  if (viaEntry) {
                    await openSimpleStoryEditor(context);
                    return;
                  }
                  final result = await showSimpleStorySettingsDialog(context);
                  _dialogResults.add(result?.storyId);
                },
                child: const Text('شروع'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await _flush(tester);
}

Future<void> _flush(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.tap(target, warnIfMissed: false);
  await _flush(tester);
}

/// ضربه + عبور از کاری که شبکه می‌رود (ساختن استوری/خواندن فهرست).
Future<void> _tapNetwork(WidgetTester tester, Finder target) async {
  await tester.runAsync(() async {
    await tester.tap(target, warnIfMissed: false);
    await Future<void>.delayed(const Duration(milliseconds: 60));
  });
  await _flush(tester);
}

/// مخاطب کارتِ رادیویی بزرگ است؛ مستقیم روی برچسب می‌زنیم.
Future<void> _choose(
  WidgetTester tester,
  String itemLabel, {
  Finder? dropdown,
}) async {
  await _tap(tester, find.text(itemLabel).last);
  await tester.pumpAndSettle();
  await _flush(tester);
}

/// اسکرول تا هدف دیده شود — کارت‌های رادیویی بلندترند، پس پرشِ یک‌باره به
/// انتهای لیست ممکن است ویجتِ میانی را از درخت بیرون کند.
Future<void> _reveal(WidgetTester tester, Finder target) async {
  for (var i = 0; i < 12; i++) {
    if (target.evaluate().isNotEmpty) {
      await tester.ensureVisible(target.last);
      await _flush(tester);
      return;
    }
    final scrollable = find.descendant(
      of: find.byType(ListView).last,
      matching: find.byType(Scrollable),
    );
    if (scrollable.evaluate().isEmpty) return;
    final position = tester.state<ScrollableState>(scrollable.first).position;
    final next = (position.pixels + 180).clamp(0.0, position.maxScrollExtent);
    position.jumpTo(next);
    await _flush(tester);
    if (next >= position.maxScrollExtent) break;
  }
}

Future<void> _revealTap(WidgetTester tester, Finder target) async {
  await _reveal(tester, target);
  await _tap(tester, target);
}

Future<void> _revealTapNetwork(WidgetTester tester, Finder target) async {
  await _reveal(tester, target);
  await _tapNetwork(tester, target);
}

Map<String, dynamic> _createdStory() {
  final call = _server.call('POST admin/stories/');
  return _server.bodyOf(call);
}

void main() {
  setUp(() {
    _server = StoryFakeApi()..install();
    ApiClient().dio.httpClientAdapter = _Router(_server, {
      '/access/roles/': {
        'results': [
          {'id': 7, 'name': 'کارشناس ازدواج', 'code': 'MATCHMAKER'},
          {'id': 9, 'name': 'پشتیبان', 'code': 'SUPPORT'},
        ],
        'count': 2,
        'total_pages': 1,
        'current_page': 1,
      },
    });
    _mountReads();
    _dialogResults.clear();
  });

  tearDown(() {
    for (final editor in _editors) {
      editor.dispose();
    }
    _editors.clear();
  });

  group('دیالوگ تنظیمات (پیش از ادیتور)', () {
    testWidgets('عنوان + متقاضیان + ۳ روز همان‌ها به سرور می‌رود', (
      tester,
    ) async {
      await _mountShell(tester, viaEntry: false);
      await _tap(tester, find.text('شروع'));
      expect(find.text('تنظیمات استوری'), findsOneWidget);
      expect(find.text('مخاطب'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'تخفیف نوروز');
      await _flush(tester);
      await _revealTap(tester, find.text('متنی'));
      await _revealTap(tester, find.text('متقاضیان'));
      await _revealTap(tester, find.text('۳ روز'));
      await _tapNetwork(tester, find.text('ساخت و ادامه'));

      expect(_dialogResults, [12], reason: 'دیالوگ شناسهٔ استوری را برنگرداند');
      final body = _createdStory();
      expect(body['title'], 'تخفیف نوروز');
      expect(body['audience_type'], 'CUSTOMERS');
      expect(
        DateTime.parse('${body['ends_at']}').difference(DateTime.now().toUtc()),
        greaterThan(const Duration(hours: 71)),
        reason: '«۳ روز» پنجرهٔ نمایش را نساخت',
      );
    });

    testWidgets('کادر سازمان با نقشِ خاص → role_target_ids', (tester) async {
      await _mountShell(tester, viaEntry: false);
      await _tap(tester, find.text('شروع'));
      await tester.enterText(find.byType(TextField).first, 'هماهنگی');
      await _flush(tester);

      await _revealTap(tester, find.text('تصویری / ویدیویی'));
      await _revealTap(tester, find.text('کادر سازمان'));
      await _revealTapNetwork(tester, find.text('کارشناس ازدواج'));

      await _tapNetwork(tester, find.text('ساخت و ادامه'));
      final body = _createdStory();
      expect(body['audience_type'], 'STAFF');
      expect(body['role_target_ids'], [7]);
    });

    testWidgets('بی‌عنوان استوری ساخته نمی‌شود', (tester) async {
      await _mountShell(tester, viaEntry: false);
      await _tap(tester, find.text('شروع'));
      await _revealTap(tester, find.text('متنی'));
      await _tapNetwork(tester, find.text('ساخت و ادامه'));

      expect(
        _server.to('POST admin/stories/'),
        isEmpty,
        reason: 'سرور بی‌عنوان درخواست ساخت گرفت',
      );
      expect(find.text('تنظیمات استوری'), findsOneWidget);
      await _drain(tester);
    });
  });

  group('درِ منو: ادامهٔ استوریِ باز', () {
    testWidgets('«استوری‌های فعال من» همان استوری را ادامه می‌دهد', (
      tester,
    ) async {
      await _mountShell(tester, viaEntry: true);
      await _tap(tester, find.text('شروع'));
      expect(find.text('تنظیمات استوری'), findsOneWidget);

      await _revealTapNetwork(tester, find.text('استوری‌های فعال من'));
      expect(find.text('استوری سرور'), findsOneWidget);
      await _tap(tester, find.text('استوری سرور'));

      // ادیتور روی همان استوری باز شد — بی‌هیچ استوریِ تازه.
      expect(find.byType(SimpleStoryCanvas), findsOneWidget);
      // جابه‌جایی اسلاید در ادیتور نیست؛ فقط بوم فعلی.
      expect(find.byType(SimpleStorySlideBar), findsNothing);
      expect(
        find.byType(StoryCanvas),
        findsOneWidget,
        reason: 'تصویرکِ اسلایدها پایینِ ادیتور ساخته شد',
      );
      expect(
        _server.to('POST admin/stories/'),
        isEmpty,
        reason: 'انتخابِ استوریِ موجود استوریِ تازه ساخت',
      );
      final detail = _server.call('GET admin/stories/:id/');
      expect(detail.path, contains('/admin/stories/12/'));

      final canvas = tester.widget<SimpleStoryCanvas>(
        find.byType(SimpleStoryCanvas),
      );
      final editor = canvas.editor;
      _editors.add(editor);
      expect(editor.slides.length, 1);
      // UI اسلاید دوم ندارد؛ API کنترلر برای ادیتور پیشرفته باقی است.
      expect(find.byType(SimpleStorySlideBar), findsNothing);
      expect(
        _server.to('POST admin/stories/'),
        isEmpty,
        reason: 'انتخابِ استوریِ موجود استوریِ تازه ساخت',
      );
      _editors.clear();
    });

    test(
      'ادامهٔ آخرین استوریِ باز: تازه‌ترینِ باز، بی‌منقضی و بی‌بایگانی',
      () async {
        _server.mount(
          'GET admin/stories/',
          Stub(
            paged([
              storyRow(id: 30, status: 'DRAFT'),
              // منتشرشده ولی منقضی — ادامه‌پذیر نیست.
              storyRow(
                id: 41,
                status: 'PUBLISHED',
                endsAt: DateTime.now().subtract(const Duration(days: 2)),
              ),
              // منتشرشده و فعال، ولی از پیش بایگانی‌شده.
              storyRow(id: 35, status: 'PUBLISHED', isActive: false),
            ]),
          ),
        );
        final target = await simpleStoryContinueTarget(
          const StoryScope(centerId: 4, regionId: -1),
        );
        expect(target, 30);
        // هر دو وضعیتِ باز پرسیده شد (پیش‌نویس، سپس منتشرشده).
        final statuses = _server
            .to('GET admin/stories/')
            .map((call) => '${call.queryParameters['status']}')
            .toSet();
        expect(statuses, containsAll(<String>['DRAFT', 'PUBLISHED']));
      },
    );

    test('بی‌استوریِ باز، درِ منو واقعاً استوریِ تازه می‌سازد', () async {
      _server.mount('GET admin/stories/', Stub(paged(const [])));
      final target = await simpleStoryContinueTarget(
        const StoryScope(centerId: 4, regionId: -1),
      );
      expect(target, isNull);
    });
  });
}

/// اعلان‌های نگهبانِ تایمرِ پنهان‌شدن دارند؛ تا وقتشان نرسد تست با
/// «Timer is still pending» می‌شکند.
Future<void> _drain(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 10));
  await _flush(tester);
}
