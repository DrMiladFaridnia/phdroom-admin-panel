import 'dart:convert';
import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_quill_delta_from_html/flutter_quill_delta_from_html.dart';

// Simplified versions of the helper functions
const String _kTableEmbedKey = 'blogTable';
const String _kVideoEmbedKey = 'blogVideo';

class _RenderAsBlockAttribute extends Attribute<bool?> {
  const _RenderAsBlockAttribute()
      : super('renderAsBlock', AttributeScope.block, true);
}

class BlogVideoHtmlPart extends CustomHtmlPart {
  @override
  bool matches(dynamic element) {
    print('  [VideoMatcher] checking: ${element.localName}');
    if (element.localName != 'figure') return false;
    final link = element.querySelector('a');
    final img = element.querySelector('img');
    print('  [VideoMatcher] link=${link != null}, img=${img != null}');
    if (link == null || img == null) return false;
    final href = link.attributes['href'] ?? '';
    print('  [VideoMatcher] href=$href');
    return href.contains('youtube.com') || href.contains('youtu.be') ||
           href.contains('aparat.com');
  }

  @override
  List<Operation> convert(dynamic element, {Map<String, dynamic>? currentAttributes}) {
    final link = element.querySelector('a');
    final img = element.querySelector('img');
    final href = link?.attributes['href'] ?? '';
    final alt = img?.attributes['alt'] ?? '';
    print('  [VideoConverter] converting: href=$href alt=$alt');
    return [
      Operation.insert(
        {_kVideoEmbedKey: {'url': href, 'title': alt}},
        {'renderAsBlock': true},
      ),
      Operation.insert('\n'),
    ];
  }
}

class BlogTableHtmlPart extends CustomHtmlPart {
  @override
  bool matches(dynamic element) {
    print('  [TableMatcher] checking: ${element.localName}');
    return element.localName == 'table';
  }

  @override
  List<Operation> convert(dynamic element, {Map<String, dynamic>? currentAttributes}) {
    final rows = <List<String>>[];
    for (final tr in element.querySelectorAll('tr')) {
      final cells = <String>[];
      for (final cell in tr.children) {
        final tag = cell.localName;
        if (tag == 'td' || tag == 'th') {
          cells.add(cell.text.trim());
        }
      }
      if (cells.isNotEmpty) rows.add(cells);
    }
    print('  [TableConverter] rows=${rows.length} cols=${rows.isNotEmpty ? rows.first.length : 0}');
    if (rows.isEmpty) return const [];
    return [
      Operation.insert(
        {_kTableEmbedKey: {'rows': rows}},
        {'renderAsBlock': true},
      ),
      Operation.insert('\n'),
    ];
  }
}

void main() {
  // Test 1: YouTube video
  final html1 = '''<figure style="text-align: center">
<a href="https://www.youtube.com/watch?v=dQw4w9WgXcQ" target="_blank" rel="noopener noreferrer">
<img src="https://img.youtube.com/vi/dQw4w9WgXcQ/hqdefault.jpg" alt="ویدیو یوتیوب" style="max-width: 100%">
</a>
<figcaption>ویدیو یوتیوب</figcaption>
</figure>''';

  // Test 2: Table
  final html2 = '''<table>
<thead>
<tr><th>ستون اول</th><th>ستون دوم</th><th>ستون سوم</th></tr>
</thead>
<tbody>
<tr><td>ردیف ۱</td><td>ردیف ۲</td><td>ردیف ۳</td></tr>
</tbody>
</table>''';

  print('=== Test 1: YouTube Video ===');
  final converter1 = HtmlToDelta(
    customBlocks: [BlogVideoHtmlPart(), BlogTableHtmlPart()],
  );
  final delta1 = converter1.convert(html1);
  print('Delta ops: ${delta1.length}');
  for (final op in delta1.toList()) {
    print('  ${op.key}: ${op.value}');
  }

  print('\n=== Test 2: Table ===');
  final converter2 = HtmlToDelta(
    customBlocks: [BlogVideoHtmlPart(), BlogTableHtmlPart()],
  );
  final delta2 = converter2.convert(html2);
  print('Delta ops: ${delta2.length}');
  for (final op in delta2.toList()) {
    print('  ${op.key}: ${op.value}');
  }
}
