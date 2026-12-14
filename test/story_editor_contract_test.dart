// test/story_editor_contract_test.dart
//
// قرارداد ادیتور با سرور — همان چهار قانونی که `story_editor_controller.dart`
// به آن سوگند خورده: واژگان/حد/بوم از `meta/`، نوشتنِ فقط کلیدهای دست‌خورده
// با `version` سرور، رسانه فقط با `asset_id`ِ پاسخ آپلود، و هیچ هویت خامی در
// هیچ درخواستی.
//
// این‌جا UI رندر نمی‌شود؛ هدف دقیقاً همان «سند در مقابل سیم» است، پس هیچ
// فیکسچری از خودِ تست نساخته‌ایم — بدنه‌ها از story_fixture.dart می‌آیند.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_controller.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';

import 'story_fixture.dart';

const StoryScope _scope = StoryScope(centerId: 4, regionId: -1);

void main() {
  late StoryFakeApi server;
  final controllers = <StoryEditorController>[];

  StoryEditorController editor({int? storyId}) {
    final c = StoryEditorController(
      scope: _scope,
      storyId: storyId,
      api: StoryApiService(),
      // ذخیرهٔ خودکار در تست فعال نمی‌شود؛ هر نوشتن را خودِ تست صدا می‌زند.
      autosaveAfter: const Duration(days: 1),
    );
    controllers.add(c);
    return c;
  }

  /// پاسخ‌های یک استوری موجود (نسخهٔ ۷، یک اسلایدِ متن با یک لایه).
  void mountExisting({
    int maxLayers = 12,
    int maxItems = 20,
    int defaultDurationMs = 5000,
  }) {
    server.mount(
      'GET meta/',
      Stub(
        metaPayload(
          maxLayers: maxLayers,
          maxItems: maxItems,
          defaultDurationMs: defaultDurationMs,
        ),
      ),
    );
    server.mount('GET admin/stories/:id/', Stub(storyRow()));
    server.mount(
      'GET admin/stories/:id/items/',
      Stub([
        itemRow(
          editorState: slideDoc(
            layers: [
              {
                'id': 'el1',
                'type': 'TEXT',
                'x': 0.1,
                'y': 0.2,
                'width': 0.8,
                'height': 0.1,
                'z_index': 1,
                'text': 'متن سرور',
              },
            ],
          ),
        ),
      ]),
    );
    server.mount('PATCH admin/stories/:id/', Stub(storyRow(version: 8)));
    server.mount('POST admin/stories/:id/items/', Stub(itemRow()));
  }

  setUp(() {
    server = StoryFakeApi()..install();
  });

  tearDown(() {
    for (final c in controllers) {
      c.dispose();
    }
    controllers.clear();
  });

  group('واژگان و حدّها از سرور', () {
    test('استوری تازه از meta پر می‌شود: مخاطب، برچسب، بوم و مدت', () async {
      server.mount(
        'GET meta/',
        Stub(
          metaPayload(
            canvasWidth: 720,
            canvasHeight: 1280,
            defaultDurationMs: 4321,
          ),
        ),
      );
      final c = editor();
      await c.load();

      expect(c.saveStatus, StorySaveStatus.saved);
      expect(c.loading, isFalse);
      // اولین گزینهٔ سرور، بی‌آنکه ادیتور چیزی را ترجمه یا حدس بزند.
      expect(c.audienceType, 'ALL');
      expect(c.statusLabel, 'پیش‌نویس');
      expect(c.status, 'DRAFT');

      final slide = c.slides.single;
      expect(slide.durationMs, 4321);
      expect(slide.transition, 'NONE');
      expect(slide.canvas['width'], 720);
      expect(slide.canvas['height'], 1280);
      expect(slide.layers, isEmpty);
      // هیچ نوشتنی پیش از درخواست کاربر نمی‌رود.
      expect(server.to('POST admin/stories/'), isEmpty);
    });

    test('استوری موجود همهٔ قلم‌های نوشتنی را از سرور می‌خواند', () async {
      mountExisting();
      final c = editor(storyId: 12);
      await c.load();

      expect(c.title, 'استوری سرور');
      expect(c.description, 'توضیح سرور');
      expect(c.audienceType, 'ALL');
      expect(c.audienceRules, {'gender': 'female'});
      expect(c.priority, 2);
      expect(c.sortOrder, 9);
      expect(c.isActive, isTrue);
      expect(c.reactionsEnabled, isTrue);
      expect(c.serverVersion, 7);
      expect(c.effectiveStatus, 'DRAFT');
      expect(c.slides.single.layers.single['text'], 'متن سرور');
      expect(c.slides.single.dirty, isFalse);
    });

    test('سقف اسلاید از meta.limits.max_items می‌آید، نه عدد محلی', () async {
      server.mount('GET meta/', Stub(metaPayload(maxItems: 2)));
      final c = editor();
      await c.load();

      expect(c.addSlide(), isTrue);
      expect(c.addSlide(), isFalse);
      expect(c.saveError, contains('2'));
      expect(c.slides, hasLength(2));
    });
  });

  group('لایه‌ها', () {
    test('لایهٔ نیازمندِ منبع بی‌asset_id ساخته نمی‌شود', () async {
      mountExisting();
      final c = editor(storyId: 12);
      await c.load();
      final slide = c.slides.single;

      expect(c.addLayer('IMAGE'), isFalse);
      expect(c.addLayer('STICKER', fields: const {'asset_id': ''}), isFalse);
      expect(c.addLayer('MENTION'), isFalse);
      expect(slide.layers, hasLength(1));

      expect(
        c.addLayer(
          'IMAGE',
          fields: const {'asset_id': 'as-1', 'src': 'https://cdn.test/x.png'},
        ),
        isTrue,
      );
      final added = slide.layers.last;
      expect(added['type'], 'IMAGE');
      expect(added['asset_id'], 'as-1');
      expect(added['src'], 'https://cdn.test/x.png');
      // لایهٔ تازه همیشه جلوی همه می‌آید.
      expect(added['z_index'], 2);
      expect(c.selectedLayerId, '${added['id']}');
    });

    test('سقف لایه از meta.limits.max_layers خوانده می‌شود', () async {
      mountExisting(maxLayers: 2);
      final c = editor(storyId: 12);
      await c.load();

      expect(c.addLayer('TEXT'), isTrue);
      expect(c.addLayer('SHAPE'), isFalse);
      expect(c.saveError, contains('2'));
      expect(c.slides.single.layers, hasLength(2));
    });

    test('بازگشت/برگشت هم سربرگ و هم سند را برمی‌گرداند', () async {
      mountExisting();
      final c = editor(storyId: 12);
      await c.load();

      c.setTitle('عنوان تازه');
      c.addLayer('TEXT');
      expect(c.slides.single.layers, hasLength(2));
      expect(c.title, 'عنوان تازه');

      // هر نوشتن یک قدم است؛ پس undo فقط آخرین قدم (لایه) را برمی‌گرداند.
      c.undo();
      expect(c.slides.single.layers, hasLength(1));
      expect(c.title, 'عنوان تازه');

      // قدمِ سربرگ هم واقعاً سربرگ را برمی‌گرداند (باگِ پیشین: هرگز نمی‌گشت).
      c.undo();
      expect(c.slides.single.layers, hasLength(1));
      expect(c.title, 'استوری سرور');

      c.redo();
      expect(c.title, 'عنوان تازه');
      expect(c.slides.single.layers, hasLength(1));

      c.redo();
      expect(c.slides.single.layers, hasLength(2));
      expect(c.title, 'عنوان تازه');
    });
  });

  group('نوشتن روی سیم', () {
    test('بدون هیچ تغییری، save یک نوشتن هم نمی‌فرستد', () async {
      mountExisting();
      final c = editor(storyId: 12);
      await c.load();
      server.clearCalls();

      expect(await c.save(), isTrue);
      expect(
        server.calls.where((o) => o.method != 'GET'),
        isEmpty,
        reason: 'ذخیرهٔ بی‌دليل نسخهٔ سرور را بی‌جهت جلو نمی‌برد',
      );
    });

    test('فقط کلید دست‌خورده با version سرور PATCH می‌شود', () async {
      mountExisting();
      final c = editor(storyId: 12);
      await c.load();

      c.setDescription('توضیح تازه');
      expect(await c.save(), isTrue);

      final body = server.bodyOf(server.call('PATCH admin/stories/:id/'));
      expect(body.keys, {'description', 'version'});
      expect(body['description'], 'توضیح تازه');
      expect(body['version'], 7);
      // پاسخ سرور منبع حقیقت است: نسخه از همان پاسخ خوانده می‌شود.
      expect(c.serverVersion, 8);
    });

    test('اسلاید با همان قرارداد editor_state و order نوشته می‌شود', () async {
      mountExisting();
      final c = editor(storyId: 12);
      await c.load();

      c.addLayer('TEXT');
      expect(await c.save(), isTrue);

      final body = server.bodyOf(server.call('POST admin/stories/:id/items/'));
      // اسلاید از سرور آمده، پس «id» هم در بدنهٔ نوشتن می‌آید.
      // `media_start_ms` پنجرهٔ زمانیِ همان فایل است (ویدیوی بلند → چند اسلاید).
      expect(body.keys, {
        'id',
        'item_type',
        'order',
        'duration',
        'media_start_ms',
        'transition',
        'is_active',
        'editor_state',
        'cta_label',
        'cta_target_type',
        'cta_target_value',
      });
      expect(body['id'], 90);
      expect(body['order'], 1);
      expect(body['media_start_ms'], 0);
      final doc = body['editor_state'] as Map<String, dynamic>;
      expect((doc['layers'] as List), hasLength(2));
    });

    test('تغییر نوع اسلاید، همان اسلاید را دوباره روی سیم می‌فرستد', () async {
      mountExisting();
      server.mount(
        'GET admin/stories/:id/items/',
        Stub([itemRow(itemType: 'IMAGE')]),
      );
      final c = editor(storyId: 12);
      await c.load();
      server.clearCalls();

      c.setSlideType(c.slides.single, 'VIDEO');
      expect(await c.save(), isTrue);

      // نوع تنها قلمِ دست‌خورده است؛ اگر اسلاید «کثیف» نشود `_flush` ردش
      // می‌کند، سرور IMAGE را نگه می‌دارد و ادمین می‌بیند که منو تغییر نمی‌کند.
      final body = server.bodyOf(server.call('POST admin/stories/:id/items/'));
      expect(body['id'], 90);
      expect(body['item_type'], 'VIDEO');
      expect(c.slides.single.itemType, 'VIDEO');
      expect(c.slides.single.dirty, isFalse);
    });

    test('جابه‌جایی اسلاید تنها از /items/reorder/ رد می‌شود', () async {
      mountExisting();
      server.mount(
        'GET admin/stories/:id/items/',
        Stub([itemRow(id: 90), itemRow(id: 91, order: 2)]),
      );
      server.mount(
        'POST admin/stories/:id/items/reorder/',
        Stub([itemRow(id: 91), itemRow(id: 90, order: 2)]),
      );
      final c = editor(storyId: 12);
      await c.load();
      expect(c.slides, hasLength(2));

      c.moveSlide(0, 1);
      expect(await c.save(), isTrue);

      final body = server.bodyOf(
        server.call('POST admin/stories/:id/items/reorder/'),
      );
      expect(body['item_ids'], [91, 90]);
    });

    test(
      'آپلود تصویر، فایل را با فیلدهای اعلام‌شده می‌فرستد و src را از سرور می‌گیرد',
      () async {
        mountExisting();
        server.mount('POST admin/stories/:id/uploads/', Stub(uploadPayload()));
        final c = editor(storyId: 12);
        await c.load();

        final task = await c.startUpload(
          slide: c.slides.single,
          mediaType: 'image',
          target: StoryUploadTarget.layerImage,
          bytes: Uint8List.fromList(const [1, 2, 3, 4]),
          filename: 'x.png',
        );

        expect(task!.error, isNull);
        final request = server.call('POST admin/stories/:id/uploads/');
        final body = server.bodyOf(request);
        expect(body.keys, {'file', 'media_type'});
        expect(body['media_type'], 'IMAGE');
        expect(request.queryParameters['center_id'], 4);

        final layer = c.slides.single.layers.last;
        expect(layer['type'], 'IMAGE');
        expect(layer['asset_id'], 'as-1');
        // مسیر محلی هرگز در سند نمی‌نشیند؛ فقط همان URL که سرور داد.
        expect(layer['src'], 'https://cdn.test/media/full.png');
      },
    );

    test('تصویرِ اسلاید با کدِ دارایی نوشته می‌شود، نه با مسیر فایل', () async {
      mountExisting();
      server.mount('POST admin/stories/:id/uploads/', Stub(uploadPayload()));
      final c = editor(storyId: 12);
      await c.load();
      server.clearCalls();

      final task = await c.startUpload(
        slide: c.slides.single,
        mediaType: 'image',
        target: StoryUploadTarget.slideMedia,
        bytes: Uint8List.fromList(const [1, 2, 3, 4]),
        filename: 'x.png',
      );
      expect(task!.error, isNull);
      expect(c.slides.single.imageAssetId, 'as-1');
      expect(server.to('POST admin/stories/:id/uploads/').length, 1);
      expect(server.to('POST admin/stories/:id/items/'), isEmpty);

      expect(await c.save(), isTrue);
      final body = server.bodyOf(server.call('POST admin/stories/:id/items/'));
      expect(body['source_image'], 'as-1');
      expect(body.containsKey('source_video'), isFalse);
      // ادیتور URL را برای نمایش نگه می‌دارد؛ آنچه روی سیم می‌رود کد است.
      expect(body.values, isNot(contains('https://cdn.test/media/full.png')));
    });

    test(
      'ویدیوی اسلاید محلی می‌نشیند؛ ذخیرهٔ سند تا save/انتشار موکول است',
      () async {
        mountExisting();
        server.mount(
          'POST admin/stories/:id/uploads/',
          Stub(
            uploadPayload(
              mediaType: 'video',
              url: 'https://cdn.test/media/clip.mp4',
            ),
          ),
        );
        final c = editor(storyId: 12);
        await c.load();
        server.clearCalls();

        final task = await c.startUpload(
          slide: c.slides.single,
          mediaType: 'video',
          target: StoryUploadTarget.slideMedia,
          bytes: Uint8List.fromList(const [1, 2, 3, 4]),
          filename: 'clip.mp4',
          declaredDurationMs: 4200,
        );
        expect(task!.error, isNull);
        expect(c.slides.single.videoAssetId, 'as-1');
        expect(c.slides.single.videoUrl, 'https://cdn.test/media/clip.mp4');
        // آپلود فایل هست؛ نوشتن آیتم فقط با save.
        expect(server.to('POST admin/stories/:id/uploads/').length, 1);
        expect(server.to('POST admin/stories/:id/items/'), isEmpty);

        expect(await c.save(), isTrue);
        final body = server.bodyOf(server.call('POST admin/stories/:id/items/'));
        expect(body['source_video'], 'as-1');
        expect(body.containsKey('source_image'), isFalse);
      },
    );
  });

  group('گذارها و قفل خوش‌بینانه', () {
    test('انتشار version سرور را می‌برد و وضعیت را از پاسخ می‌خواند', () async {
      mountExisting();
      server.mount(
        'POST admin/stories/:id/publish/',
        Stub(
          storyRow(
            status: 'PUBLISHED',
            statusLabel: 'منتشرشده',
            effectiveStatus: 'PUBLISHED',
            version: 8,
          ),
        ),
      );
      final c = editor(storyId: 12);
      await c.load();

      expect(await c.publish(), isTrue);
      final body = server.bodyOf(
        server.call('POST admin/stories/:id/publish/'),
      );
      expect(body['version'], 7);
      expect(c.status, 'PUBLISHED');
      expect(c.statusLabel, 'منتشرشده');
      expect(c.serverVersion, 8);
    });

    test(
      'انتشار در میانهٔ یک ذخیرهٔ در جریان، اسلایدِ تازه را جا نمی‌گذارد',
      () async {
        // گزارش ادمین: «اسلاید فعال نداریم» با اینکه اسلاید روی صفحه بود —
        // چون publish ذخیرهٔ در جریان را رها می‌کرد و زودتر از اسلاید می‌رفت.
        mountExisting();
        server.mount(
          'POST admin/stories/:id/items/',
          Stub(
            itemRow(id: 91, storyVersion: 8),
            delay: const Duration(milliseconds: 60),
          ),
        );
        server.mount(
          'POST admin/stories/:id/publish/',
          Stub(
            storyRow(status: 'PUBLISHED', statusLabel: 'منتشرشده', version: 8),
          ),
        );
        final c = editor(storyId: 12);
        await c.load();

        expect(c.addSlide(), isTrue);
        final firstSave = c.save();
        final published = await c.publish();
        await firstSave;

        expect(published, isTrue);
        final keys = server.calls.map(storyRouteKey).toList();
        expect(
          keys.where((k) => k == 'POST admin/stories/:id/items/'),
          hasLength(1),
        );
        // نسخه‌ای که انتشار می‌ببرد همان ۸ است که نوشتنِ اسلاید برگرداند؛
        // یعنی فلوش تمام شده بود، نه اینکه انتشار پشتِ آن رها شده باشد.
        expect(
          server.bodyOf(
            server.call('POST admin/stories/:id/publish/'),
          )['version'],
          8,
          reason: 'انتشار باید پس از نشستنِ اسلایدِ تازه روی سرور برود',
        );
        // اسلایدِ تازه هم شناسهٔ سرور را گرفته و پاک است، نه دوباره نوشتنی.
        expect(c.slides.last.id, 91);
        expect(c.slides.every((s) => !s.dirty), isTrue);
      },
    );

    test('۴۰۹ نسخهٔ سرور را لو نمی‌دهد بلکه پیام می‌سازد', () async {
      mountExisting();
      server.mount(
        'POST admin/stories/:id/publish/',
        const Stub.error(
          'نسخهٔ تازه‌تر روی سرور است',
          status: 409,
          code: 'STORY_VERSION_CONFLICT',
          details: {'server_version': 9},
        ),
      );
      final c = editor(storyId: 12);
      await c.load();

      expect(await c.publish(), isFalse);
      expect(c.saveStatus, StorySaveStatus.failed);
      expect(c.conflictMessage, contains('9'));
      // سند محلی نمی‌سوزد: نسخهٔ دست ادیتور تا نخواندن پاسخ تازه همان می‌ماند.
      expect(c.serverVersion, 7);
    });

    test('گیت انتشار بلاکرها را از سرور می‌گیرد، نه از شرط محلی', () async {
      mountExisting();
      server.mount(
        'GET admin/stories/:id/publish-check/',
        Stub(
          publishCheckPayload(
            blockers: const ['اسلاید بدون رسانهٔ معتبر', 'مخاطب انتخاب نشده'],
          ),
        ),
      );
      final c = editor(storyId: 12);
      await c.load();

      expect(await c.checkPublish(), hasLength(2));
      expect(c.publishBlockers.first, 'اسلاید بدون رسانهٔ معتبر');
    });

    test('اعمال قالب اسلایدها را دوباره از سرور می‌خواند', () async {
      mountExisting();
      final c = editor(storyId: 12);
      await c.load();
      expect(c.slides.single.id, 90);

      server.mount(
        'POST admin/stories/:id/apply-template/',
        Stub(storyRow(version: 9, sourceTemplateId: 5)),
      );
      server.mount(
        'GET admin/stories/:id/items/',
        Stub([itemRow(id: 201), itemRow(id: 202, order: 2)]),
      );

      expect(await c.applyTemplate(5), isTrue);
      expect(c.slides.map((s) => s.id), [201, 202]);
      expect(c.slides.every((s) => s.dirty), isFalse);
      expect(c.sourceTemplateId, 5);
      expect(c.serverVersion, 9);
    });

    test('«ذخیره به‌عنوان قالب» از مسیر سرور می‌رود، نه کپی محلی', () async {
      mountExisting();
      server.mount(
        'POST admin/templates/from-story/',
        Stub(templateRow(title: 'قالب از اسلاید')),
      );
      final c = editor(storyId: 12);
      await c.load();

      expect(
        await c.saveSlideAsTemplate(
          c.slides.single,
          title: 'قالب از اسلاید',
          category: 'ANNOUNCE',
        ),
        isTrue,
      );
      final body = server.bodyOf(
        server.call('POST admin/templates/from-story/'),
      );
      expect(body['item_id'], 90);
      expect(body['category'], 'ANNOUNCE');
      expect(body.keys, containsAll(<String>['item_id', 'title', 'category']));
    });
  });

  group('حالت فقط‌خواندنی', () {
    test(
      'بدون اجازهٔ ویرایش، نه سند تغییر می‌کند نه درخواستی می‌رود',
      () async {
        mountExisting();
        server.mount('GET meta/', Stub(metaPayload(canEdit: false)));
        final c = editor(storyId: 12);
        await c.load();
        server.clearCalls();

        expect(c.isReadOnly, isTrue);
        c.setTitle('بی‌اثر');
        expect(c.title, 'استوری سرور');
        expect(c.addLayer('TEXT'), isFalse);
        expect(c.addSlide(), isFalse);
        expect(c.canUndo, isFalse);
        expect(await c.save(), isFalse);
        expect(c.slides.single.layers, hasLength(1));
        expect(server.calls.where((o) => o.method != 'GET'), isEmpty);
      },
    );

    test('استوری بایگانی‌شده قفل است', () async {
      mountExisting();
      server.mount(
        'GET admin/stories/:id/',
        Stub(
          storyRow(
            status: 'ARCHIVED',
            statusLabel: 'بایگانی‌شده',
            effectiveStatus: 'ARCHIVED',
          ),
        ),
      );
      final c = editor(storyId: 12);
      await c.load();

      expect(c.isArchived, isTrue);
      expect(c.readOnlyReason, 'استوری بایگانی‌شده قابل‌ویرایش نیست.');
      c.removeLayer('el1');
      expect(c.slides.single.layers, hasLength(1));
    });
  });

  group('حفظ هویت', () {
    test('هیچ درخواستی شناسهٔ خام کاربر یا بیننده نمی‌فرستد', () async {
      mountExisting();
      server.mount('POST admin/stories/:id/uploads/', Stub(uploadPayload()));
      server.mount(
        'POST admin/stories/:id/publish/',
        Stub(storyRow(status: 'PUBLISHED', version: 8)),
      );
      final c = editor(storyId: 12);
      await c.load();

      c.setTitle('عنوان تست');
      await c.save();
      c.addLayer('TEXT');
      await c.startUpload(
        slide: c.slides.single,
        mediaType: 'image',
        target: StoryUploadTarget.background,
        bytes: Uint8List.fromList(const [9]),
      );
      await c.publish();

      const forbidden = {
        'user_id',
        'customer_id',
        'author_id',
        'staff_id',
        'viewer_id',
        'role_id',
        'created_by',
      };
      expect(server.calls, isNotEmpty);
      for (final o in server.calls) {
        final keys = server.sentKeys(o);
        expect(
          keys.intersection(forbidden),
          isEmpty,
          reason: '${storyRouteKey(o)} هویت خام فرستاد',
        );
      }
    });
  });
}
