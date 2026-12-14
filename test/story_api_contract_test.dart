// test/story_api_contract_test.dart
//
// قرارداد `StoryApiService` با `api/v1/stories/` — یعنی دقیقاً همان چیزی که
// روی سیم می‌رود: مسیر، کلیدهای query، کلیدهای بدنه و کد خطای ماشین‌خوان.
//
// چرا این تست جدا از تست ادیتور است: ادیتور تنها مصرف‌کنندهٔ سرویس نیست
// (Viewer، صفحهٔ ادمین و Analytics هر کدام مسیرهای خودشان را می‌زنند)، پس
// قرارداد باید سطحِ سرویس اثبات شود، نه سطحِ ویجت.
//
// بدنه‌ها از story_fixture.dart می‌آیند؛ در این فایل هیچ قرارداد تازه‌ای
// نوشته نمی‌شود.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';
import 'package:smart_admin_app/shared/story/widgets/story_bar/story_bar.dart';

import 'story_fixture.dart';

const StoryScope _adminScope = StoryScope(centerId: 4, regionId: 2);

/// هیچ کلید هویت خامی مجاز نیست؛ `role_target_id` و `source_template_id`
/// شناسهٔ رکورد کسب‌وکارند، نه هویت فرستنده.
const List<String> _forbiddenIdentity = [
  'user_id',
  'customer_id',
  'author_id',
  'staff_id',
  'viewer_id',
  'role_id',
  'created_by',
  'ip_address',
];

