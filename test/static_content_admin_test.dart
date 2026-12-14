// تست‌های پنل و دیالوگ «محتوای ثابت» در مدیریت بلاگ.
//
// پوشش (قانون #۸۲/#۸۶):
//  - رندر چیپ صفحه‌ها و کارت بخش‌ها از رجیستری
//  - «ویرایش» → باز شدن دیالوگ (نه فرم ایجاد خبر)
//  - اعتبارسنجی فارسی مجموعه ۳ تصویر (دقیقاً سه/حداقل یک)
//  - فرم «لینک»: اعتبار لینک + عدم تخریب body + ذخیره در cta_target
//  - فرم FAQ: prefill از بدنه، افزودن ردیف، round-trip serialize
//
// دیالوگ در تست‌ها از همان مسیر واقعی باز می‌شود (`showStaticContentDialog`
// روی شل مشترک ادمین) — نه با ساختن مستقیم ویجت فرم.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/static/static_sections.dart';
import 'package:smart_admin_app/shared/blog/models/blog_models.dart';
import 'package:smart_admin_app/app/admin/features/blog/pages/static/static_content_dialog.dart';
import 'package:smart_admin_app/app/admin/features/blog/pages/static/static_sections_panel.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/_host/app/providers/static_content_provider.dart';
import 'package:smart_admin_app/shared/blog/services/blog_service.dart';
import 'package:image_picker/image_picker.dart';

class _CapturedUpdate {
  final int id;
  final String? body;
  final String? ctaTarget;
  final String? key;
  _CapturedUpdate(this.id, this.body, this.ctaTarget, this.key);
}

class _FakeBlogService extends BlogService {
  _FakeBlogService({this.pages = const [], this.post});

  final List<StaticPage> pages;
  final BlogPost? post;

  int staticSectionsCalls = 0;
  _CapturedUpdate? lastUpdate;
  Map<String, dynamic>? lastCreateArgs;

  @override
  Future<Map<String, dynamic>> getStaticSections({
    int centerId = -1,
    int regionId = -1,
    String? pageId,
    String? key,
  }) async {
    staticSectionsCalls++;
    var filtered = (pageId == null || pageId.isEmpty || pageId == 'all')
        ? pages
        : pages.where((p) => p.id == pageId).toList();
    if (key != null && key.trim().isNotEmpty) {
      final k = key.trim();
      filtered = [
        for (final p in filtered)
          StaticPage(
            id: p.id,
            title: p.title,
            icon: p.icon,
            sections: p.sections.where((s) => s.key == k).toList(),
          ),
      ].where((p) => p.sections.isNotEmpty).toList();
    }
    return {
      'success': true,
      'data': filtered,
      'page_index': pages,
      'type_labels': const <String, String>{},
    };
  }

  @override
  Future<Map<String, dynamic>> getAllCategories() async =>
      {'success': true, 'data': const <BlogCategory>[]};

  @override
  Future<Map<String, dynamic>> getPost(int id) async =>
      {'success': true, 'data': post};

  @override
  Future<Map<String, dynamic>> createPost({
    required String title,
    required String body,
    required String summary,
    required String tagsText,
    required bool isActive,
    String? publishAtIso,
    String? expireAtIso,
    required XFile? cover,
    int? category,
    String? key,
    int? sortOrder,
    String? ctaLabel,
    String? ctaTarget,
    int? scopeCenter,
    int? scopeRegion,
  }) async {
    lastCreateArgs = {
      'title': title,
      'body': body,
      'key': key,
      'category': category,
      'cta_target': ctaTarget,
    };
    return {
      'success': true,
      'data': BlogPost(
        id: 42,
        title: title,
        body: body,
        key: key,
        ctaTarget: ctaTarget,
      ),
    };
  }

