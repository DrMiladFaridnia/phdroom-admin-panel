// test/story_viewer_header_test.dart
//
// هدر Viewer مطابق تصویر مرجح: آواتار + نام سازنده + زمان انتشار و × بستن —
// بدون سه‌نقطه، بدون شمارٔ اسلاید، بدون کادر کامنت. دسکتاپ هم فقط همان کادر
// وسط است؛ هیچ ستون کناری (تصویرک‌ها/استوری بعدی) نباید ساخته شود.
//
// داده از همان قرارداد `stories/api` می‌آید (`StoryFakeApi`)؛ ماشین حالتِ
// پخش واقعی تست می‌شود، نه چیدمان جعلی.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/story/pages/story_viewer_mobile_view.dart';

import 'story_fixture.dart';

const Size _phone = Size(430, 932);
const Size _desktop = Size(1536, 1024);

Map<String, dynamic> viewerPayload({
  String author = 'فاضل',
  String? avatar,
  DateTime? createdAt,
}) => {
  'story_id': 12,
  'title': 'انتخاب رشته و ثبت‌نام',
  'author_name': author,
  'author_avatar': avatar,
  'description': '',
  'reactions_enabled': false,
  'reaction_options': <Object>[],
  'starts_at': null,
  'ends_at': null,
  'created_at': (createdAt ?? DateTime.now()).toUtc().toIso8601String(),
  'index': 0,
  'is_completed': false,
  'items': [
    {
      'id': 90,
      'item_type': 'TEXT',
      'order': 1,
      'duration': 5000,
      'transition': 'NONE',
      'render': {
        ...slideDoc(),
        'media': {
          'image_url': null,
          'video_url': null,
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
    },
  ],
};

void _mountViewer(StoryFakeApi api, Map<String, dynamic> viewer) {
  api.mount('GET :id/', Stub(viewer));
  api.mount(
    'GET :id/resume/',
    Stub({
      'story_id': 12,
      'index': 0,
      'is_completed': false,
      'item_ids': [90],
    }),
  );
  api.mount(
    'POST :id/items/:id/view/',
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
  api.mount(
    'POST :id/seen/',
    Stub({
      'story_id': 12,
      'item_id': 90,
      'first_view': false,
      'view_count': 1,
      'watch_duration_ms': 400,
      'resume_index': 0,
      'is_story_completed': true,
    }),
  );
}

/// تایمرِ پخش هیچ‌وقت settle نمی‌شود؛ بازِ کردن با چند pump کوتاه کافی است.
Future<void> _openViewer(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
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
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 120));
}

void main() {
  late StoryFakeApi api;

  setUp(() {
    api = StoryFakeApi()..install();
  });

  testWidgets('موبایل — نام سازنده، زمان انتشار و آیکون پروفایلِ بدون تصویر', (
    tester,
  ) async {
    _mountViewer(api, viewerPayload());
    await _openViewer(tester, _phone);

    expect(find.text('فاضل'), findsOneWidget);
    expect(find.textContaining('امروز در'), findsOneWidget);
    expect(find.byIcon(Icons.person_rounded), findsOneWidget);
    // چیزهایی که تصویر مرجع ندارد:
    expect(find.byIcon(Icons.more_vert), findsNothing);
    expect(find.byIcon(Icons.more_horiz), findsNothing);
    expect(find.textContaining('اسلاید'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('موبایل — × صفحه را می‌بندد و گزارش تماشا می‌رود', (
    tester,
  ) async {
    _mountViewer(api, viewerPayload());
    await _openViewer(tester, _phone);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.text('باز کردن استوری'), findsOneWidget);
    expect(api.to('POST :id/items/:id/view/'), isNotEmpty);
  });

  testWidgets('دسکتاپ — فقط کادر وسط؛ بدون ستون کنار و بدون «اسلایدها»', (
    tester,
  ) async {
    _mountViewer(api, viewerPayload());
    await _openViewer(tester, _desktop);

    expect(find.text('فاضل'), findsOneWidget);
    expect(find.text('اسلایدها'), findsNothing);
    expect(find.textContaining('از ۱'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.close_rounded).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('سازندهٔ بی‌نام به عنوان استوری می‌افتد (نه رشتهٔ خالی)', (
    tester,
  ) async {
    _mountViewer(api, viewerPayload(author: ''));
    await _openViewer(tester, _phone);

    expect(find.text('انتخاب رشته و ثبت‌نام'), findsOneWidget);
    expect(find.byIcon(Icons.person_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  });
}