void main() {
  late StoryFakeApi server;
  late StoryApiService api;

  setUp(() {
    server = StoryFakeApi();
    server.install();
    api = StoryApiService();
  });

  group('مسیرهای بیننده', () {
    test('feed/ تنها مسیر فهرست است و قلمرو نمی‌فرستد', () async {
      server.mount(
        'GET feed/',
        // شمارها عمدتاً نابرابرِ طول فهرست‌اند: اگر پاسخ به «results» تقلیل
        // یابد هر دو صفر می‌شوند.
        Stub({'results': const [], 'count': 7, 'unseen_count': 2}),
      );

      final page = await api.feed(StoryScope.none);

      final o = server.call('GET feed/');
      expect(o.method, 'GET');
      expect(o.path, 'api/v1/stories/feed/');
      expect(o.queryParameters, isEmpty);
      expect(page.count, 7);
      expect(page.unseenCount, 2);
    });

    test('resume/ و seen/ روی خودِ استوری‌اند، نه زیرِ items/', () async {
      server.mount(
        'GET :id/resume/',
        Stub({
          'story_id': 12,
          'index': 2,
          'is_completed': false,
          'item_ids': const [90, 91, 92],
        }),
      );
      server.mount('POST :id/seen/', Stub(_progress()));

      final resume = await api.resume(12, StoryScope.none);
      await api.markSeen(12);

      expect(server.call('GET :id/resume/').path, 'api/v1/stories/12/resume/');
      expect(server.call('POST :id/seen/').path, 'api/v1/stories/12/seen/');
      expect(resume.index, 2);
      expect(resume.itemIds, [90, 91, 92]);
      // resume هیچ بدنه‌ای نمی‌فرستد؛ موقعیت بیننده را سرور می‌داند.
      expect(server.bodyOf(server.call('GET :id/resume/')), isEmpty);
    });

    test('view/ فقط زمان تماشا و تکمیل را می‌گوید', () async {
      server.mount('POST :id/items/:id/view/', Stub(_progress()));

      await api.recordItemView(12, 90, watchDurationMs: 3200, completed: true);

      final o = server.call('POST :id/items/:id/view/');
      expect(o.path, 'api/v1/stories/12/items/90/view/');
      expect(server.bodyOf(o).keys, {'watch_duration_ms', 'completed'});
      expect(server.bodyOf(o)['watch_duration_ms'], 3200);
      expect(server.bodyOf(o)['completed'], isTrue);
    });

    test('respond/react/cta هر کدام فقط کلیدهای خودی را می‌فرستند', () async {
      server.mount(
        'POST :id/items/:id/respond/',
        Stub({'accepted': true, 'element_id': 'p1', 'results': const []}),
      );
      server.mount(
        'POST :id/items/:id/react/',
        Stub({
          'element_id': '',
          'reaction_type': 'HEART',
          'counts': {'total': 1, 'by_type': const []},
        }),
      );
      server.mount('POST :id/items/:id/cta/', Stub({'event': 'CTA_CLICK'}));

      await api.respond(12, 90, elementId: 'p1', optionId: 'o2', kind: 'POLL');
      await api.react(12, 90, reactionType: 'HEART', elementId: 'l3');
      await api.clickCta(12, 90, elementId: 'cta1');

      expect(server.bodyOf(server.call('POST :id/items/:id/respond/')).keys, {
        'element_id',
        'option_id',
        'kind',
      });
      expect(server.bodyOf(server.call('POST :id/items/:id/react/')).keys, {
        'reaction_type',
        'element_id',
      });
      expect(server.bodyOf(server.call('POST :id/items/:id/cta/')).keys, {
        'element_id',
      });
    });

    test('پاک کردن واکنش DELETE است و کلیدهایش در query می‌روند', () async {
      server.mount('DELETE :id/items/:id/react/', Stub({'total': 0}));

      await api.clearReaction(12, 90, elementId: 'l3');

      final o = server.call('DELETE :id/items/:id/react/');
      expect(o.method, 'DELETE');
      expect(o.path, 'api/v1/stories/12/items/90/react/');
      expect(o.queryParameters['element_id'], 'l3');
      expect(server.bodyOf(o), isEmpty);
    });

    test('هیچ مسیر بیننده‌ای هویت خام یا قلمرو نمی‌فرستد', () async {
      server.mount('GET feed/', Stub({'results': const []}));
      server.mount('GET :id/', Stub({'id': 12, 'items': const []}));
      server.mount('GET :id/resume/', Stub({'story_id': 12}));
      server.mount('POST :id/seen/', Stub(_progress()));
      server.mount('POST :id/items/:id/view/', Stub(_progress()));
      server.mount('POST :id/items/:id/react/', Stub({'counts': const {}}));

      await api.feed(StoryScope.none);
      await api.story(12, StoryScope.none);
      await api.resume(12, StoryScope.none);
      await api.markSeen(12);
      await api.recordItemView(12, 90, watchDurationMs: 100);
      await api.react(12, 90, reactionType: 'LIKE');

      for (final o in server.calls) {
        expect(
          server.sentKeys(o).toSet().intersection(_forbiddenIdentity.toSet()),
          isEmpty,
          reason: '${o.path} هویت خام فرستاد',
        );
        expect(
          o.queryParameters.keys,
          isNot(contains('center_id')),
          reason: 'قلمرو از سرور خوانده می‌شود، نه از کلاینت',
        );
      }
    });
  });

  group('فهرست و چرخهٔ حیات ادمین', () {
    test('فیلترها فقط کلیدهای مجازِ بک‌اند به query می‌روند', () async {
      server.mount('GET admin/stories/', Stub(paged([storyRow()], count: 3)));

      final page = await api.listStories(
        _adminScope,
        filter: const StoryListFilter(
          status: 'PUBLISHED',
          audienceType: 'CUSTOMERS',
          scope: 'REGION',
          isFeatured: true,
          isActive: false,
          sourceTemplateId: 5,
          roleTargetId: 7,
          search: '  جشنواره  ',
          page: 2,
          pageSize: 25,
        ),
      );
      // یک سطر در صفحه، سه سطر در کل — شمارِ سرور گم نمی‌شود.
      expect(page.count, 3);
      expect(page.results, hasLength(1));

      final o = server.call('GET admin/stories/');
      expect(o.path, 'api/v1/stories/admin/stories/');
      expect(o.queryParameters.keys, {
        'center_id',
        'region_id',
        'status',
        'audience_type',
        'scope',
        'is_featured',
        'is_active',
        'source_template_id',
        'role_target_id',
        'search',
        'page',
        'page_size',
      });
      expect(o.queryParameters['search'], 'جشنواره');
      expect(o.queryParameters['center_id'], 4);
    });

    test('بدون فیلتر، تنها قلمرو می‌رود', () async {
      server.mount('GET admin/stories/', Stub(paged(const [])));

      await api.listStories(_adminScope);

      expect(server.call('GET admin/stories/').queryParameters.keys, {
        'center_id',
        'region_id',
      });
    });

    test('جستجوی فضای خالی هرگز ارسال نمی‌شود', () async {
      server.mount('GET admin/stories/', Stub(paged(const [])));

      await api.listStories(
        _adminScope,
        filter: const StoryListFilter(search: '   '),
      );

      expect(
        server.call('GET admin/stories/').queryParameters,
        isNot(contains('search')),
      );
    });

    test('سقف صفحه را سرور می‌زند، نه کلاینت', () async {
      server.mount('GET admin/stories/', Stub(paged(const [])));

      await api.listStories(
        _adminScope,
        filter: const StoryListFilter(pageSize: 500),
      );

      // سرویس عدد را عیناً می‌فرستد؛ `paginate()` آن را به ۱۰۰ می‌بَرَد.
      expect(
        server.call('GET admin/stories/').queryParameters['page_size'],
        500,
        reason: 'قضاوتِ سقف یک‌جا در بک‌اند می‌ماند',
      );
    });

    test('publish و schedule نسخهٔ سرور را با بدنه می‌برند', () async {
      server.mount('POST admin/stories/:id/publish/', Stub(storyRow()));
      server.mount('POST admin/stories/:id/schedule/', Stub(storyRow()));

      await api.publish(12, _adminScope, version: 7);
      await api.schedule(
        12,
        _adminScope,
        startsAt: DateTime.utc(2026, 9, 26, 6),
        endsAt: DateTime.utc(2026, 9, 30, 6),
        version: 7,
      );

      final pub = server.call('POST admin/stories/:id/publish/');
      expect(server.bodyOf(pub).keys, {'version'});
      expect(server.bodyOf(pub)['version'], 7);

      final sch = server.call('POST admin/stories/:id/schedule/');
      expect(server.bodyOf(sch).keys, {'starts_at', 'ends_at', 'version'});
      expect(server.bodyOf(sch)['starts_at'], '2026-09-26T06:00:00.000Z');
    });

    test(
      'schedule بدون پایان و بدون نسخه، هیچ کلید اضافه‌ای نمی‌فرستد',
      () async {
        server.mount('POST admin/stories/:id/schedule/', Stub(storyRow()));

        await api.schedule(
          12,
          _adminScope,
          startsAt: DateTime.utc(2026, 9, 26),
        );

        // `ends_at` و `version` هر دو حذف‌شدنی‌اند؛ نیامدنشان یعنی «پایانی
        // نامحدود و بدون بررسی قفل خوش‌بینانه».
        expect(
          server.bodyOf(server.call('POST admin/stories/:id/schedule/')).keys,
          {'starts_at'},
        );
      },
    );

    test('unpublish/archive/duplicate بدنهٔ خالی می‌فرستند', () async {
      for (final action in ['unpublish', 'archive', 'duplicate']) {
        server.mount('POST admin/stories/:id/$action/', Stub(storyRow()));
      }

      await api.unpublish(12, _adminScope);
      await api.archive(12, _adminScope);
      await api.duplicate(12, _adminScope);

      for (final action in ['unpublish', 'archive', 'duplicate']) {
        final o = server.call('POST admin/stories/:id/$action/');
        expect(o.path, 'api/v1/stories/admin/stories/12/$action/');
        expect(server.bodyOf(o), isEmpty);
      }
    });

    test('delete روی همان جزئیات و بدون بدنه است', () async {
      server.mount('DELETE admin/stories/:id/', Stub(const {}));
      server.mount('DELETE admin/stories/:id/items/:id/', Stub(const {}));

      await api.deleteStory(12, _adminScope);
      await api.deleteItem(12, 90, _adminScope);

      expect(
        server.call('DELETE admin/stories/:id/').path,
        'api/v1/stories/admin/stories/12/',
      );
      expect(
        server.call('DELETE admin/stories/:id/items/:id/').path,
        'api/v1/stories/admin/stories/12/items/90/',
      );
    });

    test('تداخل قفل خوش‌بینانه کد و نسخهٔ سرور را برمی‌گرداند', () async {
      server.mount(
        'POST admin/stories/:id/publish/',
        Stub.error(
          'نسخهٔ شما با سرور هم‌زمان نیست',
          status: 409,
          code: 'STORY_VERSION_CONFLICT',
          details: {'server_version': 9},
        ),
      );

      Object? error;
      try {
        await api.publish(12, _adminScope, version: 7);
      } catch (e) {
        error = e;
      }

      expect(error, isA<CommerceApiException>());
      final e = error! as CommerceApiException;
      expect(e.code, 'STORY_VERSION_CONFLICT');
      expect(e.statusCode, 409);
      expect(storyServerVersion(e), 9);
      // بدنهٔ درخواست نسخهٔ ارسالی را نگه داشته تا ادیتور همان را بخواند.
      final sent = server.bodyOf(
        server.call('POST admin/stories/:id/publish/'),
      );
      expect(sent['version'], 7);
    });

    test(
      'خطای دیگری که نسخهٔ سرور ندارد، storyServerVersion را null می‌دهد',
      () async {
        server.mount(
          'POST admin/stories/:id/publish/',
          Stub.error('مجاز نیست', status: 403, code: 'STORY_PERMISSION_DENIED'),
        );

        Object? error;
        try {
          await api.publish(12, _adminScope, version: 7);
        } catch (e) {
          error = e;
        }

        expect(
          (error! as CommerceApiException).code,
          'STORY_PERMISSION_DENIED',
        );
        expect(storyServerVersion(error), isNull);
      },
    );

    test('سایر خطاهای ۴۰۹ هم نسخهٔ سرور را از errors می‌خواند', () {
      final e = storyServerVersion(
        CommerceApiException(
          code: 'STORY_VERSION_CONFLICT',
          message: 'تداخل',
          details: const {'server_version': '12'},
        ),
      );
      expect(e, 12);
    });
  });

  group('قالب‌ها', () {
    test('listTemplatesPage شمارش و صفحه را از پاسخ می‌خواند', () async {
      server.mount(
        'GET admin/templates/',
        Stub(
          paged(
            [templateRow(), templateRow(id: 6, title: 'قالب دو')],
            count: 47,
            totalPages: 5,
            currentPage: 2,
            hasNext: true,
            hasPrevious: true,
          ),
        ),
      );

      final page = await api.listTemplatesPage(
        _adminScope,
        category: 'OFFER',
        templateId: 6,
        search: '  عروسی  ',
        page: 2,
        pageSize: 12,
      );

      final o = server.call('GET admin/templates/');
      expect(o.path, 'api/v1/stories/admin/templates/');
      expect(o.queryParameters.keys, {
        'center_id',
        'region_id',
        'category',
        'template_id',
        'search',
        'page',
        'page_size',
      });
      expect(o.queryParameters['search'], 'عروسی');
      expect(page.count, 47);
      expect(page.totalPages, 5);
      expect(page.currentPage, 2);
      expect(page.hasNext, isTrue);
      expect(page.results, hasLength(2));
      expect(page.results.last.title, 'قالب دو');
      expect(page.results.last.storyCount, 3);
    });

    test('listTemplates همان مسیر را بی‌page_size هم می‌زند', () async {
      server.mount('GET admin/templates/', Stub(paged([templateRow()])));

      final rows = await api.listTemplates(_adminScope);

      expect(rows, hasLength(1));
      expect(server.call('GET admin/templates/').queryParameters.keys, {
        'center_id',
        'region_id',
      });
    });

    test('آپلود تصویر قالب فقط همان یک فیلد را می‌فرستد', () async {
      server.mount('PATCH admin/templates/:id/', Stub(templateRow()));

      await api.uploadTemplateImage(
        5,
        field: 'preview_image',
        bytes: Uint8List.fromList(<int>[1, 2, 3]),
        scope: _adminScope,
      );

      final o = server.call('PATCH admin/templates/:id/');
      expect(o.method, 'PATCH');
      expect(o.path, 'api/v1/stories/admin/templates/5/');
      expect(server.bodyOf(o).keys, {'preview_image'});
      expect(o.queryParameters.keys, {'center_id', 'region_id'});
    });

    test('فیلد نامعتبرِ تصویر قالب پیش از هر درخواست رد می‌شود', () async {
      await expectLater(
        api.uploadTemplateImage(
          5,
          field: 'editor_state',
          bytes: Uint8List.fromList(<int>[1]),
        ),
        throwsArgumentError,
      );
      expect(
        server.calls.where((o) => o.method != 'GET'),
        isEmpty,
        reason: 'بدنهٔ دلخواه قالب نباید به سرور برسد',
      );
    });

    test('«ذخیره به‌عنوان قالب» دستهٔ پیش‌فرض را می‌فرستد', () async {
      server.mount('POST admin/templates/from-story/', Stub(templateRow()));

      await api.templateFromStory(90, scope: _adminScope);

      final body = server.bodyOf(
        server.call('POST admin/templates/from-story/'),
      );
      expect(body.keys, {'item_id', 'category'});
      expect(body['item_id'], 90);
      expect(body['category'], 'GENERAL');
    });

    test('دستهٔ انتخاب‌شدهٔ ادمین به‌جای پیش‌فرض می‌رود', () async {
      server.mount('POST admin/templates/from-story/', Stub(templateRow()));

      await api.templateFromStory(
        90,
        title: 'قالب جشنواره',
        description: 'توضیح',
        category: 'OFFER',
        scope: _adminScope,
      );

      final body = server.bodyOf(
        server.call('POST admin/templates/from-story/'),
      );
      expect(body['category'], 'OFFER');
      expect(body['title'], 'قالب جشنواره');
    });

    test('applyTemplate فقط template_id را می‌فرستد', () async {
      server.mount('POST admin/stories/:id/apply-template/', Stub(storyRow()));

      await api.applyTemplate(12, 5, _adminScope);

      final o = server.call('POST admin/stories/:id/apply-template/');
      expect(o.path, 'api/v1/stories/admin/stories/12/apply-template/');
      expect(server.bodyOf(o).keys, {'template_id'});
      expect(server.bodyOf(o)['template_id'], 5);
    });
  });

  group('تحلیل', () {
    test(
      'overview و rollup و جزئیات، days/limit را در query می‌برند',
      () async {
        server.mount('GET admin/analytics/overview/', Stub({'stories': 4}));
        server.mount('GET admin/analytics/stories/', Stub(const []));
        server.mount(
          'GET admin/analytics/stories/:id/',
          Stub({'story_id': 12}),
        );

        await api.overview(scope: _adminScope, days: 7, limit: 5);
        await api.analyticsRollup(scope: _adminScope, days: 7);
        await api.storyAnalytics(12, scope: _adminScope, days: 7);

        final ov = server.call('GET admin/analytics/overview/');
        expect(ov.queryParameters['days'], 7);
        expect(ov.queryParameters['limit'], 5);
        expect(
          server.call('GET admin/analytics/stories/').queryParameters['days'],
          7,
        );
        expect(
          server.call('GET admin/analytics/stories/:id/').path,
          'api/v1/stories/admin/analytics/stories/12/',
        );
      },
    );

    test('days نداده هیچ کلیدی جز قلمرو نمی‌رود', () async {
      server.mount('GET admin/analytics/overview/', Stub(const {}));

      await api.overview(scope: _adminScope);

      expect(
        server.call('GET admin/analytics/overview/').queryParameters.keys,
        {'center_id', 'region_id', 'limit'},
      );
    });

    test('فهرست بینندگان mode را seen/unseen می‌فرستد', () async {
      server.mount(
        'GET admin/analytics/stories/:id/viewers/',
        Stub(_viewers('seen')),
      );

      await api.storyViewers(12, scope: _adminScope);
      expect(
        server
            .call('GET admin/analytics/stories/:id/viewers/')
            .queryParameters['mode'],
        'seen',
      );

      server.mount(
        'GET admin/analytics/stories/:id/viewers/',
        Stub(_viewers('unseen')),
      );
      final unseen = await api.storyViewers(
        12,
        scope: _adminScope,
        unseen: true,
        limit: 100,
      );

      final o = server.to('GET admin/analytics/stories/:id/viewers/').last;
      expect(o.path, 'api/v1/stories/admin/analytics/stories/12/viewers/');
      expect(o.queryParameters['mode'], 'unseen');
      expect(o.queryParameters['limit'], 100);
      expect(unseen.audienceSize, 40);
    });
  });

  group('واژگان', () {
    test('meta/ تنها یک بار و بی‌بدنه خوانده می‌شود', () async {
      server.mount('GET meta/', Stub(metaPayload()));

      final m = await api.meta(_adminScope);

      final o = server.call('GET meta/');
      expect(o.path, 'api/v1/stories/meta/');
      expect(server.bodyOf(o), isEmpty);
      expect(m.limits.maxLayers, 12);
      expect(m.canvasWidth, 1080);
    });
  });

  group('مصرف‌کنندهٔ واقعی خوراک', () {
    test(
      'نوار استوری حلقه‌ها و شمار دیده‌نشده را از همان پاسخ می‌گیرد',
      () async {
        server.mount(
          'GET feed/',
          Stub({
            'results': [
              feedEntry(),
              feedEntry(storyId: 13, title: 'دومی', isSeen: true),
            ],
            'count': 2,
            'unseen_count': 1,
          }),
        );

        final bar = StoryBarController();
        await bar.load();

        expect(bar.entries, hasLength(2));
        expect(bar.unseenCount, 1);
        expect(bar.firstUnseen?.storyId, 12);
        expect(bar.error, isEmpty);
        expect(bar.hasLoaded, isTrue);
        expect(bar.isLoading, isFalse);
        // loadِ دوباره درخواست تازه نمی‌فرستد؛ فقط refresh() دوباره می‌خواند.
        server.clearCalls();
        await bar.load();
        expect(server.calls, isEmpty);
        await bar.refresh();
        expect(server.to('GET feed/'), hasLength(1));
      },
    );
  });
}

Map<String, dynamic> _progress({int itemId = 90}) => {
  'story_id': 12,
  'item_id': itemId,
  'first_view': true,
  'view_count': 1,
  'watch_duration_ms': 3200,
  'resume_index': 0,
  'is_story_completed': false,
};

Map<String, dynamic> _viewers(String mode) => {
  'story_id': 12,
  'mode': mode,
  'results': const [],
  'count': 0,
  'total': 0,
  'audience_size': 40,
  'completed_count': 3,
};
