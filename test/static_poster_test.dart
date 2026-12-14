// test/static_poster_test.dart
//
// تصویر بالای صفحات (بخش‌های نوع «تصویر صفحه») از محتوای مدیریت‌شده خوانده
// می‌شود. دو منبع تصویر باید درست رندر شوند:
//  • فایلی که مدیر در پنل انتخاب کرده → `/media/...` (URL کامل با MediaUrl)
//  • مسیر asset موجود در پروژه      → `assets/...`  (نباید به Image.network برود)
// در نبود هر دو، پوستر fallback کد نشان داده می‌شود (قانون #۴۸).

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_admin_app/shared/_host/app/core/static/static_content.dart';
import 'package:smart_admin_app/app/core/static/static_poster.dart';
import 'package:smart_admin_app/shared/blog/models/blog_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/blog/services/blog_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubBlogService extends BlogService {
  _StubBlogService(this.post);

  final BlogPost? post;

  @override
  Future<Map<String, dynamic>> getStaticContents(
    List<String> keys, {
    int centerId = -1,
    int regionId = -1,
  }) async => {
    'success': true,
    'data': {for (final k in keys) k: post},
  };

  @override
  Future<Map<String, dynamic>> getPublicPosts({
    String? q,
    int? category,
    bool deep = false,
    int? page,
  }) async => {
    'success': true,
    'data': const BlogPaginated<BlogPost>(
      results: [],
      count: 0,
      totalPages: 1,
      currentPage: 1,
      hasNext: false,
      hasPrevious: false,
    ),
  };
}

BlogPost _posterPost(String coverImage) => BlogPost(
  id: 1,
  title: 'تصویر صفحه',
  summary: '',
  body: '<p></p>',
  key: StaticContentKeys.aboutUsPoster,
  coverImage: coverImage,
  sortOrder: 0,
  isActive: true,
);

Widget _harness(BlogPost? post) => MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => DynamicThemeProvider()),
    ChangeNotifierProvider(
      create: (_) => StaticContentProvider(service: _StubBlogService(post)),
    ),
  ],
  child: MaterialApp(
    home: const StaticPoster(
      contentKey: StaticContentKeys.aboutUsPoster,
      fallbackAsset: 'assets/images/poster/course/course.png',
    ),
  ),
);

/// تنها Image موجود در درخت (پوستر یا fallback)
Image _theImage(WidgetTester tester) =>
    tester.widget<Image>(find.byType(Image).first);

Future<void> _pump(WidgetTester tester, BlogPost? post) async {
  await tester.pumpWidget(_harness(post));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  testWidgets('تصویر آپلودشده در پنل با URL رسانه رندر می‌شود', (tester) async {
    await _pump(tester, _posterPost('/media/about/poster.png'));

    final image = _theImage(tester);
    expect(image.image, isA<NetworkImage>());
    expect(
      (image.image as NetworkImage).url,
      endsWith('/media/about/poster.png'),
    );
  });

  testWidgets('مسیر asset پروژه با Image.asset رندر می‌شود (نه شبکه)', (
    tester,
  ) async {
    // asset واقعی پروژه — وگرنه بارگذاری شکست می‌خورد و errorBuilder
    // جاش پوستر fallback را می‌نشاند.
    await _pump(tester, _posterPost('assets/images/poster/family/family.png'));

    final image = _theImage(tester);
    expect(image.image, isA<AssetImage>());
    expect(
      (image.image as AssetImage).assetName,
      'assets/images/poster/family/family.png',
    );
  });

  testWidgets('بدون تصویر مدیریت‌شده → پوستر fallback کد', (tester) async {
    await _pump(tester, null);

    final image = _theImage(tester);
    expect(image.image, isA<AssetImage>());
    expect(
      (image.image as AssetImage).assetName,
      'assets/images/poster/course/course.png',
    );
  });
}
