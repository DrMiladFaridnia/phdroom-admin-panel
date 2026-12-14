// test/story_play_segments_test.dart
//
// برشِ ویدیو کارِ *نمایش* است، نه مرحلهٔ ایجاد («توی مرحله ایجاد تقسیم
// نکنی، توی نمایش این کار رو بکن»): یک فایلِ ۲:۲۳ روی سرور *یک اسلاید* است
// و بیننده همان را به پنج بخشِ پخش می‌شکند — چهار ۳۰ ثانیه‌ای و یک ۲۳
// ثانیه‌ای. تابعِ `storyPlaySegments` خالص است، پس بی‌شبکه و بی‌ویجت سنجیده
// می‌شود.

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/story/pages/story_viewer_shared.dart';

StoryViewerItem _item({
  required String type,
  required int durationMs,
  int id = 1,
  int startMs = 0,
}) => StoryViewerItem.fromJson({
  'id': id,
  'item_type': type,
  'order': id,
  'duration': durationMs,
  'transition': 'NONE',
  'render': {
    'media': {'video_url': '/media/videos/clip.mp4', 'start_ms': startMs},
  },
  'cta': {},
  'reactions': {},
});

void main() {
  test('ویدیوی ۲:۲۳ → پنج بخشِ پخش، بی‌اسلایدِ اضافه', () {
    final segments = storyPlaySegments([
      _item(type: 'VIDEO', durationMs: 143000),
    ]);

    expect(segments.map((s) => s.startOffsetMs).toList(), [
      0,
      30000,
      60000,
      90000,
      120000,
    ]);
    expect(segments.map((s) => s.effectiveDurationMs).toList(), [
      30000,
      30000,
      30000,
      30000,
      23000,
    ]);
    expect(
      segments.every((s) => s.item.id == 1),
      isTrue,
      reason: 'همهٔ بخش‌ها باید همان یک اسلاید باشند',
    );
  });

  test('بخش‌های یک فایل از هم جدا نمی‌شوند: هر بخش همان asset را می‌خواند', () {
    final segments = storyPlaySegments([
      _item(type: 'VIDEO', durationMs: 65000, id: 7),
      _item(type: 'IMAGE', durationMs: 30000, id: 8),
    ]);

    expect(segments, hasLength(4));
    expect(segments.take(3).map((s) => s.item.id).toSet(), {7});
    expect(segments.last.item.id, 8);
    expect(segments.last.startOffsetMs, 0);
    expect(
      segments.map((s) => s.effectiveDurationMs).toList(),
      [30000, 30000, 5000, 30000],
    );
  });

  test('۳۰ ثانیه و کمتر بریده نمی‌شود (تصویر/متن هرگز)', () {
    final segments = storyPlaySegments([
      _item(type: 'VIDEO', durationMs: 30000, id: 1),
      _item(type: 'IMAGE', durationMs: 300000, id: 2),
      _item(type: 'TEXT', durationMs: 5000, id: 3),
    ]);

    expect(segments, hasLength(3));
    expect(segments.map((s) => s.startOffsetMs), everyElement(0));
    expect(
      segments.map((s) => s.effectiveDurationMs).toList(),
      [30000, 300000, 5000],
    );
  });

  test('استوری قدیمیِ پنجره‌ای: هر اسلاید یک بخش است و seek از start_ms', () {
    final segments = storyPlaySegments([
      _item(type: 'VIDEO', durationMs: 30000, id: 2, startMs: 30000),
    ]);

    expect(segments, hasLength(1));
    expect(segments.single.startOffsetMs, 0);
    expect(
      segments.single.item.media.startMs,
      30000,
      reason: 'پنجرهٔ اسلایدهای قدیمی باید برای seek باقی بماند',
    );
  });
}