  @override
  Future<Map<String, dynamic>> updatePost({
    required int id,
    String? title,
    String? body,
    String? summary,
    String? tagsText,
    bool? isActive,
    String? publishAtIso,
    String? expireAtIso,
    int? category,
    bool clearCategory = false,
    XFile? cover,
    String? key,
    int? sortOrder,
    String? ctaLabel,
    String? ctaTarget,
    int? scopeCenter,
    int? scopeRegion,
  }) async {
    lastUpdate = _CapturedUpdate(id, body, ctaTarget, key);
    return {'success': true, 'data': post};
  }
}

StaticSection _section({
  required String key,
  required String title,
  required ContentPresentationType type,
  String description = '',
  int maxImages = 1,
  BlogPost? post,
}) =>
    StaticSection(
      key: key,
      title: title,
      type: type,
      category: 'بنرها',
      description: description,
      repeatable: false,
      needsCta: type == ContentPresentationType.banner ||
          type == ContentPresentationType.hero,
      protected: false,
      maxImages: maxImages,
      post: post,
    );

Widget _harness(Widget child) => MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DynamicThemeProvider()),
        ChangeNotifierProvider(create: (_) => CenterProvider()),
        ChangeNotifierProvider(create: (_) => StaticContentProvider()),
      ],
      child: MaterialApp(home: Scaffold(body: child)),
    );

BlogPost _postWith({
  int id = 7,
  String title = 'بخش',
  String body = '<p></p>',
  String? key,
  String? ctaTarget,
  List<BlogPostImage> images = const [],
}) =>
    BlogPost(
      id: id,
      title: title,
      body: body,
      summary: '',
      key: key,
      ctaTarget: ctaTarget,
      images: images,
    );

