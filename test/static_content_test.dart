// test/static_content_test.dart
//
// تست محتوای ثابت (Flutter) — مدل، helperها، و StaticContentProvider
// با یک BlogService جعلی (بدون شبکه): load / fallback / cache TTL /
// batch / scope(center,region) / category.

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/_host/app/core/static/static_content.dart';
import 'package:smart_admin_app/shared/blog/models/blog_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/static_content_provider.dart';
import 'package:smart_admin_app/shared/blog/services/blog_service.dart';

BlogPost _post({
  int id = 1,
  required String key,
  String title = 't',
  String summary = '',
  String body = '<p>b</p>',
  int center = -1,
  int region = -1,
  int sortOrder = 0,
  String? ctaLabel,
  String? ctaTarget,
}) {
  return BlogPost(
    id: id,
    title: title,
    summary: summary,
    body: body,
    key: key,
    sortOrder: sortOrder,
    ctaLabel: ctaLabel,
    ctaTarget: ctaTarget,
    isActive: true,
  );
}

class _FakeBlogService extends BlogService {
  _FakeBlogService({
    this.batchResult,
    this.categoryResult,
    this.categories,
    this.shouldThrow = false,
  });

  Map<String, BlogPost?>? batchResult;
  List<BlogPost>? categoryResult;
  List<BlogCategory>? categories;
  bool shouldThrow;

  List<String>? lastBatchKeys;
  int? lastCenter;
  int? lastRegion;

  @override
  Future<Map<String, dynamic>> getStaticContents(
    List<String> keys, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    lastBatchKeys = keys;
    lastCenter = centerId;
    lastRegion = regionId;
    if (shouldThrow) throw Exception('network');
    return {'success': true, 'data': batchResult ?? <String, BlogPost?>{}};
  }

  @override
  Future<Map<String, dynamic>> getStaticByCategory(
    int categoryId, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    if (shouldThrow) throw Exception('network');
    return {
      'success': true,
      'data': BlogPaginated<BlogPost>(
        results: categoryResult ?? const [],
        count: (categoryResult ?? const []).length,
        totalPages: 1,
        currentPage: 1,
        hasNext: false,
        hasPrevious: false,
      ),
    };
  }

  @override
  Future<Map<String, dynamic>> getAllPublicCategories() async {
    return {'success': true, 'data': categories ?? const <BlogCategory>[]};
  }
}

