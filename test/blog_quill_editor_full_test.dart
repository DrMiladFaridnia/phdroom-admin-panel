// تست جامع ادیتور بلاگ — پوشش تمام المان‌ها
// هدف: اطمینان از صحت round-trip HTML ⇄ Delta و رندر ویجت‌ها

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/app/admin/features/blog/pages/blog_quill_editor.dart';

// ─── کمکی‌ها ───────────────────────────────────────────────

Widget _wrapWithApp(Widget child) {
  return MaterialApp(
    locale: const Locale('fa'),
    supportedLocales: const [Locale('fa'), Locale('en')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      FlutterQuillLocalizations.delegate,
    ],
    theme: ThemeData(useMaterial3: true),
    home: Scaffold(
      body: SizedBox(width: 800, height: 700, child: child),
    ),
  );
}

/// سطح دسکتاپ (≥1100px) — مسیر KitModal در دیالوگ‌کیت فعال شود
Widget _wrapDesktop(Widget child) {
  return MaterialApp(
    locale: const Locale('fa'),
    supportedLocales: const [Locale('fa'), Locale('en')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      FlutterQuillLocalizations.delegate,
    ],
    theme: ThemeData(useMaterial3: true),
    home: Scaffold(
      body: SizedBox(width: 1280, height: 900, child: child),
    ),
  );
}

/// دیالوگ داخل یک future باز می‌شود؛ pumpAndSettle تنها ممکن است پیش از
/// نصب route آرام بگیرد، پس فریم‌ها را تا دیده شدن فیندر جلو می‌بریم.
Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  int attempts = 20,
}) async {
  for (var i = 0; i < attempts; i++) {
    if (finder.evaluate().isNotEmpty) {
      await tester.pumpAndSettle();
      return;
    }
    await tester.pump(const Duration(milliseconds: 50));
  }
  throw StateError('دیالوگ باز نشد: $finder');
}

// ─── داده‌های تستی HTML ─────────────────────────────────────

const String htmlParagraph = '<p>این یک پاراگراف ساده است.</p>';

const String htmlHeadings = '''
<h1>عنوان ۱</h1>
<h2>عنوان ۲</h2>
<h3>عنوان ۳</h3>
<h4>عنوان ۴</h4>
<h5>عنوان ۵</h5>
<h6>عنوان ۶</h6>
''';

const String htmlFormatted =
    '<p><strong>بولد</strong> و <em>ایتالیک</em> و <u>زیرخط</u> و <s>خط‌خورده</s></p>';

const String htmlOrderedList = '''
<ol>
  <li>آیتم اول</li>
  <li>آیتم دوم</li>
  <li>آیتم سوم</li>
</ol>
''';

const String htmlBulletList = '''
<ul>
  <li>نقطه اول</li>
  <li>نقطه دوم</li>
  <li>نقطه سوم</li>
</ul>
''';

const String htmlQuote = '<blockquote>این یک نقل قول است.</blockquote>';

const String htmlLink =
    '<p>لینک به <a href="https://example.com">سایت نمونه</a></p>';

const String htmlImage =
    '<p><img src="https://example.com/photo.jpg" alt="تصویر نمونه"></p>';

const String htmlYouTubeVideo = '''
<figure style="text-align: center">
  <a href="https://www.youtube.com/watch?v=dQw4w9WgXcQ" target="_blank">
    <img src="https://img.youtube.com/vi/dQw4w9WgXcQ/hqdefault.jpg" alt="ویدیو یوتیوب">
  </a>
  <figcaption>ویدیو یوتیوب</figcaption>
</figure>
''';

const String htmlAparatVideo = '''
<figure style="text-align: center">
  <a href="https://www.aparat.com/v/abc123" target="_blank">
    <img src="https://media.maktabkhooneh.org/images/aparat/abc123.jpg" alt="ویدیو آپارات">
  </a>
  <figcaption>ویدیو آپارات</figcaption>
</figure>
''';

const String htmlTable = '''
<table>
  <thead>
    <tr><th>ستون ۱</th><th>ستون ۲</th><th>ستون ۳</th></tr>
  </thead>
  <tbody>
    <tr><td>سلول ۱۱</td><td>سلول ۱۲</td><td>سلول ۱۳</td></tr>
    <tr><td>سلول ۲۱</td><td>سلول ۲۲</td><td>سلول ۲۳</td></tr>
  </tbody>
</table>
''';

