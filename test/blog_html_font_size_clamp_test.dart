// test/blog_html_font_size_clamp_test.dart
//
// رگرسیون «دو کلمه با فونت ادیتور کل صفحه را می‌بلعد»: normalizeForRenderer باید
// font-size inline بزرگ‌تر از سقف (۲۴px) را به سقف برگرداند؛ مقادیر کوچک و
// خودِ ذخیره‌شده (normalizeForStorage) نباید تغییر کنند.

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/blog/models/blog_html_document.dart';

void main() {
  group('normalizeForRenderer — سقف font-size', () {
    test('font-size بزرگ به ۲۴px محدود می‌شود', () {
      final out = BlogHtmlDocument.normalizeForRenderer(
        '<p><span style="font-size: 96px">سلام</span></p>',
      );
      expect(out, contains('font-size: 24px'));
      expect(out, isNot(contains('96px')));
    });

    test('pt بزرگ هم به px سقف تبدیل می‌شود', () {
      final out = BlogHtmlDocument.normalizeForRenderer(
        '<span style="font-size: 40pt">متن</span>',
      );
      // ۴۰pt ≈ ۵۳px > ۲۴ → به سقف می‌خورد
      expect(out, contains('font-size: 24px'));
      expect(out, isNot(contains('40pt')));
    });

    test('font-size معقول دست‌نخورده می‌ماند', () {
      const src = '<span style="font-size: 16px">متن</span>';
      expect(BlogHtmlDocument.normalizeForRenderer(src), src);
    });
  });

  test('normalizeForStorage مقدار اصلی را تغییر نمی‌دهد', () {
    const src = '<p><span style="font-size: 96px">سلام</span></p>';
    expect(BlogHtmlDocument.normalizeForStorage(src), src);
  });
}
