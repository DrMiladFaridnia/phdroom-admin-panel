import 'package:flutter_quill/flutter_quill.dart';
import 'package:smart_admin_app/app/admin/features/blog/pages/blog_quill_editor.dart';

void main() {
  // Test 1: Figure with YouTube video
  final html1 = '''
<figure style="text-align: center">
  <a href="https://www.youtube.com/watch?v=dQw4w9WgXcQ" target="_blank" rel="noopener noreferrer">
    <img src="https://img.youtube.com/vi/dQw4w9WgXcQ/hqdefault.jpg" alt="ویدیو یوتیوب" style="max-width: 100%">
  </a>
  <figcaption>ویدیو یوتیوب</figcaption>
</figure>
''';

  // Test 2: Table
  final html2 = '''
<table>
  <thead>
    <tr><th>ستون اول</th><th>ستون دوم</th><th>ستون سوم</th></tr>
  </thead>
  <tbody>
    <tr><td>ردیف ۱، سلول ۱</td><td>ردیف ۱، سلول ۲</td><td>ردیف ۱، سلول ۳</td></tr>
  </tbody>
</table>
''';

  // Test 3: Image
  final html3 = '''
<img src="https://example.com/photo.jpg" alt="تصویر نمونه" style="max-width: 100%">
''';

  print('=== Test 1: YouTube Video ===');
  final delta1 = blogHtmlToDelta(html1);
  print('Delta ops: ${delta1.length}');
  for (final op in delta1.toList()) {
    print('  ${op.key}: ${op.value}');
  }

  print('\n=== Test 2: Table ===');
  final delta2 = blogHtmlToDelta(html2);
  print('Delta ops: ${delta2.length}');
  for (final op in delta2.toList()) {
    print('  ${op.key}: ${op.value}');
  }

  print('\n=== Test 3: Image ===');
  final delta3 = blogHtmlToDelta(html3);
  print('Delta ops: ${delta3.length}');
  for (final op in delta3.toList()) {
    print('  ${op.key}: ${op.value}');
  }

  // Round-trip test
  print('\n=== Round-trip: Video ===');
  final html1Back = blogDeltaToHtml(delta1);
  print('HTML: $html1Back');

  print('\n=== Round-trip: Table ===');
  final html2Back = blogDeltaToHtml(delta2);
  print('HTML: $html2Back');
}