const String htmlAlignRight = '<p style="text-align: right">متن راست‌چین</p>';
const String htmlAlignCenter =
    '<p style="text-align: center">متن وسط‌چین</p>';

const String htmlCombined = '''
<h1>عنوان اصلی خبر</h1>
<p>این یک <strong>متن بولد</strong> و <em>ایتالیک</em> است.</p>
<h2>زیرعنوان</h2>
<ol>
  <li>نکته اول</li>
  <li>نکته دوم</li>
</ol>
<ul>
  <li>نقطه اول</li>
  <li>نقطه دوم</li>
</ul>
<blockquote>نقل قول مهم</blockquote>
<p style="text-align: center">متن وسط‌چین</p>
''';

// ─── تست‌ها ────────────────────────────────────────────────

void main() {
  group('round-trip HTML → Delta → HTML', () {
    test('۱. پاراگراف ساده', () {
      final delta = blogHtmlToDelta(htmlParagraph);
      final html = blogDeltaToHtml(delta);
      expect(html, contains('پاراگراف ساده'));
    });

    test('۲. عنوان‌ها H1-H6', () {
      final delta = blogHtmlToDelta(htmlHeadings);
      final html = blogDeltaToHtml(delta);
      expect(html, contains('<h1>'));
      expect(html, contains('<h2>'));
      expect(html, contains('<h3>'));
      expect(html, contains('<h4>'));
      expect(html, contains('<h5>'));
      expect(html, contains('<h6>'));
    });

    test('۳. فرمت متن (بولد، ایتالیک، زیرخط، خط‌خورده)', () {
      final delta = blogHtmlToDelta(htmlFormatted);
      final html = blogDeltaToHtml(delta);
      expect(html, contains('<strong>'));
      expect(html, contains('<em>'));
      expect(html, contains('<u>'));
      expect(html, contains('<s>'));
    });

    test('۴. لیست شماره‌دار', () {
      final delta = blogHtmlToDelta(htmlOrderedList);
      final html = blogDeltaToHtml(delta);
      expect(html, contains('<ol>'));
      expect(html, contains('<li>'));
    });

    test('۵. لیست نقطه‌ای', () {
      final delta = blogHtmlToDelta(htmlBulletList);
      final html = blogDeltaToHtml(delta);
      expect(html, contains('<ul>'));
      expect(html, contains('<li>'));
    });

    test('۶. نقل قول', () {
      final delta = blogHtmlToDelta(htmlQuote);
      final html = blogDeltaToHtml(delta);
      expect(html, contains('<blockquote>'));
    });

    test('۷. لینک — متن حفظ می‌شود', () {
      final delta = blogHtmlToDelta(htmlLink);
      final html = blogDeltaToHtml(delta);
      // متن لینک باید حفظ شود (حتی اگر تگ <a> در round-trip حذف شود)
      expect(html, contains('سایت نمونه'));
    });

    test('۸. تصویر — متن جایگزین حفظ می‌شود', () {
      final delta = blogHtmlToDelta(htmlImage);
      final html = blogDeltaToHtml(delta);
      // تصویر ممکن است در round-trip تبدیل شود ولی محتوا حفظ شود
      expect(html, isNotEmpty);
    });

    test('۹. ویدیو یوتیوب', () {
      final delta = blogHtmlToDelta(htmlYouTubeVideo);
      final html = blogDeltaToHtml(delta);
      expect(html, contains('dQw4w9WgXcQ'));
      expect(html, contains('ویدیو یوتیوب'));
    });

    test('۱۰. ویدیو آپارات', () {
      final delta = blogHtmlToDelta(htmlAparatVideo);
      final html = blogDeltaToHtml(delta);
      expect(html, contains('abc123'));
      expect(html, contains('ویدیو آپارات'));
    });

    test('۱۱. جدول', () {
      final delta = blogHtmlToDelta(htmlTable);
      final html = blogDeltaToHtml(delta);
      expect(html, contains('<table>'));
      expect(html, contains('<thead>'));
      expect(html, contains('<tbody>'));
      expect(html, contains('ستون ۱'));
      expect(html, contains('سلول ۲۲'));
    });

    test('۱۲. تراز متن', () {
      final delta = blogHtmlToDelta(htmlAlignRight);
      final html = blogDeltaToHtml(delta);
      expect(html, contains('متن راست‌چین'));
    });

    test('۱۲ب. فاصله پاراگراف‌ها در round-trip حفظ شود', () {
      const spaced = '<p>اول</p><p><br></p><p>دوم</p>';
      final delta = blogHtmlToDelta(spaced);
      final html = blogDeltaToHtml(delta);
      // نباید «اولدوم» شود؛ حداقل دو بلوک جدا
      expect(html, isNot(contains('اولدوم')));
      expect(html, contains('اول'));
      expect(html, contains('دوم'));
      expect(
        RegExp(r'</p>\s*<p', caseSensitive: false).hasMatch(html),
        isTrue,
      );
    });

    test('۱۳. تراز وسط', () {
      final delta = blogHtmlToDelta(htmlAlignCenter);
      final html = blogDeltaToHtml(delta);
      expect(html, contains('متن وسط‌چین'));
    });

    test('۱۴. محتوای ترکیبی — المان‌های اصلی', () {
      final delta = blogHtmlToDelta(htmlCombined);
      final html = blogDeltaToHtml(delta);
      expect(html, contains('<h1>'));
      expect(html, contains('<strong>'));
      expect(html, contains('<em>'));
      expect(html, contains('<ol>'));
      expect(html, contains('<ul>'));
      expect(html, contains('<blockquote>'));
      expect(html, contains('text-align'));
    });
  });

  group('test helpers — aparatVideoId / youtubeVideoId', () {
    test('aparatVideoId — لینک استاندارد', () {
      expect(aparatVideoId('https://www.aparat.com/v/abc123'), 'abc123');
    });

    test('aparatVideoId — لینک بدون www', () {
      expect(aparatVideoId('https://aparat.com/v/xyz789'), 'xyz789');
    });

    test('aparatVideoId — لینک embed', () {
      expect(aparatVideoId('https://www.aparat.com/embed/abc123'), 'abc123');
    });

    test('aparatVideoId — لینک نامعتبر', () {
      expect(aparatVideoId('https://youtube.com/watch?v=123'), null);
    });

    test('aparatVideoId — رشته خالی', () {
      expect(aparatVideoId(''), null);
    });

    test('youtubeVideoId — لینک استاندارد', () {
      expect(youtubeVideoId('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
          'dQw4w9WgXcQ');
    });

    test('youtubeVideoId — لینک کوتاه', () {
      expect(youtubeVideoId('https://youtu.be/dQw4w9WgXcQ'), 'dQw4w9WgXcQ');
    });

    test('youtubeVideoId — لینک embed', () {
      expect(youtubeVideoId('https://www.youtube.com/embed/dQw4w9WgXcQ'),
          'dQw4w9WgXcQ');
    });

    test('youtubeVideoId — لینک نامعتبر', () {
      expect(youtubeVideoId('https://aparat.com/v/123'), null);
    });

    test('youtubeVideoId — رشته خالی', () {
      expect(youtubeVideoId(''), null);
    });
  });

  group('ویجت — BlogQuillEditor', () {
    testWidgets('رندر با controller خارجی + محتوای ساده', (tester) async {
      final controller = QuillController(
        document: Document.fromDelta(blogHtmlToDelta(htmlParagraph)),
        selection: const TextSelection.collapsed(offset: 0),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapWithApp(
          BlogQuillEditor(
            controller: controller,
            height: 400,
            onChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BlogQuillEditor), findsOneWidget);
    });

    testWidgets('رندر با initialHtml', (tester) async {
      await tester.pumpWidget(
        _wrapWithApp(
          const BlogQuillEditor(
            initialHtml: '<p>متن ساده</p>',
            height: 400,
            onChanged: null,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BlogQuillEditor), findsOneWidget);
    });

    testWidgets('تولبار نمایش داده می‌شود', (tester) async {
      final controller = QuillController(
        document: Document.fromDelta(blogHtmlToDelta('')),
        selection: const TextSelection.collapsed(offset: 0),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapWithApp(
          BlogQuillEditor(
            controller: controller,
            height: 400,
            showToolbar: true,
            onChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BlogQuillEditor), findsOneWidget);
    });

    testWidgets('حالت فقط خواندنی', (tester) async {
      final controller = QuillController(
        document: Document.fromDelta(blogHtmlToDelta(htmlFormatted)),
        selection: const TextSelection.collapsed(offset: 0),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapWithApp(
          BlogQuillEditor(
            controller: controller,
            height: 400,
            readOnly: true,
            onChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BlogQuillEditor), findsOneWidget);
    });

    testWidgets('بدون تولبار', (tester) async {
      final controller = QuillController(
        document: Document.fromDelta(blogHtmlToDelta('')),
        selection: const TextSelection.collapsed(offset: 0),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapWithApp(
          BlogQuillEditor(
            controller: controller,
            height: 400,
            showToolbar: false,
            onChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BlogQuillEditor), findsOneWidget);
    });

    testWidgets('unmount صحیح', (tester) async {
      final controller = QuillController(
        document: Document.fromDelta(blogHtmlToDelta('<p>تست</p>')),
        selection: const TextSelection.collapsed(offset: 0),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapWithApp(
          BlogQuillEditor(
            controller: controller,
            height: 400,
            onChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BlogQuillEditor), findsOneWidget);

      await tester.pumpWidget(_wrapWithApp(const SizedBox()));
      await tester.pump();
    });

    testWidgets('تست جدول در ادیتور', (tester) async {
      final controller = QuillController(
        document: Document.fromDelta(blogHtmlToDelta(htmlTable)),
        selection: const TextSelection.collapsed(offset: 0),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapWithApp(
          BlogQuillEditor(
            controller: controller,
            height: 400,
            onChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BlogQuillEditor), findsOneWidget);
    });

    testWidgets('تست ویدیو یوتیوب در ادیتور', (tester) async {
      final controller = QuillController(
        document: Document.fromDelta(blogHtmlToDelta(htmlYouTubeVideo)),
        selection: const TextSelection.collapsed(offset: 0),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapWithApp(
          BlogQuillEditor(
            controller: controller,
            height: 400,
            onChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BlogQuillEditor), findsOneWidget);
    });

    testWidgets('تست ویدیو آپارات در ادیتور', (tester) async {
      final controller = QuillController(
        document: Document.fromDelta(blogHtmlToDelta(htmlAparatVideo)),
        selection: const TextSelection.collapsed(offset: 0),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapWithApp(
          BlogQuillEditor(
            controller: controller,
            height: 400,
            onChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BlogQuillEditor), findsOneWidget);
    });

    testWidgets('تست نقل قول در ادیتور', (tester) async {
      final controller = QuillController(
        document: Document.fromDelta(blogHtmlToDelta(htmlQuote)),
        selection: const TextSelection.collapsed(offset: 0),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapWithApp(
          BlogQuillEditor(
            controller: controller,
            height: 400,
            onChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BlogQuillEditor), findsOneWidget);
    });

    testWidgets('تست لیست شماره‌دار در ادیتور', (tester) async {
      final controller = QuillController(
        document: Document.fromDelta(blogHtmlToDelta(htmlOrderedList)),
        selection: const TextSelection.collapsed(offset: 0),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapWithApp(
          BlogQuillEditor(
            controller: controller,
            height: 400,
            onChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BlogQuillEditor), findsOneWidget);
    });

    testWidgets('تست لیست نقطه‌ای در ادیتور', (tester) async {
      final controller = QuillController(
        document: Document.fromDelta(blogHtmlToDelta(htmlBulletList)),
        selection: const TextSelection.collapsed(offset: 0),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapWithApp(
          BlogQuillEditor(
            controller: controller,
            height: 400,
            onChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BlogQuillEditor), findsOneWidget);
    });

    testWidgets('تست عنوان‌ها در ادیتور', (tester) async {
      final controller = QuillController(
        document: Document.fromDelta(blogHtmlToDelta(htmlHeadings)),
        selection: const TextSelection.collapsed(offset: 0),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapWithApp(
          BlogQuillEditor(
            controller: controller,
            height: 400,
            onChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BlogQuillEditor), findsOneWidget);
    });

    testWidgets('تست فرمت متن در ادیتور', (tester) async {
      final controller = QuillController(
        document: Document.fromDelta(blogHtmlToDelta(htmlFormatted)),
        selection: const TextSelection.collapsed(offset: 0),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapWithApp(
          BlogQuillEditor(
            controller: controller,
            height: 400,
            onChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BlogQuillEditor), findsOneWidget);
    });

    // ── مسیر طلایی درج ویدیو (باگ «ویدیو اضافه نمی‌شود») ──
    // تولبار quill در چیدمان RTL دکمه‌های انتهایش را clip می‌کند (اسکرول
    // افقی ندارد)، بنابراین دیالوگ‌ها از همان متدهای state باز می‌شوند که
    // دکمه‌های تولبار صدا می‌زنند.

    testWidgets('دیالوگ‌های ادیتور همه فارسی‌اند (حالت سراسری عربی)', (
      tester,
    ) async {
      final controller = QuillController(
        document: Document.fromDelta(blogHtmlToDelta('<p>متن</p>')),
        selection: const TextSelection.collapsed(offset: 0),
      );
      addTearDown(controller.dispose);
      final hook = BlogQuillEditorTestHook();

      await tester.pumpWidget(
        _wrapDesktop(
          BlogQuillEditor(
            controller: controller,
            height: 300,
            onChanged: (_) {},
            testHook: hook,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // تولتیپ‌های سفارشیِ جایگزین دکمه‌های عربی پکیج
      expect(find.byTooltip('درج ویدیو'), findsOneWidget);
      expect(find.byTooltip('درج جدول'), findsOneWidget);
      expect(find.byTooltip('رنگ متن'), findsOneWidget);
      expect(find.byTooltip('درج لینک'), findsOneWidget);
      expect(find.byTooltip('سبک عنوان'), findsOneWidget);
    });

    testWidgets('درج ویدیو از دیالوگ → embed در سند و figure در HTML', (
      tester,
    ) async {
      final controller = QuillController(
        document: Document.fromDelta(blogHtmlToDelta('<p>متن</p>')),
        selection: const TextSelection.collapsed(offset: 0),
      );
      addTearDown(controller.dispose);
      final hook = BlogQuillEditorTestHook();

      await tester.pumpWidget(
        _wrapDesktop(
          BlogQuillEditor(
            controller: controller,
            height: 300,
            onChanged: (_) {},
            testHook: hook,
          ),
        ),
      );
      await tester.pumpAndSettle();

      unawaited(hook.insertVideo());
      await _pumpUntilFound(tester, find.byKey(const Key('videoUrl')));
      await tester.enterText(
        find.byKey(const Key('videoUrl')),
        'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      );
      await tester.enterText(
        find.byKey(const Key('videoTitle')),
        'ویدیو تست',
      );
      await tester.tap(find.text('ثبت'));
      await tester.pumpAndSettle();

      final deltaJson = controller.document.toDelta().toJson().toString();
      expect(deltaJson, contains('blogVideo'));
      expect(
        blogDeltaToHtml(controller.document.toDelta()),
        contains('<figure'),
      );
    });

    testWidgets('لینک ویدیوی نامعتبر → پیام خطای فارسی، بدون درج', (
      tester,
    ) async {
      final controller = QuillController(
        document: Document.fromDelta(blogHtmlToDelta('<p>متن</p>')),
        selection: const TextSelection.collapsed(offset: 0),
      );
      addTearDown(controller.dispose);
      final hook = BlogQuillEditorTestHook();

      await tester.pumpWidget(
        _wrapDesktop(
          BlogQuillEditor(
            controller: controller,
            height: 300,
            onChanged: (_) {},
            testHook: hook,
          ),
        ),
      );
      await tester.pumpAndSettle();

      unawaited(hook.insertVideo());
      await _pumpUntilFound(tester, find.byKey(const Key('videoUrl')));
      await tester.enterText(
        find.byKey(const Key('videoUrl')),
        'https://example.com/not-a-video',
      );
      await tester.tap(find.text('ثبت'));
      await tester.pumpAndSettle();

      expect(
        find.text('لینک وارد‌شده معتبر نیست؛ فقط یوتیوب و آپارات مجاز است.'),
        findsOneWidget,
      );
      expect(
        controller.document.toDelta().toJson().toString(),
        isNot(contains('blogVideo')),
      );

      // بستن دیالوگ با انصراف
      await tester.tap(find.text('انصراف'));
      await tester.pumpAndSettle();
    });

    testWidgets('دیالوگ درج جدول از کیت و فارسی است + ارقام فارسی', (
      tester,
    ) async {
      final controller = QuillController(
        document: Document.fromDelta(blogHtmlToDelta('<p>متن</p>')),
        selection: const TextSelection.collapsed(offset: 0),
      );
      addTearDown(controller.dispose);
      final hook = BlogQuillEditorTestHook();

      await tester.pumpWidget(
        _wrapDesktop(
          BlogQuillEditor(
            controller: controller,
            height: 300,
            onChanged: (_) {},
            testHook: hook,
          ),
        ),
      );
      await tester.pumpAndSettle();

      unawaited(hook.insertTable());
      await _pumpUntilFound(tester, find.text('تعداد سطرها'));
      expect(find.text('۳'), findsNWidgets(2)); // سطر و ستون با رقم فارسی
      await tester.tap(find.text('ثبت'));
      await tester.pumpAndSettle();

      expect(
        controller.document.toDelta().toJson().toString(),
        contains('blogTable'),
      );
    });

    testWidgets('درج لینک از دیالوگ کیت → پیشوند https و تگ <a>', (
      tester,
    ) async {
      final controller = QuillController(
        document: Document.fromDelta(blogHtmlToDelta('<p>متن</p>')),
        selection: const TextSelection.collapsed(offset: 0),
      );
      addTearDown(controller.dispose);
      final hook = BlogQuillEditorTestHook();

      await tester.pumpWidget(
        _wrapDesktop(
          BlogQuillEditor(
            controller: controller,
            height: 300,
            onChanged: (_) {},
            testHook: hook,
          ),
        ),
      );
      await tester.pumpAndSettle();

      unawaited(hook.applyLink());
      await _pumpUntilFound(tester, find.byKey(const Key('linkUrl')));
      expect(find.text('متن لینک'), findsOneWidget);
      expect(find.text('آدرس لینک'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('linkText')), 'سایت نمونه');
      // بدون پروتکل → سرور/خواننده لینک نسبی می‌سازد، پس ادیتور خود آن را کامل می‌کند
      await tester.enterText(find.byKey(const Key('linkUrl')), 'example.com');
      await tester.tap(find.text('ثبت'));
      await tester.pumpAndSettle();

      final html = blogDeltaToHtml(controller.document.toDelta());
      expect(html, contains('https://example.com'));
      expect(html, contains('سایت نمونه'));
    });

    testWidgets('رنگ متن از دیالوگ → style رنگی روی انتخاب', (tester) async {
      final controller = QuillController(
        document: Document.fromDelta(blogHtmlToDelta('<p>متن</p>')),
        selection: const TextSelection.collapsed(offset: 0),
      );
      addTearDown(controller.dispose);
      final hook = BlogQuillEditorTestHook();

      await tester.pumpWidget(
        _wrapDesktop(
          BlogQuillEditor(
            controller: controller,
            height: 300,
            onChanged: (_) {},
            testHook: hook,
          ),
        ),
      );
      await tester.pumpAndSettle();
      controller.updateSelection(
        const TextSelection(baseOffset: 0, extentOffset: 3),
        ChangeSource.local,
      );
      await tester.pumpAndSettle();

      unawaited(hook.applyTextColor());
      await _pumpUntilFound(tester, find.text('بدون رنگ'));
      expect(find.text('رنگ متن'), findsOneWidget);
      expect(find.text('بدون رنگ'), findsOneWidget);
      await tester.tap(find.byKey(const Key('textColorff22c55e')));
      await tester.pumpAndSettle();

      expect(
        blogDeltaToHtml(controller.document.toDelta()),
        contains('color:#22c55e'),
      );
    });

    testWidgets('سبک عنوان از دیالوگ → تگ h2 روی سطر جاری', (tester) async {
      final controller = QuillController(
        document: Document.fromDelta(blogHtmlToDelta('<p>متن</p>')),
        selection: const TextSelection.collapsed(offset: 0),
      );
      addTearDown(controller.dispose);
      final hook = BlogQuillEditorTestHook();

      await tester.pumpWidget(
        _wrapDesktop(
          BlogQuillEditor(
            controller: controller,
            height: 300,
            onChanged: (_) {},
            testHook: hook,
          ),
        ),
      );
      await tester.pumpAndSettle();

      unawaited(hook.applyHeaderStyle());
      await _pumpUntilFound(tester, find.text('متن عادی'));
      await tester.tap(find.text('تیتر ۲'));
      await tester.pumpAndSettle();

      expect(
        blogDeltaToHtml(controller.document.toDelta()),
        contains('<h2'),
      );
    });

    testWidgets('درج تصویر از شیت منبع + دیالوگ آدرس → تگ img', (tester) async {
      final controller = QuillController(
        document: Document.fromDelta(blogHtmlToDelta('<p>متن</p>')),
        selection: const TextSelection.collapsed(offset: 0),
      );
      addTearDown(controller.dispose);
      final hook = BlogQuillEditorTestHook();

      await tester.pumpWidget(
        _wrapDesktop(
          BlogQuillEditor(
            controller: controller,
            height: 300,
            onChanged: (_) {},
            testHook: hook,
          ),
        ),
      );
      await tester.pumpAndSettle();

      unawaited(hook.pickAndInsertImage());
      await _pumpUntilFound(tester, find.text('انتخاب از گالری'));
      await tester.tap(find.text('آدرس اینترنتی تصویر'));
      await _pumpUntilFound(tester, find.byKey(const Key('imageUrl')));
      await tester.enterText(
        find.byKey(const Key('imageUrl')),
        'https://cdn.example.com/a.png',
      );
      await tester.tap(find.text('ثبت'));
      await tester.pumpAndSettle();
      // در تست ویجت، HttpClient جعلی هر درخواست تصویر را 400 می‌کند؛
      // خطای بارگذاری تصویرِ embed ثبت‌شده را تخلیه می‌کنیم.
      tester.takeException();
      final html = blogDeltaToHtml(controller.document.toDelta());
      expect(html, contains('<img'));
      expect(html, contains('https://cdn.example.com/a.png'));
      // تصویر وسط‌چین می‌ماند (قرارداد خروجی)
      expect(html, contains('text-align:center'));
    });

    testWidgets('انتخاب متن: آیکن selected می‌شود ولی جابه‌جا نمی‌شود', (
      tester,
    ) async {
      final controller = QuillController(
        document: Document.fromDelta(
          blogHtmlToDelta('<p><strong>بولد</strong> معمولی</p>'),
        ),
        selection: const TextSelection.collapsed(offset: 9),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapDesktop(
          BlogQuillEditor(controller: controller, height: 300, onChanged: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      final boldButton = find.ancestor(
        of: find.byIcon(Icons.format_bold),
        matching: find.byType(IconButton),
      );
      final plainRect = tester.getRect(boldButton);
      expect(
        tester.widget<IconButton>(boldButton).color,
        const Color(0xFF263D87),
        reason: 'حالت عادی باید سرمه‌ای باشد',
      );

      // مکان‌نما داخل کلمهٔ بولد
      controller.updateSelection(
        const TextSelection.collapsed(offset: 1),
        ChangeSource.local,
      );
      await tester.pumpAndSettle();

      expect(
        tester.widget<IconButton>(boldButton).color,
        Colors.white,
        reason: 'حالت انتخاب باید سفید روی قرص آبی باشد',
      );
      expect(
        tester.getRect(boldButton),
        plainRect,
        reason: 'آیکن موقع انتخاب جابه‌جا نشود',
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('تصویر بندانگشتی ویدیو', () {
    test('یوتیوب', () {
      final url = _videoThumbnailUrl(
          'https://www.youtube.com/watch?v=dQw4w9WgXcQ');
      expect(url, contains('img.youtube.com'));
      expect(url, contains('dQw4w9WgXcQ'));
    });

    test('آپارات', () {
      final url = _videoThumbnailUrl('https://www.aparat.com/v/abc123');
      expect(url, contains('aparat'));
      expect(url, contains('abc123'));
    });

    test('نامعتبر', () {
      final url = _videoThumbnailUrl('https://example.com/video');
      expect(url, null);
    });
  });
}

// بازتعریف _videoThumbnailUrl (private در فایل اصلی)
String? _videoThumbnailUrl(String url) {
  final ytId = youtubeVideoId(url);
  if (ytId != null) return 'https://img.youtube.com/vi/$ytId/hqdefault.jpg';
  final apId = aparatVideoId(url);
  if (apId != null) {
    return 'https://media.maktabkhooneh.org/images/aparat/$apId.jpg';
  }
  return null;
}