void main() {
  group('static helpers', () {
    test('plainText strips tags + entities', () {
      expect(
        staticPlainText('<p>سلام&nbsp;دنیا</p>'),
        contains('سلام'),
      );
      expect(staticPlainText(null, fallback: 'x'), 'x');
      expect(staticPlainText('   ', fallback: 'y'), 'y');
    });

    test('plainLines splits block tags', () {
      final lines = staticPlainLines(
        '<ul><li>الف</li><li>ب</li><li>ج</li></ul>',
      );
      expect(lines, ['الف', 'ب', 'ج']);
    });

    test('pipeRows splits label|value|note', () {
      final rows = staticPipeRows(
        '<p>تلگرام|@sup|۲۴ ساعته</p><p>واتساپ|0917|پاسخ</p>',
      );
      expect(rows.length, 2);
      expect(rows.first, ['تلگرام', '@sup', '۲۴ ساعته']);
    });

    test('isValidStaticKey mirrors backend pattern', () {
      expect(isValidStaticKey('about_us_main'), isTrue);
      expect(isValidStaticKey('Bad Key'), isFalse);
      expect(isValidStaticKey('1abc'), isFalse);
      expect(isValidStaticKey('with-dash'), isFalse);
    });
  });

  group('BlogPost static fields', () {
    test('parses key/sort_order/cta', () {
      final p = BlogPost.fromJson({
        'id': 5,
        'title': 'ت',
        'body': 'ب',
        'key': 'home_hero',
        'sort_order': 3,
        'cta_label': 'شروع',
        'cta_target': '/x',
      });
      expect(p.key, 'home_hero');
      expect(p.sortOrder, 3);
      expect(p.ctaLabel, 'شروع');
      expect(p.ctaTarget, '/x');
    });

    test('news without key defaults', () {
      final p = BlogPost.fromJson({'id': 6, 'title': 'ت', 'body': 'ب'});
      expect(p.key, isNull);
      expect(p.sortOrder, 0);
    });
  });

  group('StaticContentProvider', () {
    test('loadKeys returns cached content, null for missing', () async {
      final svc = _FakeBlogService(batchResult: {
        StaticContentKeys.homeHero: _post(key: 'home_hero', title: 'Hero'),
        StaticContentKeys.aboutUsMain: null,
      });
      final p = StaticContentProvider(service: svc)..setScope(centerId: 5, regionId: 2);

      await p.loadKeys(const [
        StaticContentKeys.homeHero,
        StaticContentKeys.aboutUsMain,
      ]);

      expect(p.content(StaticContentKeys.homeHero)?.title, 'Hero');
      expect(p.content(StaticContentKeys.aboutUsMain), isNull);
      // scope منتقل شد
      expect(svc.lastCenter, 5);
      expect(svc.lastRegion, 2);
    });

    test('network error => no crash, keeps null (safe empty state)', () async {
      final p = StaticContentProvider(service: _FakeBlogService(shouldThrow: true));
      await p.loadKeys(const [StaticContentKeys.homeHero]);
      expect(p.content(StaticContentKeys.homeHero), isNull);
      expect(p.lastFetchFailed, isTrue);
    });

    test('second load within TTL does not refetch (cache)', () async {
      final svc = _FakeBlogService(batchResult: {
        'test_cache': _post(key: 'test_cache'),
      });
      final p = StaticContentProvider(service: svc, ttl: const Duration(minutes: 5));
      await p.loadKeys(const ['test_cache']);
      final first = svc.lastBatchKeys;
      await p.loadKeys(const ['test_cache']); // fresh => نباید fetch دوباره
      expect(svc.lastBatchKeys, first);
      // keys همان می‌ماند چون از cache سرو می‌شود
      expect(p.has('test_cache'), isTrue);
    });

    test('scope change is a different cache slot', () async {
      final svc = _FakeBlogService(batchResult: {
        'k': _post(key: 'k', title: 'default'),
      });
      final p = StaticContentProvider(service: svc);
      p.setScope(centerId: 5, regionId: -1);
      await p.loadKeys(const ['k']);
      expect(svc.lastCenter, 5);
      p.setScope(centerId: 9, regionId: -1);
      await p.loadKeys(const ['k']);
      expect(svc.lastCenter, 9); // center override → درخواست جدا
    });

    test('category resolution + override lookup', () async {
      final cats = [
        const BlogCategory(id: 100, title: StaticContentCategories.root),
        const BlogCategory(
          id: 101,
          title: StaticContentCategories.faq,
          parent: 100,
        ),
        const BlogCategory(
          id: 102,
          title: StaticContentCategories.faqGeneral,
          parent: 101,
        ),
      ];
      final svc = _FakeBlogService(
        categories: cats,
        categoryResult: [
          _post(key: 'faq_1', title: 'سوال۱', body: '<p>ج۱</p>', sortOrder: 1),
          _post(key: 'faq_2', title: 'سوال۲', body: '<p>ج۲</p>', sortOrder: 2),
        ],
      );
      final p = StaticContentProvider(service: svc);
      final items = await p.loadCategory(const [
        StaticContentCategories.root,
        StaticContentCategories.faq,
        StaticContentCategories.faqGeneral,
      ]);
      expect(items.length, 2);
      expect(p.categoryContentByPath(const [
        StaticContentCategories.root,
        StaticContentCategories.faq,
        StaticContentCategories.faqGeneral,
      ]).length, 2);
    });

    test('invalidate clears cache', () async {
      final svc = _FakeBlogService(batchResult: {
        'k': _post(key: 'k'),
      });
      final p = StaticContentProvider(service: svc);
      await p.loadKeys(const ['k']);
      expect(p.has('k'), isTrue);
      p.invalidate();
      expect(p.has('k'), isFalse);
    });
  });
}
