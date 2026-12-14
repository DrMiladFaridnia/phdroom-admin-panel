// lib/app/widgets/story_engine/story_geometry.dart
//
// تنها نقطهٔ تبدیل «واحد بوم» به «پیکسل نمایش». هم موتور رندر و هم ادیتور
// (برای هیت‌تست و دستگیره‌ها) از همین کلاس می‌خوانند تا هیچ‌وقت دو هندسه
// در پروژه شکل نگیرد (بند ۶۲).

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:smart_admin_app/shared/story/models/story_models.dart';

/// تبدیل مقیاس بوم (معمولاً ۱۰۸۰×۱۹۲۰) به کادر on-screen با حفظ نسبت.
class StoryGeometry {
  const StoryGeometry({
    required this.viewWidth,
    required this.viewHeight,
    required this.canvasWidth,
    required this.canvasHeight,
  });

  /// بوم را داخل `available` جای می‌دهد (contain)؛ کادر همیشه دقیقاً اندازهٔ
  /// بوم است تا موقعیت‌های نرمال‌شده به همان نسبت بنشینند.
  factory StoryGeometry.fit({
    required ui.Size available,
    required StoryDoc doc,
  }) {
    final aspect = doc.aspect;
    var width = available.width;
    var height = aspect <= 0 ? available.height : width / aspect;
    if (height > available.height) {
      height = available.height;
      width = height * aspect;
    }
    return StoryGeometry(
      viewWidth: _positive(width),
      viewHeight: _positive(height),
      canvasWidth: doc.canvasWidth.toDouble(),
      canvasHeight: doc.canvasHeight.toDouble(),
    );
  }

  /// بوم ۹:۱۶ را طوری بزرگ می‌کند که کل `available` را بپوشاند (cover)؛
  /// میزبان باید با `ClipRect` لبه‌های بیرون‌زده را ببرد — همان رفتار
  /// تمام‌صفحهٔ تلگرام/اینستاگرام روی موبایل.
  factory StoryGeometry.cover({
    required ui.Size available,
    required StoryDoc doc,
  }) {
    final aspect = doc.aspect;
    if (aspect <= 0) {
      return StoryGeometry(
        viewWidth: _positive(available.width),
        viewHeight: _positive(available.height),
        canvasWidth: doc.canvasWidth.toDouble(),
        canvasHeight: doc.canvasHeight.toDouble(),
      );
    }
    var width = available.width;
    var height = width / aspect;
    if (height < available.height) {
      height = available.height;
      width = height * aspect;
    }
    return StoryGeometry(
      viewWidth: _positive(width),
      viewHeight: _positive(height),
      canvasWidth: doc.canvasWidth.toDouble(),
      canvasHeight: doc.canvasHeight.toDouble(),
    );
  }

  final double viewWidth;
  final double viewHeight;
  final double canvasWidth;
  final double canvasHeight;

  /// ضریب تبدیل: یک واحد منطقی بوم چند پیکسل نمایش است.
  double get scale => canvasWidth == 0 ? 1 : viewWidth / canvasWidth;

  /// تبدیل عددِ واحدِ بوم (font_size، border_radius و…) به پیکسل نمایش.
  double px(num canvasUnits) => canvasUnits.toDouble() * scale;

  ui.Size get size => ui.Size(viewWidth, viewHeight);

  /// کادر یک لایه روی نمایش. `x`/`y` از گوشهٔ چپِ بالای بوم شمرده می‌شوند؛
  /// جهتِ متن موضوع جدا است و هرگز موقعیت را آینه نمی‌کند.
  ui.Rect rectOf(StoryLayer layer) {
    final boxWidth = layer.width * viewWidth;
    final boxHeight = layer.height * viewHeight;
    final center = ui.Offset(
      layer.x * viewWidth + boxWidth / 2,
      layer.y * viewHeight + boxHeight / 2,
    );
    return ui.Rect.fromCenter(
      center: center,
      width: boxWidth * layer.scale,
      height: boxHeight * layer.scale,
    );
  }

  /// جابه‌جایی پیکسلی را به واحد نرمال‌شدهٔ بوم برمی‌گرداند (drag ادیتور).
  ui.Offset normalizeDelta(ui.Offset delta) => ui.Offset(
    delta.dx / (viewWidth == 0 ? 1 : viewWidth),
    delta.dy / (viewHeight == 0 ? 1 : viewHeight),
  );

  /// گوشهٔ چپِ بالای لایه را داخل بوم نگه می‌دارد.
  ui.Offset clampOrigin(double dx, double dy, StoryLayer layer) => ui.Offset(
    dx.clamp(0.0, math.max(0.0, 1 - layer.width)).toDouble(),
    dy.clamp(0.0, math.max(0.0, 1 - layer.height)).toDouble(),
  );

  /// آیا نقطهٔ محلی داخل لایه است؟ با چرخش، نقطه حول مرکز لایه معکوس
  /// می‌چرخد تا تستِ مستطیلِ ترازِ محور درست بماند.
  bool contains(ui.Offset local, ui.Rect rect, StoryLayer layer) {
    if (layer.rotation == 0) return rect.contains(local);
    final center = rect.center;
    final angle = -layer.rotation * math.pi / 180;
    final cos = math.cos(angle);
    final sin = math.sin(angle);
    final dx = local.dx - center.dx;
    final dy = local.dy - center.dy;
    return rect.contains(
      ui.Offset(
        dx * cos - dy * sin + center.dx,
        dx * sin + dy * cos + center.dy,
      ),
    );
  }
}

double _positive(double value) => value.isFinite && value > 0 ? value : 0;

// ---------------------------------------------------------------------------
//  رنگ: تمام رنگ‌های سند قرارداداً HEX‌اند (`#RGB[A]` یا `#RRGGBB[AA]`).
// ---------------------------------------------------------------------------

/// پارس HEX بدون قضاوت: مقدار نامعتبر/خالی `null` می‌دهد تا فراخوان
/// رنگِ پیش‌فرض خودش را انتخاب کند.
ui.Color? storyParseColor(String? value) {
  final text = value?.trim();
  if (text == null || text.isEmpty) return null;
  var body = text.startsWith('#') ? text.substring(1) : text;
  if (body.length == 3 || body.length == 4) {
    body = body.split('').map((char) => '$char$char').join();
  }
  if (body.length != 6 && body.length != 8) return null;
  final parsed = int.tryParse(body, radix: 16);
  if (parsed == null) return null;
  if (body.length == 8) {
    // #RRGGBBAA → ARGB32 در Flutter.
    final rr = (parsed >> 24) & 0xFF, gg = (parsed >> 16) & 0xFF;
    final bb = (parsed >> 8) & 0xFF, aa = parsed & 0xFF;
    return ui.Color.fromARGB(aa, rr, gg, bb);
  }
  return ui.Color(0xFF000000 | parsed);
}

/// HEX + پیش‌فرض — همان چیزی که رندررها لازم دارند.
ui.Color storyColor(String? value, ui.Color fallback) =>
    storyParseColor(value) ?? fallback;

/// اعمال opacity سند روی یک رنگ (پس‌زمینهٔ لایهٔ متن، بوم و…).
ui.Color storyWithOpacity(ui.Color color, double opacity) {
  final clamped = opacity.isNaN ? 1.0 : opacity.clamp(0.0, 1.0).toDouble();
  return color.withValues(alpha: color.a * clamped);
}