Future<void> _pump(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

/// باز کردن دیالوگ از مسیر واقعی‌اش: `showStaticContentDialog` روی شل مشترک
/// ادمین (مثل همهٔ دیالوگ‌های پنل) — با دکمهٔ راه‌انداز و همان Providerها.
Future<void> _openDialog(
  WidgetTester tester,
  StaticSection section,
  BlogService service,
) async {
  await tester.pumpWidget(_harness(
    Builder(
      builder: (context) => Center(
        child: ElevatedButton(
          onPressed: () =>
              showStaticContentDialog(context, section, service: service),
          child: const Text('باز کردن'),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('باز کردن'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400)); // پایان انیمیشن شل
  await tester.pump(const Duration(milliseconds: 100)); // بارگذاری دسته‌ها
}

/// تایمرهای ToastService (نمایش/محو توست ۲۰۰ms) را تا پایان اجرا می‌کند
/// تا در انتهای تست «pending timer» باقی نماند.
Future<void> _drainToasts(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(seconds: 1));
  }
}

void main() {
  testWidgets('پنل: چیپ صفحه‌ها و کارت بخش‌ها رندر می‌شود', (tester) async {
    tester.view.physicalSize = const Size(1400, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final service = _FakeBlogService(pages: [
      const StaticPage(
        id: 'home',
        title: 'صفحه اصلی',
        icon: 'home',
        sections: [
          StaticSection(
            key: 'home_hero',
            title: 'بخش اصلی بالای صفحه',
            type: ContentPresentationType.hero,
            category: 'بخش‌های صفحه اصلی',
            description: 'عنوان، زیرعنوان، توضیح، تصویر و دکمه اصلی صفحه',
            repeatable: false,
            needsCta: true,
            protected: false,
            maxImages: 1,
          ),
        ],
      ),
      const StaticPage(
        id: 'courses',
        title: 'دوره‌ها',
        icon: 'school',
        sections: [
          StaticSection(
            key: 'courses_top_images',
            title: 'تصاویر بالای صفحه دوره‌ها',
            type: ContentPresentationType.imageTrio,
            category: 'بنرها',
            description: 'دقیقاً سه تصویر اسلاید بالای صفحه لیست دوره‌ها',
            repeatable: false,
            needsCta: false,
            protected: false,
            maxImages: 3,
          ),
        ],
      ),
    ]);

    await tester.pumpWidget(_harness(StaticSectionsPanel(
      canEdit: true,
      service: service,
    )));
    await _pump(tester);

    // استایل: همهٔ بخش‌ها زیر چیپ «همهٔ صفحه‌ها» در یک جدول
    expect(find.text('همهٔ صفحه‌ها'), findsOneWidget);
    expect(find.text('صفحه اصلی'), findsWidgets);
    expect(find.text('دوره‌ها'), findsWidgets); // چیپ + نشان صفحه ردیف
    expect(find.text('بخش اصلی بالای صفحه'), findsOneWidget);
    expect(find.text('تصاویر بالای صفحه دوره‌ها'), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsNWidgets(2));

    // انتخاب چیپ صفحه «دوره‌ها» → فقط ردیف‌های همان صفحه
    await tester.tap(find.byKey(const ValueKey('static-pill-courses')));
    await _pump(tester);
    expect(find.text('تصاویر بالای صفحه دوره‌ها'), findsOneWidget);
    expect(find.text('بخش اصلی بالای صفحه'), findsNothing);
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
  });

  testWidgets('پنل: «ویرایش» دیالوگ را باز می‌کند، نه فرم خبر', (tester) async {
    tester.view.physicalSize = const Size(1400, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final service = _FakeBlogService(pages: [
      StaticPage(
        id: 'courses',
        title: 'دوره‌ها',
        icon: 'school',
        sections: [
          _section(
            key: 'courses_top_images',
            title: 'تصاویر بالای صفحه دوره‌ها',
            type: ContentPresentationType.imageTrio,
            description: 'دقیقاً سه تصویر اسلاید بالای صفحه لیست دوره‌ها',
            maxImages: 3,
          ),
        ],
      ),
    ]);

    await tester.pumpWidget(_harness(StaticSectionsPanel(
      canEdit: true,
      service: service,
    )));
    await _pump(tester);

    await tester.tap(find.byIcon(Icons.edit_outlined));
    await _pump(tester);

    // دیالوگ باز شده: عنوان بخش در هدر دیالوگ + دکمه «ذخیره»
    expect(find.text('ذخیره'), findsOneWidget);
    expect(find.text('تصاویر بالای صفحه دوره‌ها'), findsWidgets);
    // «ویرایش خبر» (فرم خبر) نباید باز شده باشد
    expect(find.text('ایجاد خبر جدید'), findsNothing);
    expect(find.text('ویرایش خبر'), findsNothing);
  });

  testWidgets('تریو: «هر سه تصویر» و «حداقل یک تصویر» — فارسی', (tester) async {
    tester.view.physicalSize = const Size(1200, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    BlogPost postWithImages(int n) => _postWith(
          title: 'تصاویر بالای صفحه دوره‌ها',
          key: 'courses_top_images',
          images: [
            for (int i = 0; i < n; i++)
              BlogPostImage(id: 100 + i, order: i, imageUrl: '/media/x$i.png'),
          ],
        );

    final section = _section(
      key: 'courses_top_images',
      title: 'تصاویر بالای صفحه دوره‌ها',
      type: ContentPresentationType.imageTrio,
      description: 'دقیقاً سه تصویر اسلاید بالای صفحه لیست دوره‌ها',
      maxImages: 3,
      post: postWithImages(2),
    );

    final service = _FakeBlogService(post: postWithImages(2));
    await _openDialog(tester, section, service);

    // دو تصویر از سه → هنگام ذخیره خطای «هر سه تصویر»
    await tester.tap(find.text('ذخیره'));
    await _pump(tester);
    expect(find.text('هر سه تصویر باید انتخاب شوند.'), findsOneWidget);
    expect(service.lastUpdate, isNull);
    await _drainToasts(tester);

    // بدون هیچ تصویری → «حداقل یک تصویر لازم است.»
    // (نمونه قبلی دیالوگ باید unmount شود تا State تازه ساخته شود)
    await tester.pumpWidget(const SizedBox.shrink());
    await _pump(tester);
    final emptyPost = postWithImages(0);
    final emptySection = _section(
      key: 'courses_top_images',
      title: 'تصاویر بالای صفحه دوره‌ها',
      type: ContentPresentationType.imageTrio,
      description: 'دقیقاً سه تصویر اسلاید بالای صفحه لیست دوره‌ها',
      maxImages: 3,
      post: emptyPost,
    );
    final service2 = _FakeBlogService(post: emptyPost);
    await _openDialog(tester, emptySection, service2);
    await tester.tap(find.text('ذخیره'));
    await _pump(tester);
    expect(find.text('حداقل یک تصویر لازم است.'), findsOneWidget);
    await _drainToasts(tester);
  });

  testWidgets('لینک: اعتبار لینک + body دست‌نخورده + cta_target', (tester) async {
    tester.view.physicalSize = const Size(1200, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final post = _postWith(
      title: 'لینک راهنما',
      body: '<p>محتوای قبلی نباید پاک شود</p>',
      key: 'some_link_key',
      ctaTarget: '/old-path',
    );
    final section = _section(
      key: 'some_link_key',
      title: 'لینک راهنما',
      type: ContentPresentationType.link,
      post: post,
    );
    final service = _FakeBlogService(post: post);

    await _openDialog(tester, section, service);

    // prefill از cta_target
    final linkField = find.byType(TextField).last;
    await tester.ensureVisible(linkField);
    await _pump(tester);
    expect(tester.widget<TextField>(linkField).controller?.text, '/old-path');

    // لینک نامعتبر → پیام فارسی و عدم ذخیره
    await tester.enterText(linkField, 'foo-bar');
    await tester.tap(find.text('ذخیره'));
    await _pump(tester);
    expect(find.text('لینک واردشده معتبر نیست.'), findsOneWidget);
    expect(service.lastUpdate, isNull);

    // لینک معتبر → ذخیره در cta_target و body ارسال نمی‌شود (null)
    await tester.enterText(linkField, 'https://example.com/guide');
    await tester.tap(find.text('ذخیره'));
    await _pump(tester);
    final captured = service.lastUpdate!;
    expect(captured.id, post.id);
    expect(captured.ctaTarget, 'https://example.com/guide');
    expect(captured.body, isNull, reason: 'قانون #۹: body فرم لینک نباید بازنویسی شود');
    expect(captured.key, 'some_link_key');
    await _drainToasts(tester);
  });

  testWidgets('FAQ: prefill، افزودن سؤال و round-trip بدنه', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final post = _postWith(
      title: 'سوالات متداول بخش',
      body: '<p>سوال یک|جواب یک</p><p>سوال دو|جواب دو</p>',
      key: 'faq_key',
    );
    final section = _section(
      key: 'faq_key',
      title: 'سوالات متداول بخش',
      type: ContentPresentationType.faq,
      post: post,
    );
    final service = _FakeBlogService(post: post);

    await _openDialog(tester, section, service);

    // prefill دو ردیف
    expect(find.text('سوال یک'), findsOneWidget);
    expect(find.text('جواب یک'), findsOneWidget);
    expect(find.text('سوال دو'), findsOneWidget);

    // افزودن ردیف سوم و پر کردنش
    final addButton = find.text('افزودن سؤال');
    await tester.ensureVisible(addButton);
    await _pump(tester);
    await tester.tap(addButton);
    await _pump(tester);
    final fields = find.byType(TextField);
    // ترتیب: [عنوان, (q1,a1), (q2,a2), (q3,a3)]
    expect(fields, findsNWidgets(7));
    await tester.ensureVisible(fields.at(5));
    await _pump(tester);
    await tester.enterText(fields.at(5), 'سوال سه');
    await tester.ensureVisible(fields.at(6));
    await _pump(tester);
    await tester.enterText(fields.at(6), 'جواب سه');

    await tester.tap(find.text('ذخیره'));
    await _pump(tester);

    final body = service.lastUpdate!.body!;
    expect(body, contains('سوال یک|جواب یک'));
    expect(body, contains('سوال سه|جواب سه'));
    expect(body, isNot('<p></p>'), reason: 'قانون #۹: بدنه FAQ نباید محو شود');
    await _drainToasts(tester);
  });
}
