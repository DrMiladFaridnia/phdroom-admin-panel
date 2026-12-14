import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/app/admin/features/blog/pages/blog_quill_editor.dart';

void main() {
  test('HTML→Delta→HTML فاصله پاراگراف را حفظ می‌کند', () {
    const spaced = '<p>اول</p><p><br></p><p>دوم</p>';
    final html = blogDeltaToHtml(blogHtmlToDelta(spaced));
    expect(html, isNot(contains('اولدوم')));
    expect(html, contains('اول'));
    expect(html, contains('دوم'));
    expect(RegExp(r'</p>\s*<p', caseSensitive: false).hasMatch(html), isTrue);
  });

  test('جدول و رنگ/چینش در round-trip می‌مانند', () {
    const table = '''
<table>
  <thead><tr><th>الف</th><th>ب</th></tr></thead>
  <tbody><tr><td>۱</td><td>۲</td></tr></tbody>
</table>
''';
    final tableHtml = blogDeltaToHtml(blogHtmlToDelta(table));
    expect(tableHtml, contains('<table>'));
    expect(tableHtml, contains('الف'));

    const colored =
        '<p style="text-align: center"><span style="color: #0ea5e9">آبی</span></p>';
    final colorHtml = blogDeltaToHtml(blogHtmlToDelta(colored));
    expect(colorHtml.toLowerCase(), contains('text-align'));
    expect(colorHtml.toLowerCase(), contains('color'));
    expect(colorHtml, contains('آبی'));
  });
}
